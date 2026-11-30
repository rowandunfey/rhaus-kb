# Server (P50)

A Lenovo P50 at **192.168.4.50**: i7-6820HQ, 64 GB RAM, Proxmox VE. Guests, resources, disks and backups are on [Server (live)](live/server.md).

## Guests and what they do

| ID | Name | Role |
| --- | --- | --- |
| 100 | homeassistant | Home Assistant OS, also Music Assistant on :8095 |
| 101 | roon | Roon Server (Ubuntu). Music at `/mnt/music`, NFS from the pool since 2026-11-30. No USB passthrough any more (the LaCie is now pool branch `slow2`) |
| 102 | musicworker | Album Scout (:8484) and slskd (Docker, :5030) |
| 103 | shelflights | Govee shelf light engine (:8787). Static IP (.51), like 111 (.49) |
| 104 | sabnzbd | Usenet downloader (:7777) |
| 105 | prowlarr | Indexer manager (:9696) |
| 106 | radarr | Movies (:7878) |
| 107 | sonarr | TV (:8989) |
| 108 | jellyfin | Media server (:8096) |
| 109 | recyclarr | Syncs TRaSH Guides custom formats into Radarr and Sonarr |
| 110 | rhaus | This dashboard (Homepage) and KB, port 80. See the [Runbook](runbook.md) |
| 112 | lidarr | Music (:8686), static IP .59. Debian 13, installed by hand. See [Music](music.md#lidarr) |
| 111 | pihole-backup | Backup Pi-hole, static IP .49, starts first (order 1). See [Updating the Pi-hole safely](pihole-update.md) |

LXCs 103 to 109 came from the community-scripts (tteck) installers. Guest disks live on `local-lvm`, a thin pool on the Micron NVMe.
Tailscale's apt repo is set up on the host.

The media guests (104, 106, 107, 108, 112) mount the storage pool `/mnt/pool` as `/data`. Host timers run each night: host config backup 02:15, guest backups 02:30, pool mover 05:00. The host also runs `pool-transfers.service`, a small read-only JSON endpoint on port 9205 for the dashboard's pool transfer tiles. See [Storage pool design](storage-pool.md) and [Backups and rebuild](backup-rebuild.md).

## Boot order

Roon (VM 101) boots before musicworker. Since 2026-11-30 both get the music from the P50 over NFS, so slskd no longer depends on Roon being up first. The order was left as it was. The dashboard (110) starts last. The backup Pi-hole (111) starts first, so DNS is up before the other guests.

## Known gaps

- One bad RAM cell (found 2026-11-30). The boot option `memtest=17` tests memory on every boot and reserves it; boots take about 1.5 minutes longer. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30).

- Backups: nightly guest backups and host config to the WD disk. See [Backups and rebuild](backup-rebuild.md).
- No QEMU guest agent on VM 102 (its config has no `agent` line, checked 2026-11-29). VMs 100 and 101 have it.
