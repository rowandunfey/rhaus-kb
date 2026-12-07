#!/bin/bash
# Backrest pre-backup hook for the "dumps" plan.
# restic can't pick files by age, so this hardlinks the newest night of vzdump files
# (archives, .notes and .log from the last 22 hours) into a fixed folder that the plan backs up.
# Same filesystem as the dumps, so the links cost no space. Exits non-zero (Backrest cancels the
# backup) if there is nothing new.
set -euo pipefail
DUMP_DIR=/mnt/storage/backup/dump
STAGE=/mnt/storage/backup/offsite-dumps

# Wait for tonight's vzdump to finish (up to 3 hours) so no half-written dump is staged.
for _ in $(seq 1 36); do pgrep -x vzdump >/dev/null || break; echo "vzdump still running, waiting"; sleep 300; done

mkdir -p "$STAGE"
find "$STAGE" -mindepth 1 -maxdepth 1 -type f -delete
n=0
while IFS= read -r -d '' f; do ln "$f" "$STAGE/"; n=$((n + 1)); done < <(
  find "$DUMP_DIR" -maxdepth 1 -type f -mmin -1320 \( -name '*.zst' -o -name '*.notes' -o -name '*.log' \) -print0)
echo "staged $n files ($(find "$STAGE" -name '*.zst' | wc -l) archives) in $STAGE"
[ "$n" -gt 0 ]
