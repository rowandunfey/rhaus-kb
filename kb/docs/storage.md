# Storage and archive

The WD 4 TB is the P50's media disk. The photo archive has two verified copies on local drives and **no off-site copy**.
Authoritative plan: `OneDrive\Documents\HDD_Archive\Archive-Plan.md` on the Windows PC.

| Drive | Where | State |
| --- | --- | --- |
| Micron 2450 NVMe 512 GB | P50 | Proxmox boot + `local-lvm` (guest disks) |
| Samsung 950 PRO NVMe 512 GB | P50 | NTFS, not used by Proxmox |
| WD My Passport 4 TB | P50 `/dev/sdb` | ext4 label `server-data`, mounted at `/mnt/storage`; `/mnt/storage/data` bind-mounted into the media guests |
| SK hynix 2 TB NVMe, `D:\Archive` | Windows PC | Master photo archive: 36,669 files, 839.2 GB, verified 2026-11-27 |
| Samsung T7 Shield 2 TB | USB | Second archive copy `G:\Archive`, verified 2026-11-27. USB resets under heavy parallel reads |
| Samsung T7 2 TB | USB | 2026 Fuji / Capture One work, not in the archive yet |
| LaCie USB drive (guess) | P50, passed to Roon VM | Probably the music library |
| Old WD My Passport | | Failed. Destroy before disposal |
| SATA SSD 500 GB (Sabrent USB enclosure) | Windows PC, `E:` | Old Windows 10 system drive, 2015 to July 2017. 460 GB used, ~355 GB of it games. Old user profile not yet checked against the archive. Pool candidate once cleared |
| Samsung 990 PRO 4 TB | Windows PC, `C:` | Windows system drive, not part of the archive |

## Where this is heading

One deduplicated archive holding every unique file from every old drive, boot drives included, so it can be backed up whole. Each drive is inventoried, its keepers copied into both archive copies and verified, and only then cleared. Freed drives join a pool on the P50 with an SSD tier. Still to bring in: the Samsung 950 PRO's old Windows install, the 500 GB SATA SSD, and the LaCie (once Roon's music moves off it, it gets reformatted ext4).

Disk health and free space on the P50: [Server (live)](live/server.md).
