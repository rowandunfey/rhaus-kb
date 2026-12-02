#!/usr/bin/env python3
"""RHaus host status for the dashboard.

Collects pool and disk space, backup results, mover and host-backup runs, and
the SABnzbd incomplete folder size, the newest Roon backup, and failed systemd
units on the host and its guests (LXCs via pct exec, VM 101 via the guest agent),
then copies the result into LXC 110 at
/opt/rhaus/status/host.json. Reads only; the copy into LXC 110 is its one write.
Run by rhaus-status.timer every 15 minutes. Source: rhaus-kb repo, host/.
"""
import calendar
import glob
import json
import os
import re
import subprocess
import tempfile
import time

CT = "110"
DEST = "/opt/rhaus/status/host.json"
NODE = "p50"
ROON_BACKUPS = "/mnt/storage/backup/roon/RoonBackups"   # NFS share mounted in VM 101
AGENT_VMS = {"101"}   # VMs whose guest agent can run systemctl (100 is HAOS, 102 has no agent)


def sh(*args, timeout=60):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=timeout).stdout
    except Exception:
        return ""


def pvesh(path, *extra):
    out = sh("pvesh", "get", path, "--output-format", "json", *extra)
    try:
        return json.loads(out)
    except Exception:
        return None


def space(path):
    if not os.path.ismount(path):
        return {"path": path, "mounted": False}
    s = os.statvfs(path)
    total = s.f_blocks * s.f_frsize
    avail = s.f_bavail * s.f_frsize
    used = total - s.f_bfree * s.f_frsize
    pct = -(-100 * used // (used + avail)) if used + avail else 0  # rounds up, like df
    return {"path": path, "mounted": True, "total": total, "used": used, "free": avail, "pct": pct}


def unit(name):
    """Last finished run of a oneshot service, from systemd and its journal."""
    props = {}
    for line in sh("systemctl", "show", name, "--timestamp=unix",
                   "-p", "Result", "-p", "ExecMainExitTimestamp", "-p", "ExecMainStatus", "-p", "InvocationID").splitlines():
        k, _, v = line.partition("=")
        props[k] = v
    ended = props.get("ExecMainExitTimestamp", "").lstrip("@")
    if not ended:
        return {"ran": False}
    log = sh("journalctl", f"_SYSTEMD_INVOCATION_ID={props.get('InvocationID', '')}", "-o", "cat", "--no-pager").splitlines()
    return {"ran": True, "ended": int(float(ended)), "ok": props.get("Result") == "success" and props.get("ExecMainStatus") == "0",
            "log": log[-20:]}


def run(*args, timeout=30):
    """(ok, stdout) so callers can tell "nothing failed" from "couldn't ask"."""
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        return r.returncode == 0, r.stdout
    except Exception:
        return False, ""


def failed_units(guests):
    """{"p50": [units], "<guest>": [units] or None when the guest couldn't be asked}."""
    cmd = ["systemctl", "--failed", "--plain", "--no-legend"]
    names = lambda text: [l.split()[0] for l in text.splitlines() if l.strip()]
    out = {"p50": names(sh(*cmd))}
    types = {str(g["vmid"]): g.get("type") for g in pvesh("/cluster/resources", "--type", "vm") or []}
    for g in guests:
        vmid = str(g["vmid"])
        if g.get("status") != "running":
            continue
        if types.get(vmid) == "lxc":
            ok, text = run("pct", "exec", vmid, "--", *cmd, timeout=20)
            out[g["name"]] = names(text) if ok else None
        elif vmid in AGENT_VMS:
            ok, text = run("qm", "guest", "exec", vmid, "--timeout", "20", "--", *cmd, timeout=30)
            try:
                out[g["name"]] = names(json.loads(text).get("out-data", "")) if ok else None
            except Exception:
                out[g["name"]] = None
    return out


def roon_backup():
    """Time of the newest Roon backup, from its manifest name b_YYYYmmddHHMMSS_<id> (UTC)."""
    stamps = []
    for f in glob.glob(f"{ROON_BACKUPS}/*/xx/b_*"):
        m = re.match(r"b_(\d{14})_", os.path.basename(f))
        if m:
            stamps.append(calendar.timegm(time.strptime(m.group(1), "%Y%m%d%H%M%S")))
    return max(stamps) if stamps else None


def newest(pattern):
    files = glob.glob(pattern)
    return int(max(os.path.getmtime(f) for f in files)) if files else None


def main():
    guests = [{"vmid": g["vmid"], "name": g.get("name"), "status": g.get("status")}
              for g in pvesh("/cluster/resources", "--type", "vm") or []]
    backups = {}
    for b in pvesh(f"/nodes/{NODE}/storage/backup/content", "--content", "backup") or []:
        v = b.get("vmid")
        if v is not None and b.get("ctime", 0) > backups.get(v, {}).get("ctime", 0):
            backups[v] = {"ctime": b["ctime"], "size": b.get("size", 0)}
    tasks = pvesh(f"/nodes/{NODE}/tasks", "--typefilter", "vzdump", "--limit", "1") or []
    last_job = ({"start": tasks[0].get("starttime"), "end": tasks[0].get("endtime"), "status": tasks[0].get("status"),
                 "guest": tasks[0].get("id") or "all"} if tasks else None)
    disks = [{"dev": d.get("devpath"), "model": d.get("model"), "health": d.get("health")}
             for d in pvesh(f"/nodes/{NODE}/disks/list") or []]
    du = sh("du", "-sb", "/mnt/pool/usenet/incomplete", timeout=120).split()
    status = {
        "generated": int(time.time()),
        "space": {"pool": space("/mnt/pool"), "slow": space("/mnt/slow"), "backup": space("/mnt/storage"),
                  "ssd": [dict(space(p), name=os.path.basename(p)) for p in sorted(glob.glob("/mnt/disks/fast*"))]},
        "guests": guests,
        "backups": {str(k): v for k, v in backups.items()},
        "backup_job": last_job,
        "host_backup": {"config": newest("/mnt/storage/backup/host/p50-config-*.tar.gz"),
                        "pihole": newest("/mnt/storage/backup/host/pihole-teleporter-*.zip"),
                        "service": unit("rhaus-host-backup.service")},
        "mover": unit("rhaus-mover.service"),
        "incomplete_bytes": int(du[0]) if du and du[0].isdigit() else None,
        "disks": disks,
        "roon_backup": roon_backup(),
        "failed_units": failed_units(guests),
    }
    with tempfile.NamedTemporaryFile("w", delete=False, suffix=".json") as f:
        json.dump(status, f)
        tmp = f.name
    try:
        if "running" in sh("pct", "status", CT):
            subprocess.run(["pct", "push", CT, tmp, DEST, "--perms", "0644"], check=True)
    finally:
        os.unlink(tmp)


if __name__ == "__main__":
    main()
