# External drive consolidation plan

*Analysis date: 2026-11-25. Nothing on either drive was changed. All work was read-only.*

## What's there today

| Drive | Used | Files | What it is |
|---|---|---|---|
| **E:** My Passport (4 TB) | 2,199 GB | 50,997 | Two Acronis disk images (1.1 TB), plus `2TB Mac-Format`, a copy of an old Mac-formatted 2 TB drive (~1.1 TB) |
| **F:** My Passport (4 TB) | 247 GB | 6,479 | `VR_Rig_1_Backup`, the user folders of the old VR PC (Desktop, Documents, Pictures…), plus WD's bundled software |

**Combined total once duplicates are removed: about 1,980 GB.** Of that, 1,100 GB is the two disk images. Roughly 100 GB is junk. That leaves **about 0.8 TB of real content worth keeping.**

### Breakdown (both drives, before dedupe)

| Category | Size | Proposed |
|---|---|---|
| Acronis `.tib` disk images (old NVMe 950 + 850 EVO 2TB, July 2018) | 1,102.6 GB | **Delete**: see Decision 1 |
| Photos, video, PSD/TIF edits, scans, 3D/SketchUp, photogrammetry | 1,238.1 GB | **Keep** (after dedupe, ~0.8 TB) |
| SketchUp autosaves, `.skb` backups, `.tmp` files | 62.9 GB | Delete |
| Steam + Battle.net game installs | 20.5 GB | Delete |
| App caches (Premiere cache, Lightroom previews, GoPro `.lrv` proxies, `.thm`) | 12.4 GB | Delete |
| Installers / drivers / WD bundled software | 3.8 GB | Delete |
| Game saves & captures | 3.0 GB | Delete |
| Old Lightroom catalog backups (keep newest catalog only) | 2.8 GB | Delete |
| Mac/Windows metadata (`.DS_Store`, `.Spotlight-V100`, `.fseventsd`, `$WINDOWS.~TMP`, shortcuts…) | ~0 GB | Delete |

## Duplicates found

There are 6,537 groups of files that share a name and size, and they add up to about 465 GB of redundant copies. I content-checked 40 of the largest groups by hashing samples, and all 40 were identical. Two other groups had the same name and size but **different contents**: an edited TIF and a Lightroom catalog. So the final deletion step must verify every file with a full hash, not just name and size.

The biggest ones:

| Duplicate | Size | Status |
|---|---|---|
| `2TB Mac-Format\S1 Backup 5_13_16` vs `S1 Backup 5/13/16`* | 216 GB | **100% contained** in the other, so it can be deleted outright |
| `Gilles\*` and `Bookmaking\*` vs `S1 Backup 5/13/16\Photography\…` | ~58 GB redundant | Partial overlap: Gilles has 34 GB and Bookmaking 5 GB that exist **only** there |
| `MILAN_Various` thumbnail folders (5 near-identical copies) + `MILAN_DIAGRAMS` vs `Milan_Diagrams_Flat` | ~40 GB | File-level dedupe |
| GoPro footage: `E:\…\103GOPRO` vs `F:\…\Pictures\102GOPRO` + `103GOPRO` | ~88 GB | All of F's copies are already on E |
| `_Refugees_Europe_Greece_edit_1` vs `Refugees_Europe_Greece_edit_1`* | 2.6 GB | 100% identical |
| SketchUp model chain (`FULL_MODEL_CORRECT_SIZE*`, `Redesign_Model_1608xx`, 4–6 GB each) | ~60 GB | Keep the latest `.skp` of each model and drop the intermediate versions and backups |
| Phantom drone dump vs F's `etna scan`/`pix4d 60lyme` | ~3 GB | File-level dedupe |

\* These folder names contain hidden Mac-specific characters (U+F022, which is how a Mac `/` shows up on NTFS). They look normal in Explorer, but many Windows tools choke on them. They'll be renamed during the reorganization.

## What's unique to each drive

- **F: has about 154 GB that isn't on E:.** About 130 GB of that is worth keeping: drone dumps (Rhinebeck), photogrammetry scans (27 Lyme, Etna, DMS, pix4d projects), the porch and bathroom panoramas, `bec 171230`, the JPG/JPGround2 export sets, the WoodsStudio and Redesign SketchUp models, two GoPro clips in Documents, and a handful of PDFs. The rest is junk (Witcher video, installers, SketchUp backups).
- **E: holds everything else**, including all the photography coursework (Bard, Gilles Peress, Tim Davis), the Milan project, Film Work, hyperlapses, the Mac's `Pictures` folder (iPhone dumps, scans, Lightroom), and the GoPro/Phantom/Apollo/Spark drone material.

## Recommended plan

**Consolidate onto E:.** About 85% of the keepers are already there. Reorganizing within one drive is an instant rename, while copying between drives is slow. The only data that has to cross drives is the roughly 130 GB of F-only keepers.

### Proposed layout on E:

```
E:\Archive\
  Photography (Bard coursework, Bookmaking, Gilles, Tim Davis, scans, prints)
  Milan Project\
  Drone & Action Cam\   (GoPro, Phantom, Apollo, Spark, DJI clips)
  Film Work\            (hyperlapses, Etna, Queechee, Osmo…)
  Photogrammetry & Panoramas\   (pix4d, Lyme/Etna/DMS scans, panos, Reality Capture)
  SketchUp Models\      (final version of each model only)
  Phone Photos\         (iPhone Pictures, Pre-Montreal dump)
  Lightroom\            (newest catalog only)
  Misc Documents\
```

### Revised execution order (replaces the phases below)

The 850 EVO image is HFS+, and neither Acronis's mount nor MacDrive can read it inside the image. So it gets **restored onto F:**, which turns F: into a real HFS+ disk that the Mac reads natively. F: can only be erased once everything it holds is safely on E:, which fixes the order:

| # | Where | What | Changes anything? |
|---|---|---|---|
| A | Windows | Full SHA-256 check that every F: file is either byte-identical on E: or on the "copy to E:" list | No, read-only |
| B | Windows | Copy F:-only keepers (~130 GB) and the NVMe image's personal files (~140 GB, via G:) into `E:\Archive\_Staging`, then hash-verify every copy | Writes to E: only (new folder) |
| C | Windows | Acronis: restore the 850 EVO image onto F: | **Erases F:**, which is safe only after A and B pass |
| D | **Mac** | Plug in F: (now HFS+) and E: (the Mac reads NTFS read-only). Inventory F:, compare it to E:, and produce the list of files that exist only on F: | No, read-only |
| E | Mac or Windows | Copy those unique files into `E:\Archive\_Staging` and verify them. The Mac can't write to NTFS natively, so this happens either on Windows through MacDrive reading the physical disk, or on the Mac if an NTFS driver is available | Writes to E: only |
| F | Windows | Reorganize `E:\Archive`, then delete verified duplicates, junk and both `.tib` images, and empty the Recycle Bins | **Deletes**, against a final manifest you approve |
| G | Windows | Erase F: and mirror `E:\Archive` onto it as the second copy | **Erases F:** |

### Original execution phases (superseded by the table above)

1. **Verify:** do a full SHA-256 hash of every file proposed for deletion and of its kept twin. Write a manifest. Only exact byte-for-byte matches get deleted. Anything that doesn't match is kept and flagged for you.
2. **Copy F → E:** use robocopy for only the F-unique keepers (~130 GB, roughly 30–60 min over USB), then verify each copied file by hash.
3. **Reorganize E:** move folders into `E:\Archive\…`, which is instant on the same drive. Rename the folders with hidden Mac characters.
4. **Delete:** remove the verified duplicates, junk, the old `S1 Backup 5_13_16`, and today's partial `From 4tb WD Passport` folder, then empty both Recycle Bins. The `.tib` images go too if you choose that in Decision 1.
5. **F: deal with it per Decision 2.**

**Result:** E: goes from 2.2 TB used to **about 0.8 TB**, all in one place.

## UPDATE 2: F: has failed (2026-11-25, evening)

- **F: is physically failing.** Bad sectors are spread across the disk and multiplying. The first error came about 4½ minutes after it was plugged in today (4:08 PM), before any scanning. **Treat it as dead:** don't reformat or reuse it, and physically destroy it before disposal, because it still holds readable personal data.
- **Its unique content (~118 GB) isn't needed.** You confirmed you have all of it elsewhere: the VR-PC drone footage, photogrammetry scans, panoramas and 2016 SketchUp models. The rescue was stopped.
- **Left on E: by the attempt (safe to delete):** `E:\Archive\_Staging\From F\` (141 partially recovered files) and `F_raw_first300GB.img` plus `F_raw_badmap.txt` (a 1.3 GB partial raw image). Total 1.8 GB.
- **Windows settings changed during the rescue, all restored:** automatic drive letters back on, new disks set to come online again, disk timeout back to 60 s, F:'s drive-letter mapping put back (backup at `MountedDevices_backup.reg`). F:'s disk is still marked **offline** on this PC on purpose, so it won't mount or start the retry storm if it's ever plugged in here again.
- **Knock-on effects for the plan:** F: can't be the HFS+ restore target or the mirror. Next steps: **check E:'s health** (same model and year, and now the only copy) and **get a new drive** to use as both the HFS+ restore target and the mirror.

### E: health check (2026-11-25, 10:34 PM)
Windows reports E: as Healthy. Its own counters: **0 read errors** (total, corrected and uncorrected), **43 power-on hours**, 172 start/stop cycles, 523 head load/unload cycles, 26 °C. The slowest read on record was ~17 s, probably spin-up from sleep. All day, under heavy reading, it logged **no bad-block or retry errors**. The only events were a few USB "controller error" hiccups, which look like the bridge reacting to disk queries. Remapped and pending sector counts can't be seen through Windows; smartmontools (`smartctl`) would show them if ever needed.

## UPDATE: inside the disk images (checked 2026-11-25)

**The NVMe 950 image (mounted as G:, Windows, July 2018) is NOT redundant.** The old user folder `G:\Users\Rowan Dunfey` holds about **140 GB of personal files that are on neither E: nor F:**. I read it with an admin listing that only reads.

| Unique to the image | Size |
|---|---|
| `Documents\MILAN_DIAGRAMS_ALL`: revised 3D files, SketchUp image files, flat diagrams | 44.5 GB |
| `Documents\DCIM`: GoPro 100/101/102 (2016) | 35.7 GB |
| `Pictures\iCloud Photos`: ~6,400 phone photos and videos, 2014–2018 | 25.3 GB |
| `Pictures\100EOS5D`: Canon 5D RAW files (2016) | 18.6 GB |
| `Pictures\Mobius Scopecam 161217` | 10.3 GB |
| Lightroom (mostly previews), GoPro Stills, NASA Photo Archive, iTunes music, misc. | ~6 GB |
| Windows updates, installers, game files: junk | ~14 GB |

Outside the user folder there's nothing personal: Windows, programs, Fallout mods and Dexcom logs.

**Revised:** copy those ~140 GB out of the image into `E:\Archive` *before* deleting the `.tib`. This can be done as an E:→E: copy through the mount, so no transfer between drives is needed.

**The 850 EVO 2TB image is HFS+ (Mac), so Windows can't mount it.** This is still unverified. Its likely match is `E:\2TB Mac-Format`, a volume-root copy taken the day after the image (it even contains Mac and Windows volume metadata). The NVMe image just showed that "probably redundant" isn't safe to assume, though.

## Decisions for you

1. **The two Acronis disk images (1.1 TB).** These are full images of the old VR PC's NVMe system drive (taken 2018-07-10) and an 850 EVO 2TB (taken 2018-07-12). The evidence says they're redundant. The `2TB Mac-Format` folder was created the day after the 2 TB image was taken. F's VR-rig user-folder backup is from 2018-08-31, later than the NVMe image. However, I can't look inside a `.tib` without Acronis software, so I can't *prove* nothing unique is in them.
   - *Recommended:* delete them. They're 2018 images of hardware you no longer own.
   - *Cautious:* first mount them with an Acronis trial and compare their file lists against the inventory. That would take an hour or two.
2. **What to do with F: afterwards.** Once consolidated, all ~0.8 TB of keepers would exist on **one aging 2018 drive**. Some of it can't be replaced, like the photography coursework and the Milan project.
   - *Recommended:* wipe F: and mirror `E:\Archive` onto it, so you have two copies. This is the one slow transfer worth doing, and it can run overnight.
   - *Alternative:* wipe F: and reuse it, accepting that only one copy exists. A cloud backup is another option. A `.bzvol` folder on E: shows it was once backed up by Backblaze, but Backblaze isn't installed on this PC.

## Notes

- **Activity on the drives today.** Between 4:02 and 4:10 PM today, your Windows account started a `From 4tb WD Passport` folder on E:. It holds only 4 files (6.6 MB, all also on F:). A folder of the same name was sent to F:'s Recycle Bin. This looks like an early manual attempt that was stopped. I left it untouched.
- **Supporting data**, in this session's `data` folder: full file inventories `inv_E.tsv` and `inv_F.tsv`, and `namedupes.csv`, which lists every duplicate group.
