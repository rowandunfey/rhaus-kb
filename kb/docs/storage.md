# Storage and archive

Every drive in the house, what it holds now, and where the photo archive is copied. The archive has three verified copies and no off-site copy yet.
{ .kb-lead }

!!! warning "Two gaps"
    - **No off-site copy** of the archive. Planned: Backblaze B2.
    - **The T7 Shield copy is missing 1,336 files** (29.9 GB, from the P50's old Windows NVMe). They are on D: and the P50 copy. The list is `data\p50-oldwin-nvme\pending-T7-second-copy.csv`. They go on once the T7 has room, or onto the 20 TB drive.

## Drives

Click a heading to sort. Type in the box to filter, for example `P50`, `pool` or `not wiped`.

| Drive | Size | Connected to | Used for now | In the archive? | Wiped? |
| --- | --- | --- | --- | --- | --- |
| Micron 2450 NVMe | 512 GB | P50, internal | Proxmox boot and `local-lvm` (guest disks) | Not needed | n/a |
| Samsung 950 PRO NVMe | 512 GB | P50, internal | Nothing. Old Windows install, not mounted | Yes, but not on the T7 Shield yet | No |
| WD My Passport | 4 TB | P50, USB | Pool hard-drive tier (`/mnt/slow`), backups, P50 archive copy | Not needed | No |
| LaCie Porsche Mobile | 2 TB | P50, USB-A | Pool hard-drive tier `slow2` | Yes (music moved to the pool) | Yes |
| AKIRA, Samsung 850 EVO SSD | 500 GB | P50, Thunderbolt/USB-C (Sabrent enclosure) | Pool SSD tier `fast3` | Yes | Yes |
| SK hynix NVMe, `D:` | 2 TB | Windows PC | Archive master copy `D:\Archive` | Is the archive | No |
| Samsung T7 Shield | 2 TB | Windows PC, USB | Archive second copy `G:\Archive` | Is the archive | No |
| Samsung T7 | 2 TB | Windows PC, USB | 2026 Fuji and Capture One work | Not yet | No |
| Old Windows SATA SSD (serial S21HNXAG549614M) | 500 GB | P50, internal SATA bay (since 2026-12-08) | Nothing yet. Still NTFS; planned pool branch `fast1` | Yes | No |
| Silicon Power USB HDD "2TB RD Backup Drive", `E:` | 2 TB | Windows PC, USB | Nothing. Ready to clear for the pool | Yes | No |
| Samsung 990 PRO, `C:` | 4 TB | Windows PC, internal | Windows system drive | Not part of the archive | n/a |
| Old WD My Passport | | Nowhere | Failed. Destroy before disposal | | No |

??? info "Drive details: serials, contents, quirks"
    | Drive | Details |
    | --- | --- |
    | Samsung 950 PRO NVMe | Serial S2GMNXAH301687F. NTFS, 319 GB used. Its 1,336 unique files (29.9 GB, mostly 335 Pentax raws from 2016-17) are on D: and the P50 copy, checked by SHA-256 on both. Wiped 2026-12-06 with Rowan's OK; now SABnzbd's download disk (not on the T7 at the time). See the [report](archive/p50-oldwin-nvme-report.md) |
    | WD My Passport 4 TB | ext4 label `server-data`, mounted by UUID at `/mnt/storage` (the `sdX` letter changes between boots). Its data folder is the hard-drive half of the pool. Backups are at `/mnt/storage/backup`, outside the pool |
    | LaCie Porsche Mobile | Seagate ST2000LM007, serial WDZ4J7DZ. ext4 at `/mnt/disks/slow2`. Its music was copied to the pool and verified before the wipe |
    | AKIRA | Old Mac system drive, about 2014 to 2017. 77,040 unique files (59.6 GB) archived, then formatted ext4 `fast3` |
    | SK hynix `D:` | 732 GB free |
    | T7 Shield | 24.6 GB free: too small for the next drive's additions. USB resets under heavy parallel reads |
    | Old Windows SATA SSD | Windows 10 system drive, 2015 to July 2017. 460 GB used, about 355 GB of it games. 860 unique files (12 GB) archived |
    | Silicon Power | Mac HFS+, old Mac backup drive, about 2014 to 2016, 982 GB used. 216,044 unique files (230 GB, including the music) archived |

Disk health and free space on the P50 are on [Server (live)](live/server.md). How the P50 drives combine into one pool is on [Storage pool design](storage-pool.md).

## Archive copies

| Copy | Where | Files | Size | Last verified | In step with D:? |
| --- | --- | --- | --- | --- | --- |
| Master | `D:\Archive`, Windows PC | 331,949 | 1,170.7 GB | 2026-11-30 | Is the master |
| Second | `G:\Archive`, T7 Shield | | | 2026-11-29 | No: missing the 1,336 old-NVMe files |
| Third | P50 `/mnt/slow/archive` (on disk `/mnt/storage/data/archive`, hard-drive tier) | 331,974 | 1,259,767,867,286 bytes | 2026-11-30, SHA-256 of every file read from disk | Yes |
| Off-site | None yet | | | | |

The P50 copy's verify found 2 files hit by the P50 RAM fault (one flipped bit each). Both were re-copied and re-checked. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30).

Where the plan and records live:

- **Plan:** `C:\Users\rowan\Documents\HDD_Archive\Archive-Plan.md` on the Windows PC (RD-G16) is the master. Copies here: [Archive plan](archive/Archive-Plan.md), [Drive consolidation plan](archive/Drive-Consolidation-Plan.md).
- **Scripts:** `archive-scripts/` in this repo.
- **Records** (manifests, hashes, logs): the `data\` folder in `HDD_Archive`, copied to the P50 at `/mnt/storage/backup/hdd-archive-records/`.

## Refreshing the P50 archive copy

Run on RD-G16 after the archive changes (a new drive imported, the catalog updated). Both scripts are in `C:\Users\rowan\Documents\HDD_Archive` and run in WSL, keeping the PC awake.

1. `archive-to-p50.ps1` rsyncs `D:\Archive` to the P50. It is resumable and sends only new or changed files. Log: `data\p50-copy\copy.log`.
2. `archive-verify-p50.ps1` drops the P50 page cache, SHA-256s every file on the P50 from disk (unit `rhaus-archive-hash`, about 5 hours for 1.2 TB) and compares with `_Catalog/files.csv`. Results: `data\p50-copy\verify.log` and `verify-mismatches.txt`. It never re-copies. Fix any mismatch by hand and re-check that file.

Mac file names with characters Windows forbids (`" : * ? < > |`) show as stand-in characters on D: and as the real character on the P50. The compare script maps them, so they are not mismatches.

## Where this is heading

One deduplicated archive with every unique file from every old drive, boot drives included, so it can be backed up whole. For each drive: inventory it, copy its keepers into both archive copies, verify, and only then clear it. Freed drives join the P50's pool, which has an SSD tier.

## History

??? abstract "Drives archived, oldest first. Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | Before 2026-11-28 | WD 4 TB and the T7 Shield's original files archived. |
    | 2026-11-28 | Old Windows SATA SSD archived (860 files). AKIRA archived (77,040 files), wiped, and added to the pool as `fast3`. |
    | 2026-11-29 | Silicon Power archived (216,044 files). T7 Shield verified in step with D:. |
    | 2026-11-30 | Samsung 950 PRO's old Windows install archived (1,336 files, D: and P50 only). Archive now 331,949 files, 1,170.7 GB. |
    | 2026-11-30 | Third copy on the P50 made and verified; 2 bit-flipped files re-copied. |
    | 2026-11-30 | LaCie's music moved to the pool; LaCie wiped and added as `slow2`. |
