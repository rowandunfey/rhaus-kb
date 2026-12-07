#!/usr/bin/env python3
"""Status file helper for rhaus-offsite-backup.sh.

  rhaus-offsite-status.py set key=value ...     merge values into the status file
  restic backup --json ... | rhaus-offsite-status.py progress <phase>
      writes live progress every 30 s, prints the summary JSON line at the end

Status file: /var/lib/rhaus/offsite-backup.json (read by the dashboard).
"""
import json, os, sys, time

STATUS = "/var/lib/rhaus/offsite-backup.json"


def load():
    try:
        with open(STATUS) as f:
            return json.load(f)
    except Exception:
        return {}


def save(d):
    tmp = STATUS + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f, indent=2)
    os.replace(tmp, STATUS)


def conv(v):
    if v in ("null", ""):
        return None
    try:
        return int(v)
    except ValueError:
        return v


def cmd_set(args):
    d = load()
    for a in args:
        k, _, v = a.partition("=")
        d[k] = conv(v)
    d["updated"] = int(time.time())
    save(d)


def cmd_progress(phase):
    last_write = 0.0
    prev = None  # (time, bytes_done) for speed
    speed = None
    summary = None
    for line in sys.stdin:
        try:
            m = json.loads(line)
        except Exception:
            sys.stderr.write(line)
            continue
        t = m.get("message_type")
        if t == "summary":
            summary = m
        elif t == "error":
            sys.stderr.write(line)
        elif t == "status":
            now = time.time()
            if now - last_write < 30:
                continue
            done = m.get("bytes_done", 0)
            if prev and now > prev[0]:
                speed = int((done - prev[1]) / (now - prev[0]))
            prev = (now, done)
            last_write = now
            d = load()
            d.update({
                "state": "uploading", "phase": phase,
                "percent": round(100 * m.get("percent_done", 0), 1),
                "bytes_done": done, "bytes_total": m.get("total_bytes"),
                "files_done": m.get("files_done"), "files_total": m.get("total_files"),
                "speed_bps": speed, "eta_seconds": m.get("seconds_remaining"),
                "updated": int(now),
            })
            save(d)
    if summary:
        print(json.dumps(summary))
        return 0
    return 1


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "set":
        cmd_set(sys.argv[2:])
    elif len(sys.argv) == 3 and sys.argv[1] == "progress":
        sys.exit(cmd_progress(sys.argv[2]))
    else:
        sys.exit(__doc__)
