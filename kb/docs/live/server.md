# Server (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-12-09 21:15 EST**. Edits here are overwritten; put notes in the other pages.

**P50** runs Proxmox VE 9.3.1 (kernel 7.0.14-30-pve), up 1d 0h. RAM 24.4 GB of 62.6 GB used, CPU 3%, load 0.66 0.61 0.51. 13 guests, 13 running.


## Needs attention

Nothing right now.

The same list is on the dashboard's Needs attention tile, updated every 15 minutes. Thresholds are at the top of `scripts/status.py`.

## Guests

| ID | Name | Type | Status | IP | Cores | RAM | Disk | Uptime | On boot | Startup |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | running | 192.168.4.15 | 4 | 8.0 GB | 32.0 GB | 1d 0h | yes |  |
| 101 | roon | VM | running | 192.168.4.20 | 4 | 8.0 GB | 96.0 GB | 1d 0h | yes | order=1,up=60 |
| 102 | musicworker | VM | running | 192.168.4.21 | 2 | 4.0 GB | 64.0 GB | 1d 0h | yes | order=2 |
| 103 | shelflights | LXC | running | 192.168.4.51 (static) | 1 | 0.2 GB | 1.9 GB | 1d 0h | yes |  |
| 104 | sabnzbd | LXC | running | 192.168.4.39 | 2 | 4.0 GB | 4.8 GB | 1d 0h | yes |  |
| 105 | prowlarr | LXC | running | 192.168.4.27 | 2 | 1.0 GB | 3.9 GB | 1d 0h | yes |  |
| 106 | radarr | LXC | running | 192.168.4.29 | 2 | 1.0 GB | 3.9 GB | 1d 0h | yes |  |
| 107 | sonarr | LXC | running | 192.168.4.38 | 2 | 1.0 GB | 3.9 GB | 1d 0h | yes |  |
| 108 | jellyfin | LXC | running | 192.168.4.40 | 2 | 2.0 GB | 15.6 GB | 1d 0h | yes |  |
| 109 | recyclarr | LXC | running | 192.168.4.41 | 1 | 0.5 GB | 1.9 GB | 1d 0h | yes |  |
| 110 | rhaus | LXC | running | 192.168.4.42 | 1 | 1.0 GB | 7.8 GB | 1d 0h | yes | order=9,up=10 |
| 111 | pihole-backup | LXC | running | 192.168.4.49 (static) | 1 | 0.5 GB | 3.9 GB | 1d 0h | yes | order=1 |
| 112 | lidarr | LXC | running | 192.168.4.59 (static) | 2 | 1.0 GB | 5.8 GB | 1d 0h | yes |  |

## Storage

| Storage | Type | Used | Total | Use |
| --- | --- | --- | --- | --- |
| backup | dir | 2722.5 GB | 3666.4 GB | 74% |
| local | dir | 26.4 GB | 93.9 GB | 28% |
| local-lvm | lvmthin | 95.3 GB | 347.9 GB | 27% |

## Storage pool

| Branch | Path | Used | Free | Use |
| --- | --- | --- | --- | --- |
| Pool (all branches) | /mnt/pool | 4516.1 GB | 20986.1 GB | 18% |
| Hard-drive tier | /mnt/slow | 3971.9 GB | 20147.2 GB | 17% |
| SSD tier `fast1` | /mnt/disks/fast1 | 143.0 GB | 314.3 GB | 32% |
| SSD tier `fast3` | /mnt/disks/fast3 | 111.7 GB | 345.6 GB | 25% |

Mover last run: **2026-12-09 05:27**, OK. moved 18 files from /mnt/disks/scratch/pool;    now 62% used; moved 18 files from /mnt/disks/fast1/pool;    now 32% used; moved 22 files from /mnt/disks/fast3/pool;    now 25% used

SABnzbd `usenet/incomplete`: **0 GB**.

## Disks

| Device | Model | Size | Type | SMART | Wear |
| --- | --- | --- | --- | --- | --- |
| /dev/nvme0n1 | Micron 2450 NVMe 512GB | 476.9 GB | nvme | PASSED | 3% used |
| /dev/nvme1n1 | Samsung SSD 950 PRO 512GB | 476.9 GB | nvme | PASSED | 1% used |
| /dev/sda | Samsung_SSD_850_EVO_500GB | 465.8 GB | ssd | PASSED | 1% used |
| /dev/sdb | Samsung_SSD_850_EVO_500GB | 465.8 GB | hdd | PASSED |  |
| /dev/sdc | ST2000LM007-1R8174 | 1863.0 GB | hdd | PASSED |  |
| /dev/sdd | WDC_WD40NMZW-11GX6S1 | 3726.0 GB | hdd | PASSED |  |
| /dev/sde | WDC_WD200EDGZ-11CNKA0 | 18627.0 GB | hdd | PASSED |  |

## Backups

| Job | Schedule | Storage | Guests | Enabled |
| --- | --- | --- | --- | --- |
| nightly-guests | 02:30 | backup | all | yes |

Last backup run: **2026-12-09 03:25**, OK.

### Newest backup per guest

| ID | Name | Newest backup | Size |
| --- | --- | --- | --- |
| 100 | homeassistant | 2026-12-09 02:30 | 7.0 GB |
| 101 | roon | 2026-12-09 02:32 | 7.8 GB |
| 102 | musicworker | 2026-12-09 02:41 | 28.2 GB |
| 103 | shelflights | 2026-12-09 03:17 | 0.2 GB |
| 104 | sabnzbd | 2026-12-09 03:17 | 0.3 GB |
| 105 | prowlarr | 2026-12-09 03:17 | 0.3 GB |
| 106 | radarr | 2026-12-09 03:18 | 0.4 GB |
| 107 | sonarr | 2026-12-09 03:18 | 0.4 GB |
| 108 | jellyfin | 2026-12-09 03:19 | 1.1 GB |
| 109 | recyclarr | 2026-12-09 03:21 | 0.4 GB |
| 110 | rhaus | 2026-12-09 03:21 | 1.0 GB |
| 111 | pihole-backup | 2026-12-09 03:22 | 0.4 GB |
| 112 | lidarr | 2026-12-09 03:23 | 2.1 GB |

### Other backups

- Host config: 2026-12-09 02:15
- Pi-hole export (Sundays): 2026-12-06 02:15
- Home Assistant (its own daily backup): 19 h ago
- Backup disk: 2722.5 GB used, 943.9 GB free

### Offsite backup

Status: **idle**. Last good run: Wed 09 Dec 7:39 AM, 1.20 TB stored. Box used: 1.20 / 4 TB (30%). Speed (7-run average): 4.0 MB/s over 2 runs. Snapshots: 4. Setup and how to manage it: [Offsite copy](../backup-rebuild.md#offsite-copy).

#### Offsite backup runs

Last 30 runs, newest first. Plan all is a run of the nightly script (dumps and files together); Backrest runs are listed per plan. Uploaded is after compression for script runs and before compression for Backrest runs.

| Started | Plan | Duration | Uploaded | Avg speed | Files new or changed | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-08 21:14 | all | 10h 25m | 41.5 GB | 1.2 MB/s | 332220 | ok |
| 2026-12-06 21:59 | all | 46h 31m | 1072.7 GB | 6.9 MB/s | ? | ok |
