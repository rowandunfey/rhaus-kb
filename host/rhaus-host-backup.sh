#!/bin/bash
# Nightly P50 host config backup + weekly (Sunday) Pi-hole Teleporter export.
# Installed at /usr/local/sbin/rhaus-host-backup.sh on the P50. Source of truth: rhaus-kb repo, host/.
set -euo pipefail
umask 077   # archives hold SSH and Tailscale keys
DEST=/mnt/storage/backup/host
KEEP_DAYS=90
mountpoint -q /mnt/storage || { echo "WD disk not mounted, skipping"; exit 1; }
mkdir -p "$DEST"
STAMP=$(date +%F)

# Host config
tar -czf "$DEST/p50-config-$STAMP.tar.gz" --ignore-failed-read \
  /etc/pve /etc/network /etc/fstab /etc/hosts /etc/hostname /etc/resolv.conf \
  /etc/apt/sources.list.d /etc/apt/sources.list /etc/modprobe.d /etc/modules /etc/default/grub \
  /etc/kernel/cmdline /etc/systemd/system /etc/cron.d /var/spool/cron/crontabs \
  /usr/local/sbin /root/.ssh /root/.config/rhaus-backup /var/lib/tailscale 2>/dev/null || true
# Plain-text inventory, handy when reading without restoring
{ pveversion -v; echo; qm list; echo; pct list; echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINT; echo;
  for id in $(qm list | awk 'NR>1{print $1}'); do echo "== VM $id"; qm config "$id"; done
  for id in $(pct list | awk 'NR>1{print $1}'); do echo "== CT $id"; pct config "$id"; done
} > "$DEST/p50-inventory-$STAMP.txt" 2>&1
echo "host config saved: $DEST/p50-config-$STAMP.tar.gz"

# Pi-hole Teleporter (Sundays, or when forced with --pihole)
if [ "$(date +%u)" = 7 ] || [ "${1:-}" = "--pihole" ]; then
  . /root/.config/rhaus-backup/pihole.env
  PH=http://192.168.4.48
  SID=$(curl -fsS -X POST "$PH/api/auth" -H 'Content-Type: application/json' \
        -d "{\"password\":\"$PIHOLE_APP_PASSWORD\"}" | python3 -c 'import sys,json;print(json.load(sys.stdin)["session"]["sid"])')
  if curl -fsS "$PH/api/teleporter" -H "sid: $SID" -o "$DEST/pihole-teleporter-$STAMP.zip"; then
    echo "pihole saved: $DEST/pihole-teleporter-$STAMP.zip"
  else
    echo "pihole export FAILED (app password needs webserver.api.app_sudo=true on the Pi-hole)" >&2
  fi
  curl -fsS -X DELETE "$PH/api/auth" -H "sid: $SID" >/dev/null || true
fi

find "$DEST" -type f -mtime +$KEEP_DAYS -delete
