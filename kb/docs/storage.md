# Storage and archive

The WD 4 TB is the P50's media disk. The photo archive has three verified copies (D:, the T7 Shield, and the P50) and **no off-site copy** yet. Exception: the 1,336 files from the old Windows NVMe (2026-11-30) are on D: and the P50 only, **not on the T7 Shield yet**.
Authoritative plan: `C:\Users\rowan\Documents\HDD_Archive\Archive-Plan.md` on the Windows PC (RD-G16). Copies: [Archive plan](archive/Archive-Plan.md), [Drive consolidation plan](archive/Drive-Consolidation-Plan.md); scripts in `archive-scripts/` in this repo; the `data\` records (manifests, hashes, logs) on the P50 at `/mnt/storage/backup/hdd-archive-records/`.

| Drive | Where | State |
| --- | --- | --- |
| Micron 2450 NVMe 512 GB | P50 | Proxmox boot + `local-lvm` (guest disks) |
| Samsung 950 PRO NVMe 512 GB (serial S2GMNXAH301687F) | P50 | Old Windows install (NTFS, 319 GB used), not used by Proxmox, not mounted. Its unique files (1,336, 29.9 GB: mostly 335 Pentax raws from 2016-17) are on D: and the P50 copy since 2026-11-30, checked by SHA-256 on both; **not yet on the T7 Shield**. Left unchanged. See the [report](archive/p50-oldwin-nvme-report.md) |
| WD My Passport 4 TB | P50, USB (mounted by UUID; the `sdX` letter changes between boots) | ext4 label `server-data`, mounted at `/mnt/storage`. Its data folder is the hard-drive half of the storage pool (`/mnt/slow`). Backups sit at `/mnt/storage/backup`, outside the pool |
| SK hynix 2 TB NVMe, `D:\Archive` | Windows PC | Master archive: 331,949 files, 1,170.7 GB, verified (the P50's old Windows NVMe added 2026-11-30). 732 GB free |
| Samsung T7 Shield 2 TB | USB | Second archive copy `G:\Archive`, verified, in step with D: as of 2026-11-29. **Only 24.6 GB free**: too small for the next drive's additions. **Missing the 1,336 files (29.9 GB) from the old Windows NVMe.** The list is in `data\p50-oldwin-nvme\pending-T7-second-copy.csv`. They go on once T7 space is freed, or onto the 20 TB drive. USB resets under heavy parallel reads |
| P50 WD 4 TB, `/mnt/slow/archive` (on disk: `/mnt/storage/data/archive`) | P50 | Third archive copy: 331,974 files, 1,259,767,867,286 bytes, in step with `D:\Archive` as of 2026-11-30 (old Windows NVMe added; its 1,336 new files re-hashed from disk and matched). **Verified 2026-11-30 by SHA-256 of every file read from the disk (page cache dropped) against `_Catalog/files.csv`.** 2 files had been hit by the P50 RAM fault (single flipped bit, see changelog) and were re-copied and re-checked. On the hard-drive tier, outside the SSD landing tier. See [Refreshing the P50 archive copy](#refreshing-the-p50-archive-copy) |
| Samsung T7 2 TB | USB | 2026 Fuji / Capture One work, not in the archive yet |
| LaCie Porsche Mobile 2 TB (Seagate ST2000LM007, serial WDZ4J7DZ) | P50, USB | Pool hard-drive branch `slow2` since 2026-11-30 (ext4, `/mnt/disks/slow2`). It used to hold Roon's music, which was copied to the pool and verified before the wipe |
| Old WD My Passport | | Failed. Destroy before disposal |
| SATA SSD 500 GB (Sabrent USB enclosure) | Windows PC, `E:` | Old Windows 10 system drive, 2015 to July 2017. 460 GB used, ~355 GB of it games. Its unique files (860, 12 GB) are in both archive copies since 2026-11-28. Ready to clear for the pool |
| AKIRA, Mac SATA SSD 500 GB (Samsung 850 EVO) | P50, USB (Sabrent adapter) | Old Mac system drive, ~2014–2017. Its unique files (77,040, 59.6 GB) are in both archive copies since 2026-11-28. Then wiped and formatted ext4 `fast3`: the pool's SSD tier since 2026-11-28 |
| Silicon Power 2 TB USB HDD "2TB RD Backup Drive" (Mac HFS+) | Windows PC, `E:` | Old Mac backup drive, ~2014–2016, 982 GB used. Its unique files (216,044 files, 230 GB, including the music) are in both archive copies since 2026-11-29. Ready to clear for the pool |
| Samsung 990 PRO 4 TB | Windows PC, `C:` | Windows system drive, not part of the archive |

## Refreshing the P50 archive copy

Run on RD-G16 after the archive changes (new drive imported, catalog updated). Both scripts are in
`C:\Users\rowan\Documents\HDD_Archive` (copies in `archive-scripts/` in this repo) and run in WSL, keeping the PC awake.

1. `archive-to-p50.ps1`: rsync `D:\Archive` to the P50 (resumable; sends only new or changed files). Log: `data\p50-copy\copy.log`.
2. `archive-verify-p50.ps1`: drops the P50 page cache, SHA-256s every file on the P50 from disk (unit `rhaus-archive-hash`,
   about 5 hours for 1.2 TB), and compares with `_Catalog/files.csv`. Result in `data\p50-copy\verify.log` and
   `verify-mismatches.txt`. It never re-copies; fix any mismatch by hand and re-check that file.

Mac file names with characters Windows forbids (`" : * ? < > |`) show as stand-in characters on D: and as the real character on
the P50; the compare script maps them, so they are not mismatches.

## Where this is heading

One deduplicated archive holding every unique file from every old drive, boot drives included, so it can be backed up whole. Each drive is inventoried, its keepers copied into both archive copies and verified, and only then cleared. Freed drives join a pool on the P50 with an SSD tier. Done: WD 4 TB, T7 Shield originals, both 500 GB SATA SSDs (Windows and AKIRA), the Silicon Power 2 TB backup drive, the LaCie (music moved to the pool, now `slow2`), and the Samsung 950 PRO's old Windows install (2026-11-30; second copy on the T7 still pending).

Disk health and free space on the P50: [Server (live)](live/server.md).

P50 storage pool (mergerfs with an SSD landing tier, live since 2026-11-28; SnapRAID later): [Storage pool design](storage-pool.md).
