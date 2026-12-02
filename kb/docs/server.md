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

## Performance graphs

Added 2026-12-02. The dashboard's **Performance** tab shows how hard the P50 is working. The header at the top of every tab also shows the P50's memory and CPU temperature. CPU is left out of the header on purpose: when two tiles ask Glances for CPU at the same moment, one of them gets 0%.

**What's on the tab**

- **Host:** live graphs for CPU, memory, CPU temperature and network traffic on the main bridge (`vmbr0`).
- **Disks:** a read and write graph for each disk: the system NVMe, the SSD tier, the WD 4 TB, the LaCie, and the new 20 TB while it is in its disk check. The first reading after a page load can show a silly spike (once "35 Tbit/s"); it settles on the next sample.
- **Guests:** the **Guest load** list shows every running VM and container, busiest first, with its CPU, memory and (when busy) disk speed. CPU is a percent of the whole P50, so 12% means about one of its eight threads. It refreshes every 10 seconds.
- **Pool activity:** Pool transfers, Pool jobs and the 20 TB disk check (see [Transfer monitoring](storage-pool.md#transfer-monitoring)).
- **History (Proxmox)** opens Proxmox's own graphs. They go back a year for the P50 and each guest. Choose Hour, Day, Week, Month or Year at the top right of a Summary page.
- **Full live view (Glances)** opens Glances itself at `http://192.168.4.50:61208`, with every sensor, disk and process.

The live graphs only cover the last few minutes. For anything older, use the Proxmox history.

**Where the numbers come from**

- **Glances** runs on the P50 as `glances.service`. It lives in its own Python folder at `/opt/glances`, so it doesn't touch Proxmox's packages. It is limited to 20% CPU and 250 MB of memory. The unit file is in the repo at `host/glances.service`.
- **Guest load** comes from `pool-transfers.service` (field `guests_list`). It reads each guest's CPU, memory and disk counters from the kernel every 10 seconds.

**If something looks wrong**

- Graphs show an error: check `systemctl status glances` on the P50.
- A disk graph is empty after a reboot: USB disks can swap names (`sda`, `sdb`, ...). Run `lsblk` on the P50 and fix the `disk:` names in `homepage/config/services.yaml`.
- To remove Glances: `systemctl disable --now glances`, then delete `/opt/glances` and `/etc/systemd/system/glances.service`, and remove the Host and Disks groups and the `glances` header widget from the Homepage config.

## Known gaps

- One bad RAM cell (found 2026-11-30). The boot option `memtest=17` tests memory on every boot and reserves it; boots take about 1.5 minutes longer. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30).

- Backups: nightly guest backups and host config to the WD disk. See [Backups and rebuild](backup-rebuild.md).
- No QEMU guest agent on VM 102 (its config has no `agent` line, checked 2026-11-29). VMs 100 and 101 have it.
