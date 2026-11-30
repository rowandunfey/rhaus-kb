# Storage and archive

The WD 4 TB is the P50's media disk. The photo archive has two verified copies on local drives and **no off-site copy**.
Authoritative plan: `C:\Users\rowan\Documents\HDD_Archive\Archive-Plan.md` on the Windows PC (RD-G16). Copies: [Archive plan](archive/Archive-Plan.md), [Drive consolidation plan](archive/Drive-Consolidation-Plan.md); scripts in `archive-scripts/` in this repo; the `data\` records (manifests, hashes, logs) on the P50 at `/mnt/storage/backup/hdd-archive-records/`.

| Drive | Where | State |
| --- | --- | --- |
| Micron 2450 NVMe 512 GB | P50 | Proxmox boot + `local-lvm` (guest disks) |
| Samsung 950 PRO NVMe 512 GB | P50 | NTFS, not used by Proxmox |
| WD My Passport 4 TB | P50 `/dev/sdb` | ext4 label `server-data`, mounted at `/mnt/storage`. Its data folder is the hard-drive half of the storage pool (`/mnt/slow`). Backups sit at `/mnt/storage/backup`, outside the pool |
| SK hynix 2 TB NVMe, `D:\Archive` | Windows PC | Master archive: 330,613 files, 1,140.8 GB, verified (Silicon Power 2 TB backup drive added 2026-11-29). 763 GB free |
| Samsung T7 Shield 2 TB | USB | Second archive copy `G:\Archive`, verified, in step with D: as of 2026-11-29. **Only 24.6 GB free** (2026-11-29): too small for the next drive's additions. USB resets under heavy parallel reads |
| Samsung T7 2 TB | USB | 2026 Fuji / Capture One work, not in the archive yet |
| LaCie Porsche Mobile 2 TB (USB 059f:1070) | P50, passed to Roon VM 101, not mounted | Was Roon's music library (exFAT "EversoloHDD"). Copied to the pool's `media/music` and checksum-verified 2026-11-30; Roon now reads the pool. **Copied, not yet wiped.** Wipe only with Rowan's OK; then it joins the pool as `disk2` |
| Old WD My Passport | | Failed. Destroy before disposal |
| SATA SSD 500 GB (Sabrent USB enclosure) | Windows PC, `E:` | Old Windows 10 system drive, 2015 to July 2017. 460 GB used, ~355 GB of it games. Its unique files (860, 12 GB) are in both archive copies since 2026-11-28. Ready to clear for the pool |
| AKIRA, Mac SATA SSD 500 GB (Samsung 850 EVO) | P50, USB (Sabrent adapter) | Old Mac system drive, ~2014–2017. Its unique files (77,040, 59.6 GB) are in both archive copies since 2026-11-28. Then wiped and formatted ext4 `fast3`: the pool's SSD tier since 2026-11-28 |
| Silicon Power 2 TB USB HDD "2TB RD Backup Drive" (Mac HFS+) | Windows PC, `E:` | Old Mac backup drive, ~2014–2016, 982 GB used. Its unique files (216,044 files, 230 GB, including the music) are in both archive copies since 2026-11-29. Ready to clear for the pool |
| Samsung 990 PRO 4 TB | Windows PC, `C:` | Windows system drive, not part of the archive |

## Where this is heading

One deduplicated archive holding every unique file from every old drive, boot drives included, so it can be backed up whole. Each drive is inventoried, its keepers copied into both archive copies and verified, and only then cleared. Freed drives join a pool on the P50 with an SSD tier. Done: WD 4 TB, T7 Shield originals, both 500 GB SATA SSDs (Windows and AKIRA), the Silicon Power 2 TB backup drive. Still to bring in: the Samsung 950 PRO's old Windows install and the LaCie (once Roon's music moves off it, it gets reformatted ext4).

Disk health and free space on the P50: [Server (live)](live/server.md).

P50 storage pool (mergerfs with an SSD landing tier, live since 2026-11-28; SnapRAID later): [Storage pool design](storage-pool.md).
