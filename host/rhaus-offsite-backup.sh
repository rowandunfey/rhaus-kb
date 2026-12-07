#!/bin/bash
# RHaus offsite backup: restic over rclone (FTPS) to the HostBrr storage box.
# Two snapshot sets:
#   dumps - only the newest vzdump set (files from the last 22 hours)
#   files - photo archive, Roon DB backups, host config, Home CA, archive records (each from one path only)
# Not backed up on purpose: music, movies, TV (can be downloaded again).
# Settings: /root/.config/restic/env (repo, password file, rclone options). No secrets in this file.
# Live progress and results: /var/lib/rhaus/offsite-backup.json (via rhaus-offsite-status.py).
set -uo pipefail

LOG=/var/log/rhaus-offsite-backup.log
LOCK=/run/rhaus-offsite-backup.lock
DUMP_DIR=/mnt/storage/backup/dump
ST=/usr/local/sbin/rhaus-offsite-status.py

# The archive is read through /mnt/slow (all hard-drive branches), so files on any branch are included.
# It is not read again through /mnt/pool, which shows the same folder.
FILES_PATHS=(
  /mnt/slow/archive
  /mnt/storage/backup/roon
  /mnt/storage/backup/host
  /mnt/storage/backup/caddy-ca
  /mnt/storage/backup/hdd-archive-records
)

# shellcheck source=/dev/null
. /root/.config/restic/env
export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE RESTIC_CACHE_DIR RCLONE_BIND RCLONE_FTP_CONCURRENCY

mkdir -p /var/lib/rhaus
exec >>"$LOG" 2>&1
exec 9>"$LOCK"
# Another run (e.g. the multi-day first upload, or the weekly check) holds the lock: skip quietly.
if ! flock -n 9; then echo "$(date -Is) another run holds the lock, skipping"; exit 0; fi
renice -n 15 -p $$ >/dev/null
ionice -c 3 -p $$

START=$(date +%s)
ADDED=0
RESULT=ok
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

log() { echo "$(date -Is) $*"; }
fail() { log "FAILED: $*"; RESULT="failed: $*"; }
r() { restic "${RESTIC_OPTS[@]}" "$@"; }
added() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("data_added_packed", d.get("data_added", 0)))' "$1"; }
changed() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("files_new", 0) + d.get("files_changed", 0))' "$1"; }
CHANGED=0

# backup <tag> <restic args...>: runs restic with live progress, adds uploaded bytes to ADDED
backup() {
  local tag=$1; shift
  if r backup --tag "$tag" --host p50 --json "$@" | "$ST" progress "$tag" >"$TMP/$tag.json"; then
    local a c; a=$(added "$TMP/$tag.json"); c=$(changed "$TMP/$tag.json")
    ADDED=$((ADDED + a)); CHANGED=$((CHANGED + c)); log "$tag ok, added $a bytes, $c new or changed files"
  else fail "$tag backup"; fi
}

log "start"
"$ST" set state=starting started="$START" phase= percent=0

# Wait for tonight's vzdump to finish (up to 3 hours) so no half-written dump is uploaded.
for _ in $(seq 1 36); do pgrep -x vzdump >/dev/null || break; log "vzdump still running, waiting"; sleep 300; done

# 1. dumps: newest set only (small, so the server backups get offsite first)
find "$DUMP_DIR" -maxdepth 1 -type f -mmin -1320 \( -name '*.zst' -o -name '*.notes' -o -name '*.log' \) | sort >"$TMP/dumps.txt"
if [ -s "$TMP/dumps.txt" ]; then
  log "dumps: $(grep -c '\.zst$' "$TMP/dumps.txt") archives"
  backup dumps --files-from "$TMP/dumps.txt"
else fail "no vzdump files from the last 22 hours"; fi

# 2. files
missing=0
for p in "${FILES_PATHS[@]}"; do [ -e "$p" ] || { log "missing path $p"; missing=1; }; done
if [ $missing -eq 0 ]; then backup files "${FILES_PATHS[@]}"; else fail "files paths missing"; fi

# 3. retention, then prune (only after a clean run)
if [ "$RESULT" = ok ]; then
  "$ST" set state=pruning
  r forget --group-by tags --tag files --keep-daily 7 --keep-weekly 4 --keep-monthly 12 || fail "forget files"
  r forget --group-by tags --tag dumps --keep-last 7 || fail "forget dumps"
  r prune || fail "prune"
fi

COUNT=$(r snapshots --json 2>/dev/null | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' 2>/dev/null || echo null)
STORED=$(r stats --mode raw-data --json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["total_size"])' 2>/dev/null || echo null)
END=$(date +%s)
if [ "$RESULT" = ok ]; then
  "$ST" set state=idle last_result=ok last_success="$END" last_end="$END" bytes_added="$ADDED" snapshots="$COUNT" stored_bytes="$STORED" percent=100 speed_bps= eta_seconds=
else
  "$ST" set state=failed "last_result=$RESULT" last_end="$END" bytes_added="$ADDED" snapshots="$COUNT" stored_bytes="$STORED" speed_bps= eta_seconds=
fi
"$ST" run-end start="$START" end="$END" bytes_added="$ADDED" files_changed="$CHANGED" "result=$RESULT"
log "end: $RESULT, added $ADDED bytes, $CHANGED files, $COUNT snapshots, $STORED bytes stored"
[ "$RESULT" = ok ]
