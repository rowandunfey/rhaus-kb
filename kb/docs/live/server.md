# Server (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-12-12 05:33 EST**. Edits here are overwritten; put notes in the other pages.

**P50** runs Proxmox VE ? (kernel 7.0.14-30-pve), up 3d 8h. RAM 24.0 GB of 62.6 GB used, CPU 60%, load 16.73 16.49 15.63. 14 guests, 14 running.


## Needs attention

- **SSD tier fast1 is 87% full**: the mover brings it to 60% at 5 AM

The same list is on the dashboard's Needs attention tile, updated every 15 minutes. Thresholds are at the top of `scripts/status.py`.

## Guests

| ID | Name | Type | Status | IP | Cores | RAM | Disk | Uptime | On boot | Startup |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | running | 192.168.4.15 | 4 | 8.0 GB | 32.0 GB | 3d 8h | yes |  |
| 101 | roon | VM | running | 192.168.4.20 | 4 | 8.0 GB | 96.0 GB | 3d 8h | yes | order=1,up=60 |
| 102 | musicworker | VM | running | 192.168.4.21 | 2 | 4.0 GB | 64.0 GB | 3d 8h | yes | order=2 |
| 103 | shelflights | LXC | running | 192.168.4.51 (static) | 1 | 0.2 GB | 1.9 GB | 3d 8h | yes |  |
| 104 | sabnzbd | LXC | running | 192.168.4.39 | 2 | 4.0 GB | 4.8 GB | 3d 8h | yes |  |
| 105 | prowlarr | LXC | running | 192.168.4.27 | 2 | 1.0 GB | 3.9 GB | 3d 8h | yes |  |
| 106 | radarr | LXC | running | 192.168.4.29 | 2 | 1.0 GB | 3.9 GB | 3d 8h | yes |  |
| 107 | sonarr | LXC | running | 192.168.4.38 | 2 | 1.0 GB | 3.9 GB | 3d 8h | yes |  |
| 108 | jellyfin | LXC | running | 192.168.4.40 | 2 | 2.0 GB | 15.6 GB | 3d 8h | yes |  |
| 109 | recyclarr | LXC | running | 192.168.4.41 | 1 | 0.5 GB | 1.9 GB | 3d 8h | yes |  |
| 110 | rhaus | LXC | running | 192.168.4.42 | 1 | 1.0 GB | 7.8 GB | 3d 8h | yes | order=9,up=10 |
| 111 | pihole-backup | LXC | running | 192.168.4.49 (static) | 1 | 0.5 GB | 3.9 GB | 3d 8h | yes | order=1 |
| 112 | lidarr | LXC | running | 192.168.4.59 (static) | 2 | 1.0 GB | 5.8 GB | 3d 8h | yes |  |
| 113 | immich | LXC | running | 192.168.4.100 (static) | 4 | 8.0 GB | 46.9 GB | 8h | yes |  |

## Storage

| Storage | Type | Used | Total | Use |
| --- | --- | --- | --- | --- |
| local | dir | 26.4 GB | 93.9 GB | 28% |
| backup | dir | 2737.4 GB | 3666.4 GB | 75% |
| local-lvm | lvmthin | 112.2 GB | 347.9 GB | 32% |

## Storage pool

| Branch | Path | Used | Free | Use |
| --- | --- | --- | --- | --- |
| Pool (all branches) | /mnt/pool | 5477.0 GB | 19567.9 GB | 22% |
| Hard-drive tier | /mnt/slow | 4871.7 GB | 19247.4 GB | 21% |
| SSD tier `fast1` | /mnt/disks/fast1 | 394.3 GB | 63.1 GB | 87% |
| SSD tier `fast3` | /mnt/disks/fast3 | 282.3 GB | 175.1 GB | 62% |

The mover has not run on its timer yet.

SABnzbd `usenet/incomplete`: **0 GB**.

## Disks

| Device | Model | Size | Type | SMART | Wear |
| --- | --- | --- | --- | --- | --- |
| /dev/nvme0n1 | Micron 2450 NVMe 512GB | 476.9 GB | nvme | PASSED | 3% used |
| /dev/nvme1n1 | Samsung SSD 950 PRO 512GB | 476.9 GB | nvme | PASSED | 1% used |
| /dev/sda | Samsung_SSD_850_EVO_500GB | 465.8 GB | ssd | PASSED | 1% used |
| /dev/sdc | ST2000LM007-1R8174 | 1863.0 GB | hdd | PASSED |  |
| /dev/sdd | WDC_WD40NMZW-11GX6S1 | 3726.0 GB | hdd | PASSED |  |
| /dev/sde | WDC_WD200EDGZ-11CNKA0 | 18627.0 GB | hdd | PASSED |  |

## Backups

| Job | Schedule | Storage | Guests | Enabled |
| --- | --- | --- | --- | --- |
| nightly-guests | 02:30 | backup | all | yes |

Last backup run: **2026-12-12 02:48**, OK.

### Other backups

- Host config: 2026-12-12 02:15
- Pi-hole export (Sundays): 2026-12-06 02:15
- Home Assistant (its own daily backup): 4 h ago
- Backup disk: 2737.4 GB used, 929.0 GB free

### Offsite backup

Status: **uploading (Backrest)**. Last good run: Fri 11 Dec 5:50 AM, 1.30 TB stored. Box used: 1.30 / 4 TB (33%). Speed (7-run average): 5.0 MB/s over 4 uploads. Snapshots: 8. Setup and how to manage it: [Offsite copy](../backup-rebuild.md#offsite-copy).

#### Offsite backup runs

Last 30 runs, newest first. Plan all is a run of the nightly script (dumps and files together); Backrest runs are listed per plan. Uploaded is after compression for script runs and before compression for Backrest runs.

| Started | Plan | Duration | Uploaded | Avg speed | Files new or changed | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-11 05:48 | files | 0h 01m | 0.0 GB | 0.3 MB/s | 63 | ok |
| 2026-12-11 03:00 | dumps | 2h 48m | 49.1 GB | 5.2 MB/s | 39 | ok |
| 2026-12-10 05:11 | files | 0h 01m | 0.1 GB | 0.7 MB/s | 119 | ok |
| 2026-12-10 03:00 | dumps | 2h 11m | 49.6 GB | 6.8 MB/s | 39 | ok |
| 2026-12-08 21:14 | all | 10h 25m | 41.5 GB | 1.2 MB/s | 332220 | ok |
| 2026-12-06 21:59 | all | 46h 31m | 1072.7 GB | 6.9 MB/s | ? | ok |
