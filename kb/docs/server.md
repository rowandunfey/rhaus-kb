# Server (P50)

A Lenovo P50 at **192.168.4.50** running Proxmox VE: i7-6820HQ, 64 GB RAM. Live guest resources, disks and backups are on [Server (live)](live/server.md).
{ .kb-lead }

## Guests

| ID | Name | Type | IP | What it runs | Notes |
| --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | .15 | Home Assistant OS, and Music Assistant on :8095 | Guest agent on |
| 101 | roon | VM | .20 | Roon Server (Ubuntu) | Music at `/mnt/music`, NFS from the pool. Guest agent on. See [Music](music.md#roon) |
| 102 | musicworker | VM | .21 | Album Scout (:8484) and slskd (Docker, :5030) | No guest agent. See [Music](music.md#album-scout-and-slskd) |
| 103 | shelflights | LXC | .51 (static) | Govee shelf light engine (:8787) | See [Smart home](smart-home.md) |
| 104 | sabnzbd | LXC | .39 | Usenet downloader (:7777) | Pool at `/data` |
| 105 | prowlarr | LXC | .27 | Indexer manager (:9696) | |
| 106 | radarr | LXC | .29 | Movies (:7878) | Pool at `/data` |
| 107 | sonarr | LXC | .38 | TV (:8989) | Pool at `/data` |
| 108 | jellyfin | LXC | .40 | Media server (:8096) | Pool at `/data` |
| 109 | recyclarr | LXC | | Syncs TRaSH Guides custom formats into Radarr and Sonarr | See [Media](media.md#quality-profiles) |
| 110 | rhaus | LXC | .42 | This dashboard (Homepage) and KB, ports 80 and 443 | Starts last. See the [Runbook](runbook.md) |
| 111 | pihole-backup | LXC | .49 (static) | Backup Pi-hole | Starts first (order 1). See [Updating the Pi-hole safely](pihole-update.md) |
| 112 | lidarr | LXC | .59 (static) | Music (:8686) | Debian 13, installed by hand. Pool at `/data`. See [Music](music.md#lidarr) |

- LXCs 103 to 109 came from the community-scripts (tteck) installers.
- Guest disks live on `local-lvm`, a thin pool on the Micron NVMe.
- The media guests (104, 106, 107, 108, 112) mount the storage pool `/mnt/pool` as `/data`. Jellyfin's is read-only.

## Host jobs and services

| Name | When | What it does | More |
| --- | --- | --- | --- |
| `rhaus-host-backup.timer` | 02:15 nightly | Host config backup (and Pi-hole export on Sundays) | [Backups](backup-rebuild.md) |
| `rhaus-caddy-ca-backup.timer` | 02:20 nightly | Copies the home HTTPS CA out of LXC 110 | [HTTPS](https.md#how-it-is-backed-up) |
| `nightly-guests` (Proxmox job) | 02:30 nightly | vzdump of every guest to the WD | [Backups](backup-rebuild.md) |
| Pool mover | 05:00 nightly | Moves older files from the SSD tier to the hard drives | [Storage pool design](storage-pool.md) |
| `rhaus-status.timer` | Every 15 minutes | Feeds the dashboard's Status tiles | [Runbook](runbook.md#status-tiles) |
| `pool-transfers.service` | Always on, port 9205 | Read-only JSON for the Pool transfers tiles | [Storage pool design](storage-pool.md#transfer-monitoring) |
| NFS server | Always on | Music to VMs 101 and 102, Roon backups to VM 101 | [Music](music.md#where-the-music-lives) |

Tailscale's apt repo is set up on the host.

## Boot order

1. LXC 111, the backup Pi-hole, so DNS is up before the other guests.
2. Roon (VM 101), then musicworker (VM 102) 60 seconds later. Both now get the music from the P50 itself, so the gap isn't needed any more, but it was left in place.
3. LXC 110, the dashboard, last.

## Known gaps

| Gap | Effect | Next step |
| --- | --- | --- |
| One bad RAM cell | The boot option `memtest=17` tests memory on every boot and reserves the bad cell. Boots take about 1.5 minutes longer | Optional: find and replace the stick. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30) |
| No QEMU guest agent on VM 102 | Its config has no `agent` line, so the Backups & jobs tile can't check its units | Add the agent |
| All backups are on the WD inside the P50 | They don't cover losing the whole machine | Backblaze B2 offsite copy |

## History

??? abstract "Dated changes to the server (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-11-30 | Bad RAM cell found with `memtest=17` and reserved at every boot. LXC 112 lidarr created. VM 101's USB passthrough of the LaCie removed (the LaCie joined the pool as `slow2`); Roon and musicworker switched to NFS from the P50. |
    | 2026-11-29 | LXC 111 pihole-backup created. VM 102 checked: still no guest agent. |
    | 2026-11-28 | Boot order set: Roon before musicworker with a 60 s delay. LXC 110 rhaus created. Nightly backups and the pool mover set up. |
