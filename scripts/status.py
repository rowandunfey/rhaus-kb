#!/usr/bin/env python3
"""Build /opt/rhaus/status/summary.json for the dashboard tiles.

Inputs: /opt/rhaus/status/host.json (pushed every 15 minutes by the P50's rhaus-status.timer,
source in host/rhaus-status.py) and Home Assistant's backup sensors. Caddy serves the folder
at /status/. Run by rhaus-status.timer on LXC 110, and by refresh.py each night.
Thresholds for "Needs attention" are below; change them here.
"""
import datetime as dt
import json
import re
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATUS = ROOT / "status"
SECRETS = ROOT / "secrets.env"
HA = "http://192.168.4.15"

BACKUP_MAX_AGE_H = 36     # a guest, host or HA backup older than this needs attention
SSD_HIGH_PCT = 75         # the mover's own threshold
INCOMPLETE_MAX_GB = 300   # SABnzbd usenet/incomplete
BACKUP_DISK_MAX_PCT = 85
HOST_STALE_MIN = 45       # host.json older than this means the P50 timer stopped


def secrets():
    s = {}
    for line in SECRETS.read_text().splitlines():
        m = re.match(r"^HOMEPAGE_VAR_([A-Z0-9_]+)=(.*)$", line.strip())
        if m:
            s[m.group(1)] = m.group(2)
    return s


def size(n):
    if n is None:
        return "?"
    return f"{n / 1024**4:.1f} TB" if n >= 1024**4 else f"{n / 1024**3:.0f} GB"


def ago(ts, now=None):
    if not ts:
        return "never"
    h = ((now or time.time()) - ts) / 3600
    if h < 1:
        return f"{max(1, int(h * 60))} min ago"
    return f"{h:.0f} h ago" if h < 48 else f"{h / 24:.0f} days ago"


def ha_backup():
    """Last successful automatic HA backup as a unix time, or None. Raises if HA can't be reached."""
    req = urllib.request.Request(HA + "/api/states/sensor.backup_last_successful_automatic_backup",
                                 headers={"Authorization": f"Bearer {secrets()['HA_TOKEN']}"})
    with urllib.request.urlopen(req, timeout=10) as r:
        state = json.load(r).get("state")
    try:
        return int(dt.datetime.fromisoformat(state).timestamp())
    except (TypeError, ValueError):
        return None


def documented_guests():
    text = (ROOT / "kb" / "docs" / "server.md").read_text()
    return {int(m) for m in re.findall(r"^\| (\d{3}) \|", text, re.M)}


def build():
    """Return (summary dict for the tiles, host dict or {})."""
    now = time.time()
    items = []

    def need(title, detail=""):
        items.append({"title": title, "detail": detail})

    try:
        host = json.loads((STATUS / "host.json").read_text())
    except Exception:
        host = {}
        need("No host status from the P50", "check rhaus-status.timer on the P50")
    if host and now - host.get("generated", 0) > HOST_STALE_MIN * 60:
        need("Host status is out of date", f"last update {ago(host.get('generated'), now)}")

    sp = host.get("space", {})
    pool = sp.get("pool", {})
    if host and not pool.get("mounted"):
        need("Storage pool is not mounted", "/mnt/pool on the P50")
    for ssd in sp.get("ssd", []):
        if not ssd.get("mounted"):
            need(f"SSD {ssd.get('name')} is not mounted")
        elif ssd.get("pct", 0) > SSD_HIGH_PCT:
            need(f"SSD tier {ssd['name']} is {ssd['pct']}% full", "the mover brings it to 60% at 5 AM")
    bk = sp.get("backup", {})
    if bk.get("pct", 0) > BACKUP_DISK_MAX_PCT:
        need(f"Backup disk is {bk['pct']}% full")

    mover = host.get("mover", {})
    if mover.get("ran") and not mover.get("ok"):
        need("Mover failed on its last run", "journalctl -u rhaus-mover on the P50")
    job = host.get("backup_job") or {}
    if host and job.get("status") not in (None, "OK"):
        need("Last guest backup run did not finish OK", str(job.get("status")))

    limit = now - BACKUP_MAX_AGE_H * 3600
    backups = host.get("backups", {})
    guests = host.get("guests", [])
    old = [g["name"] for g in guests if backups.get(str(g["vmid"]), {}).get("ctime", 0) < limit]
    if old:
        need(f"{len(old)} guest(s) not backed up in {BACKUP_MAX_AGE_H} h", ", ".join(old))
    hb = host.get("host_backup", {})
    if host and (hb.get("config") or 0) < limit:
        need(f"No host config backup in {BACKUP_MAX_AGE_H} h")

    try:
        ha = ha_backup()
        if ha is None:
            need("Home Assistant has no automatic backup on record", "check Settings, System, Backups in HA")
        elif ha < limit:
            need(f"No Home Assistant backup in {BACKUP_MAX_AGE_H} h", f"last {ago(ha, now)}")
    except Exception as e:
        ha = None
        need("Couldn't read Home Assistant backups", type(e).__name__)

    inc = host.get("incomplete_bytes")
    if inc and inc > INCOMPLETE_MAX_GB * 1024**3:
        need(f"SABnzbd incomplete folder holds {size(inc)}", "probably stuck downloads")
    for d in host.get("disks", []):
        if d.get("health") not in ("PASSED", "OK"):
            need(f"Disk {d.get('model')} SMART: {d.get('health')}", d.get("dev", ""))
    try:
        missing = [f"{g['vmid']} {g['name']}" for g in guests if g["vmid"] not in documented_guests()]
        if missing:
            need("Guest(s) missing from the Server notes", ", ".join(missing))
    except Exception:
        pass

    newest_guest = max((b.get("ctime", 0) for b in backups.values()), default=0)
    ssd = sp.get("ssd", [])
    summary = {
        "updated": dt.datetime.now().astimezone().isoformat(timespec="seconds"),
        "attention_count": len(items),
        "attention": items or [{"title": "All clear", "detail": ""}],
        "guests_backed_up": f"{sum(1 for g in guests if backups.get(str(g['vmid']), {}).get('ctime', 0) >= limit)} / {len(guests)}",
        "last_guest_backup": ago(newest_guest, now),
        "last_host_backup": ago(hb.get("config"), now),
        "last_ha_backup": ago(ha, now) if ha else "none yet",
        "pool_free": f"{size(pool.get('free'))} of {size(pool.get('total'))}" if pool.get("mounted") else "not mounted",
        "ssd_used": ", ".join(f"{s['pct']}%" for s in ssd if s.get("mounted")) or "none",
        "mover_last": (ago(mover.get("ended"), now) + ("" if mover.get("ok") else ", failed")) if mover.get("ran") else "not run yet",
        "incomplete": size(inc),
    }
    return summary, host


def write():
    summary, host = build()
    STATUS.mkdir(exist_ok=True)
    tmp = STATUS / "summary.json.tmp"
    tmp.write_text(json.dumps(summary, indent=1))
    tmp.replace(STATUS / "summary.json")
    return summary, host


if __name__ == "__main__":
    s, _ = write()
    print(s["attention_count"], "item(s) need attention")
