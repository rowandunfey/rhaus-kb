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
| 110 | rhaus | LXC | .42 | This dashboard (Homepage) and KB, ports 80 and 443. LAN speed test (OpenSpeedTest), port 3000 | Starts last. See the [Runbook](runbook.md) |
| 111 | pihole-backup | LXC | .49 (static) | Backup Pi-hole | Starts first (order 1). See [Updating the Pi-hole safely](pihole-update.md) |
| 112 | lidarr | LXC | .59 (static) | Music (:8686) | Debian 13, installed by hand. Pool at `/data`. See [Music](music.md#lidarr) |
| 113 | immich | LXC | .100 (static) | Immich photos (Docker, :2283) | Debian 13, 6 cores during the first photo import (normally 4), 8 GB. Photos at `/data/immich` (pool), archive read-only at `/mnt/archive`. See [Photos (Immich)](media.md#photos-immich) |

- LXCs 103 to 109 came from the community-scripts (tteck) installers.
- Guest disks live on `local-lvm`, a thin pool on the Micron NVMe.
- The media guests (104, 106, 107, 108, 112) mount the storage pool `/mnt/pool` as `/data`. Jellyfin's is read-only.
- Immich (113) mounts only `/mnt/pool/photos/immich` (as `/data/immich`) and the photo archive `/mnt/slow/archive` read-only (as `/mnt/archive`).
- **No graphics card is used by any guest.** The P50's NVIDIA Quadro M2000M (Maxwell, driver `nouveau`) is the only GPU the host sees: `/dev/dri/renderD128` is the NVIDIA card. The CPU's Intel HD 530 doesn't show up at all (no `00:02.0` device, no `i915`), most likely because the BIOS graphics setting is *Discrete Graphics*. Switching it to *Hybrid Graphics* (BIOS > Config > Display, needs a reboot at the P50) should bring the Intel GPU back for Quick Sync video in Immich and Jellyfin.

## Host jobs and services

| Name | When | What it does | More |
| --- | --- | --- | --- |
| `rhaus-host-backup.timer` | 02:15 nightly | Host config backup (and Pi-hole export on Sundays) | [Backups](backup-rebuild.md) |
| `rhaus-caddy-ca-backup.timer` | 02:20 nightly | Copies the home HTTPS CA out of LXC 110 | [HTTPS](https.md#how-it-is-backed-up) |
| `nightly-guests` (Proxmox job) | 02:30 nightly | vzdump of every guest to the WD | [Backups](backup-rebuild.md) |
| Backrest plans `dumps` / `files` | 03:00 / 03:30 nightly | Offsite backup to the HostBrr box (restic). Prune Sundays 06:00, check Sundays 12:00. The old `rhaus-offsite-*` timers are disabled | [Offsite copy](backup-rebuild.md#offsite-copy) |
| Pool mover | 05:00 nightly | Moves older files from the SSD tier to the hard drives | [Storage pool design](storage-pool.md) |
| `rhaus-status.timer` | Every 15 minutes | Feeds the dashboard's Status tiles | [Runbook](runbook.md#status-tiles) |
| `pool-transfers.service` | Always on, port 9205 | Read-only JSON for the Pool transfers, disk check and Guest load tiles (`/status`), and the Offsite backup tile (`/offsite`) | [Storage pool design](storage-pool.md#transfer-monitoring) |
| `backrest.service` | Always on, port 9898 (LAN) | Backrest, the offsite backup UI at `backups.lan` | [Backrest](backup-rebuild.md#backrest) |
| `glances.service` | Always on, port 61208 | Live graphs on the Performance tab | [Performance graphs](#performance-graphs) |
| NFS server | Always on | Music to VMs 101 and 102, Roon backups to VM 101 | [Music](music.md#where-the-music-lives) |

Tailscale is installed and running on the host; see [Tailscale](network.md#tailscale).

## Boot order

1. LXC 111, the backup Pi-hole, so DNS is up before the other guests.
2. Roon (VM 101), then musicworker (VM 102) 60 seconds later. Both now get the music from the P50 itself, so the gap isn't needed any more, but it was left in place.
3. LXC 110, the dashboard, last.

## Performance graphs

The dashboard's **Performance** tab shows how hard the P50 is working. The header on every tab also shows the P50's memory and CPU temperature. CPU is left out of the header on purpose: when two tiles ask Glances for CPU at the same moment, one of them gets 0%.

| On the tab | Shows | Source |
| --- | --- | --- |
| Host | Live graphs: CPU, memory, CPU temperature, network on the main bridge (`vmbr0`) | Glances |
| Disks | Read and write graph per disk: system NVMe, SSD tier, WD 4 TB, LaCie, and the 20 TB while it's in its disk check | Glances |
| Guest load | Every running VM and container, busiest first: CPU, memory and (when busy) disk speed. CPU is a percent of the whole P50, so 12% is about one of its eight threads. Refreshes every 10 seconds | `pool-transfers.service`, field `guests_list` |
| Pool activity | Pool transfers, Pool jobs and the 20 TB disk check. See [Transfer monitoring](storage-pool.md#transfer-monitoring) | `pool-transfers.service` |
| History (Proxmox) | Proxmox's own graphs, a year back for the P50 and each guest. Pick Hour to Year at the top right of a Summary page | Proxmox |
| Full live view (Glances) | Glances itself at `http://192.168.4.50:61208`, with every sensor, disk and process | Glances |

The live graphs cover only the last few minutes. For anything older, use the Proxmox history.

Glances runs on the P50 as `glances.service`, in its own Python folder at `/opt/glances`, so it doesn't touch Proxmox's packages. It is limited to 20% CPU and 250 MB of memory. Unit file: `host/glances.service` in this repo.

| Symptom | Fix |
| --- | --- |
| Graphs show an error | `systemctl status glances` on the P50 |
| A disk graph is empty after a reboot | USB disks can swap names (`sda`, `sdb`, ...). Run `lsblk` on the P50 and fix the `disk:` names in `homepage/config/services.yaml` |
| The first reading after a page load is a silly spike (once "35 Tbit/s") | Harmless. It settles on the next sample |
| Remove Glances | `systemctl disable --now glances`, delete `/opt/glances` and `/etc/systemd/system/glances.service`, and remove the Host and Disks groups and the `glances` header widget from the Homepage config |

## Ports and connections

| Port | What's on it | Notes |
| --- | --- | --- |
| 2.5G USB adapter (`nic2`, Realtek RTL8156B) on a USB-A port | The P50's network since 2026-12-05: the only port of bridge `vmbr0`, 192.168.4.50, 2.5 Gb/s to the 2.5G switch | In use |
| Built-in 1 GbE (`nic0`, Intel I219-LM) | Spare. Still cabled to the 2.5G switch, not in the bridge, and kept down (it has the same MAC as the bridge, so leaving it up confuses the switch) | Taken back into `vmbr0` at boot only if `nic2` has no link (see below) |
| USB-A (Intel USB 3.0 controller `00:14.0`, 5 Gbps shared) | Kernel port 2-1: WD My Passport 4 TB (`/mnt/storage`). Port 2-2: 2.5G network adapter (`nic2`). Port 2-5: LaCie (`slow2`). Port 2-6: WD Elements 20 TB (`disk3`) | Every USB-A port shares one 5 Gbps controller. Layout as of 2026-12-08, checked with `lsusb -t` (which physical socket is which port number is not mapped yet) |
| USB-C / Thunderbolt 3 (Intel Alpine Ridge `3d:00.0`, its own 10 Gbps USB bus) | Port 4-1: AKIRA (`fast3`) in the Sabrent SATA enclosure (`152d:1561`), plugged in directly | No hub since 2026-12-08. The controller only appears on the PCI bus while something is plugged in |
| Internal SATA (2.5-inch bay, Intel AHCI `00:17.0`, `ata4`) | Old Windows SATA SSD, Samsung 850 EVO 500 GB, serial S21HNXAG549614M, installed 2026-12-08 | Pool SSD branch `fast1` (first in the pool) since 2026-12-08 |

**2.5G network (since 2026-12-05).** The adapter is a Realtek RTL8156B (`0bda:8156`, driver `r8152`, built into the kernel), named `nic2` by MAC in `/usr/local/lib/systemd/network/50-rhaus-nic2.link` (`nic1` was already reserved by the Proxmox installer for the Wi-Fi). USB power-saving is kept off by `/etc/udev/rules.d/70-rhaus-usb-nic-power.rules`, because these chips drop their link when suspended.

- `/etc/network/interfaces`: `vmbr0` has `bridge-ports nic2` and `hwaddress 50:7b:9d:fa:87:67` (the built-in port's MAC), so the P50 kept its IP and MAC and the eero sees the same device. `nic0` stays as `iface nic0 inet manual`. Backup: `/etc/network/interfaces.bak-before-nic2-switch-20261205`.
- **Boot fallback:** `rhaus-net-fallback.service` runs `/usr/local/sbin/rhaus-net-fallback.sh` after networking starts. If `nic2` has no link within 90 seconds, it adds `nic0` to `vmbr0` (runtime only, the file is not changed) and logs it: `journalctl -t rhaus-net-fallback`. Not yet tested with a reboot.
- **Back to the built-in port by hand:** `cp /etc/network/interfaces.bak-before-nic2-switch-20261205 /etc/network/interfaces && ifreload -a`, from the P50's console if the network is down.
- **Lesson from the swap:** the P50 was unreachable for about 50 minutes (14:41 to 15:32 Eastern) because the built-in port was unplugged before the bridge was moved. The order is: cable the new port, move the bridge (with a timed rollback), and only then unplug the old one.

## Known gaps

| Gap | Effect | Next step |
| --- | --- | --- |
| One bad RAM cell | The boot option `memtest=17` tests memory on every boot and reserves the bad cell. Boots take about 1.5 minutes longer | Optional: find and replace the stick. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30) |
| VM 101's shutdown can hang at the very end | On 2026-12-01 its guest agent shutdown timed out after the guest had finished shutting down (disks already unmounted), so it was stopped with `qm stop` | Watch at the next shutdown; stop it once the console shows local filesystems stopped |
| No QEMU guest agent on VM 102 | Its config has no `agent` line, so the status check can't see its failed services | Add the agent |
| Offsite copy depends on one storage box | HostBrr outage or account loss | The photo archive also has copies on RD-G16 (with Backblaze) and the T7; guest backups would need a new box |

## History

??? abstract "Dated changes to the server (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-11 | LXC 113 immich created (Immich photos, .100). Checked: the host sees only the NVIDIA GPU; the Intel GPU is hidden. |
    | 2026-12-05 | Network moved to the 2.5G adapter (`nic2`, 2.5 Gb/s); built-in port kept as a boot-time fallback. About 50 minutes offline during the cable swap. |
    | 2026-12-04 | 20 TB joined the pool as `disk3` (USB-A). |
    | 2026-12-02 | Glances installed for the dashboard's Performance tab. |
    | 2026-12-01 | Powered hub on the Thunderbolt port; LaCie and AKIRA moved onto it. 2.5G USB adapter prepared as `nic2` (not in use yet). |
    | 2026-11-30 | Bad RAM cell found with `memtest=17` and reserved at every boot. LXC 112 lidarr created. VM 101's USB passthrough of the LaCie removed (the LaCie joined the pool as `slow2`); Roon and musicworker switched to NFS from the P50. |
    | 2026-11-29 | LXC 111 pihole-backup created. VM 102 checked: still no guest agent. |
    | 2026-11-28 | Boot order set: Roon before musicworker with a 60 s delay. LXC 110 rhaus created. Nightly backups and the pool mover set up. |
