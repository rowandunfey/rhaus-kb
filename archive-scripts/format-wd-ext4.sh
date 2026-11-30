#!/bin/sh
# Erases the WD My Passport (serial WX51D38KU61U) and creates one GPT partition formatted ext4.
# Refuses to run unless the device's serial matches.
set -e
DEV="$1"
SER=$(lsblk -dno SERIAL "$DEV" | tr -d ' ')
[ "$SER" = "WX51D38KU61U" ] || { echo "ABORT: $DEV has serial '$SER', not WX51D38KU61U"; exit 1; }
grep -q "^$DEV" /proc/mounts && { echo "ABORT: $DEV is mounted"; exit 1; }
echo "== wiping signatures and partition table on $DEV ($SER)"
wipefs -a "${DEV}1" || true
sgdisk --zap-all "$DEV"
echo "== creating one Linux partition covering the disk"
sgdisk -n 1:0:0 -t 1:8300 -c 1:server-data "$DEV"
partprobe "$DEV" 2>/dev/null || blockdev --rereadpt "$DEV"; sleep 2
echo "== mkfs.ext4"
mkfs.ext4 -F -L server-data "${DEV}1"
echo "== check"
sgdisk -p "$DEV"
e2fsck -fn "${DEV}1"
blkid "${DEV}1"
dumpe2fs -h "${DEV}1" 2>/dev/null | grep -E 'volume name|Block count|Block size|Reserved block count|Filesystem features'
lsblk -o NAME,SIZE,FSTYPE,LABEL,SERIAL "$DEV"
