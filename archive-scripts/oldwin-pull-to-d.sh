#!/bin/bash
# Pull the old Windows NVMe keepers from the P50 into D:\Archive (runs in WSL on this PC, as root).
# Source: /root/oldwin-stage on the P50, a symlink tree (built by oldwin-plan-p50.py) whose paths are the archive paths and whose
# links point into the read-only NVMe mount. rsync -L copies the files themselves. --ignore-existing: never overwrites anything on D:.
# Dates (mtime) are kept. Verification and the catalog update happen afterwards in oldwin-import-verify.ps1.
set -u
OUT=/mnt/c/Users/rowan/Documents/HDD_Archive/data/p50-oldwin-nvme
P50=root@192.168.4.50
KEY=/root/.ssh/rhaus_claude_oldwin
mkdir -p /root/.ssh && install -m600 /mnt/c/Users/rowan/.rhaus/id_ed25519_claude "$KEY"
trap 'rm -f "$KEY"' EXIT
SSHOPTS="-i $KEY -o BatchMode=yes -o ConnectTimeout=15 -o ServerAliveInterval=30 -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/mnt/c/Users/rowan/.ssh/known_hosts"
for attempt in 1 2 3 4; do
  rsync -rtL --ignore-existing --partial --modify-window=1 --info=stats2 -e "ssh $SSHOPTS -c aes128-gcm@openssh.com" \
    "$P50:/root/oldwin-stage/" /mnt/d/Archive/ > "$OUT/pull.log" 2>&1
  rc=$?; echo "rsync exit $rc (attempt $attempt)" >> "$OUT/pull.log"
  [ $rc -eq 0 ] && break; sleep 60
done
echo "DONE rc=$rc" >> "$OUT/pull.log"
