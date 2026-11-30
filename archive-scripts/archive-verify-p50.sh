#!/bin/bash
# Full-content verify of the P50 archive copy (runs in WSL on RD-G16, as root).
# 1. waits for archive-to-p50.sh to log RESULT
# 2. on the P50: sync, drop page cache, sha256 every file from disk (nice/ionice), as a systemd unit
# 3. pulls the hash list back and compares with D:\Archive\_Catalog\files.csv (archive-verify-compare.py)
# Writes data/p50-copy/verify.log and verify-mismatches.txt. Never re-copies anything.
set -u
HA=/mnt/c/Users/rowan/Documents/HDD_Archive
BASE=$HA/data/p50-copy
LOG=$BASE/verify.log
P50=root@192.168.4.50
KEY=/root/.ssh/rhaus_claude_vtmp
mkdir -p /root/.ssh && install -m600 /mnt/c/Users/rowan/.rhaus/id_ed25519_claude "$KEY"
trap 'rm -f "$KEY"' EXIT
SSHOPTS="-i $KEY -o BatchMode=yes -o ConnectTimeout=15 -o ServerAliveInterval=30 -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/mnt/c/Users/rowan/.ssh/known_hosts"
SSH="ssh $SSHOPTS"
log(){ echo "$(date '+%F %T') $*" >> "$LOG"; }

log "START verify (pid $$). Waiting for the copy to finish (RESULT in copy.log)"
until grep -q 'RESULT' "$BASE/copy.log" 2>/dev/null; do sleep 120; done
log "Copy finished: $(grep RESULT "$BASE/copy.log" | tail -1)"

scp $SSHOPTS -q "$HA/archive-hash-p50.py" "$P50:/root/archive-hash-p50.py"
$SSH $P50 'systemctl reset-failed rhaus-archive-hash 2>/dev/null; rm -f /root/archive-p50-sha256.jsonl; sync; echo 3 > /proc/sys/vm/drop_caches; systemd-run --unit=rhaus-archive-hash --nice=10 -p IOSchedulingClass=best-effort -p IOSchedulingPriority=7 /usr/bin/python3 /root/archive-hash-p50.py /mnt/storage/data/archive /root/archive-p50-sha256.jsonl' >> "$LOG" 2>&1
log "P50 page cache dropped, hashing started (unit rhaus-archive-hash)"
while :; do
  st=$($SSH $P50 'systemctl is-active rhaus-archive-hash' 2>/dev/null)
  case "$st" in
    active|activating|"") sleep 300 ;;
    *) break ;;
  esac
  $SSH $P50 'cat /root/archive-p50-sha256.jsonl.progress 2>/dev/null' > "$BASE/p50-hash-progress.txt" 2>/dev/null
done
log "P50 hashing ended (state=$st): $($SSH $P50 'cat /root/archive-p50-sha256.jsonl.progress; journalctl -u rhaus-archive-hash -n 3 --no-pager -o cat' 2>&1 | tr '\n' ' ')"
if ! scp $SSHOPTS -q "$P50:/root/archive-p50-sha256.jsonl" "$BASE/p50-sha256.jsonl"; then
  log "VERIFY FAILED: could not fetch the P50 hash list"; exit 1
fi
log "Comparing against D:\\Archive catalog (and hashing D: for any mismatch)"
python3 "$HA/archive-verify-compare.py" >> "$LOG" 2>&1
log "VERIFY DONE (see verify-mismatches.txt)"
