---
name: backups
description: "P50 backup setup (2026-11-28) - vzdump job, host config timer, HA backups, Pi-hole, what's not backed up, pending items"
metadata:
  node_type: memory
  type: project
  originSessionId: e496152e-eef5-4c35-a010-c75d6c8dca0e
  modified: 2026-11-28T20:11:45.901Z
---

Set up 2026-11-28 with Rowan's OK. KB page: kb/docs/backup-rebuild.md in rhaus-kb (the rebuild runbook).
- Proxmox storage `backup` = dir /mnt/storage/backup on WD disk (is_mountpoint /mnt/storage), prune keep-daily 7/weekly 4/monthly 3.
- Job `nightly-guests` 02:30, all guests, snapshot, zstd. Bind mounts (media) excluded automatically.
- /usr/local/sbin/rhaus-host-backup.sh + rhaus-host-backup.timer 02:15: host config tar + inventory txt to /mnt/storage/backup/host (mode 700, holds SSH/Tailscale keys), 90 days. Sundays also Pi-hole teleporter using /root/.config/rhaus-backup/pihole.env.
- Pi-hole teleporter works (Rowan turned on app_sudo 2026-11-28).
- HA automatic backups daily 02:00, 3 copies, hassio.local, encrypted with HA_BACKUP_KEY (in Windows secrets.env).
Rowan's decisions: P50's 2nd NVMe (950 PRO, old Windows) NOT disposable, to join central archive later. Backblaze B2 offsite later (Rowan sets up account). Roon music on LaCie replaceable, not backed up; Rowan plans to move it off LaCie into a storage pool (separate thread). Movies/TV not backed up.
VM 102 scsi0 discard=on,ssd=1 since 2026-11-28 (restarted with OK); Ubuntu weekly fstrim.timer reclaims (rowan has no passwordless sudo).
Open: password manager deferred by Rowan ("later"); encrypted .rhaus secrets archive waits on it. B2 later.
Related: [[home-network-inventory]] [[rhaus-dashboard]] [[storage-archive]]

**Why:** future threads maintain/extend backups (B2, secrets). **How to apply:** check the KB page and jobs.cfg before changing; never put secrets in the repo.
