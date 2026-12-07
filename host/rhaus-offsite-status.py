#!/usr/bin/env python3
"""Status file helper for rhaus-offsite-backup.sh.

  rhaus-offsite-status.py set key=value ...     merge values into the status file
  rhaus-offsite-status.py run-end start=.. end=.. bytes_added=.. files_changed=.. result=..
      append one run to /var/lib/rhaus/offsite-runs.jsonl (speed history)
  rhaus-offsite-status.py backfill              record the last finished run from the status file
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


def add_run(start, end, added, files_changed, result, plan="all"):
    """Append one run to RUNS (speed history for the tile and the live KB page).
    plan: "all" for a script run (dumps + files), or the Backrest plan id."""
    dur = max(1, end - start)
    rec = {"start": start, "end": end, "duration": dur, "bytes_added": added,
           "avg_mbps": round(added / dur / 1e6, 2), "files_changed": files_changed, "result": result,
           "plan": plan}
    with open(RUNS, "a") as f:
        f.write(json.dumps(rec) + "\n")


def cmd_run_end(args):
    a = dict(x.partition("=")[::2] for x in args)
    add_run(int(a["start"]), int(a["end"]), int(a.get("bytes_added") or 0),
            conv(a.get("files_changed", "")), a.get("result", "?"), a.get("plan", "all"))


def cmd_backfill():
    """Record a run finished by an older script version that didn't write RUNS itself."""
    d = load()
    if not d.get("last_end") or not d.get("started"):
        sys.exit("no finished run in the status file")
    try:
        if any(json.loads(l).get("end") == d["last_end"] for l in open(RUNS)):
            return
    except OSError:
        pass
    add_run(d["started"], d["last_end"], d.get("bytes_added") or 0, None, d.get("last_result", "?"))


RUNS = "/var/lib/rhaus/offsite-runs.jsonl"

if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "set":
        cmd_set(sys.argv[2:])
    elif len(sys.argv) >= 2 and sys.argv[1] == "run-end":
        cmd_run_end(sys.argv[2:])
    elif len(sys.argv) == 2 and sys.argv[1] == "backfill":
        cmd_backfill()
    elif len(sys.argv) == 3 and sys.argv[1] == "progress":
        sys.exit(cmd_progress(sys.argv[2]))
    else:
        sys.exit(__doc__)
