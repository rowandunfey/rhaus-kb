# Updating the Pi-hole safely

The home network has two Pi-holes that block the same things:

| | Primary | Backup |
| --- | --- | --- |
| Runs on | Raspberry Pi Zero W | LXC 111 "pihole-backup" on the P50 |
| IP | 192.168.4.48 | 192.168.4.49 (static, set in the container) |
| Admin page | `http://pihole.local/admin/` | `http://pihole-backup.local/admin/` |
| Password (key in `secrets.env`) | `PIHOLE_APP_PASSWORD` (app password) | `PIHOLE_BACKUP_PASSWORD` (web password) |

Make every change (lists, allow/deny domains, groups, upstreams) on the **primary**. Once an hour, at about 20 past, LXC 110 copies them to the backup. Changes made on the backup are overwritten at the next copy.

## How devices get their DNS

The eero hands out DNS with DHCP. Devices pick up a change when they renew their lease, which can take up to a day. Turning Wi-Fi off and on, or restarting a device, makes it renew straight away.

The eero app is set to **Settings > Network settings > DNS > Custom DNS**, Primary `192.168.4.48`, Secondary `192.168.4.49` (done 2026-11-29). With both set, devices fall back to the backup by themselves while the Pi is down, so a normal update needs no eero change.

To check what a Windows PC was given: `ipconfig /all` and look at "DNS Servers".

## Before you update

1. Check the backup answers. From any PC on the home network:
   ```
   nslookup example.com 192.168.4.49
   nslookup doubleclick.net 192.168.4.49
   ```
   The first gives real addresses. The second gives `0.0.0.0` (blocked).
2. Check the backup is in sync. On LXC 110:
   ```
   ssh root@192.168.4.42 /opt/rhaus/scripts/pihole-compare.py
   ```
   Every line should say SAME. The blocked-domain count may differ a little, because each Pi-hole downloads the lists itself. If something says DIFF, run a sync now and compare again:
   ```
   ssh root@192.168.4.42 systemctl start pihole-sync
   ```
3. Check `ipconfig /all` on a PC lists both `192.168.4.48` and `192.168.4.49` under DNS Servers. If .49 is missing, the eero setting above has changed; fix it before updating, or the Pi's downtime will cut off DNS.

## Update the Pi

1. SSH to the Pi (`192.168.4.48`) and run `sudo pihole -up`. A Pi Zero W is slow; allow 10 to 20 minutes.
2. If the OS needs updates too: `sudo apt update && sudo apt full-upgrade`, then `sudo reboot`.
3. While it works, devices use the backup. Some may pause for a few seconds on their first lookup before they switch.

## After the update

1. `nslookup doubleclick.net 192.168.4.48` gives `0.0.0.0`.
2. The Pi-hole tile on the dashboard shows queries again, and the admin page opens.
3. Run `pihole-compare.py` again (above). The sync keeps working across updates as long as both Pi-holes are on version 6.
4. Update the backup too, so the two stay on the same version: `ssh root@192.168.4.50 "pct exec 111 -- /usr/local/bin/pihole -up"`. Nothing points only at the backup, so this is safe at any time.

## If the Pi stays down

If the Pi will be off for more than a day, or is broken:

1. In the eero app, **Settings > Network settings > DNS > Custom DNS**, set Primary to `192.168.4.49` and remove the secondary (or set it to `192.168.4.48` again once the Pi is back).
2. Restart devices that act up, or turn their Wi-Fi off and on.
3. The hourly sync fails while the Pi is down (see `journalctl -u pihole-sync` on LXC 110). That is expected. The backup keeps its last good copy and keeps blocking.
4. Make any urgent list changes on the backup. Copy them to the Pi before it comes back, because the first sync afterwards overwrites the backup with the Pi's settings.
5. When the Pi is back, put the eero DNS back to Primary `192.168.4.48`, Secondary `192.168.4.49`.

To replace the Pi for good, restore the latest Teleporter export (`/mnt/storage/backup/host/pihole-teleporter-<date>.zip` on the P50) into a fresh Pi-hole, or export one from the backup at Settings > Teleporter.

## How the sync works

- Tool: [nebula-sync](https://github.com/lovelaze/nebula-sync) v0.11.3, run as a Docker container on LXC 110 by `pihole-sync.timer` (hourly, :20). Script: `scripts/pihole-sync.sh`; units in `systemd/` in this repo.
- It copies, one way, primary to backup: adlists, allow/deny domains, groups, clients, DNS settings (upstreams, local DNS records, CNAMEs, listening mode) and resolver settings. It then runs gravity on the backup.
- It does not copy the network interface name, DHCP settings, web settings or passwords. Each Pi-hole keeps its own.
- It is a selective sync on purpose. A full Teleporter sync would also copy the Pi's web settings and password to the backup.
- Logs: `journalctl -u pihole-sync` on LXC 110. Last and next run: `systemctl list-timers pihole-sync.timer`.
