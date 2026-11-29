# Storage pool design (P50)

!!! note "Status: design only, nothing built yet"
    Written 2026-11-28. No drive has been wiped and no config changed for this. Every wipe, format and config change below needs Rowan's OK at the time, and a drive is only wiped once [Storage and archive](storage.md) marks it as archived.

## The short version

- **One pool path, `/mnt/pool`, built with mergerfs.** Guests keep seeing it as `/data`, so Radarr, Sonarr, SABnzbd and Jellyfin need no path changes.
- **SSDs are a landing tier inside the pool.** New files (downloads, unpacks, fresh imports) are written to an SSD first. A nightly mover shifts anything older than a few days onto the hard drives.
- **SnapRAID comes later.** It only pays off once there are three hard drives, because its parity drive must be at least as big as the biggest data drive. Until then the pool is plain JBOD: lose a drive and you lose only what was on it.
- **The SSDs go inside the P50, not on USB.** The P50 has an empty 2.5-inch SATA bay (its SATA controller shows two empty ports), and the Samsung 950 PRO is already an internal NVMe. That removes the "one SSD at a time over USB" limit for the SSD tier.
- **Backups stay off the pool.** vzdump keeps writing straight to the WD at `/mnt/storage/backup`, outside mergerfs, the mover and SnapRAID. The real fix for backups is the planned Backblaze B2 copy.

## What I checked (2026-11-28)

| Item | Finding |
| --- | --- |
| WD My Passport 4 TB (`sdb`, WD40NMZW) | ext4 `server-data` at `/mnt/storage`. 458 GB used: media 154 GB (movies 116, TV 38), `usenet/incomplete` **240 GB**, backups 65 GB. SMART clean, 86 power-on hours. It is an SMR drive with the USB port built onto its circuit board, so it can't be moved into an enclosure: it stays on USB for life. |
| LaCie "Porsche Mobile" | Passed through whole to the Roon VM (101), so its size and contents aren't visible from the host. Size still to confirm. |
| USB | One USB 3.0 controller (5 Gbps) shared by every USB port. The WD and LaCie are both on it now. |
| SATA | Intel AHCI controller with two ports (`ata1`, `ata2`), both empty. One of them feeds the 2.5-inch bay. |
| Thunderbolt 3 | The P50 has one TB3/USB-C port on its own controller. A good port for the future enclosure, because it doesn't share the 5 Gbps USB bus. |
| Micron 2450 NVMe (boot, `local-lvm`) | 348 GB thin pool, about 30% used. Guest disks have plenty of room, so no SSD needs to go to guest disks yet. |
| Samsung 950 PRO 512 GB NVMe | Internal, still holds the old Windows install. Not wiped until it's archived. |
| Packages | Debian has `mergerfs` 2.40.2 and `snapraid` 12.4, so nothing needs building from source. |

!!! warning "240 GB stuck in `usenet/incomplete`"
    More than half of the WD's used space is SABnzbd's incomplete folder, and only 2 GB is in `complete`. That's probably failed or abandoned jobs. It's worth a cleanup before sizing an SSD for downloads (separate task, not done here).

## Drive roles

| Drive | Size | Final role | Connection | When |
| --- | --- | --- | --- | --- |
| Micron 2450 NVMe | 512 GB | Proxmox boot + guest disks (unchanged) | internal M.2 | now |
| 500 GB SATA SSD (ex-Windows, Sabrent) | 500 GB | `fast1`: SSD landing tier | internal 2.5-inch bay (USB as a stopgap) | Phase 1 |
| Samsung 950 PRO NVMe | 512 GB | `fast2`: SSD landing tier | internal M.2 | Phase 2, after its Windows install is archived |
| 500 GB SATA SSD "AKIRA" (Mac) | 500 GB | `fast3`: SSD landing tier | enclosure | Phase 2, once archived and the enclosure arrives |
| WD My Passport | 4 TB | `disk1`: hard-drive tier, also holds vzdump backups (outside the pool) | USB 3.0 (can't be enclosed) | now |
| LaCie Porsche Mobile | to confirm | `disk2`: hard-drive tier, after Roon's music moves off | USB, or its bare drive in the enclosure | Phase 3 |
| New large drive | to confirm | `disk3`, or SnapRAID parity | enclosure | Phase 3 |

Rowan's plan (2026-11-28): both 500 GB Samsungs go in the pool, in the enclosure eventually. Only one can be connected until the enclosure arrives, so Phase 1 uses one over USB (or in the internal bay), and the second joins with the enclosure.

## Layout

```
/mnt/disks/fast1/pool   500 GB SATA SSD  ┐
/mnt/disks/fast2/pool   950 PRO NVMe     ├─ /mnt/pool       (mergerfs "cache" pool: SSDs first, create=ff)
/mnt/slow ──────────────────────────────┘
   └─ /mnt/storage/data  WD 4 TB       ┐
      /mnt/disks/disk2/data  LaCie       ├─ /mnt/slow   (mergerfs "slow" pool: HDDs only, create=mfs)
      /mnt/disks/disk3/data  new drive   ┘

/mnt/storage/backup   vzdump + host config backups, directly on the WD, not in any pool
```

This is the standard mergerfs tiered-cache setup: two pools.

- **`/mnt/slow`** holds only the hard drives, with the `mfs` (most free space) create policy so new files spread across them. The mover writes here.
- **`/mnt/pool`** is the SSDs followed by `/mnt/slow`, with `category.create=ff` (first found) and `minfreespace=100G`. A new file lands on the first SSD with 100 GB free. When the SSDs are full it falls through to the hard drives, so a big download never fails for lack of SSD space.
- Guests bind-mount `/mnt/pool` as `/data`, the same path they use today. Inside it the folders stay as they are: `media/movies`, `media/tv`, `usenet/incomplete`, `usenet/complete`, and later `music`.
- A Radarr or Sonarr import is a rename on the same SSD, so it's instant. SABnzbd is the only download client, and its imports are moves, so hardlinks don't matter here.

Mount options (for `/etc/fstab`, to be finalised at build time):

```
/mnt/storage/data:/mnt/disks/disk2/data  /mnt/slow  fuse.mergerfs  cache.files=off,category.create=mfs,moveonenospc=true,dropcacheonclose=true,fsname=slow,nofail  0 0
/mnt/disks/fast1/pool:/mnt/disks/fast2/pool:/mnt/slow  /mnt/pool  fuse.mergerfs  cache.files=off,category.create=ff,minfreespace=100G,moveonenospc=true,dropcacheonclose=true,fsname=pool,nofail,x-systemd.requires-mounts-for=/mnt/storage  0 0
```

Branches point at a subfolder (`.../pool`, `.../data`) that only exists when the drive is mounted. The empty mount-point folders are made immutable (`chattr +i`). That way, if a USB drive drops off, writes fail cleanly instead of quietly filling the Proxmox root disk.

## The mover

A small script on the host, run by a systemd timer at 05:00, after the backups (02:15 to about 03:00) and the KB refresh (04:00):

1. For each SSD branch, find files under `media/` and `usenet/complete/` not modified for 3 days.
2. `rsync --remove-source-files -aH` them to the same relative path under `/mnt/slow`. This works on the branches directly, not through `/mnt/pool`.
3. If an SSD is still over 75% full, move the oldest remaining files too, until it's under 60%.
4. Never touch `usenet/incomplete/` (it stays on the SSD), and skip files that are open (Jellyfin playing, SABnzbd writing).
5. Log to the journal, and add a line to the KB's live server page.

Because `/mnt/pool` shows the union of all branches, a file's path never changes when it moves. Jellyfin, Radarr and Sonarr don't notice.

## SnapRAID (Phase 3)

SnapRAID adds one-drive-failure recovery and bit-rot checks for the hard drives. Its parity drive must be **at least as big as the biggest data drive**, and it's only worth it with two or more data drives. The plan:

- The parity drive is the biggest hard drive. If the new drive is, say, 12 TB and the others are 4 TB and smaller, then either the new drive is parity (usable space = WD + LaCie), or a second big drive is bought later so one can be data and one parity. Buying the new drives as a matched pair is the cleanest option.
- Only the hard drives are covered. SSD-tier files are new and still on their way, and the mover makes them protected the next night.
- `exclude /backup/`. Backups change every night, which makes SnapRAID's job harder, and they get their own off-site copy.
- Content files go on the SSDs and on each data drive.
- A nightly `snapraid sync` at 06:00, after the mover, with a guard that aborts if more than ~500 files were deleted since the last sync (protects against syncing a mistake). Weekly `scrub -p 8` so every block is checked roughly every 3 months. Results go to the KB.
- The SMR WD is fine as a data drive. It's a poor choice for parity, so it shouldn't be the parity drive.

What's protected: movies, TV and music (all replaceable, but slow to replace), plus the archive copy if Rowan wants one here (below).

## Where existing data fits

| Data | Plan |
| --- | --- |
| Movies, TV (`/data/media`) | In the pool. Lands on SSD, moves to the hard drives. No backup, as decided (re-downloadable). |
| SABnzbd (`/data/usenet`) | `incomplete` always on SSD, `complete` on SSD until imported. Clean up the 240 GB of stuck incompletes first. |
| vzdump + host config backups | Stay at `/mnt/storage/backup` on the WD, outside the pool. Off-site copy via Backblaze B2 (planned). |
| Roon music (now on the LaCie) | Moves into `/mnt/pool/music`. Roon (VM 101) then reads it from an SMB share served by the host or a small Samba LXC, instead of a USB passthrough. slskd and Album Scout write into the same folder. The LaCie is then wiped and joins as `disk2`. This is the separate Roon music thread. |
| Photo archive | Its two copies stay as they are: `D:\Archive` (PC) and the T7 Shield. **Option:** a read-only third copy at `/mnt/slow/archive` (about 850 GB, on the hard drives, covered by SnapRAID). It would be on a separate machine, and it would let the P50 push one encrypted off-site copy of everything to B2. Rowan to decide. |

## Phased plan

### Phase 0: prep (no wipes)

- [ ] Clean up `usenet/incomplete` (240 GB) in SABnzbd.
- [ ] Confirm the LaCie's size, and whether the P50's 2.5-inch bay has its bracket and rails. If it's empty, a 7 mm SATA bracket is a cheap part.
- [ ] Install `mergerfs` (and later `snapraid`) on the host.

### Phase 1: one SSD (the 500 GB ex-Windows SATA SSD)

Needs Rowan's OK to wipe the SSD (it's already marked ready to clear) and to change the four bind mounts.

1. Fit the SSD in the P50's 2.5-inch bay. If the bay can't be used yet, run it from the Sabrent USB enclosure. That works, but it shares the 5 Gbps bus with the WD and the LaCie.
2. GPT, one ext4 partition, label `fast1`, mounted by UUID at `/mnt/disks/fast1` with `nofail`.
3. Create `/mnt/slow` (WD only for now) and `/mnt/pool` (fast1 + slow).
4. Stop 104, 106, 107 and 108. Change their `mp0` from `/mnt/storage/data` to `/mnt/pool` (108 stays read-only on `/mnt/pool/media`). Start them again. Existing files stay where they are: the pool simply shows them.
5. Install the mover timer, then watch the first few nights.
6. Add the pool to the Homepage dashboard and the KB live server page (free space per branch).

### Phase 2: second Samsung SATA SSD and the 950 PRO

When the enclosure arrives and AKIRA is archived (with Rowan's OK to wipe): ext4 `fast3`, added as another SSD branch. Once the 950's old Windows install is archived and Rowan OKs the wipe: ext4 `fast2`, add it as the second SSD branch. No guest changes needed.

### Phase 3: enclosure and more hard drives

- A multi-bay enclosure on the **Thunderbolt 3 / USB-C** port, so it doesn't share the USB 3.0 bus with the WD.
- Into it: the new large drive, and the LaCie's bare drive if it's a standard SATA drive inside. The WD stays on USB.
- Once Roon's music has moved off the LaCie (separate thread) and Rowan OKs it: wipe the LaCie and add it to `/mnt/slow` as `disk2`.
- With three hard drives: pick the parity drive (see SnapRAID) and set up sync and scrub.

## Decisions for Rowan

1. Use the internal 2.5-inch bay for the SATA SSD (recommended), instead of USB.
2. A third archive copy on the P50, which would also make it the single source for the B2 off-site backup (recommended).
3. What size the new large drive is, and whether to buy two so SnapRAID parity doesn't use up the biggest drive.
