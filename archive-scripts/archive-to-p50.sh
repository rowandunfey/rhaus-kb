#!/bin/bash
# Third copy of the photo archive: D:\Archive (RD-G16) -> P50 /mnt/slow/archive
# (physically /mnt/storage/data/archive on the WD, hard-drive tier, not the SSD landing tier).
# Runs in WSL (Ubuntu, root). Waits for the LaCie music copy on the P50 to finish first.
# Resumable: re-running only sends what is missing or changed.
set -u
BASE=/mnt/c/Users/rowan/Documents/HDD_Archive/data/p50-copy
mkdir -p "$BASE"
LOG="$BASE/copy.log"
PROG="$BASE/progress.txt"
SRC=/mnt/d/Archive/
P50=root@192.168.4.50
DEST=/mnt/storage/data/archive/
KEY=/root/.ssh/rhaus_claude_tmp
mkdir -p /root/.ssh && install -m600 /mnt/c/Users/rowan/.rhaus/id_ed25519_claude "$KEY"
trap 'rm -f "$KEY"' EXIT
SSHOPTS="-i $KEY -o BatchMode=yes -o ConnectTimeout=15 -o ServerAliveInterval=30 -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/mnt/c/Users/rowan/.ssh/known_hosts"
SSH="ssh $SSHOPTS"
log(){ echo "$(date '+%F %T') $*" >> "$LOG"; }

log "START (pid $$). Waiting for rhaus-music-copy.service on the P50 to finish"
while :; do
  st=$($SSH $P50 systemctl is-active rhaus-music-copy.service 2>/dev/null)
  case "$st" in
    inactive|failed|unknown) break ;;
    *) sleep 120 ;;   # active, activating, or ssh hiccup (empty): keep waiting
  esac
done
log "Music copy finished (state=$st). Its log ends: $($SSH $P50 'tail -n1 /root/music-copy-20261130.log' 2>/dev/null)"

$SSH $P50 "mkdir -p $DEST && df -h /mnt/storage | tail -1" >> "$LOG" 2>&1

ok=0
for attempt in 1 2 3 4 5; do
  log "rsync attempt $attempt"
  rsync -rt --modify-window=1 --partial --chmod=D755,F644 --info=stats2,progress2 --no-inc-recursive \
    -e "ssh $SSHOPTS -c aes128-gcm@openssh.com" "$SRC" "$P50:$DEST" > "$PROG" 2>&1
  rc=$?
  tail -n 20 "$PROG" | tr '\r' '\n' | grep -E 'Number of|Total|sent|total size|error|rsync:' >> "$LOG"
  log "rsync exit $rc"
  if [ $rc -eq 0 ]; then ok=1; break; fi
  sleep 120
done

# Verify: file count and bytes on both sides, then a dry run that should find nothing to send
src=$(find /mnt/d/Archive -type f -printf '%s\n' | awk '{n++; s+=$1} END {printf "files=%d bytes=%d", n, s}')
dst=$($SSH $P50 "find $DEST -type f -printf '%s\n' | awk '{n++; s+=\$1} END {printf \"files=%d bytes=%d\", n, s}'")
pending=$(rsync -rtn --modify-window=1 --out-format='%n' -e "ssh $SSHOPTS" "$SRC" "$P50:$DEST" 2>&1 | grep -vc '/$')
log "source $src"
log "p50    $dst"
log "dry-run files still to send: $pending"
if [ $ok -eq 1 ] && [ "$src" = "$dst" ] && [ "$pending" = "0" ]; then
  log "RESULT OK: third copy matches D:\\Archive"
else
  log "RESULT PROBLEM: see above (rsync ok=$ok)"
fi
