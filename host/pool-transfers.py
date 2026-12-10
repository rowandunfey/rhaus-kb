#!/usr/bin/env python3
"""RHaus pool transfer monitor (P50).

Serves live read/write rates for the storage pool disks and the processes
moving data to or from the pool, as JSON on http://192.168.4.50:9205/status,
for the "Pool transfers" tiles on the RHaus dashboard. /offsite serves
the offsite backup status (from /var/lib/rhaus/offsite-backup.json). Also per-guest CPU,
memory and disk rates from cgroups, for the "Guest load" tile.

Read only: it samples /proc and /sys every 2 s and never writes to the pool.
Run by pool-transfers.service. Source: rhaus-kb repo, host/. KB: storage-pool.md.
"""
import json
import os
import re
import stat
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

BIND = ("192.168.4.50", 9205)
INTERVAL = 2.0          # seconds between samples
WINDOW = 3              # samples averaged for rates (~6 s)
MIN_RATE = 2.0          # MB/s a process must move to count as a job
BIG_FILE = 512 << 20    # ...or it has a file this big open and is moving anything
LINGER = 10.0           # keep a job listed this long after it goes quiet
MB = 1e6

# Pool disks: label -> mount point of the branch filesystem
BRANCHES = {"SSD (fast1, internal)": "/mnt/disks/fast1", "NVMe (scratch)": "/mnt/disks/scratch", "SSD (fast3)": "/mnt/disks/fast3", "WD 4 TB": "/mnt/storage", "LaCie 2 TB (slow2)": "/mnt/disks/slow2",
            "WD 20 TB (disk3)": "/mnt/disks/disk3"}
# FUSE mounts on top of the branches; files open through them count as pool files
FUSE = ["/mnt/pool", "/mnt/slow", "/srv/pool-nfs"]

# Disk burn-in checks shown on the dashboard ("burnin" / "burnins" in the JSON).
# To repoint for a new drive, change or add an entry; to remove, make the list empty.
# disk: by-id path (stable across sdX renames); log: badblocks -s output file.
BURNIN_JOBS = []   # 20 TB (V4G42LYC) burn-in passed 2026-12-04; add an entry here for the next new drive
BURNIN_EVERY = 30       # seconds between burn-in updates
SMART_EVERY = 600       # seconds between smartctl polls
TZ_NAME = "America/New_York"

# Per-guest load for the "Guest load" tile ("guests" / "guests_list" in the JSON).
# Read from each running guest's cgroup (v2) every GUEST_EVERY seconds; cheap, no pvesh.
GUEST_EVERY = 10
NCPU = os.cpu_count() or 1

CLK = os.sysconf("SC_CLK_TCK")
state = {"lock": threading.Lock(), "json": b"{}"}


def read(path, n=-1):
    try:
        with open(path, "rb") as f:
            return f.read(n)
    except OSError:
        return b""


def boot_time():
    for line in read("/proc/stat").decode().splitlines():
        if line.startswith("btime"):
            return int(line.split()[1])
    return 0


BOOT = boot_time()


def mount_devs():
    """Map device numbers of the pool filesystems; also the block device per branch."""
    devs, blk = {}, {}
    mounts = read("/proc/self/mountinfo").decode().splitlines()
    for label, mp in BRANCHES.items():
        try:
            devs[os.stat(mp).st_dev] = label
        except OSError:
            pass
        for m in mounts:
            f = m.split()
            if f[4] == mp:
                src = m.split(" - ")[1].split()[1]
                name = os.path.basename(os.path.realpath(src))
                # partition -> parent disk (sda1 -> sda) for diskstats
                parent = os.path.basename(os.path.dirname(os.path.realpath("/sys/class/block/" + name)))
                blk[label] = parent if os.path.exists("/sys/block/" + parent) else name
    for mp in FUSE:
        try:
            devs[os.stat(mp).st_dev] = "pool"
        except OSError:
            pass
    return devs, blk


def diskstats():
    out = {}
    for line in read("/proc/diskstats").decode().splitlines():
        f = line.split()
        if len(f) > 9:
            out[f[2]] = (int(f[5]) * 512, int(f[9]) * 512)  # sectors read, written
    return out


def proc_io(pid):
    d = {}
    for line in read(f"/proc/{pid}/io").decode().splitlines():
        k, _, v = line.partition(":")
        d[k] = int(v)
    return d.get("rchar", 0), d.get("wchar", 0)


def cmdline(pid):
    return [a.decode(errors="replace") for a in read(f"/proc/{pid}/cmdline").split(b"\0") if a]


def ppid_of(pid):
    s = read(f"/proc/{pid}/stat").decode(errors="replace")
    try:
        return int(s[s.rindex(")") + 2:].split()[1])
    except (ValueError, IndexError):
        return 0


def start_time(pid):
    s = read(f"/proc/{pid}/stat").decode(errors="replace")
    try:
        return BOOT + int(s[s.rindex(")") + 2:].split()[19]) / CLK
    except (ValueError, IndexError):
        return time.time()


_ct_names = {}


def where(pid):
    """Host, LXC name, or systemd unit the process belongs to."""
    cg = read(f"/proc/{pid}/cgroup").decode(errors="replace").strip()
    m = re.search(r"/lxc/(\d+)/", cg)
    if m:
        ct = m.group(1)
        if ct not in _ct_names:
            name = ct
            for line in read(f"/etc/pve/lxc/{ct}.conf").decode(errors="replace").splitlines():
                if line.startswith("hostname:"):
                    name = line.split(":", 1)[1].strip()
                    break
            _ct_names[ct] = f"LXC {ct} {name}"
        return _ct_names[ct]
    m = re.search(r"/([^/]+)\.service$", cg)
    return m.group(1) if m else "host"


def ancestry(pid, depth=6):
    out = []
    for _ in range(depth):
        pid = ppid_of(pid)
        if pid <= 1:
            break
        out.append(" ".join(cmdline(pid)))
    return out


def pool_files(pid, devs):
    """Regular files on the pool the process has open: (branch, path, pos, size, writing)."""
    files = []
    try:
        fds = os.listdir(f"/proc/{pid}/fd")
    except OSError:
        return files
    for fd in fds:
        p = f"/proc/{pid}/fd/{fd}"
        try:
            st = os.stat(p)
        except OSError:
            continue
        if not stat.S_ISREG(st.st_mode) or st.st_dev not in devs:
            continue
        pos, flags = 0, 0
        for line in read(f"/proc/{pid}/fdinfo/{fd}").decode().splitlines():
            if line.startswith("pos:"):
                pos = int(line.split()[1])
            elif line.startswith("flags:"):
                flags = int(line.split()[1], 8)
        try:
            path = os.readlink(p)
        except OSError:
            path = "?"
        files.append((devs[st.st_dev], path, pos, st.st_size, bool(flags & 3)))
    return files


def nice_name(path):
    b = os.path.basename(path.replace(" (deleted)", ""))
    m = re.match(r"^\.(.+)\.[A-Za-z0-9]{6}$", b)   # rsync temp file .name.XXXXXX
    return m.group(1) if m else b


def rsync_log(pid):
    """Overall progress of an rsync run with --info=progress2 logging to a file."""
    for p in (pid, ppid_of(pid)):
        try:
            log = os.readlink(f"/proc/{p}/fd/1")
        except OSError:
            continue
        if not log.startswith("/") or not os.path.isfile(log):
            continue
        try:
            with open(log, "rb") as f:
                f.seek(max(0, os.path.getsize(log) - 4096))
                tail = f.read().decode(errors="replace")
        except OSError:
            continue
        lines = re.findall(r"([\d,]+)\s+(\d+)%\s+([\d.]+\w+/s)[^\r\n]*", tail)
        if lines:
            done, pct, _ = lines[-1]
            chk = re.findall(r"to-chk=(\d+)/(\d+)", tail)
            out = {"overall_pct": int(pct), "overall_done_gb": round(int(done.replace(",", "")) / 1e9, 1)}
            if chk:
                left, total = map(int, chk[-1])
                out["files_left"], out["files_total"] = left, total
            return out
    return {}


_mover_lists = {}


def mover_progress(pid, args):
    """Bytes done / total for a rhaus-mover rsync (--files-from list, --remove-source-files)."""
    lst = next((a.split("=", 1)[1] for a in args if a.startswith("--files-from=")), None)
    src = next((a for a in args if a.startswith("/mnt/disks/")), None)
    if not lst or not src:
        return {}
    c = _mover_lists.get(pid)
    if c is None:
        try:
            rels = [l for l in read(lst).decode(errors="replace").splitlines() if l]
        except Exception:
            return {}
        sizes = {}
        for r in rels:
            try:
                sizes[r] = os.stat(os.path.join(src, r)).st_size
            except OSError:
                pass
        c = _mover_lists[pid] = {"sizes": sizes, "total": sum(sizes.values()), "checked": 0, "left": None}
    if time.time() - c["checked"] > 30:
        c["left"] = sum(s for r, s in c["sizes"].items() if os.path.exists(os.path.join(src, r)))
        c["checked"] = time.time()
    if not c["total"]:
        return {}
    done = c["total"] - c["left"]
    return {"overall_pct": int(100 * done / c["total"]), "overall_done_gb": round(done / 1e9, 1),
            "overall_total_gb": round(c["total"] / 1e9, 1)}


def label_for(pid, args, anc):
    exe = os.path.basename(args[0]) if args else "?"
    anc_s = " ".join(anc)
    if "rhaus-mover" in anc_s:
        return "mover"
    if exe == "mergerfs":
        return "NFS client"
    return exe


def fmt_dur(s):
    s = int(s)
    return f"{s // 3600}h {s % 3600 // 60:02d}m" if s >= 3600 else f"{s // 60}m {s % 60:02d}s"


# ---------- burn-in (badblocks + SMART long test) ----------

try:
    from zoneinfo import ZoneInfo
    _TZ = ZoneInfo(TZ_NAME)
except Exception:
    _TZ = None

PROG_RE = re.compile(r"([\d.]+)% done, ([\d:]+) elapsed\. \((\d+)/(\d+)/(\d+) errors\)")
_bi = {}   # per-job parse state


def _secs(hms):
    s = 0
    for p in hms.split(":"):
        s = s * 60 + int(p)
    return s


def _when(ts):
    import datetime
    d = datetime.datetime.fromtimestamp(ts, _TZ) if _TZ else datetime.datetime.fromtimestamp(ts)
    return d.strftime("%a %d %b %-I:%M %p")


def _smart(job, st, now):
    if now - st.get("smart_t", 0) < SMART_EVERY and "smart" in st:
        return st["smart"]
    import subprocess
    out = {}
    try:
        r = subprocess.run(["smartctl", "-j", "-A", "-c", "-H", job["disk"]], capture_output=True, timeout=30)
        d = json.loads(r.stdout or b"{}")
        attrs = {a["id"]: a["raw"]["value"] for a in d.get("ata_smart_attributes", {}).get("table", [])}
        out = {"reallocated": attrs.get(5), "pending": attrs.get(197), "uncorrectable": attrs.get(198),
               "temp_c": d.get("temperature", {}).get("current"),
               "health": "PASSED" if d.get("smart_status", {}).get("passed") else "FAILED?",
               "power_on_h": d.get("power_on_time", {}).get("hours")}
        stt = d.get("ata_smart_data", {}).get("self_test", {}).get("status", {})
        out["selftest"] = stt.get("string", "")
        if "remaining_percent" in stt:
            out["selftest_remaining_pct"] = stt["remaining_percent"]
    except Exception as e:
        out = {"error": str(e)[:80]}
    st["smart"], st["smart_t"] = out, now
    return out


def burnin_status(job, now, ds):
    st = _bi.setdefault(job["name"], {"off": 0, "phase": "writing", "write_end": None,
                                      "done": None, "last": None, "rd": None})
    log = job["log"]
    try:
        size = os.path.getsize(log)
    except OSError:
        return {"name": job["name"], "phase": "not started", "progress": "-", "eta": "-", "errors": "-"}
    if size < st["off"]:            # log replaced: start over
        st.update(off=0, phase="writing", write_end=None, done=None, last=None)
    with open(log, "rb") as f:      # read only what's new since last time, 1 MB at a time
        f.seek(max(0, st["off"] - 128))     # small overlap so a line split across reads isn't lost
        while True:
            raw = f.read(1 << 20)
            if not raw:
                break
            for line in raw.decode(errors="replace").replace("\b", "\n").splitlines():
                if "Reading and comparing" in line:
                    if st["phase"] == "writing":
                        st["write_end"] = st["last"]
                        st["phase"] = "verifying"
                    line = line.split("Reading and comparing", 1)[1]
                m = re.search(r"Pass completed, (\d+) bad blocks found\. \((\d+)/(\d+)/(\d+) errors\)", line)
                if m:
                    st["done"] = tuple(int(x) for x in m.groups())
                for p in PROG_RE.findall(line):
                    st["last"] = (float(p[0]), _secs(p[1]), int(p[2]), int(p[3]), int(p[4]))
    st["off"] = size

    dev = os.path.basename(os.path.realpath(job["disk"]))
    rate = None
    if st["rd"] and dev in ds:
        t0, r0, w0 = st["rd"]
        rate = ((ds[dev][0] - r0) + (ds[dev][1] - w0)) / max(1, now - t0) / MB
    if dev in ds:
        st["rd"] = (now, ds[dev][0], ds[dev][1])

    smart = _smart(job, st, now)
    bad = len([l for l in read(job.get("badlist", "")).decode(errors="replace").splitlines() if l.strip()])
    out ={"name": job["name"], "device": dev, "bad_blocks": bad, "smart": smart}

    last = st["last"] or (0.0, 0, 0, 0, 0)
    pct, el, er, ew, ec = last
    if st["done"]:
        nbad, er, ew, ec = st["done"]
        ok = nbad == 0 and er + ew + ec == 0
        if "selftest_remaining_pct" in smart:
            rem = smart.get("selftest_remaining_pct", 0)
            out.update(phase="SMART long test", phase_pct=100 - rem, overall_pct=100,
                       progress=f"long test {100 - rem}%")
        else:
            out.update(phase="done" if ok else "failed", phase_pct=100, overall_pct=100,
                       progress="badblocks pass complete" + ("" if ok else f", {nbad} bad blocks"))
        out["eta"] = "-"
    else:
        if st["phase"] == "writing":
            overall = pct / 2
            total = (el / (pct / 100)) * 2 if pct > 0.05 else None
            elapsed_all = el
        else:
            we = st["write_end"][1] if st["write_end"] else 0
            # badblocks' clock may or may not restart for the read pass
            read_el = el if el < we else el - we
            elapsed_all = we + read_el
            overall = 50 + pct / 2
            total = we + read_el / (pct / 100) if pct > 0.05 else we * 2
        phase = "writing random pattern" if st["phase"] == "writing" else "reading and comparing"
        stale = now - os.path.getmtime(log) > 120
        if stale:
            phase = "stopped (log not updating)"
        out.update(phase=phase, phase_pct=round(pct, 2), overall_pct=round(overall, 2),
                   progress=f"{overall:.1f}% overall ({'write' if st['phase'] == 'writing' else 'verify'} {pct:.1f}%)",
                   elapsed=fmt_dur(elapsed_all))
        if total and not stale:
            out["eta_ts"] = int(now + max(0, total - elapsed_all))
            out["eta"] = _when(out["eta_ts"]) + " (approx.)"
        else:
            out["eta"] = "-"
    out["read_errors"], out["write_errors"], out["corruption_errors"] = er, ew, ec
    out["errors"] = f"{er}/{ew}/{ec} r/w/c · {bad} bad blocks"
    if rate is not None:
        out["rate_mbs"] = round(rate, 1)
        out["rate"] = f"{rate:.0f} MB/s"
    # short versions for the dashboard tile
    ph = out.get("phase", "")
    out["tile_phase"] = {"writing random pattern": "Write pass", "reading and comparing": "Verify pass",
                         "SMART long test": "SMART test", "done": "Passed", "failed": "FAILED"}.get(
                             ph, "Stopped" if ph.startswith("stopped") else ph)
    out["tile_progress"] = (f"{out['phase_pct']}%" if ph == "SMART long test"
                            else f"{out.get('overall_pct', 0):.1f}%")
    out["tile_eta"] = (_when(out["eta_ts"]).split(" ", 1)[0] + " " +
                       _when(out["eta_ts"]).rsplit(" ", 2)[-2] + " " + _when(out["eta_ts"]).rsplit(" ", 1)[-1]
                       if "eta_ts" in out else "-")
    nerr = er + ew + ec
    out["tile_errors"] = "none" if nerr == 0 and bad == 0 else f"{nerr} err · {bad} bad"
    if smart and "error" not in smart:
        out["smart_summary"] = (f"{smart.get('health')} · realloc {smart.get('reallocated')} · pending "
                                f"{smart.get('pending')} · uncorr {smart.get('uncorrectable')} · {smart.get('temp_c')}°C")
    return out


def _guest_names():
    names = {}
    for kind, d, key in (("CT", "/etc/pve/lxc", "hostname:"), ("VM", "/etc/pve/qemu-server", "name:")):
        try:
            files = os.listdir(d)
        except OSError:
            continue
        for f in files:
            if not f.endswith(".conf"):
                continue
            vmid, name = f[:-5], f[:-5]
            try:
                with open(os.path.join(d, f)) as fh:
                    for line in fh:
                        if line.startswith("["):
                            break  # snapshot sections follow
                        if line.startswith(key):
                            name = line.split(":", 1)[1].strip()
                            break
            except OSError:
                pass
            names[vmid] = (kind, name)
    return names


def _guest_sample():
    """{vmid: (cpu_usec, mem_bytes, io_read_bytes, io_write_bytes)} for running guests."""
    out = {}
    for vmid in _guest_names():
        for cg in (f"/sys/fs/cgroup/lxc/{vmid}", f"/sys/fs/cgroup/qemu.slice/{vmid}.scope"):
            if not os.path.isdir(cg):
                continue
            try:
                cpu = int(re.search(r"usage_usec (\d+)", read(cg + "/cpu.stat").decode()).group(1))
                mem = int(read(cg + "/memory.current").decode().strip() or 0)
                rb = wb = 0
                for m in re.finditer(r"rbytes=(\d+) wbytes=(\d+)", read(cg + "/io.stat").decode()):
                    rb += int(m.group(1))
                    wb += int(m.group(2))
                out[vmid] = (cpu, mem, rb, wb)
            except Exception:
                pass
            break
    return out


def guest_status(prev, cur, dt):
    names = _guest_names()
    rows = []
    for vmid, (cpu, mem, rb, wb) in cur.items():
        p = prev.get(vmid)
        if not p or dt <= 0:
            continue
        kind, name = names.get(vmid, ("?", vmid))
        rows.append({"vmid": int(vmid), "kind": kind, "name": name,
                     "cpu_pct": round(max(0, cpu - p[0]) / (dt * 1e6) / NCPU * 100, 1),
                     "mem_gb": round(mem / 1024**3, 2),
                     "read_mbs": round(max(0, rb - p[2]) / dt / MB, 1),
                     "write_mbs": round(max(0, wb - p[3]) / dt / MB, 1)})
    rows.sort(key=lambda r: (-r["cpu_pct"], -r["mem_gb"]))

    def row(r):
        io = r["read_mbs"] + r["write_mbs"]
        d = f"{r['cpu_pct']:.0f}% CPU · {r['mem_gb']:.1f} GB"
        if io >= 0.5:
            d += f" · disk {io:.0f} MB/s"
        return {"title": f"{r['name']} ({r['kind']} {r['vmid']})", "detail": d}
    return rows, [row(r) for r in rows] or [{"title": "Measuring", "detail": "first reading in 10 s"}]


def sampler():
    devs, blk = mount_devs()
    burnins, last_burnin = [], 0.0
    g_prev, g_t, guests, guests_list = {}, 0.0, [], [{"title": "Measuring", "detail": "first reading in 10 s"}]
    hist_disk, hist_proc = [], {}   # rolling samples
    jobs_seen = {}                  # pid -> (last_active_time, job dict)
    last_mounts = time.time()
    while True:
        t = time.time()
        if t - last_mounts > 60:
            devs, blk = mount_devs()
            last_mounts = t
        ds = diskstats()
        if BURNIN_JOBS and t - last_burnin >= BURNIN_EVERY:
            last_burnin = t
            burnins = []
            for bj in BURNIN_JOBS:
                try:
                    burnins.append(burnin_status(bj, t, ds))
                except Exception as e:
                    burnins.append({"name": bj["name"], "phase": "monitor error", "progress": str(e)[:60],
                                    "eta": "-", "errors": "-"})
        if t - g_t >= GUEST_EVERY:
            try:
                g_cur = _guest_sample()
                if g_prev:
                    guests, guests_list = guest_status(g_prev, g_cur, t - g_t)
                g_prev, g_t = g_cur, t
            except Exception as e:
                guests_list = [{"title": "Guest load error", "detail": str(e)[:60]}]
                g_t = t
        hist_disk.append((t, ds))
        hist_disk[:] = hist_disk[-(WINDOW + 1):]

        # per-process char counters; only inspect fds of processes moving data
        cur = {}
        for d in os.listdir("/proc"):
            if d.isdigit():
                cur[int(d)] = proc_io(d)
        for pid, io in cur.items():
            hist_proc.setdefault(pid, []).append((t, io))
            hist_proc[pid] = hist_proc[pid][-(WINDOW + 1):]
        for pid in list(hist_proc):
            if pid not in cur:
                del hist_proc[pid]
                _mover_lists.pop(pid, None)

        for pid, h in hist_proc.items():
            if len(h) < 2 or pid == os.getpid():
                continue
            dt = h[-1][0] - h[0][0]
            r = (h[-1][1][0] - h[0][1][0]) / dt / MB
            w = (h[-1][1][1] - h[0][1][1]) / dt / MB
            if max(r, w) < 0.2:
                continue
            files = pool_files(pid, devs)
            if not files:
                continue
            args = cmdline(pid)
            anc = ancestry(pid)
            if args and os.path.basename(args[0]) == "mergerfs" and "fsname=pool-nfs" not in " ".join(args):
                continue  # the pool/slow FUSE daemons serve processes that show up on their own
            f = max(files, key=lambda x: (x[4], x[3]))  # prefer the file being written, then the biggest
            branch, path, pos, size, writing = f
            rate = w if writing else r
            if rate < MIN_RATE and not (size >= BIG_FILE and rate > 0.2):
                continue
            job = {
                "pid": pid,
                "name": label_for(pid, args, anc),
                "where": where(pid),
                "direction": "write" if writing else "read",
                "disk": branch,
                "file": nice_name(path),
                "rate_mbs": round(rate, 1),
                "running": fmt_dur(t - start_time(pid)),
            }
            if not writing and size:
                job["file_pct"] = min(100, int(100 * pos / size))
            else:
                job["file_mb"] = round(size / MB)
            if job["name"] == "rsync" and "progress2" in " ".join(args + anc):
                job.update(rsync_log(pid))
            if job["name"] == "mover":
                job.update(mover_progress(pid, args))
            jobs_seen[pid] = (t, job)

        for pid in list(jobs_seen):
            if pid not in cur or t - jobs_seen[pid][0] > LINGER:
                del jobs_seen[pid]
        # rsync runs as two processes; keep one row per (name, file)
        uniq = {}
        for _, j in sorted(jobs_seen.values(), key=lambda x: -x[1]["rate_mbs"]):
            uniq.setdefault((j["name"], j["file"]), j)
        jobs = list(uniq.values())

        disks, tot_r, tot_w = [], 0.0, 0.0
        if len(hist_disk) >= 2:
            (t0, d0), (t1, d1) = hist_disk[0], hist_disk[-1]
            for label, mp in BRANCHES.items():
                dev = blk.get(label)
                entry = {"name": label, "device": dev, "mounted": os.path.ismount(mp)}
                if dev in d0 and dev in d1:
                    entry["read_mbs"] = round((d1[dev][0] - d0[dev][0]) / (t1 - t0) / MB, 1)
                    entry["write_mbs"] = round((d1[dev][1] - d0[dev][1]) / (t1 - t0) / MB, 1)
                    tot_r += entry["read_mbs"]
                    tot_w += entry["write_mbs"]
                if entry["mounted"]:
                    s = os.statvfs(mp)
                    entry["used_gb"] = round((s.f_blocks - s.f_bfree) * s.f_frsize / 1e9)
                    entry["free_gb"] = round(s.f_bavail * s.f_frsize / 1e9)
                disks.append(entry)

        def row(j):
            bits = [f"{j['rate_mbs']:.0f} MB/s {j['direction']}"]
            if "overall_pct" in j:
                bits.append(f"{j['overall_pct']}% overall")
            elif "file_pct" in j:
                bits.append(f"file {j['file_pct']}%")
            bits.append(j["file"][:40])
            bits.append(j["running"])
            who = j["where"] if j["where"] != "host" else j["disk"]
            return {"title": f"{j['name']} · {who}"[:50], "detail": " · ".join(bits)}

        n = len(jobs)
        summary = "Idle" if not n and tot_r + tot_w < 1 else (
            f"{n} job{'s' if n != 1 else ''} · {tot_r:.0f} MB/s read · {tot_w:.0f} MB/s write")
        top = jobs[0] if jobs else None
        out = {
            "updated": time.strftime("%Y-%m-%d %H:%M:%S"),
            "summary": summary,
            "read_mbs": round(tot_r, 1),
            "write_mbs": round(tot_w, 1),
            "read": f"{tot_r:.0f} MB/s",
            "write": f"{tot_w:.0f} MB/s",
            "job_count": n,
            "top_job": (f"{top['name']} {top['overall_pct']}%" if top and "overall_pct" in top
                        else f"{top['name']} {top['rate_mbs']:.0f} MB/s" if top else "none"),
            "disks": disks,
            "jobs": jobs,
            "jobs_list": [row(j) for j in jobs] or [{"title": "Idle", "detail": "no transfers on the pool"}],
        }
        out["guests"] = guests
        out["guests_list"] = guests_list
        if BURNIN_JOBS:
            out["burnins"] = burnins
            out["burnin"] = burnins[0] if burnins else {}
        with state["lock"]:
            state["json"] = json.dumps(out, indent=1).encode()
        time.sleep(max(0.1, INTERVAL - (time.time() - t)))



# Offsite backup ("Offsite backup" tile, /offsite). rhaus-offsite-backup.sh writes
# OFFSITE_FILE (live progress every 30 s during a run, results at the end); this only reads it.
OFFSITE_FILE = "/var/lib/rhaus/offsite-backup.json"
OFFSITE_STALE = 36 * 3600   # no successful run for this long -> "stale"
OFFSITE_RUNS = "/var/lib/rhaus/offsite-runs.jsonl"   # one line per finished run (speed history)
OFFSITE_QUOTA = 4e12        # HostBrr storage box: 4 TB


def _gb(n):
    if n is None:
        return "?"
    return f"{n / 1e12:.2f} TB" if n >= 1e12 else f"{n / 1e9:.1f} GB"


def _offsite_running():
    for pid in os.listdir("/proc"):
        if not pid.isdigit():
            continue
        args = cmdline(pid)
        # the nightly script, or a backup Backrest started (restic backup ... --tag plan:<id>)
        if any("rhaus-offsite-backup.sh" in a for a in args) or (
                args and args[0].endswith("restic") and "backup" in args and any(a.startswith("plan:") for a in args)):
            return True
    return False


def offsite_status():
    try:
        with open(OFFSITE_FILE) as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    now = time.time()
    running = _offsite_running()
    st = d.get("state") or "never run"
    last_ok = d.get("last_success")
    if running and st not in ("starting", "uploading", "pruning"):
        st = "uploading (Backrest)"   # a run started by Backrest; live progress is shown in Backrest
    elif running:
        st = {"starting": "starting", "pruning": "cleaning up"}.get(st, "uploading")
    elif st in ("starting", "uploading", "pruning"):
        st = "interrupted"
    elif st == "idle" and last_ok and now - last_ok > OFFSITE_STALE:
        st = "stale"
    out = dict(d)
    out["status"] = st
    if running and st == "uploading":
        out["progress"] = f"{d.get('percent', 0):.1f}% of {d.get('phase', '?')}: {_gb(d.get('bytes_done'))} / {_gb(d.get('bytes_total'))}"
        sp, eta = d.get("speed_bps"), d.get("eta_seconds")
        out["speed_eta"] = (f"{sp / 1e6:.1f} MB/s" if sp else "measuring") + (f", {fmt_dur(eta)} left" if eta else "")
    else:
        out["progress"] = "-"
        out["speed_eta"] = "-"
    out["last_ok"] = (_when(last_ok) if last_ok else "never") + (f", {_gb(d.get('stored_bytes'))} stored" if d.get("stored_bytes") else "")
    out["result"] = d.get("last_result") or "-"
    runs = []
    try:
        with open(OFFSITE_RUNS) as f:
            runs = [json.loads(l) for l in f if l.strip()]
    except (OSError, ValueError):
        pass
    # Speed only means something for runs that uploaded a fair amount; small runs are mostly scanning time.
    ok = [r for r in runs if r.get("result") == "ok" and (r.get("bytes_added") or 0) >= 1e9]
    last = ok[-1] if ok else None
    out["last_run_mbps"] = last["avg_mbps"] if last else None
    out["avg7_mbps"] = round(sum(r["avg_mbps"] for r in ok[-7:]) / len(ok[-7:]), 2) if ok else None
    out["avg7"] = (f"{out['avg7_mbps']:.1f} MB/s over {len(ok[-7:])} upload{'s' if len(ok[-7:]) != 1 else ''}"
                   if ok else "after the first run")
    if not (running and st == "uploading"):
        out["speed_eta"] = f"last run {last['avg_mbps']:.1f} MB/s" if last else "-"
    used = d.get("stored_bytes")
    out["quota_bytes"] = int(OFFSITE_QUOTA)
    out["free_bytes"] = int(OFFSITE_QUOTA - used) if used else None
    out["box_used"] = (f"{used / 1e12:.2f} / {OFFSITE_QUOTA / 1e12:.0f} TB ({100 * used / OFFSITE_QUOTA:.0f}%)"
                       if used else f"after the first run (of {OFFSITE_QUOTA / 1e12:.0f} TB)")
    out["runs"] = runs[-30:]
    return json.dumps(out).encode()


class H(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/offsite":
            body = offsite_status()
        elif path in ("/status", "/"):
            with state["lock"]:
                body = state["json"]
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    def run():
        try:
            sampler()
        except Exception:
            import traceback
            traceback.print_exc()
            os._exit(1)  # let systemd restart us rather than serve stale data
    threading.Thread(target=run, daemon=True).start()
    ThreadingHTTPServer(BIND, H).serve_forever()
