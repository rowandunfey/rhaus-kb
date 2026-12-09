# Storage pool design (P50)

All the P50's data drives appear as one folder, `/mnt/pool`, built with mergerfs. New files land on an SSD; a nightly mover shifts them to the hard drives. Guests see the pool as `/data`.
{ .kb-lead }

!!! warning "What the pool does not protect against"
    - **No parity yet.** The pool is plain JBOD: lose a drive and you lose what was on it. SnapRAID comes once there are enough hard drives.
    - **Music has only this copy**, like movies and TV, until the B2 backup exists.
    - **Checksum every large copy onto the pool** (`rsync -rcn`, or `md5sum` on both sides) and re-copy anything that differs. See [Bit flips](#bit-flips-seen-2026-11-30).

Every wipe or config change needs Rowan's OK, and a drive is only wiped once [Storage and archive](storage.md) marks it as archived.

## Drives

| Branch | Drive | Size | Tier | Connection | Mounted at | Status |
| --- | --- | --- | --- | --- | --- | --- |
| `fast3` | AKIRA, Samsung 850 EVO SSD (serial S21HNXAG549296V) | 500 GB | Second SSD landing tier | Sabrent SATA enclosure plugged straight into the Thunderbolt/USB-C port (no hub since 2026-12-08) | `/mnt/disks/fast3` | In use. New files only land here when the NVMe has under 100 GB free |
| WD | WD My Passport (WD40NMZW, serial WD-WX51D38KU61U) | 4 TB | Hard drive | USB 3.0 for life (port on the drive's board) | `/mnt/storage`, branch `/mnt/storage/data` | In use. Also holds the backups, outside the pool |
| `slow2` | LaCie Porsche Mobile (Seagate ST2000LM007, serial WDZ4J7DZ) | 2 TB | Hard drive | USB-A port (2-5) since 2026-12-08, before that the powered hub | `/mnt/disks/slow2` | In use |
| `disk3` | WD Elements 20 TB (WD200EDGZ, serial V4G42LYC) | 20 TB | Hard drive | USB-A port (shares the 5 Gbps USB bus with the WD), later the enclosure once shucked | `/mnt/disks/disk3`, branch `/mnt/disks/disk3/data` | In use since 2026-12-04. Burn-in passed (0 bad blocks), short self-test passed. SMART long test skipped (Rowan's choice) |
| `fast1` | Old Windows SATA SSD, Samsung 850 EVO (serial S21HNXAG549614M) | 500 GB | First SSD landing tier (branch `/mnt/disks/fast1/pool`) | Internal 2.5-inch bay (SATA `ata4`) | `/mnt/disks/fast1` (ext4, label `fast1`, UUID `f34b8e18-3c1f-4d20-8656-354ee9b4be4f`) | In use since 2026-12-08 with Rowan's OK. Wiped and formatted, added live to `/mnt/pool` and `/srv/pool-nfs` as the first branch (fstab backup `/etc/fstab.bak-fast1-20261208`). A 50 MB test write through `/mnt/pool` landed on it with the same MD5 |
| `scratch` | Samsung 950 PRO NVMe (old Windows drive) | 512 GB | Second SSD landing tier, after `fast1` (branch `/mnt/disks/scratch/pool`), plus SABnzbd's incomplete downloads outside the pool (`/mnt/disks/scratch/usenet`) | Internal M.2 | `/mnt/disks/scratch` (ext4, label `sabscratch`, UUID `d6989359-898c-4976-8556-d97bc11954e1`) | In use since 2026-12-06 (wiped with Rowan's OK), first pool branch since the same evening. TRIM works. See [Media](media.md#unpacking-speed) |
| parity | Second 20 TB, if bought | 20 TB | SnapRAID parity | Enclosure | | Decision for Rowan |
| | Micron 2450 NVMe | 512 GB | Not in the pool | Internal M.2 | | Proxmox boot and guest disks |

Sizes now (2026-12-05): `/mnt/slow` 24 TB, `/mnt/pool` 25 TB, 22 TB free. Live free space per branch is on the [live Server page](live/server.md#storage-pool).

??? info "How `disk3` was added (2026-12-04)"
    | Step | Detail |
    | --- | --- |
    | Checks | badblocks "Pass completed, 0 bad blocks found. (0/0/0 errors)", empty bad-block list, SMART short test passed at 83 h, reallocated, pending, uncorrectable and CRC all 0. Snapshots: `/root/20tb-smart-before-burnin.txt` and `/root/20tb-smart-after-burnin.txt` on the P50 |
    | Format | GPT, one partition (name `disk3`), ext4 `-m 0 -T largefile`, label `disk3`, UUID `d9619f3f-9efd-47f3-86b4-18d2eef517c0`. 512-byte logical sectors, so it reads the same after shucking |
    | Mount | `/mnt/disks/disk3` by UUID with `noatime,nofail,x-systemd.device-timeout=10s`. The mount point folder is immutable. Branch folder `data/`, owned 100000:100000, mode 775 |
    | Pool | Added to `/mnt/slow` live through the mergerfs control file (no remount, no guest restarts), and in `/etc/fstab` with `x-systemd.after=mnt-disks-disk3.mount` (backup `/etc/fstab.bak-disk3-20261204`). `/mnt/pool` and `/srv/pool-nfs` grew with it, from 5.9 TB to 25 TB |
    | Check | A 200 MB test file written through `/mnt/slow` landed on `disk3` (most free space) and read back from disk with the same MD5 |
    | Monitor | `pool-transfers.py` lists it as "WD 20 TB (disk3)"; `BURNIN_JOBS` emptied (backup `.bak-disk3-20261204`) |

    New hard-drive writes now go to `disk3` until the drives even out, because `/mnt/slow` uses most-free-space. Existing files stay where they are.

## How it's built

There are two mergerfs pools, plus a third view for NFS:

| Mount | What's in it | Create policy | Used by |
| --- | --- | --- | --- |
| `/mnt/slow` | The hard drives only | `mfs` (most free space), so new files spread across the drives | The mover |
| `/mnt/pool` | The SSDs, then `/mnt/slow` | `ff` (first found) with `minfreespace=100G`: new files land on the first SSD with 100 GB free, and fall through to the hard drives when the SSDs are full | Guests 104, 106, 107, 112 as `/data`; 108 gets `/mnt/pool/media` read-only |
| `/srv/pool-nfs` | The same branches as `/mnt/pool` | Same, plus `noforget,inodecalc=path-hash`, which NFS needs | NFS export of `media/music` to Roon and musicworker |

```
/mnt/disks/fast1/pool   500 GB SATA SSD  ┐  (first, internal SATA)
/mnt/disks/scratch/pool 950 PRO NVMe     │  (internal M.2)
/mnt/disks/fast3/pool   AKIRA            ├─ /mnt/pool   (SSDs first, create=ff)
/mnt/slow ──────────────────────────────┘
   └─ /mnt/storage/data       WD 4 TB    ┐
      /mnt/disks/slow2/data   LaCie      ├─ /mnt/slow   (hard drives only, create=mfs)
      /mnt/disks/disk3/data   20 TB      ┘

/mnt/storage/backup   vzdump + host config backups, directly on the WD, not in any pool
/mnt/disks/scratch    950 PRO NVMe, SABnzbd incomplete downloads only, not in any pool
```

Folders inside the pool: `media/movies`, `media/tv`, `media/music`, `usenet/incomplete`, `usenet/complete`. A Radarr or Sonarr import is a rename on the same SSD, so it's instant. SABnzbd is the only download client and its imports are moves, so hardlinks don't matter.

Because `/mnt/pool` shows the union of all branches, a file's path never changes when the mover shifts it. Jellyfin, Radarr and Sonarr don't notice.

??? info "`/etc/fstab` on the P50"
    ```
    UUID=e6033773-a290-48be-908a-12a46a70ed57 /mnt/disks/fast3 ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
    UUID=0a89b547-3216-497c-a8c4-9ad8f685a4a3 /mnt/disks/slow2 ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
    /mnt/storage/data:/mnt/disks/slow2/data /mnt/slow fuse.mergerfs cache.files=off,category.create=mfs,moveonenospc=true,dropcacheonclose=true,fsname=slow,nofail,x-systemd.requires-mounts-for=/mnt/storage,x-systemd.after=mnt-disks-slow2.mount,x-systemd.before=pve-guests.service 0 0
    /mnt/disks/scratch/pool:/mnt/disks/fast3/pool:/mnt/slow /mnt/pool fuse.mergerfs cache.files=off,category.create=ff,minfreespace=100G,moveonenospc=true,dropcacheonclose=true,fsname=pool,nofail,x-systemd.requires-mounts-for=/mnt/slow,x-systemd.before=pve-guests.service 0 0
    ```
    Plus the `/srv/pool-nfs` line, marked "Second view of the pool". Old copies: `/etc/fstab.bak-2026-11-28-*`, `/etc/fstab.bak-lidarr-20261130`, `/etc/fstab.bak-lacie-20261130`.

| Safety rule | How |
| --- | --- |
| A missing drive can't fill the Proxmox root disk | Branches point at a subfolder (`.../pool`, `.../data`) that only exists when the drive is mounted. Mount-point folders (`/mnt/disks/*`, `/mnt/slow`, `/mnt/pool`, `/srv/pool-nfs`) are immutable (`chattr +i`) |
| The pool mounts without the LaCie | `/mnt/slow` only waits for it (`after`), it doesn't require it. Tested: mergerfs accepts a missing branch |
| Guests can write | Branch folders owned by 100000:100000, mode 775 (container root in the unprivileged LXCs) |
| No space lost | Reserved blocks 0% on `fast3`, `slow2` and the WD (`tune2fs -m 0`) |
| Drive letters don't matter | Everything mounts by UUID; `sdX` letters change between boots |

### Music and the NFS view { #music-and-the-nfs-view-2026-11-30 }

mergerfs only works over NFS with `noforget,inodecalc=path-hash`. Changing `/mnt/pool` would have meant remounting it under every guest, so `/srv/pool-nfs` is a second mount of the same branches with those options.

| | |
| --- | --- |
| Exported | `/srv/pool-nfs/media/music` only |
| To | 192.168.4.20 (Roon) and 192.168.4.21 (musicworker) |
| Options | `rw,sync,no_subtree_check,all_squash,anonuid=100000,anongid=100000,fsid=<uuid>` |
| Also exported | `/mnt/storage/backup/roon` to VM 101, for Roon backups (plain ext4, not the pool). See [Music](music.md#roon-backups) |
| Old copies | `/etc/exports.bak-lidarr-20261130` |

`.recycle` (Lidarr's recycle bin) and `usenet/complete/music` live on the WD branch, because the mover deletes empty folders on the SSD branch after an hour. New music (Lidarr, Album Scout) lands on the SSD first, like everything else.

## The mover

| | |
| --- | --- |
| Script | `/usr/local/sbin/rhaus-mover.sh` |
| Runs | Daily at 05:00 by `rhaus-mover.timer`, after the backups (02:15 to about 03:00) and before the KB refresh (05:30). `Persistent=true`, so a missed run happens at the next boot |
| Moves | Files under `media/`, `usenet/complete/` and `music/` unchanged for 3 days, from each SSD branch (`/mnt/disks/scratch/pool` and `/mnt/disks/fast*/pool`) to `/mnt/slow`. `rsync -aHX --remove-source-files` at idle I/O priority |
| When an SSD is full | Over 75% after that, it moves the oldest files until under 60% |
| Never touches | `usenet/incomplete/` and `/mnt/disks/scratch/usenet` (outside the pool), and files that are open (Jellyfin playing, SABnzbd writing) |
| Cleanup | Removes empty folders older than an hour |
| Logs | `journalctl -u rhaus-mover` |
| Dry run | `rhaus-mover.sh --dry-run`. Override thresholds with `AGE_MIN` (minutes), `HIGH` and `LOW` |
| Dashboard | Last run, free space and SSD fill on the Storage pool tile (Home tab) and the [live Server page](live/server.md#storage-pool) |

## Transfer monitoring

Two tiles on the dashboard's **Performance** tab show what is moving on the pool right now. They refresh every 5 seconds.

| Tile | Shows |
| --- | --- |
| **Pool transfers** | Total read and write speed of the pool disks, the number of jobs, and the top job (its overall % when known, otherwise its speed) |
| **Pool jobs** | One line per job: program, where it runs (LXC name, systemd unit, or the disk), speed, progress, current file, run time. "Idle" when nothing is moving |

Both read **`http://192.168.4.50:9205/status`** (home network only, no login), served by `/usr/local/bin/pool-transfers.py` on the P50. Copies of the script and its unit are in `host/` in this repo.

| Task | Command |
| --- | --- |
| Check | `systemctl status pool-transfers`, or `curl http://192.168.4.50:9205/status` |
| Restart | `systemctl restart pool-transfers` |
| Turn off | `systemctl disable --now pool-transfers` (the tiles then show an error) |
| Remove completely | Turn off, delete `/etc/systemd/system/pool-transfers.service` and `/usr/local/bin/pool-transfers.py`, `systemctl daemon-reload`, then restore `homepage/config/services.yaml.bak-transfers-20261130` on LXC 110 (or delete the two tiles). The KB pages edited for this have `.bak-transfers-20261130` copies too |

??? info "How it finds jobs and progress"
    - Python 3, standard library only. Runs as `pool-transfers.service` (`Restart=on-failure`, `Nice=15`, idle I/O class, `CPUQuota=10%`). Uses about 1% of one CPU.
    - Every 2 seconds it reads `/proc/diskstats` for the pool disks and each process's I/O counters. Only processes moving data get their open files checked.
    - A process counts as a job when it has a file open on a pool disk (a branch, `/mnt/pool`, `/mnt/slow` or `/srv/pool-nfs`) and moves at least 2 MB/s, or has a file of 512 MB or more open. Rates are averaged over about 6 seconds. Processes inside LXCs are found too, and named from `/etc/pve/lxc/<id>.conf`.
    - Progress: for a file being read, the read position against the file size. For an `rsync --info=progress2` run that logs to a file, the overall % and files left come from that log. For the mover, from its file list.
    - Writes through NFS show as "NFS client" (the `pool-nfs` mergerfs process), since the NFS server itself has no files open.
    - It only reads `/proc`, `/sys` and file sizes. It never writes to the pool.
    - JSON fields for other tiles: `summary`, `read`, `write`, `job_count`, `top_job`, `disks[]` (per disk read/write MB/s, used and free GB), `jobs[]` (full detail), `jobs_list[]` (the Pool jobs lines), `burnin` (below), and `guests[]` and `guests_list[]` (per-guest load, see [Performance graphs](server.md#performance-graphs)).
    - Tested: the LaCie music copy showed as `rsync · rhaus-music-copy` at about 77 MB/s write, 81% overall. A 2 GB test file showed as `dd` at about 340 MB/s write, then reading with file progress.

### Disk check tile { #disk-check-tile-added-2026-12-01 }

Not in use since 2026-12-04: `BURNIN_JOBS = []` and the tile removed. The **20 TB disk check** tile (Performance tab) followed a new drive's burn-in before it joins the pool. It refreshes every 60 seconds.

| Field | Shows |
| --- | --- |
| Phase | Write pass, Verify pass, SMART test, Passed, FAILED or Stopped |
| Progress | Overall %. The write pass is the first half, the verify pass the second. During the SMART long test, that test's % |
| ETA | When badblocks should end, Eastern time. A straight-line estimate, so it's early: a hard drive slows toward its inner tracks, and the real finish is several hours later |
| Errors | "none", or the badblocks error count and bad blocks found |

The data is the `burnin` part of the same `pool-transfers.py` JSON. Every 30 seconds it reads the new part of the badblocks log and the drive's speed. Every 10 minutes it reads SMART: reallocated, pending and uncorrectable sectors, temperature, and self-test progress. The JSON also has `rate`, `elapsed`, `smart_summary`, and the read, write and corruption error counts.

**To point it at another drive,** edit `BURNIN_JOBS` at the top of the script (name, by-id disk path, log, bad-block file), then `systemctl restart pool-transfers`. **To remove it,** set `BURNIN_JOBS = []`, restart, and delete the tile from `homepage/config/services.yaml`. Old copies: `/usr/local/bin/pool-transfers.py.bak-burnin-20261201` on the P50, `services.yaml.bak-burnin-20261201` on LXC 110.

??? info "The 20 TB burn-in"
    | | |
    | --- | --- |
    | Drive | WD Elements Desktop 20 TB. Inside: WDC WD200EDGZ-11CNKA0, serial V4G42LYC, 7200 rpm, helium. 512-byte logical and 4096-byte physical sectors, so a normal GPT partition still works after shucking |
    | Before | Only WD's installer files. SMART and the short self-test passed. Saved in `/root/20tb-smart-before-burnin.txt` |
    | Started | 2026-11-30 19:09 Eastern, with Rowan's OK |
    | Test | One random-pattern write pass plus a verify pass: `badblocks -wsv -b 8192 -c 512 -t random` on `/dev/disk/by-id/ata-WDC_WD200EDGZ-11CNKA0_V4G42LYC`. Wipes the whole drive, by design. About 205 MB/s at the start |
    | Unit and logs | Transient unit `rhaus-burnin-20tb`. Log `/root/20tb-badblocks.log`, bad blocks `/root/20tb-badblocks-bad.txt` |
    | Then | A SMART long test (about 35 h) |
    | Pass if | badblocks reports 0 errors and SMART still shows 0 reallocated, pending and uncorrectable sectors. Then it's formatted ext4 `disk3` and added to `/mnt/slow` |

## Looking after it

| Task | How |
| --- | --- |
| Is the pool mounted? | `findmnt /mnt/pool /mnt/slow /srv/pool-nfs` |
| Check the bad RAM cell is fenced off after a boot | Search `dmesg` for "bad mem": it should show the address reserved |
| Add a hard drive | ext4, 0% reserved, mount by UUID with `nofail`, make the mount point immutable, create `data/` owned 100000:100000. Add it to `/mnt/slow` live through the mergerfs control file, then to the `/mnt/slow` line in fstab |
| Roll back the pool | Stop 104, 106, 107 and 108, copy each `/root/lxc-<id>.conf.bak-pool` back to `/etc/pve/lxc/<id>.conf`, start them, then remove the pool lines from `/etc/fstab`. Copy anything that landed on the SSD back to the WD first |

## What's next

| Step | Needs | Status |
| --- | --- | --- |
| 20 TB joins as `disk3` | Burn-in passes | Done 2026-12-04 (0 bad blocks). SMART long test skipped (Rowan's choice, 2026-12-03) |
| Old Windows SSD into the internal bay as `fast1` | Bracket check, OK to wipe (already archived) | Done 2026-12-08: live as the first pool branch, ahead of the NVMe and `fast3` |
| Samsung 950 PRO as `fast2` | | Dropped 2026-12-06: it became SABnzbd's download disk instead |
| Enclosure on the Thunderbolt 3 / USB-C port | Purchase. Keeps the big drives off the USB 3.0 bus the WD uses | Planned. Since 2026-12-08 the port holds only AKIRA in its Sabrent enclosure (hub removed); it logs correctable PCIe errors (BadDLLP), so try another cable |
| SnapRAID | A second 20 TB as parity | Decision for Rowan |
| Install `snapraid` | Comes with SnapRAID | Not installed yet |

### Decisions for Rowan { #decisions-for-rowan }

| Decision | Recommendation | Status |
| --- | --- | --- |
| Where the two 500 GB SSDs go | One internal, one over USB | Settled: ex-Windows SSD internal (`fast1`), AKIRA on USB (`fast3`) |
| A third archive copy on the P50 | Yes, and make it the single source for the B2 off-site backup | Copy exists (2026-11-30). Using it as the B2 source is still open |
| A second 20 TB as SnapRAID parity | Yes, while it's on sale | Open |

??? info "SnapRAID plan"
    SnapRAID adds one-drive-failure recovery and bit-rot checks for the hard drives.

    - The parity drive must be **at least as big as the biggest data drive**, and it's only worth it with two or more data drives. With a second 20 TB as parity: about 26 TB usable (20 + 4 + 2), and any single drive can fail. With only one 20 TB, the choices are no parity (26 TB, unprotected) or the 20 TB as parity (6 TB usable). Without the second drive, start as plain JBOD and add parity later with no rebuild.
    - Only the hard drives are covered. SSD-tier files are new, and the mover protects them the next night.
    - `exclude /backup/`. Backups change every night, and they get their own off-site copy.
    - Content files go on the SSDs and on each data drive.
    - Nightly `snapraid sync` at 06:00, after the mover, with a guard that aborts if more than about 500 files were deleted since the last sync. Weekly `scrub -p 8`, so every block is checked about every 3 months. Results go to the KB.
    - The SMR WD is fine as a data drive but poor as parity.
    - Protected: movies, TV and music (replaceable, but slow to replace), plus the archive copy.

## Where existing data fits

| Data | Where |
| --- | --- |
| Movies, TV (`/data/media`) | In the pool. Lands on SSD, moves to the hard drives. Not backed up, as decided (re-downloadable) |
| SABnzbd (`/data/usenet`) | `incomplete` always on SSD, `complete` on SSD until imported |
| Music (`media/music`) | In the pool. Roon, slskd and Album Scout read it over NFS, Lidarr through the bind mount. See [Music](music.md) |
| vzdump and host config backups | `/mnt/storage/backup` on the WD, outside the pool. Off-site copy through Backblaze B2 (planned) |
| Photo archive, third copy | `/mnt/slow/archive`, on the hard drives. See [Storage and archive](storage.md) |

## Hardware notes

??? info "What was checked on the P50 (2026-11-28 and 2026-11-29)"
    | Item | Finding |
    | --- | --- |
    | WD My Passport 4 TB | 985 GB used on 2026-11-29: movies 116 GB, TV 740 GB, backups 130 GB, `usenet` under 1 MB (the SSD tier held another 55 GB of TV). SMART passed, 0 reallocated or pending sectors. SMR drive with the USB port on its board, so it can't go in an enclosure |
    | LaCie | Was passed through whole to the Roon VM (USB ID 059f:1070), exFAT "EversoloHDD", 294 GB used. Inside: LaCie P9223 enclosure |
    | USB | One USB 3.0 controller (5 Gbps) shared by every USB-A port. Since 2026-12-01 the WD 4 TB, the 20 TB and the 2.5G network adapter are on it; the LaCie and AKIRA moved to the hub on the Thunderbolt port |
    | SATA | Intel AHCI, two ports (`ata1`, `ata2`), both empty. One feeds the 2.5-inch bay |
    | Thunderbolt 3 | One TB3/USB-C port on its own controller (Intel Alpine Ridge DSL6340). It appears on the PCI bus only when something is plugged in, then gives its own 10 Gbps USB 3.1 bus. A powered 7-port hub sits on it for the portable drives (confirmed 2026-12-01) |
    | Micron 2450 NVMe | 348 GB thin pool, 30.4% used. Guest disks have plenty of room |
    | Packages | Debian has `mergerfs` 2.40.2 (installed) and `snapraid` 12.4, so nothing needs building |

## Incidents

### Bit flips seen 2026-11-30 { #bit-flips-seen-2026-11-30 }

**Cause:** one bad RAM cell. **Fix in place:** `memtest=17` reserves it at every boot. **Rule:** checksum every large copy onto the pool.

??? info "Full investigation"
    Four files written to the WD over two separate copies came out with exactly one bit wrong: two music files and two photo-archive files. In all four, the bad byte sits at **offset 2003 (0x7D3) within a 4 KiB page**, and bit 0 went from 1 to 0 (music: 0x59 → 0x58 and 0x3d → 0x3c). The source files were fine, and the flips were stable across re-reads.

    - SMART on 2026-11-30: WD short test passed, 0 reallocated, pending, uncorrectable or CRC errors (114 h). AKIRA short test passed (7,990 h), but it shows 8 CRC (link) errors. The music never touched AKIRA.
    - RAM is 4 x 16 GB DDR4-2133 **without ECC**. The same position inside a page every time pointed to one bad memory cell holding file data in the page cache, more than to the disk or USB.
    - **Memory test (Rowan's OK):** rebooted with the kernel option `memtest=17` (17 test patterns over all free RAM at boot, about 95 s). It found exactly one bad spot: `bad mem addr 0x000000038c9fc7d0 - 0x000000038c9fc7d8 reserved` (about 14.2 GB in), failing only the `0x9999999999999999` pattern. That 8-byte range covers in-page offsets 2000 to 2007, so it includes 2003: the cell behind all four flips.
    - **Protection:** `memtest=17` stays in `GRUB_CMDLINE_LINUX_DEFAULT` (`/etc/default/grub`, old copy `/etc/default/grub.bak-memtest-20261130`). Every boot tests again and reserves any bad address. It adds about 1.5 minutes to each boot.
    - **Which stick:** not known. The four sticks are identical Crucial Ballistix 16 GB DDR4 SO-DIMMs (BLS16G4S240FSD, slots ChannelA-DIMM0/1, ChannelB-DIMM0/1, running at 2133). The board interleaves addresses across channels and reports no address map. Finding it means testing with sticks removed one at a time, at the P50. Leaving the reservation in place is a fine long-term fix too.
    - That first full reboot since the pool was built also tested boot: `/mnt/slow`, `/mnt/pool` and `/srv/pool-nfs` mounted and the NFS export was up before the guests started. All 13 guests came back, and Roon, Album Scout and slskd re-mounted the music by themselves.

## History

??? abstract "Dated changes to the pool, newest first. Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-06 | NVMe added as the first pool branch, live through the mergerfs control file (no remount, no guest stops), for `/mnt/pool` and `/srv/pool-nfs`. fstab, mover and pool monitor updated. Radarr can now hardlink new downloads into the library. |
    | 2026-12-06 | Samsung 950 PRO NVMe wiped (Rowan's OK) and mounted at `/mnt/disks/scratch` for SABnzbd downloads, outside the pool. |
    | 2026-12-04 | 20 TB burn-in passed (80 h 27 min, 0 bad blocks); added to `/mnt/slow` as `disk3`. Disk check tile removed. |
    | 2026-12-02 | Pool transfers, Pool jobs and disk check tiles moved to the dashboard's Performance tab. Per-guest load added to the `pool-transfers.py` JSON. |
    | 2026-12-01 | 20 TB burn-in started (2026-11-30 19:09 Eastern); disk check tile added. Powered hub on the Thunderbolt port. |
    | 2026-11-30 | LaCie added as `slow2`. Music moved into the pool. NFS view added. Bit flips traced to RAM; `memtest=17` set. Transfer monitor added. |
    | 2026-11-29 | Hardware and space figures re-checked. SABnzbd `incomplete` found empty (earlier 240 GB and 430 GB figures were wrong). |
    | 2026-11-28 | Pool built with AKIRA (`fast3`) and the WD. Guests switched to `/mnt/pool`. Mover installed. |

<a id="lacie-added-as-slow2-2026-11-30"></a>

??? info "2026-11-30: LaCie added as `slow2`"
    With Rowan's OK, after a last dry run showed nothing on the LaCie was missing from the pool (13,728 files, 5,168 folders; only Roon backup files differed, by date, with identical checksums).

    - Removed the USB passthrough from VM 101 (`qm set 101 --delete usb0`; old config `/root/qemu-101.conf.bak-lacie-20261130` on the host).
    - SMART passed. Serial checked against the WD and AKIRA before wiping.
    - Wiped (`wipefs`, new GPT), one partition, ext4 label `slow2`, 0% reserved blocks, mounted with `nofail`, mount point immutable. Branch folder `/mnt/disks/slow2/data`, owned 100000:100000. Added to `/mnt/slow` live (mergerfs control file, no remount) and in `/etc/fstab`.
    - New hard-drive writes go to the drive with the most free space (`mfs`), so the LaCie fills first for now. Nothing was moved onto it.
    - After: `/mnt/slow` 5.4 TB (3.0 TB free), `/mnt/pool` 5.9 TB (3.4 TB free).
    - Checked: a 200 MB test file written through `/mnt/slow` landed on the LaCie and read back with the same MD5 from disk. Lidarr (7,360 files, health clean), Sonarr, Radarr, Jellyfin, Roon (8,127 tracks), Album Scout and slskd all still saw their files.
    - The transfer monitor lists the LaCie as a third disk (old copy `.bak-lacie-20261130`). The mover needed no change.

??? info "2026-11-30: Music copied into the pool"
    - The 314 GB from the LaCie was written straight to the WD branch (`/mnt/storage/data/media/music`), not the SSD: the SSD tier had about 300 GB usable above `minfreespace`, and the mover would have shifted it all the next night anyway.
    - Copy: `rsync -rt --modify-window=1` over SSH from VM 101 (exFAT, so no owners or permissions), run as `rhaus-music-copy` with `systemd-run`. 13,616 files, 5,065 folders, 313,733,182,854 bytes in 70 minutes (75 MB/s). Log: `/root/music-copy-20261130.log` on the host.
    - Check: file count, folder count and total bytes matched. A full checksum pass (`rsync -rcn --modify-window=1`, log `/root/music-verify-20261130.log`) found 2 files with one flipped bit each. Both were copied again and then matched the LaCie byte for byte, read from disk, and passed `flac -t`.

??? info "2026-11-28: Pool built"
    - AKIRA wiped and formatted ext4 `fast3`, on USB. `mergerfs` installed. `/mnt/slow` = WD, `/mnt/pool` = `fast3` + slow.
    - Bind mounts: 104, 106 and 107 changed to `mp0: /mnt/pool,mp=/data`; 108 to `/mnt/pool/media` read-only. Old configs saved as `/root/lxc-<id>.conf.bak-pool` on the host.
    - Checked after the switch: SABnzbd resumed its active download (64 MB/s), Radarr and Sonarr health clean, Jellyfin answered, and a test write from inside 104 worked. Downloads already in progress kept writing to the WD; new ones landed on the SSD.
    - Mover tested with a dummy file: it moved to the WD with owner and date kept, and stayed visible at the same path in `/mnt/pool`.
    - SABnzbd's `usenet/incomplete` was about 24 GB then; under 1 MB on 2026-11-29 with the queue idle.

??? info "Original plan, before the build"
    Phase 0: check the bay bracket (still open), install mergerfs (done). Phase 1: fit the ex-Windows SSD as `fast1`, create `/mnt/slow` and `/mnt/pool`, switch the four bind mounts, install the mover, add the pool to the dashboard (all done with `fast3` instead, and `fast1` still to come). Phase 2: AKIRA as `fast3` (done) and the 950 PRO as `fast2`. Phase 3: enclosure on Thunderbolt, the 20 TB drive(s), LaCie as `slow2` (done), SnapRAID.

    The first draft of the fstab lines, before the build:

    ```
    /mnt/storage/data:/mnt/disks/disk2/data  /mnt/slow  fuse.mergerfs  cache.files=off,category.create=mfs,moveonenospc=true,dropcacheonclose=true,fsname=slow,nofail  0 0
    /mnt/disks/fast1/pool:/mnt/disks/fast2/pool:/mnt/slow  /mnt/pool  fuse.mergerfs  cache.files=off,category.create=ff,minfreespace=100G,moveonenospc=true,dropcacheonclose=true,fsname=pool,nofail,x-systemd.requires-mounts-for=/mnt/storage  0 0
    ```
