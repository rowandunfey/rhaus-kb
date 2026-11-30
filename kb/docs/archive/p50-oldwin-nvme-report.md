# P50 second NVMe (old Windows install): report

*2026-11-30. Phase 1 was read-only discovery. Phase 2 (the import) is done; see the end.*

## The drive

- **Samsung SSD 950 PRO 512 GB** (serial S2GMNXAH301687F), `/dev/nvme1n1` in the P50. The Proxmox boot disk is the Micron 2450 (`nvme0n1`), which was not touched.
- Partitions: WinRE (1 GB NTFS), EFI (260 MB), MSR (16 MB), **Windows (474.7 GB NTFS, 319 GB used)**, recovery (981 MB).
- Mounted **read-only** at `/mnt/oldwin-ro` (`ntfs3`, `ro,noatime`). It mounted cleanly with no dirty-volume warning. `hiberfil.sys` (26 GB) is present, dated 2026-11-08, so the last Windows shutdown was a hibernate or fast startup. The read-only mount is unaffected. **It is still mounted read-only.**
- Health: SMART PASSED, 1% wear, 9,720 power-on hours, 0 media/integrity errors. 0 read errors across all 165.9 GB hashed.
- This is very likely the same "NVMe 950" whose Acronis image was mined earlier. That explains why 1,100 files are already in the archive. The live drive has more on it than that image did.

## Inventory (319 GB used)

| Area | GB |
|---|---|
| `Users` (only `rowan` has content) | 162.8 |
| Windows | 42.7 |
| hiberfil + pagefile + swapfile | 35.9 |
| Program Files + (x86) | 28.4 |
| ProgramData | 11.0 |
| Games (Nexus Mod Manager) | 8.7 |
| System Volume Information | 3.1 |
| NVIDIA, DRIVERS, Intel, Boot, etc. | 1.7 |

`Users\rowan`: Documents 73.1 (of which Nintendo 53.9, Epic Games 11.6, Outbox 5.9), Pictures 47.9 (Pentax 1610-1709 30.0, DCIM 17.7), AppData 20.0, Downloads 12.5, Desktop 8.7 (`else`), Dropbox 0.5.

## Hash comparison

The manifest has 696,431 files, all classified. Every file outside the OS and program junk was SHA-256'd on the P50: 165.9 GB. The hashes were then checked against `D:\Archive\_Catalog\files.csv` (330,613 files).

| Result | Files | GB |
|---|---|---|
| Left out: Windows, programs, ProgramData, system folders | 593,341 | 102.6 |
| Left out: hiberfil, pagefile, swapfile, root system files | 8 | 37.7 |
| Left out: AppData\Local and LocalLow (caches) | 32,082 | 13.9 |
| **Already in the archive** (by checksum) | **1,100** | **36.0** |
| Duplicates within the new set (counted once) | 11,148 | 1.3 |
| **New, unique: likely junk** | **54,196** | **95.4** |
| **New, unique: candidate personal** | **4,360** | **33.3** |
| Empty files | 109 | 0 |

The 1,100 files already in the archive cover DCIM (all 275), Pentax 139 of 474, Desktop\else 56, Outbox 4 and the NASA Photo Archive 562. Their archive locations are mainly the 2016 Bard S16 digital weeks, 2017-08-18 chloe, the 2017 panos, 2018-10-24 Germantown, 2018-10-01 Phantom Tivoli and 2017 Pentax (Tivoli, Etna).

### Likely personal: the real keeper set is about 1,341 files, 32.1 GB

About 1.2 GB of the 33.3 GB is software that landed in the "personal" bucket (Cinebench, vpt8, driver/BIOS zips, game settings, Public profile bits). Once that is set aside, this is what remains:

| Folder | Files | GB | What it is |
|---|---|---|---|
| Pictures\Pentax 1610-1709 | 335 | 22.24 | Pentax raws Oct 2016 to Sep 2017: 324 DNG, 10 CR2, 1 CTG. **None of these names exist in the archive.** Biggest folders: 106_0129 (8.5 GB), 107_0205 (3.2), 113_0805 (2.7), 105_1110 (1.4), 108_0305 (1.1) |
| Documents\Outbox | 13 | 3.77 | Finished edits: large TIF/PSD (Rhinebeck, White River, CT River, Sam Richard school portrait, IMGP edits, DSCF4885) |
| Desktop\else | 228 | 3.62 | DJI drone TIF/PSD edits, plus "New Folder With Items" (222 files, 0.9 GB): 100 of these share names with `2017\2017-08 AWD iPad Photos` but have different content, so they would become "(alt 2)" files |
| Documents\Utilities | 2 | 1.04 | `foundatwoods.7z` (0.84 GB, 2018) and `Shore_Large Prints.zip` (0.2 GB, 2017) |
| Dropbox\bec hehe | 1 | 0.50 | `IMG_7183.mov` |
| Documents\Adobe\Premiere Pro | 59 | 0.32 | `portal.prproj`, `Untitled.prproj`, auto-saves, DJI clips, `rd_float.mp4` |
| Downloads (loose personal) | 52 | 0.41 | `IMG_6423.MOV`, `IMG_1890.JPG`, PDFs (LZX Andor manual, ROBBINS 8-20), Black Panther album, Tommy Wright III zip |
| Documents\Nintendo (Album + save) | 193 | 0.13 | Switch screenshots and saves |
| Music\iTunes | 409 | 0.03 | Library files |
| Tilt Brush, Video Installation, Google Earth VR, Lightroom, DexCom uploader logs | ~47 | 0.03 | Small items |

By type, the candidate personal set is mostly photos: 998 files, 29.3 GB. By modified year: 2017 19.1 GB, 2018 9.8 GB, 2016 3.5 GB.

### Likely junk: 95.4 GB (I'd leave it out, as with the earlier drives)

| Reason | Files | GB |
|---|---|---|
| Nintendo Switch SD `Contents` (installed games, `.nca`) | 82 | 56.4 |
| Game data: Epic Games/Hades 12.1, Games/Nexus Mod Manager 9.0, Getting Over It, Sonic Utopia, Cultist Simulator | 19,489 | 23.9 |
| AppData\Roaming (5.2 GB is the Bridge CC 2018 cache; also Zoom, Discord, Leonflix) | 27,054 | 6.8 |
| Installers, drivers, exe/msi/dll in Downloads | 2,962 | 4.5 |
| Raspbian images | 2 | 2.7 |
| OctaneBench / Cinebench | 20 | 0.7 |
| Game saves and config, tools (Scrapebox, Kon-Boot), node_modules, temp | ~4,580 | 0.4 |

## Space

| Target | Free now | Fits about 32 GB of keepers? |
|---|---|---|
| D: (master, SK hynix) | 762.6 GB | Yes |
| **T7 Shield G: (second copy)** | **24.6 GB** | **No.** About 7.5 GB short. The Pentax raws alone (22.2 GB) would leave about 2 GB. |
| P50 `/mnt/slow` (mergerfs, holds `/mnt/slow/archive`) | 3.0 TB | Yes |
| T7 F: | not connected | |

## Anything odd

- `hiberfil.sys` is present (last session 2026-11-08), so Windows was hibernated or fast-started. The read-only mount is fine. Just don't boot that Windows and expect files changed on Linux to show up.
- SMART shows 1,475 error-log entries but 0 media errors. These are typically benign admin-command log entries on the 950 PRO.
- 100 files in `Desktop\else\New Folder With Items` have the same names as `2017-08 AWD iPad Photos` but different content (likely re-exports). Following the rule, these would be kept as "(alt 2)".
- 11,148 files (1.3 GB) appear more than once within the new set and would be copied once.

## Phase 2: decisions needed

1. **Second copy:** the T7 Shield can't take the full set. Options: (a) put the about 32 GB on D: plus the P50 archive copy now, and add it to the next second-copy drive later; (b) copy only the Pentax raws to the T7 Shield (leaving about 2 GB free); (c) free space on the T7 Shield first.
2. **Confirm the keeper list:** Pentax raws, Outbox, Desktop\else, the Utilities 7z and zip, the Dropbox mov, Premiere projects, loose Downloads media and PDFs, Switch Album and saves, iTunes library files. Optional extras: the Black Panther album and the Tommy Wright zip (music), DexCom logs.
3. **Placement idea:** Pentax folders into `2016\` / `2017\` beside `2017 Pentax (Tivoli, Etna)`. Everything else under `Other\P50 Windows NVMe (2016-2021)`.

## Files

- Manifest: `data\p50-oldwin-nvme\oldwin-nvme-manifest.tsv` (class, sha256, size, mtime, path). Also on the P50 at `/root/oldwin-nvme-manifest.tsv`.
- New unique files: `data\p50-oldwin-nvme\new-unique.tsv` (junk reason, type, size, mtime, sha256, path).
- Full tables: `data\p50-oldwin-nvme\summary.txt`.
- Scripts: `oldwin-manifest-p50.py` (runs on the P50, read-only), `oldwin-compare-p50.py`.

## Phase 2: import (2026-11-30)

You chose to put the files on D: and the P50 now, and on the T7 later.

- **Keepers: 1,336 files, 32.09 GB (29.89 GiB).** The phase 1 estimate was 1,341; five more loose Downloads items turned out to be software and were left out: `vorpX_websetup`, `h2testw`, `steam_appid.txt`, an `.msrcIncident` file and a JSON file.
- **Placement:**
  - 38 Pentax raws went to `2016\2016 Pentax (Tivoli, Etna)\<card folder>` and 297 to `2017\2017 Pentax (Tivoli, Etna)\<card folder>`.
  - The other 1,001 files went to `Other\P50 Windows NVMe (2016-2021)\<path under Users\rowan>` (and `DexCom\...`).
  - No names collided, so no "(alt N)" renames were needed. The 100 "New Folder With Items" files that share names with `2017-08 AWD iPad Photos` sit in their own folder under `Other\`.
- **Copy to D::** rsync from the P50 (`oldwin-pull-to-d.sh`, `--ignore-existing`) through a symlink tree that points into the read-only mount. Modified dates kept; creation dates set from the NTFS source.
- **Verify on D::** `oldwin-import-verify.ps1` re-read every file. **1,336 / 1,336 matched** the SHA-256 taken from the NVMe, with 0 problems.
- **Catalog:** 1,336 rows were added to `files.csv`, which now holds **331,949 files, 1,170.7 GB**. 70,913 rows were added to `known-copies.csv` (every user-content file on the drive: copied, duplicate or left out). The pre-import catalog files are backed up as `*_before_oldwin_<time>.csv`.
- **P50 copy:** D:\Archive was synced to `/mnt/storage/data/archive` (`/mnt/slow/archive`) with `archive-to-p50.sh`. The sync's own check passed: 331,974 files and 1,259,767,867,286 bytes on both sides, with nothing left to send. The new files were then re-hashed from the WD after a page-cache drop (`oldwin-verify-p50.sh`): **1,336 / 1,336 matched**, with 0 problems. The `data\` records copy at `/mnt/storage/backup/hdd-archive-records/data` was refreshed as well.
- **T7 Shield:** not written. **The 1,336 files are not on the T7 yet.** The list is in `data\p50-oldwin-nvme\pending-T7-second-copy.csv`, waiting for freed T7 space or the 20 TB drive.
- **NVMe:** unmounted; nothing on it was changed.
