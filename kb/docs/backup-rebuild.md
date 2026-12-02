# Backups and rebuild

What is backed up, where, and how to rebuild the P50 from those backups.
{ .kb-lead }

No secrets belong on this page or anywhere in this repo. Where a key or password is needed, the page names the entry in the Windows PC's `C:\Users\rowan\.rhaus\secrets.env` that holds it.

## What gets backed up

| What | How | Where | When |
| --- | --- | --- | --- |
| Home Assistant | HA automatic backup, encrypted (key `HA_BACKUP_KEY`), keeps 3 | Inside VM 100, so also in its vzdump | Daily 02:00 |
| P50 host config | `/usr/local/sbin/rhaus-host-backup.sh` (timer `rhaus-host-backup.timer`), keeps 90 days | `/mnt/storage/backup/host/` | Nightly 02:15 |
| Pi-hole (.48) | Teleporter export, same script | `/mnt/storage/backup/host/` | Sundays 02:15 |
| Roon database | Roon's own scheduled backup (Settings, Backups), keeps Roon's default set. Path in Roon: `/mnt/music/Roon Database Backups/RoonBackups`, which on VM 101 is an NFS mount of the P50 folder (not the music pool) | `/mnt/storage/backup/roon/` | Daily 03:00 |
| Home HTTPS CA key (Caddy `pki` on LXC 110) | `/usr/local/sbin/rhaus-caddy-ca-backup.sh` (timer `rhaus-caddy-ca-backup.timer`), keeps 7. Also inside LXC 110's vzdump | `/mnt/storage/backup/caddy-ca/` (folder 700, files 600) | Nightly 02:20 |
| All 13 guests (VMs 100-102, LXCs 103-112) | Proxmox job `nightly-guests`: vzdump, snapshot mode, zstd | Proxmox storage `backup` = `/mnt/storage/backup/dump/` | Nightly 02:30 |
| This KB and dashboard | Git, `rowandunfey/rhaus-kb` | GitHub | Nightly 05:30 push |
| Secrets (`C:\Users\rowan\.rhaus`) | *To do: encrypted archive* | | |
| Offsite copy | *Later: Backblaze B2 with rclone, encrypted* | | |

Guest retention: 7 daily, 4 weekly, 3 monthly (set on the `backup` storage).

The host archives include `/root/.ssh` and Tailscale state, so `/mnt/storage/backup/host` is root-only (mode 700). They must stay encrypted once they go offsite.

**Not backed up, on purpose:**

- Movies and TV on the WD disk (`/data/media`). Radarr and Sonarr can download them again, and their databases (in the guest backups) record what you have. LXC bind mounts are never included in vzdump.
- Roon music, in the pool at `/mnt/pool/media/music` (replaceable). There is no second copy.
- The photo archive lives on the Windows PC (`D:\Archive` plus the T7), see [Storage and archive](storage.md).

!!! warning "Everything is on one machine for now"
    The backups sit on the WD disk inside the P50. They cover a dead boot drive, a broken guest or a bad update. They do **not** cover losing the whole laptop, fire or theft. The B2 offsite copy closes that gap.

## Where each app keeps its config

Sizes as measured on 2026-11-29.

| Guest | Config | Size |
| --- | --- | --- |
| 100 homeassistant | HA backups (Settings > System > Backups) | 15 MB per backup |
| 102 musicworker | `~/services/slskd`, `~/album-scout` | 6.5 GB + 12 MB |
| 104 sabnzbd | `/root/.sabnzbd` | 4.3 MB |
| 105 prowlarr | `/var/lib/prowlarr` | 6.7 MB |
| 106 radarr | `/var/lib/radarr` | 20 MB |
| 107 sonarr | `/var/lib/sonarr` | 70 MB |
| 112 lidarr | `/var/lib/lidarr` | small |
| 108 jellyfin | `/var/lib/jellyfin`, `/etc/jellyfin` | 302 MB |
| 109 recyclarr | `/root/.config/recyclarr` | 78 MB |
| 110 rhaus | `/opt/rhaus` (git), `/opt/rhaus/secrets.env`, and the HTTPS CA in `/opt/rhaus/caddy/data` (not in git) | small |
| 111 pihole-backup | `/etc/pihole` (a copy of the Pi's settings, refreshed hourly) | small |

## Rebuild the P50 from scratch

1. **Install Proxmox VE** on the Micron NVMe. Node name `p50`, IP `192.168.4.50/22`, gateway `192.168.4.1`, DNS `192.168.4.48`, bridge `vmbr0` on `nic0`.
2. **Mount the WD disk.** Add this line to `/etc/fstab`, then run `mkdir -p /mnt/storage && mount -a`:
   ```
   UUID=e0f2c936-fc07-4a3e-a80c-37561345cd1a /mnt/storage ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
   ```
3. **Add the backup storage:**
   ```
   pvesm add dir backup --path /mnt/storage/backup --content backup --is_mountpoint /mnt/storage --prune-backups keep-daily=7,keep-weekly=4,keep-monthly=3
   ```
4. **Read the last host inventory** (`/mnt/storage/backup/host/p50-inventory-<date>.txt`). It lists every guest's config and the disk layout.
5. **Restore host config** from `p50-config-<date>.tar.gz`. Extract to a temp folder and compare rather than overwrite: `/etc/network/interfaces`, apt sources (no-subscription and Tailscale repos), `/etc/fstab`, `/usr/local/sbin`, `/etc/systemd/system`. Don't copy `/etc/pve` back wholesale. Restoring the guests recreates their configs.
6. **Restore the guests** from Datacenter > `backup`, or with `qmrestore` and `pct restore`. Do 100 Home Assistant, 101 Roon and 102 musicworker first, then 103 to 111. Start 111 first if the Pi is also down, so the network has DNS.
7. **Music share.** Roon and musicworker get the music from the P50 over NFS. Reinstall `nfs-kernel-server`, the `/srv/pool-nfs` fstab line and `/etc/exports` (see [Storage pool design](storage-pool.md#music-and-the-nfs-view-2026-11-30)). VM 101 has no USB passthrough any more. The same `/etc/exports` has a second line for `/mnt/storage/backup/roon` (Roon backups), and VM 101's fstab mounts it at `/mnt/music/Roon Database Backups` (see [Music](music.md#roon-backups)).
8. **Reinstall Tailscale** on the host (`tailscale up`) and approve it in the Tailscale admin console.
9. **Check IP reservations** in the eero app. Restored guests keep their MAC addresses, so they get the same IPs back.
10. **Start order.** 111 first. Roon and musicworker mount the music from the P50 over NFS, so they only need the host's pool and NFS server.
11. **Recreate the jobs.** Recreate the backup job with `pvesh create /cluster/backup --id nightly-guests --schedule 02:30 --storage backup --all 1 --mode snapshot --compress zstd --notes-template '{{guestname}}'`. Reinstall the host backup script and timer from `host/` in this repo, then `systemctl enable --now rhaus-host-backup.timer`. Do the same for `rhaus-status.py` and its timer (they feed the dashboard's Status tiles), `rhaus-caddy-ca-backup.sh` and its timer, `pool-transfers.py` and its service (to `/usr/local/bin/`, then `systemctl enable --now pool-transfers`), and the pool mover described in [Storage pool design](storage-pool.md). On the Roon VM (101), if it is rebuilt rather than restored, reinstall `host/roon/roon-nudge.sh` to `/usr/local/sbin/` and its two units, and `roon-nightly-restart.service`/`.timer`, then `systemctl enable --now roon-nudge.timer roon-nightly-restart.timer`. The script also needs `/root/.config/rhaus-backup/pihole.env` (`PIHOLE_APP_PASSWORD`).
12. **Keep the home HTTPS CA.** Restoring LXC 110 from its vzdump brings the CA back with it. If LXC 110 is rebuilt by hand instead, put the `pki` folder back from `/mnt/storage/backup/caddy-ca/` **before Caddy first starts**, or every device must reinstall the certificate. Steps: [HTTPS and the home certificate](https.md#restore-the-ca).
13. **Verify.** Open the dashboard at `https://rhaus.local` (or `http://192.168.4.42`) and check the padlock, then run the refresh so the live pages update.

## Restore one guest

Open the guest in Proxmox, go to Backup, and pick Restore. That replaces the guest's disk. To test without touching the original, restore to a spare ID and keep it powered off, or start it with networking disabled.

To move Home Assistant to new hardware, use an HA backup instead. Install HA, choose "Restore from backup", and enter `HA_BACKUP_KEY`.

## Restore the home HTTPS CA

See [HTTPS and the home certificate](https.md#restore-the-ca). The key point: restore the `pki` folder before Caddy starts.

## Restore Pi-hole

In Pi-hole, go to Settings > Teleporter and import the latest `pihole-teleporter-<date>.zip`.

The backup Pi-hole (LXC 111) is in the nightly guest backup. Restoring it is rarely worth it: a fresh Debian container with Pi-hole installed gets all its settings back at the next hourly sync. See [Updating the Pi-hole safely](pihole-update.md).

## Test the backups

Once a quarter, restore one LXC to a spare ID with its network off. Check that it boots and the app's data is there, then delete it.
