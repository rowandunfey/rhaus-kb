#!/bin/bash
# Weekly restic check: re-reads a quarter of the uploaded data each week (ISO week mod 4),
# so every pack is re-read about once a month. Matters because the P50 has had RAM bit flips.
set -uo pipefail
LOG=/var/log/rhaus-offsite-backup.log
STATUS=/var/lib/rhaus/offsite-check.json
# shellcheck source=/dev/null
. /root/.config/restic/env
export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE RESTIC_CACHE_DIR RCLONE_BIND RCLONE_FTP_CONCURRENCY
mkdir -p /var/lib/rhaus
exec >>"$LOG" 2>&1
exec 9>/run/rhaus-offsite-backup.lock
# A backup run holds the lock (e.g. the multi-day first upload): skip this week quietly.
flock -n 9 || { echo "$(date -Is) check: backup running, skipping"; exit 0; }
renice -n 15 -p $$ >/dev/null; ionice -c 3 -p $$
N=$(( 10#$(date +%V) % 4 + 1 ))
START=$(date -Is)
echo "$START check: read-data-subset $N/4"
if restic "${RESTIC_OPTS[@]}" check --read-data-subset="$N/4"; then RESULT=ok; else RESULT=failed; fi
printf '{"last_start": "%s", "last_end": "%s", "subset": "%s/4", "result": "%s"}\n' "$START" "$(date -Is)" "$N" "$RESULT" >"$STATUS"
echo "$(date -Is) check: $RESULT"
[ "$RESULT" = ok ]
