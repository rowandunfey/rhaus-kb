#!/bin/bash
# Verify the old Windows NVMe keepers on the P50 archive copy (runs ON the P50, as root).
# Drops the page cache so reads come from the WD, then SHA-256s each planned file under the archive copy
# and compares with the hash taken from the NVMe (plan.tsv). Writes <plan dir>/verify-p50.tsv and prints a summary.
set -u
PLAN=${1:-/root/oldwin-compare/plan.tsv}
ROOT=${2:-/mnt/storage/data/archive}
OUT=$(dirname "$PLAN")/verify-p50.tsv
sync; echo 3 > /proc/sys/vm/drop_caches
ok=0; bad=0; : > "$OUT"
while IFS=$'\t' read -r sha size mtime src ap; do
  [ "$sha" = sha256 ] && continue
  f="$ROOT/${ap//\\//}"
  if [ ! -f "$f" ]; then echo -e "MISSING\t$ap" >> "$OUT"; bad=$((bad+1)); continue; fi
  h=$(nice -n10 ionice -c2 -n7 sha256sum "$f" | cut -d' ' -f1 | tr a-f A-F)
  if [ "$h" = "$sha" ]; then ok=$((ok+1)); else echo -e "HASH\t$ap" >> "$OUT"; bad=$((bad+1)); fi
done < "$PLAN"
echo "P50 verify: $ok match, $bad problems (see $OUT)"
