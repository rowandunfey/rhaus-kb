# Server (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-12-07 09:29 EST**. Edits here are overwritten; put notes in the other pages.

**P50** runs Proxmox VE 9.3.1 (kernel 7.0.14-30-pve), up 6d 22h. RAM 23.4 GB of 62.6 GB used, CPU 8%, load 1.37 1.38 1.24. 13 guests, 13 running.


## Needs attention

- **Failed service on p50**: rhaus-offsite-backfill.service

The same list is on the dashboard's Needs attention tile, updated every 15 minutes. Thresholds are at the top of `scripts/status.py`.

## Guests

| ID | Name | Type | Status | IP | Cores | RAM | Disk | Uptime | On boot | Startup |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | running | 192.168.4.15 | 4 | 8.0 GB | 32.0 GB | 6d 22h | yes |  |
| 101 | roon | VM | running | 192.168.4.20 | 4 | 8.0 GB | 96.0 GB | 6d 12h | yes | order=1,up=60 |
| 102 | musicworker | VM | running | 192.168.4.21 | 2 | 4.0 GB | 64.0 GB | 6d 12h | yes | order=2 |
| 103 | shelflights | LXC | running | 192.168.4.51 (static) | 1 | 0.2 GB | 1.9 GB | 6d 22h | yes |  |
| 104 | sabnzbd | LXC | running | 192.168.4.39 | 2 | 4.0 GB | 4.8 GB | 1d 12h | yes |  |
| 105 | prowlarr | LXC | running | 192.168.4.27 | 2 | 1.0 GB | 3.9 GB | 6d 22h | yes |  |
| 106 | radarr | LXC | running | 192.168.4.29 | 2 | 1.0 GB | 3.9 GB | 6d 12h | yes |  |
| 107 | sonarr | LXC | running | 192.168.4.38 | 2 | 1.0 GB | 3.9 GB | 6d 12h | yes |  |
| 108 | jellyfin | LXC | running | 192.168.4.40 | 2 | 2.0 GB | 15.6 GB | 6d 12h | yes |  |
| 109 | recyclarr | LXC | running | 192.168.4.41 | 1 | 0.5 GB | 1.9 GB | 6d 22h | yes |  |
| 110 | rhaus | LXC | running | 192.168.4.42 | 1 | 1.0 GB | 7.8 GB | 6d 22h | yes | order=9,up=10 |
| 111 | pihole-backup | LXC | running | 192.168.4.49 (static) | 1 | 0.5 GB | 3.9 GB | 6d 22h | yes | order=1 |
| 112 | lidarr | LXC | running | 192.168.4.59 (static) | 2 | 1.0 GB | 5.8 GB | 6d 12h | yes |  |

## Storage

| Storage | Type | Used | Total | Use |
| --- | --- | --- | --- | --- |
| local | dir | 26.2 GB | 93.9 GB | 28% |
| local-lvm | lvmthin | 82.0 GB | 347.9 GB | 24% |
| backup | dir | 2716.0 GB | 3666.4 GB | 74% |

## Storage pool

| Branch | Path | Used | Free | Use |
| --- | --- | --- | --- | --- |
| Pool (all branches) | /mnt/pool | 3719.2 GB | 21325.7 GB | 15% |
| Hard-drive tier | /mnt/slow | 3568.3 GB | 20550.9 GB | 15% |
| SSD tier `fast3` | /mnt/disks/fast3 | 133.4 GB | 324.0 GB | 30% |

Mover last run: **2026-12-07 05:01**, OK.    now 4% used; moved 278 files from /mnt/disks/fast3/pool;    now 30% used

SABnzbd `usenet/incomplete`: **0 GB**.

## Disks

| Device | Model | Size | Type | SMART | Wear |
| --- | --- | --- | --- | --- | --- |
| /dev/nvme0n1 | Micron 2450 NVMe 512GB | 476.9 GB | nvme | PASSED | 3% used |
| /dev/nvme1n1 | Samsung SSD 950 PRO 512GB | 476.9 GB | nvme | PASSED | 1% used |
| /dev/sda | Samsung_SSD_850_EVO_500GB | 465.8 GB | hdd | PASSED |  |
| /dev/sdb | ST2000LM007-1R8174 | 1863.0 GB | hdd | PASSED |  |
| /dev/sdc | WDC_WD40NMZW-11GX6S1 | 3726.0 GB | hdd | PASSED |  |
| /dev/sdd | WDC_WD200EDGZ-11CNKA0 | 18627.0 GB | hdd | PASSED |  |

## Backups

| Job | Schedule | Storage | Guests | Enabled |
| --- | --- | --- | --- | --- |
| nightly-guests | 02:30 | backup | all | yes |

Last backup run: **2026-12-07 02:39**, OK.

### Newest backup per guest

| ID | Name | Newest backup | Size |
| --- | --- | --- | --- |
| 100 | homeassistant | 2026-12-07 02:30 | 7.0 GB |
| 101 | roon | 2026-12-07 02:31 | 7.4 GB |
| 102 | musicworker | 2026-12-07 02:33 | 16.9 GB |
| 103 | shelflights | 2026-12-07 02:36 | 0.2 GB |
| 104 | sabnzbd | 2026-12-07 02:37 | 0.3 GB |
| 105 | prowlarr | 2026-12-07 02:37 | 0.3 GB |
| 106 | radarr | 2026-12-07 02:37 | 0.4 GB |
| 107 | sonarr | 2026-12-07 02:37 | 0.4 GB |
| 108 | jellyfin | 2026-12-07 02:37 | 0.9 GB |
| 109 | recyclarr | 2026-12-07 02:38 | 0.4 GB |
| 110 | rhaus | 2026-12-07 02:38 | 1.0 GB |
| 111 | pihole-backup | 2026-12-07 02:38 | 0.4 GB |
| 112 | lidarr | 2026-12-07 02:38 | 2.0 GB |

### Other backups

- Host config: 2026-12-07 02:15
- Pi-hole export (Sundays): 2026-12-06 02:15
- Home Assistant (its own daily backup): 7 h ago
- Backup disk: 2716.0 GB used, 950.4 GB free

### Offsite backup

Status: **uploading**. Last good run: never. Box used: after the first run (of 4 TB). Speed (7-run average): after the first run. Snapshots: ?. Setup and how to manage it: [Offsite copy](../backup-rebuild.md#offsite-copy).

Running now: 18.9% of files: 238.8 GB / 1.27 TB, 6.4 MB/s, 35h 38m left.

No finished runs yet. The table of runs appears after the first one.
