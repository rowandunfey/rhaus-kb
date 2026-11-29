# Server (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-11-29 11:55 EST**. Edits here are overwritten; put notes in the other pages.

**P50** runs Proxmox VE 9.3.1 (kernel 7.0.14-30-pve), up 1d 14h. RAM 21.8 GB of 62.6 GB used, CPU 0%, load 0.32 0.47 0.51. 12 guests, 12 running.


## Needs attention

- **1 guest(s) not backed up in 36 h**: pihole-backup

The same list is on the dashboard's Needs attention tile, updated every 15 minutes. Thresholds are at the top of `scripts/status.py`.

## Guests

| ID | Name | Type | Status | IP | Cores | RAM | Disk | Uptime | On boot | Startup |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | running | 192.168.4.15 | 4 | 8.0 GB | 32.0 GB | 1d 14h | yes |  |
| 101 | roon | VM | running | 192.168.4.20 | 4 | 8.0 GB | 96.0 GB | 1d 14h | yes | order=1,up=60 |
| 102 | musicworker | VM | running | 192.168.4.21 | 2 | 4.0 GB | 64.0 GB | 16h | yes | order=2 |
| 103 | shelflights | LXC | running | 192.168.4.51 (static) | 1 | 0.2 GB | 1.9 GB | 1d 14h | yes |  |
| 104 | sabnzbd | LXC | running | 192.168.4.39 | 2 | 2.0 GB | 4.8 GB | 15h | yes |  |
| 105 | prowlarr | LXC | running | 192.168.4.27 | 2 | 1.0 GB | 3.9 GB | 1d 13h | yes |  |
| 106 | radarr | LXC | running | 192.168.4.29 | 2 | 1.0 GB | 3.9 GB | 15h | yes |  |
| 107 | sonarr | LXC | running | 192.168.4.38 | 2 | 1.0 GB | 3.9 GB | 15h | yes |  |
| 108 | jellyfin | LXC | running | 192.168.4.40 | 2 | 2.0 GB | 15.6 GB | 15h | yes |  |
| 109 | recyclarr | LXC | running | 192.168.4.41 | 1 | 0.5 GB | 1.9 GB | 23h | yes |  |
| 110 | rhaus | LXC | running | 192.168.4.42 | 1 | 1.0 GB | 7.8 GB | 21h | yes | order=9,up=10 |
| 111 | pihole-backup | LXC | running | 192.168.4.49 (static) | 1 | 0.5 GB | 3.9 GB | 0h | yes | order=1 |

## Storage

| Storage | Type | Used | Total | Use |
| --- | --- | --- | --- | --- |
| backup | dir | 984.5 GB | 3666.4 GB | 27% |
| local | dir | 25.6 GB | 93.9 GB | 27% |
| local-lvm | lvmthin | 107.4 GB | 347.9 GB | 31% |

## Storage pool

| Branch | Path | Used | Free | Use |
| --- | --- | --- | --- | --- |
| Pool (all branches) | /mnt/pool | 1039.7 GB | 3084.1 GB | 26% |
| Hard-drive tier | /mnt/slow | 984.5 GB | 2681.9 GB | 27% |
| SSD tier `fast3` | /mnt/disks/fast3 | 55.1 GB | 402.2 GB | 13% |

Mover last run: **2026-11-29 05:57**, OK. moved 53 files from /mnt/disks/fast3/pool;    now 13% used

SABnzbd `usenet/incomplete`: **0 GB**.

## Disks

| Device | Model | Size | Type | SMART | Wear |
| --- | --- | --- | --- | --- | --- |
| /dev/nvme0n1 | Micron 2450 NVMe 512GB | 476.9 GB | nvme | PASSED | 3% used |
| /dev/nvme1n1 | Samsung SSD 950 PRO 512GB | 476.9 GB | nvme | PASSED | 1% used |
| /dev/sda | Samsung_SSD_850_EVO_500GB | 465.8 GB | hdd | PASSED |  |
| /dev/sdb | WDC_WD40NMZW-11GX6S1 | 3726.0 GB | hdd | PASSED |  |

## Backups

| Job | Schedule | Storage | Guests | Enabled |
| --- | --- | --- | --- | --- |
| nightly-guests | 02:30 | backup | all | yes |

Last backup run: **2026-11-29 02:44**, OK.

### Newest backup per guest

| ID | Name | Newest backup | Size |
| --- | --- | --- | --- |
| 100 | homeassistant | 2026-11-29 02:30 | 6.2 GB |
| 101 | roon | 2026-11-29 02:31 | 6.5 GB |
| 102 | musicworker | 2026-11-29 02:33 | 48.9 GB |
| 103 | shelflights | 2026-11-29 02:42 | 0.2 GB |
| 104 | sabnzbd | 2026-11-29 02:42 | 0.3 GB |
| 105 | prowlarr | 2026-11-29 02:42 | 0.3 GB |
| 106 | radarr | 2026-11-29 02:43 | 0.4 GB |
| 107 | sonarr | 2026-11-29 02:43 | 0.3 GB |
| 108 | jellyfin | 2026-11-29 02:43 | 0.7 GB |
| 109 | recyclarr | 2026-11-29 02:43 | 0.4 GB |
| 110 | rhaus | 2026-11-29 02:43 | 0.8 GB |
| 111 | pihole-backup | never | 0 GB |

### Other backups

- Host config: 2026-11-29 02:15
- Pi-hole export (Sundays): 2026-11-29 02:15
- Home Assistant (its own daily backup): 10 h ago
- Backup disk: 984.5 GB used, 2681.9 GB free
