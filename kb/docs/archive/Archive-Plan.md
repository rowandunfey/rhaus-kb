# Photo & creative archive: plan

*Started 2026-11-26. This plan supersedes the earlier drive-consolidation notes for the WD.*

## Goal

Every photo, video and creative file from this era should live in **one date-ordered archive** that is accounted for, with **at least two copies on different drives**. Old drives can then be cleared and reused: the WD My Passport is going to a server.

## How it works

1. **The master archive lives on `D:\Archive`** (the laptop's 2 TB SK hynix NVMe). It's the one organized copy, laid out by year:
   ```
   D:\Archive\
     2011 … 2022\          one folder per year
       2016\2016 Bard S16 (Gilles Peress)\…     shoot/project folders: "YYYY[-MM[-DD]] Name",
       2016\2016-12-17 Mobius Scopecam\…        keeping each folder's internal structure
     Phone Photos\2012 … 2018\                  iPhone/iCloud photos and videos, by year
     Other\                                     catalogs, screenshots, music, old PC/Mac leftovers
     _Catalog\                                  the records below
   ```
2. **Each source drive is brought in the same way.** Connect it and I'll:
   - inventory it read-only
   - checksum it against everything already catalogued
   - report what's new and what's already safe
   - copy only the new keepers into the right year and project folders, verifying each file and keeping its dates
3. **`_Catalog` keeps the records:** every file's checksum, where it came from, and every drive it's known to exist on. Questions like "is everything from drive X safe?" can then be answered without guessing.
4. **A second copy** of `D:\Archive` goes on another drive. Candidates are the T7 (1.58 TB free) or the T7 Shield once it's merged. An off-site or cloud backup would add a third copy.
5. **A source drive is cleared only after** every keeper on it is on D: *and* on the second copy, checked by checksum. Each drive's wipe needs your OK.

## Rules so far

- **Excluded at your request:** Milan (all of it), the Refugees edit, the loose `FULL_MODEL_CORRECT_SIZE` SKPs.
- **Junk left out:** games and installers, app caches and previews (Lightroom previews, `.lrv`, `.thm`, Premiere caches), SketchUp autosaves and `.skb`/`.tmp` files, Mac/Windows system files, Capture One caches on the T7 Shield.
- **Same content in several places:** copied once. The preferred source is the most complete or curated folder.
- **Same name but different content** (for example, a later re-edit): both are kept, and the second gets ` (alt 2)` added.
- **Dates:** created/modified dates are preserved. Phone photos are sorted by file date.

## Drives

| Drive | Status |
|---|---|
| **D:\Archive** (SK hynix 2 TB) | Master copy: 331,949 files, 1,170.7 GB (732 GB free). 36,669 verified 2026-11-27; 860 from the Windows SATA SSD and 77,040 from AKIRA added 2026-11-28; 216,044 from the Silicon Power 2 TB drive added 2026-11-29; 1,336 from the P50's old Windows NVMe added 2026-11-30. All verified. |
| **T7 Shield `G:\Archive`** | Second copy, made 2026-11-27 (36,669 files re-read and matched the catalog). The SATA SSD's 860, AKIRA's 77,040 and the Silicon Power drive's 216,044 new files were copied and verified (last 2026-11-29); catalog files refreshed. **Only ~25 GB free now: the next drive needs a bigger second-copy target.** **Not on it yet:** the 1,336 files (29.9 GB) from the P50's old Windows NVMe, imported 2026-11-30. They are on D: and on the P50 copy. The list is in `data\p50-oldwin-nvme\pending-T7-second-copy.csv`. They'll go onto the T7 Shield once space is freed, or onto the 20 TB drive when it arrives. |
| WD My Passport 4 TB (serial WX51D38KU61U) | Every keeper is on both copies. **Wiped and reformatted 2026-11-27** with your OK: one GPT partition, ext4, label `server-data`, UUID e0f2c936-fc07-4a3e-a80c-37561345cd1a. Ready for the server. |
| T7 Shield 2 TB (G:, Mac HFS+) | Its own original folders are untouched, and their unique 189 GB is in the archive. Had USB resets during heavy parallel reads, so keep it to one job at a time. |
| New large drive (coming) | Intended to hold everything long term. |
| T7 2 TB (F:, exFAT) | 2026 Fuji/Capture One work, no overlap with the old drives. Not part of this archive (yet). Candidate for the second copy. |
| WD My Passport (old F:) | **Failed.** Don't reuse it. Destroy it before disposal. |
| Acronis images on the WD | NVMe 950 image: its unique files have been extracted (now in the archive). 850 EVO image (HFS+, 776 GB): not checked. You decided to let it go (2026-11-27). |
| SATA SSD 500 GB in Sabrent USB enclosure (E:; DB9876543214E is the adapter's serial, not the SSD's) | Connected 2026-11-28, inventoried read-only. Old Windows 10 system drive, used 2015 to July 2017 (VR PC era, before the NVMe 950). GPT: MSR, 465 GB NTFS (5 GB free), recovery. ~411 GB identified: ~355 GB games (Steam 239, Origin 72, Blizzard 34), Windows 20, hiberfil 24, programs/ProgramData 12. The remaining ~50 GB is `Users\Rowan Dunfey` (28,375 files), listed with admin rights 2026-11-28. Health: 7,836 power-on hours, 0 read errors. **Keepers to check: 1,427 files, 27.6 GB** (Canon 5D card dumps Nov–Dec 2015 → `2015\2015 DCIM card dump`; Woods Studio Shots 2016-09-11 DNGs; XR2016 Unity VR project; Epson Pro 4900 print files; webcam videos, Steam screenshots and loose docs → `Other\VR PC SATA SSD (2015-2017)`). By name and size, ~16 GB of those is already archived and ~12 GB looks new. **Left out:** games, app data, game saves, installers/drivers, public hi-res audio samples, iTunes-purchased movies/TV (10.7 GB). **Imported 2026-11-28** (`ssd-sabrent-import.ps1`): 860 new files (12.0 GB) copied and verified, 567 already in the archive by checksum, 0 failures. Both copies hold every keeper. **Ready to clear for the pool** (wipe needs your OK). |
| **AKIRA** Mac SSD 500 GB (HFS+, same Sabrent adapter) | Connected 2026-11-28. Old Mac system drive, ~2014–2017. User folder 396 GB (Pictures 284). Keepers: 240 GB already archived; **77,040 new files (59.6 GB) imported and verified on both copies 2026-11-28**, 0 failures: Junior Digital (Tim Davis) 35 GB into its week/edit folders, RD Scans day 2 Edged versions 9.5 GB, Desktop (Redesign SketchUp models) 8.7 GB, Apple Mail 7 GB, Downloads (Bleep WAV albums) 5 GB, iTunes 1.5 GB, catalogs 1 GB; 9 differing same-name files saved as "(alt 2)"; loose items under `Other\AKIRA Mac (2014-2017)`. Left out: caches, Lightroom previews, Maschine library, installers, Akira movie, SketchUp autosave, Refugees and Milan. **Wiped 2026-11-28 ~8:30 PM with your OK; now ext4 `fast3` in the P50 mergerfs pool.** (Samsung 850 EVO, serial S21HNXAG549296V.) |
| Silicon Power 2 TB USB HDD "2TB RD Backup Drive" (Mac HFS+) | Connected 2026-11-28. Old Mac backup drive, ~2014–2016, 982 GB used. Scanned all 2.3 M files; 326 GB already archived. **Imported 2026-11-29: 216,044 new files (230 GB), 0 failures, on both copies**: Freelance Work and Documents, home-folder backup (Downloads, Sets/Ableton projects, Traktor, Movies), Rebecca, Survivor Backups, CCC SafetyNet personal files, Dropbox, Mail, photo gap-fills (July 2014, 2014 phone photos), and the music you asked to keep (iTunes library, sample packs, DJ Tracks). Loose items under `Other\RD Backup Drive (2014-2016)`. Left out: apps/system/caches, iTunes movies/TV/apps, Windows 7 VM images, Maschine library, Refugees. Scripts: `drive-scan.ps1`, `drive-import.ps1`. **Ready to clear for the pool** (wipe needs your OK). |
| Samsung 950 PRO 512 GB, old Windows install, in the P50 (`nvme1n1`) | Scanned read-only 2026-11-30 (mounted ro at `/mnt/oldwin-ro`). 1,100 files (36 GB) already archived. **Imported 2026-11-30: 1,336 new files (29.9 GB), 0 failures.** That covers 335 Pentax raws (2016-17), which went into `2016\2016 Pentax (Tivoli, Etna)` and `2017\2017 Pentax (Tivoli, Etna)`. Everything else (Outbox and Desktop edits, the Utilities 7z/zip, a Dropbox mov, Premiere projects, loose Downloads media and PDFs, Switch Album and saves, iTunes library files, DexCom logs) went under `Other\P50 Windows NVMe (2016-2021)`. Every file was verified by SHA-256 on D: and on the P50 copy. 1,100 files were already archived. Left out: 95 GB of junk (Switch game contents, Hades, mod-manager data, AppData, installers) and about 1.2 GB of software. **Not on the T7 Shield yet** (see above). The NVMe was unmounted and left unchanged. Scripts: `oldwin-*`. See `p50-oldwin-nvme-report.md`. |
| Samsung 990 PRO 4 TB (C:, this PC) | System drive, 2.7 TB free. Not part of the archive. |
| Other drives from this era | To be connected one at a time. |
