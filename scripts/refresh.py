#!/usr/bin/env python3
"""Regenerate the "Live" pages of the RHaus KB from read-only APIs.

Runs on LXC 110 (rhaus) from rhaus-refresh.timer. Reads keys from /opt/rhaus/secrets.env
(HOMEPAGE_VAR_* names, shared with Homepage). Never writes a key into any page.
Only GET requests, except Pi-hole's login/logout, which its v6 API requires.
"""
import concurrent.futures as cf
import datetime as dt
import json
import os
import re
import ssl
import subprocess
import sys
import urllib.request
from pathlib import Path

import status  # scripts/status.py: host status, backups, Needs attention

ROOT = Path(__file__).resolve().parent.parent
LIVE = ROOT / "kb" / "docs" / "live"
SECRETS = Path("/opt/rhaus/secrets.env")
NODE = "p50"
PVE = "https://192.168.4.50:8006/api2/json"
INSECURE = ssl._create_unverified_context()  # Proxmox uses its self-signed cert on the LAN

APPS = {
    "radarr": "http://192.168.4.29:7878",
    "sonarr": "http://192.168.4.38:8989",
    "lidarr": "http://192.168.4.59:8686",
    "prowlarr": "http://192.168.4.27:9696",
    "sabnzbd": "http://192.168.4.39:7777",
    "jellyfin": "http://192.168.4.40:8096",
    "ha": "http://192.168.4.15",
    "pihole": "http://192.168.4.48",
    "pihole_backup": "http://192.168.4.49",
}
# Web endpoints checked for up/down only.
PROBES = [
    ("Roon Server", "http://192.168.4.20:9330/"),
    ("Album Scout", "http://192.168.4.21:8484/"),
    ("slskd", "http://192.168.4.21:5030/"),
    ("Shelf Lights", "http://192.168.4.51:8787/"),
    ("Music Assistant", "http://192.168.4.15:8095/"),
    ("Hue Bridge", "http://192.168.4.25/"),
    ("Home Assistant", "http://192.168.4.15/"),
    ("Jellyfin", "http://192.168.4.40:8096/"),
    ("Pi-hole", "http://192.168.4.48/admin/"),
    ("Pi-hole (backup)", "http://192.168.4.49/admin/"),
]

# Clickable .lan address per app (work at home and over Tailscale). Checks above still use the IPs.
LAN = {
    "Radarr": "https://radarr.lan/", "Sonarr": "https://sonarr.lan/", "Lidarr": "https://lidarr.lan/",
    "Prowlarr": "https://prowlarr.lan/", "SABnzbd": "https://sabnzbd.lan/", "Jellyfin": "https://jellyfin.lan/",
    "Home Assistant": "http://homeassistant.lan/", "Pi-hole": "http://pihole.lan/admin/",
    "Pi-hole (backup)": "https://pihole-backup.lan/admin/", "Album Scout": "https://albumscout.lan/",
    "slskd": "https://slskd.lan/", "Shelf Lights": "https://shelves.lan/", "Music Assistant": "https://musicassistant.lan/",
}


def lan_link(name):
    u = LAN.get(name)
    return f"[{u.split('/')[2]}]({u})" if u else ""


def load_secrets():
    s = {}
    for line in SECRETS.read_text().splitlines():
        m = re.match(r"^HOMEPAGE_VAR_([A-Z0-9_]+)=(.*)$", line.strip())
        if m:
            s[m.group(1)] = m.group(2)
    return s


S = load_secrets()
ERRORS = []


def get(url, headers=None, method="GET", body=None, timeout=10):
    req = urllib.request.Request(url, headers=headers or {}, method=method, data=body)
    ctx = INSECURE if url.startswith("https://192.168.") else None
    with urllib.request.urlopen(req, timeout=timeout, context=ctx) as r:
        raw = r.read()
        return json.loads(raw) if raw else None


def safe(label, fn, default=None):
    try:
        return fn()
    except Exception as e:  # keep going; record a short reason with no secrets
        ERRORS.append(f"{label}: {type(e).__name__}")
        return default


def pve(path):
    h = {"Authorization": f"PVEAPIToken={S['PVE_TOKEN_ID']}={S['PVE_TOKEN_SECRET']}"}
    return get(PVE + path, h)["data"]


def gb(n):
    return f"{n / 1024**3:.1f} GB" if n else "0 GB"


def tb(n):
    return f"{n / 1024**4:.2f} TB"


def when(ts):
    return dt.datetime.fromtimestamp(ts).astimezone().strftime("%Y-%m-%d %H:%M") if ts else "never"


def ago(seconds):
    d, rem = divmod(int(seconds or 0), 86400)
    h = rem // 3600
    return f"{d}d {h}h" if d else f"{h}h"


def neighbours():
    """Ping-sweep 192.168.4.1-99 and return {mac_lower: ip} from the neighbour table."""
    def ping(i):
        subprocess.run(["ping", "-c1", "-W1", f"192.168.4.{i}"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    with cf.ThreadPoolExecutor(64) as ex:
        list(ex.map(ping, range(1, 100)))
    out = subprocess.run(["ip", "neigh"], capture_output=True, text=True).stdout
    macs = {}
    for line in out.splitlines():
        m = re.match(r"^(192\.168\.\S+) .* lladdr (\S+)", line)
        if m:
            macs[m.group(2).lower()] = m.group(1)
    return macs


def probe(url):
    try:
        req = urllib.request.Request(url, method="GET")
        urllib.request.urlopen(req, timeout=5)
        return "up"
    except urllib.error.HTTPError as e:
        return "up" if e.code < 500 else f"error {e.code}"
    except Exception:
        return "down"


def table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "| " + " | ".join("---" for _ in headers) + " |"]
    for r in rows:
        out.append("| " + " | ".join(str(c).replace("|", "/") for c in r) + " |")
    return "\n".join(out)


def stamp():
    return dt.datetime.now().astimezone().strftime("%Y-%m-%d %H:%M %Z")


def header(title, lead):
    return (f"# {title}\n\n!!! info \"Generated\"\n    This page is rebuilt every night by `scripts/refresh.py` "
            f"from the live systems. Last refresh: **{stamp()}**. Edits here are overwritten; put notes in the other pages.\n\n{lead}\n")


# ---------------------------------------------------------------- server

def server_page():
    ver = safe("pve version", lambda: pve("/version"), {})
    st = safe("pve node", lambda: pve(f"/nodes/{NODE}/status"), {})
    res = safe("pve resources", lambda: pve("/cluster/resources?type=vm"), []) or []
    macs = safe("neighbours", neighbours, {})
    rows = []
    for g in sorted(res, key=lambda x: x["vmid"]):
        kind = "qemu" if g["type"] == "qemu" else "lxc"
        cfg = safe(f"cfg {g['vmid']}", lambda: pve(f"/nodes/{NODE}/{kind}/{g['vmid']}/config"), {}) or {}
        net = cfg.get("net0", "")
        mac = (re.search(r"([0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){5})", net) or [None])[0]
        ipm = re.search(r"ip=([\d.]+)/", net)
        if ipm:
            ip = ipm.group(1) + " (static)"
        elif kind == "lxc" and g.get("status") == "running":
            ifs = safe(f"ifaces {g['vmid']}", lambda: pve(f"/nodes/{NODE}/lxc/{g['vmid']}/interfaces"), []) or []
            ip = next((i["inet"].split("/")[0] for i in ifs if i.get("name") == "eth0" and i.get("inet")), "?")
        else:
            ip = macs.get(mac.lower(), "?") if mac else "?"
        rows.append([
            g["vmid"], g["name"], "VM" if kind == "qemu" else "LXC", g.get("status"), ip,
            g.get("maxcpu"), gb(g.get("maxmem", 0)), gb(g.get("maxdisk", 0)),
            ago(g.get("uptime")) if g.get("status") == "running" else "",
            "yes" if cfg.get("onboot") else "no", cfg.get("startup", ""),
        ])
    storage = safe("pve storage", lambda: pve(f"/nodes/{NODE}/storage"), []) or []
    srows = [[s["storage"], s.get("type"), gb(s.get("used", 0)), gb(s.get("total", 0)),
              f"{100 * s.get('used', 0) / s['total']:.0f}%" if s.get("total") else ""] for s in storage if s.get("active")]
    disks = safe("pve disks", lambda: pve(f"/nodes/{NODE}/disks/list"), []) or []
    drows = [[d.get("devpath"), d.get("model"), gb(d.get("size", 0)), d.get("type"), d.get("health"),
              (f"{100 - d['wearout']}% used" if isinstance(d.get("wearout"), int) else "")] for d in disks]
    jobs = safe("pve backup jobs", lambda: pve("/cluster/backup"), []) or []
    mem = st.get("memory", {})
    lead = (f"**P50** runs Proxmox VE {ver.get('version', '?')} (kernel {st.get('kversion', '?').split()[1] if st.get('kversion') else '?'}), "
            f"up {ago(st.get('uptime'))}. RAM {gb(mem.get('used', 0))} of {gb(mem.get('total', 0))} used, "
            f"CPU {100 * st.get('cpu', 0):.0f}%, load {' '.join(st.get('loadavg', []))}. "
            f"{len(res)} guests, {sum(1 for g in res if g.get('status') == 'running')} running.")
    summary, host = safe("status summary", status.write, ({}, {}))
    items = summary.get("attention", [])
    attention = ("Nothing right now." if not summary.get("attention_count") else
                 "\n".join(f"- **{i['title']}**" + (f": {i['detail']}" if i.get("detail") else "") for i in items))
    attention += ("\n\nThe same list is on the dashboard's Needs attention tile, updated every 15 minutes. "
                  "Thresholds are at the top of `scripts/status.py`.")
    sp = host.get("space", {})
    prow = []
    for label, d in [("Pool (all branches)", sp.get("pool", {})), ("Hard-drive tier", sp.get("slow", {}))] + \
            [(f"SSD tier `{s.get('name')}`", s) for s in sp.get("ssd", [])]:
        prow.append([label, d.get("path", ""), gb(d.get("used", 0)) if d.get("mounted") else "not mounted",
                     gb(d.get("free", 0)) if d.get("mounted") else "", f"{d.get('pct', '')}%" if d.get("mounted") else ""])
    mover = host.get("mover", {})
    mover_line = ("The mover has not run on its timer yet." if not mover.get("ran") else
                  f"Mover last run: **{when(mover.get('ended'))}**, {'OK' if mover.get('ok') else 'FAILED'}. "
                  + "; ".join(l for l in mover.get("log", []) if l.startswith(("moved", "rsync", "   now", "over"))))
    pool = ("## Storage pool\n\n" + table(["Branch", "Path", "Used", "Free", "Use"], prow) + "\n\n" + mover_line +
            f"\n\nSABnzbd `usenet/incomplete`: **{summary.get('incomplete', '?')}**.") if host else "## Storage pool\n\nNo host status available."
    backups = ("**Backups: no Proxmox backup job is configured, so no guest is backed up.**" if not jobs else
               table(["Job", "Schedule", "Storage", "Guests", "Enabled"],
                     [[j.get("id"), j.get("schedule"), j.get("storage"), j.get("vmid", "all"), "yes" if j.get("enabled", 1) else "no"] for j in jobs]))
    job = host.get("backup_job") or {}
    if job:
        backups += (f"\n\nLast backup run: **{when(job.get('end'))}**, {job.get('status')}"
                    + (f" (guest {job.get('guest')} only)" if job.get("guest") != "all" else "") + ".")
    bk = host.get("backups", {})
    brow = [[g["vmid"], g["name"], when(bk.get(str(g["vmid"]), {}).get("ctime")), gb(bk.get(str(g["vmid"]), {}).get("size", 0))]
            for g in sorted(host.get("guests", []), key=lambda g: g["vmid"])]
    if brow:
        backups += "\n\n### Newest backup per guest\n\n" + table(["ID", "Name", "Newest backup", "Size"], brow)
    hb = host.get("host_backup", {})
    if host:
        backups += (f"\n\n### Other backups\n\n- Host config: {when(hb.get('config'))}\n- Pi-hole export (Sundays): {when(hb.get('pihole'))}"
                    f"\n- Home Assistant (its own daily backup): {summary.get('last_ha_backup', '?')}"
                    f"\n- Backup disk: {gb(sp.get('backup', {}).get('used', 0))} used, {gb(sp.get('backup', {}).get('free', 0))} free")
    backups += "\n\n" + offsite_section()
    return "\n\n".join([
        header("Server (live)", lead),
        "## Needs attention\n\n" + attention,
        "## Guests\n\n" + table(["ID", "Name", "Type", "Status", "IP", "Cores", "RAM", "Disk", "Uptime", "On boot", "Startup"], rows),
        "## Storage\n\n" + table(["Storage", "Type", "Used", "Total", "Use"], srows),
        pool,
        "## Disks\n\n" + table(["Device", "Model", "Size", "Type", "SMART", "Wear"], drows),
        "## Backups\n\n" + backups,
    ]) + "\n"


def offsite_section():
    """Offsite backup (restic to the HostBrr box): status and the last 30 runs, from the P50's /offsite route."""
    d = safe("offsite status", lambda: get("http://192.168.4.50:9205/offsite"), None)
    if not d:
        return "### Offsite backup\n\nNo offsite status available (`http://192.168.4.50:9205/offsite`)."
    snaps = d.get("snapshots")
    lines = [f"### Offsite backup\n\nStatus: **{d.get('status')}**. Last good run: {d.get('last_ok')}. "
             f"Box used: {d.get('box_used')}. Speed (7-run average): {d.get('avg7')}. "
             f"Snapshots: {snaps if snaps is not None else '?'}. "
             "Setup and how to manage it: [Offsite copy](../backup-rebuild.md#offsite-copy)."]
    if d.get("status") == "uploading":
        lines.append(f"Running now: {d.get('progress')}, {d.get('speed_eta')}.")
    runs = list(reversed(d.get("runs") or []))

    def dur(sec):
        h, m = divmod(int(sec) // 60, 60)
        return f"{h}h {m:02d}m" if h < 48 else f"{h // 24}d {h % 24}h"

    if runs:
        lines.append("#### Offsite backup runs\n\nLast 30 runs, newest first. Plan all is a run of the nightly script (dumps and files together); Backrest runs are listed per plan. Uploaded is after compression for script runs and before compression for Backrest runs.\n\n" + table(
            ["Started", "Plan", "Duration", "Uploaded", "Avg speed", "Files new or changed", "Result"],
            [[when(r.get("start")), r.get("plan", "all"), dur(r.get("duration", 0)), gb(r.get("bytes_added", 0)),
              f"{r.get('avg_mbps', 0):.1f} MB/s",
              r.get("files_changed") if r.get("files_changed") is not None else "?",
              r.get("result")] for r in runs]))
    else:
        lines.append("No finished runs yet. The table of runs appears after the first one.")
    return "\n\n".join(lines)


# ---------------------------------------------------------------- apps

def arr(name, base, key, extra):
    h = {"X-Api-Key": key}
    api = "/api/v1" if name in ("prowlarr", "lidarr") else "/api/v3"
    status = get(base + api + "/system/status", h)
    health = get(base + api + "/health", h)
    return status.get("version"), extra(h, api), [x.get("message") for x in health]


def apps_page():
    rows, issues = [], []

    def add(app, url, fn):
        r = safe(app, fn)
        if r is None:
            rows.append([app, url, "?", "unreachable", ""])
            return
        version, detail, warn = r
        rows.append([app, url, version or "", detail, f"{len(warn)} warning(s)" if warn else "OK"])
        issues.extend(f"**{app}:** {w}" for w in warn)

    add("Radarr", APPS["radarr"], lambda: arr("radarr", APPS["radarr"], S["RADARR_API_KEY"], lambda h, a: (
        f"{len(get(APPS['radarr'] + a + '/movie', h, timeout=30))} movies; root free "
        + ", ".join(tb(r['freeSpace']) for r in get(APPS['radarr'] + a + '/rootfolder', h)))))
    add("Sonarr", APPS["sonarr"], lambda: arr("sonarr", APPS["sonarr"], S["SONARR_API_KEY"], lambda h, a: (
        f"{len(get(APPS['sonarr'] + a + '/series', h, timeout=30))} series")))
    add("Lidarr", APPS["lidarr"], lambda: arr("lidarr", APPS["lidarr"], S["LIDARR_API_KEY"], lambda h, a: (
        f"{len(get(APPS['lidarr'] + a + '/artist', h, timeout=30))} artists")))
    add("Prowlarr", APPS["prowlarr"], lambda: arr("prowlarr", APPS["prowlarr"], S["PROWLARR_API_KEY"], lambda h, a: (
        "indexers: " + ", ".join(i["name"] for i in get(APPS['prowlarr'] + a + '/indexer', h)))))

    def sab():
        q = get(f"{APPS['sabnzbd']}/api?mode=queue&output=json&apikey={S['SABNZBD_API_KEY']}")["queue"]
        v = get(f"{APPS['sabnzbd']}/api?mode=version&output=json")["version"]
        return v, f"{q.get('noofslots', 0)} in queue, {q.get('status')}, {q.get('diskspace1', '?')} GB free", []
    add("SABnzbd", APPS["sabnzbd"], sab)

    def jelly():
        h = {"Authorization": f'MediaBrowser Token="{S["JELLYFIN_API_KEY"]}"'}
        info = get(APPS["jellyfin"] + "/System/Info", h)
        c = get(APPS["jellyfin"] + "/Items/Counts", h)
        return info.get("Version"), f"{c.get('MovieCount', 0)} movies, {c.get('SeriesCount', 0)} series, {c.get('EpisodeCount', 0)} episodes", []
    add("Jellyfin", APPS["jellyfin"], jelly)

    def ha():
        h = {"Authorization": f"Bearer {S['HA_TOKEN']}"}
        cfg = get(APPS["ha"] + "/api/config", h)
        states = get(APPS["ha"] + "/api/states", h, timeout=30)
        dom = {}
        for s in states:
            dom[s["entity_id"].split(".")[0]] = dom.get(s["entity_id"].split(".")[0], 0) + 1
        unavailable = [s["entity_id"] for s in states if s["state"] == "unavailable" and s["entity_id"].split(".")[0] in ("light", "media_player", "switch")]
        detail = f"{dom.get('automation', 0)} automations, {dom.get('light', 0)} lights, {dom.get('media_player', 0)} media players"
        return cfg.get("version"), detail, [f"{e} is unavailable" for e in unavailable]
    add("Home Assistant", APPS["ha"], ha)

    def pihole(app="pihole", key="PIHOLE_APP_PASSWORD"):
        base = APPS[app] + "/api"
        sid = get(base + "/auth", {"Content-Type": "application/json"}, "POST",
                  json.dumps({"password": S[key]}).encode())["session"]["sid"]
        h = {"X-FTL-SID": sid}
        try:
            v = get(base + "/info/version", h)["version"]
            summ = get(base + "/stats/summary", h)
            lists = get(base + "/lists", h).get("lists", [])
        finally:
            safe("pihole logout", lambda: get(base + "/auth", h, "DELETE"))
        q = summ.get("queries", {})
        g = summ.get("gravity", {})
        bad = [l["address"] for l in lists if l.get("enabled") and l.get("status") not in (1, 2)]
        detail = (f"{q.get('total', 0):,} queries/24h, {q.get('percent_blocked', 0):.0f}% blocked, "
                  f"{g.get('domains_being_blocked', 0):,} domains on {len(lists)} lists")
        return v.get("core", {}).get("local", {}).get("version"), detail, [f"list not loading: {b}" for b in bad]
    add("Pi-hole", APPS["pihole"], pihole)
    add("Pi-hole (backup)", APPS["pihole_backup"], lambda: pihole("pihole_backup", "PIHOLE_BACKUP_PASSWORD"))

    with cf.ThreadPoolExecutor(8) as ex:
        up = list(ex.map(lambda p: (p[0], p[1], probe(p[1])), PROBES))
    lead = f"{sum(1 for r in rows if r[3] != 'unreachable')} of {len(rows)} apps answered their API; {sum(1 for u in up if u[2] == 'up')} of {len(up)} web endpoints are up."
    parts = [header("Apps (live)", lead),
             "## App status\n\n" + table(["App", "Open", "Checked at", "Version", "Detail", "Health"], [[r[0], lan_link(r[0])] + r[1:] for r in rows]),
             "## Web endpoints\n\n" + table(["Service", "Open", "Checked at", "State"], [[u[0], lan_link(u[0])] + list(u[1:]) for u in up])]
    if issues:
        parts.append("## Warnings\n\n" + "\n".join(f"- {i}" for i in issues))
    return "\n\n".join(parts) + "\n"


def main():
    LIVE.mkdir(parents=True, exist_ok=True)
    (LIVE / "server.md").write_text(server_page())
    (LIVE / "apps.md").write_text(apps_page())
    errs = "\n".join(f"- {e}" for e in ERRORS) or "None."
    (LIVE / "refresh-log.md").write_text(f"# Refresh log\n\nLast run: **{stamp()}**.\n\n## Problems in the last run\n\n{errs}\n")
    print("refresh done;", len(ERRORS), "problem(s)")
    for e in ERRORS:
        print(" -", e, file=sys.stderr)


if __name__ == "__main__":
    main()
