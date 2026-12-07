#!/bin/bash
# Backrest hook (CONDITION_SNAPSHOT_END on the "dumps" and "files" plans).
# Keeps the dashboard's Offsite backup tile and the run history working once Backrest runs
# the backups: writes /var/lib/rhaus/offsite-backup.json and appends to offsite-runs.jsonl.
# Called by Backrest as:
#   rhaus-offsite-backrest-hook.sh <plan> <duration-seconds> <bytes-added> <files-new> <files-changed> <failed 0/1>
# Bytes added is before compression (Backrest's summary has no packed size).
set -uo pipefail
ST=/usr/local/sbin/rhaus-offsite-status.py
PLAN=${1:-?}; DUR=${2:-0}; ADDED=${3:-0}; NEW=${4:-0}; CHG=${5:-0}; FAILED=${6:-1}
CHANGED=$((NEW + CHG))
DUR=${DUR%.*}; [ -n "$DUR" ] || DUR=0
END=$(date +%s); START=$((END - DUR))
if [ "$FAILED" = 0 ]; then RESULT=ok; else RESULT="failed: $PLAN (see Backrest)"; fi

"$ST" run-end start="$START" end="$END" bytes_added="$ADDED" files_changed="$CHANGED" "result=$RESULT" plan="$PLAN"
if [ "$RESULT" != ok ]; then
  "$ST" set state=failed "last_result=$RESULT" last_end="$END" speed_bps= eta_seconds=
  exit 0
fi
"$ST" set state=idle last_result=ok last_end="$END" speed_bps= eta_seconds= percent=100
if [ "$PLAN" = files ]; then
  # The tile's "Last good" and "stale" follow the main (files) plan. Refresh the size stored on the box.
  . /root/.config/restic/env
  export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE RESTIC_CACHE_DIR RCLONE_BIND RCLONE_FTP_CONCURRENCY
  STORED=$(restic "${RESTIC_OPTS[@]}" --no-lock stats --mode raw-data --json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["total_size"])' 2>/dev/null || echo)
  COUNT=$(restic "${RESTIC_OPTS[@]}" --no-lock snapshots --json 2>/dev/null | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' 2>/dev/null || echo)
  "$ST" set last_success="$END" bytes_added="$ADDED" stored_bytes="$STORED" snapshots="$COUNT"
fi
exit 0
