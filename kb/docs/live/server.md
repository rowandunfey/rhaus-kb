# Server (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-11-28 19:20 EST**. Edits here are overwritten; put notes in the other pages.

**P50** runs Proxmox VE 9.3.1 (kernel 7.0.14-30-pve), up 21h. RAM 23.3 GB of 62.6 GB used, CPU 10%, load 5.87 5.11 4.81. 11 guests, 11 running.


## Guests

| ID | Name | Type | Status | IP | Cores | RAM | Disk | Uptime | On boot | Startup |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 100 | homeassistant | VM | running | 192.168.4.15 | 4 | 8.0 GB | 32.0 GB | 21h | yes |  |
| 101 | roon | VM | running | 192.168.4.20 | 4 | 8.0 GB | 96.0 GB | 21h | yes | order=1,up=60 |
| 102 | musicworker | VM | running | 192.168.4.21 | 2 | 4.0 GB | 64.0 GB | 0h | yes | order=2 |
| 103 | shelflights | LXC | running | 192.168.4.51 (static) | 1 | 0.2 GB | 1.9 GB | 21h | yes |  |
| 104 | sabnzbd | LXC | running | 192.168.4.39 | 2 | 2.0 GB | 4.8 GB | 21h | yes |  |
| 105 | prowlarr | LXC | running | 192.168.4.27 | 2 | 1.0 GB | 3.9 GB | 20h | yes |  |
| 106 | radarr | LXC | running | 192.168.4.29 | 2 | 1.0 GB | 3.9 GB | 20h | yes |  |
| 107 | sonarr | LXC | running | 192.168.4.38 | 2 | 1.0 GB | 3.9 GB | 8h | yes |  |
| 108 | jellyfin | LXC | running | 192.168.4.40 | 2 | 2.0 GB | 15.6 GB | 8h | yes |  |
| 109 | recyclarr | LXC | running | 192.168.4.41 | 1 | 0.5 GB | 1.9 GB | 6h | yes |  |
| 110 | rhaus | LXC | running | 192.168.4.42 | 1 | 1.0 GB | 7.8 GB | 5h | yes | order=9,up=10 |

## Storage

| Storage | Type | Used | Total | Use |
| --- | --- | --- | --- | --- |
| backup | dir | 503.2 GB | 3666.4 GB | 14% |
| local-lvm | lvmthin | 104.9 GB | 347.9 GB | 30% |
| local | dir | 25.6 GB | 93.9 GB | 27% |

## Disks

| Device | Model | Size | Type | SMART | Wear |
| --- | --- | --- | --- | --- | --- |
| /dev/nvme0n1 | Micron 2450 NVMe 512GB | 476.9 GB | nvme | PASSED | 3% used |
| /dev/nvme1n1 | Samsung SSD 950 PRO 512GB | 476.9 GB | nvme | PASSED | 1% used |
| /dev/sdb | WDC_WD40NMZW-11GX6S1 | 3726.0 GB | hdd | PASSED |  |

## Backups

| Job | Schedule | Storage | Guests | Enabled |
| --- | --- | --- | --- | --- |
| nightly-guests | 02:30 | backup | all | yes |
