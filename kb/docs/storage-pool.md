# Storage pool design (P50)

!!! note "Status: pool live since 2026-11-28 with AKIRA (`fast3`) + WD; LaCie (`slow2`) added 2026-11-30; nightly mover on"
    Built 2026-11-28 with Rowan's OK: AKIRA (Samsung 850 EVO, serial S21HNXAG549296V) wiped and formatted ext4 `fast3` (UUID e6033773-a290-48be-908a-12a46a70ed57), on USB. `mergerfs` installed; `/mnt/slow` = WD, `/mnt/pool` = fast3 + slow; containers 104, 106, 107 and 108 now bind-mount `/mnt/pool`. Mover installed (05:00). LaCie wiped and added to `/mnt/slow` as `slow2` on 2026-11-30 with Rowan's OK. Still to do: the internal SSD (`fast1`), the 950 PRO, SnapRAID. Every further wipe or config change needs Rowan's OK, and a drive is only wiped once [Storage and archive](storage.md) marks it as archived.

## The short version

- **One pool path, `/mnt/pool`, built with mergerfs.** Guests keep seeing it as `/data`, so Radarr, Sonarr, SABnzbd and Jellyfin need no path changes.
- **SSDs are a landing tier inside the pool.** New files (downloads, unpacks, fresh imports) are written to an SSD first. A nightly mover shifts anything older than a few days onto the hard drives.
- **SnapRAID comes later.** It only pays off once there are three hard drives, because its parity drive must be at least as big as the biggest data drive. Until then the pool is plain JBOD: lose a drive and you lose only what was on it.
- **The SSDs go inside the P50, not on USB.** The P50 has an empty 2.5-inch SATA bay (its SATA controller shows two empty ports, checked again 2026-11-29), and the Samsung 950 PRO is already an internal NVMe. That removes the "one SSD at a time over USB" limit for the SSD tier.
- **Backups stay off the pool.** vzdump keeps writing straight to the WD at `/mnt/storage/backup`, outside mergerfs, the mover and SnapRAID. The real fix for backups is the planned Backblaze B2 copy.

## What I checked (2026-11-28, figures updated 2026-11-29)

| Item | Finding |
| --- | --- |
| WD My Passport 4 TB (WD40NMZW, serial WD-WX51D38KU61U) | ext4 `server-data` at `/mnt/storage`. 985 GB used on 2026-11-29: movies 116 GB, TV 740 GB, backups 130 GB, `usenet` under 1 MB. (The SSD tier holds another 55 GB of TV.) SMART passed, 0 reallocated or pending sectors, 102 power-on hours (2026-11-29). It is an SMR drive with the USB port built onto its circuit board, so it can't be moved into an enclosure: it stays on USB for life. |
| LaCie "Porsche Mobile" | Inside: Seagate ST2000LM007 2 TB 2.5-inch SATA (serial WDZ4J7DZ). Since 2026-11-30 it is the pool branch `slow2` (see below). Before that it was passed through whole to the Roon VM (101), USB ID 059f:1070. 2 TB, exFAT "EversoloHDD", 294 GB used (2026-11-29). Since 2026-11-30 its music is copied into the pool and Roon reads the pool; the LaCie is unmounted, **not yet wiped**. |
| USB | One USB 3.0 controller (5 Gbps) shared by every USB port. The WD, the LaCie and AKIRA are all on it. Device letters (`sda`, `sdb`, `sdc`) change between boots, so everything mounts by UUID. |
| SATA | Intel AHCI controller with two ports (`ata1`, `ata2`), both empty. One of them feeds the 2.5-inch bay. |
| Thunderbolt 3 | The P50 has one TB3/USB-C port on its own controller (Intel Alpine Ridge DSL6340). Confirmed 2026-12-01: the controller only appears on the PCI bus once something is plugged in, then gives its own USB 3.1 bus (10 Gbps), separate from the 5 Gbps bus the other USB ports share. A powered 7-port hub sits on it now, for the portable drives. |
| Micron 2450 NVMe (boot, `local-lvm`) | 348 GB thin pool, 30.4% used (2026-11-29). Guest disks have plenty of room, so no SSD needs to go to guest disks yet. |
| Samsung 950 PRO 512 GB NVMe | Internal, still holds the old Windows install. Not wiped until it's archived. |
| Packages | Debian has `mergerfs` 2.40.2 and `snapraid` 12.4, so nothing needs building from source. |

!!! note "`usenet/incomplete` is empty"
    SABnzbd's incomplete folder was under 1 MB on both pool branches on 2026-11-29, with the queue idle. It was about 24 GB on 2026-11-28. The earlier 240 GB and 430 GB figures were wrong, so no cleanup is needed.

## Drive roles

| Drive | Size | Final role | Connection | When |
| --- | --- | --- | --- | --- |
| Micron 2450 NVMe | 512 GB | Proxmox boot + guest disks (unchanged) | internal M.2 | now |
| 500 GB SATA SSD (ex-Windows, Sabrent) | 500 GB | `fast1`: SSD landing tier | internal 2.5-inch bay | Phase 1 |
| Samsung 950 PRO NVMe | 512 GB | `fast2`: SSD landing tier | internal M.2 | Phase 2, after its Windows install is archived |
| 500 GB SATA SSD "AKIRA" (Mac) | 500 GB | `fast3`: SSD landing tier | USB (Sabrent), later the enclosure | Phase 2, once archived |
| WD My Passport | 4 TB | `disk1`: hard-drive tier, also holds vzdump backups (outside the pool) | USB 3.0 (can't be enclosed) | now |
| LaCie Porsche Mobile | 2 TB | `slow2`: hard-drive tier (**done 2026-11-30**) | USB, or its bare drive in the enclosure | Phase 3 |
| 20 TB (inbound) | 20 TB | `disk3` (data) | enclosure | Phase 3 |
| Second 20 TB (if bought) | 20 TB | SnapRAID parity | enclosure | Phase 3 |

Rowan's plan (2026-11-28): both 500 GB Samsungs go in the pool, one in the internal 2.5-inch bay and one over USB (moving to the enclosure later). The internal one is `fast1`, the USB one is `fast3`.

## Layout

```
/mnt/disks/fast1/pool   500 GB SATA SSD  ┐
/mnt/disks/fast2/pool   950 PRO NVMe     ├─ /mnt/pool       (mergerfs "cache" pool: SSDs first, create=ff)
/mnt/slow ──────────────────────────────┘
   └─ /mnt/storage/data  WD 4 TB       ┐
      /mnt/disks/slow2/data  LaCie       ├─ /mnt/slow   (mergerfs "slow" pool: HDDs only, create=mfs)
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

A small script on the host, run by a systemd timer at 05:00, after the backups (02:15 to about 03:00). The KB refresh runs after it, at 05:30:

1. For each SSD branch, find files under `media/` and `usenet/complete/` not modified for 3 days.
2. `rsync --remove-source-files -aH` them to the same relative path under `/mnt/slow`. This works on the branches directly, not through `/mnt/pool`.
3. If an SSD is still over 75% full, move the oldest remaining files too, until it's under 60%.
4. Never touch `usenet/incomplete/` (it stays on the SSD), and skip files that are open (Jellyfin playing, SABnzbd writing).
5. Log to the journal, and add a line to the KB's live server page.

Because `/mnt/pool` shows the union of all branches, a file's path never changes when it moves. Jellyfin, Radarr and Sonarr don't notice.

## SnapRAID (Phase 3)

SnapRAID adds one-drive-failure recovery and bit-rot checks for the hard drives. Its parity drive must be **at least as big as the biggest data drive**, and it's only worth it with two or more data drives. The plan:

- The parity drive must be at least as big as the biggest data drive. With the inbound 20 TB as a data drive, that means a second 20 TB as parity: about 26 TB usable (20 + 4 + 2), and any single drive can fail. With only one 20 TB, the choices are no parity (26 TB, unprotected) or the 20 TB as parity (6 TB usable). Recommended: buy the second 20 TB. Without it, start as plain JBOD and add parity later with no rebuild.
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
| SABnzbd (`/data/usenet`) | `incomplete` always on SSD, `complete` on SSD until imported. |
| vzdump + host config backups | Stay at `/mnt/storage/backup` on the WD, outside the pool. Off-site copy via Backblaze B2 (planned). |
| Roon music | **Done 2026-11-30:** in `/mnt/pool/media/music`. Roon, slskd and Album Scout read it over NFS from the host, Lidarr through the bind mount. The LaCie still has the old copy; once Rowan OKs it, it's wiped and joins as `disk2`. See [Music and the NFS view](#music-and-the-nfs-view-2026-11-30). |
| Photo archive | Its two copies stay as they are: `D:\Archive` (PC) and the T7 Shield. **Option:** a read-only third copy at `/mnt/slow/archive` (1.14 TB as of 2026-11-29, on the hard drives, covered by SnapRAID). It would be on a separate machine, and it would let the P50 push one encrypted off-site copy of everything to B2. Rowan to decide. |

## Phased plan

### Phase 0: prep (no wipes)

- [x] `usenet/incomplete` needs no cleanup: empty on 2026-11-29.
- [ ] Check whether the P50's 2.5-inch bay has its bracket and rails (Rowan, physical check). If it's empty, a 7 mm SATA bracket is a cheap part.
- [x] `mergerfs` 2.40.2 installed on the host. `snapraid` is not installed yet (checked 2026-11-29); it comes with Phase 3.

### Phase 1: one SSD (the 500 GB ex-Windows SATA SSD)

Needs Rowan's OK to wipe the SSD (it's already marked ready to clear) and to change the four bind mounts.

1. Fit the ex-Windows SSD in the P50's internal 2.5-inch bay (Rowan agreed, 2026-11-28).
2. GPT, one ext4 partition, label `fast1`, mounted by UUID at `/mnt/disks/fast1` with `nofail`.
3. Create `/mnt/slow` (WD only for now) and `/mnt/pool` (fast1 + slow).
4. Stop 104, 106, 107 and 108. Change their `mp0` from `/mnt/storage/data` to `/mnt/pool` (108 stays read-only on `/mnt/pool/media`). Start them again. Existing files stay where they are: the pool simply shows them.
5. Install the mover timer, then watch the first few nights.
6. Add the pool to the Homepage dashboard and the KB live server page (free space per branch).

### Phase 2: second Samsung SATA SSD and the 950 PRO

Once AKIRA is archived and Rowan OKs the wipe: ext4 `fast3` over USB (moving to the enclosure later), added as another SSD branch. Once the 950's old Windows install is archived and Rowan OKs the wipe: ext4 `fast2`, add it as the second SSD branch. No guest changes needed.

### Phase 3: enclosure and more hard drives

- A multi-bay enclosure on the **Thunderbolt 3 / USB-C** port, so it doesn't share the USB 3.0 bus with the WD.
- Into it: the 20 TB drive (or two), and the LaCie's bare drive if it's a standard SATA drive inside. The WD stays on USB.
- [x] Done 2026-11-30: the LaCie was wiped and added to `/mnt/slow` as `slow2` (Rowan's OK).
- With the second 20 TB as parity: set up SnapRAID sync and scrub (see above).

## Decisions for Rowan

1. Settled: one SSD in the internal bay, one over USB.
2. A third archive copy on the P50, which would also make it the single source for the B2 off-site backup (recommended).
3. A second 20 TB as SnapRAID parity (recommended, while it's on sale).

## As built (2026-11-28)

`/etc/fstab` on the P50 (backup of the old one: `/etc/fstab.bak-2026-11-28-*`):

```
UUID=e6033773-a290-48be-908a-12a46a70ed57 /mnt/disks/fast3 ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
/mnt/storage/data /mnt/slow fuse.mergerfs cache.files=off,category.create=mfs,moveonenospc=true,dropcacheonclose=true,fsname=slow,nofail,x-systemd.requires-mounts-for=/mnt/storage,x-systemd.before=pve-guests.service 0 0
/mnt/disks/fast3/pool:/mnt/slow /mnt/pool fuse.mergerfs cache.files=off,category.create=ff,minfreespace=100G,moveonenospc=true,dropcacheonclose=true,fsname=pool,nofail,x-systemd.requires-mounts-for=/mnt/slow,x-systemd.before=pve-guests.service 0 0
```

- Mount-point folders `/mnt/disks/fast3`, `/mnt/slow` and `/mnt/pool` are immutable (`chattr +i`), so nothing can write to them on the root disk if a mount is missing.
- `/mnt/disks/fast3/pool` is owned by 100000:100000, mode 775, matching `/mnt/storage/data` (container root in the unprivileged LXCs).
- Bind mounts: 104, 106 and 107 use `mp0: /mnt/pool,mp=/data`; 108 uses `/mnt/pool/media` read-only. The old configs are saved as `/root/lxc-<id>.conf.bak-pool` on the host.
- Checked after the switch: SABnzbd resumed its active download (64 MB/s), Radarr and Sonarr health are clean, Jellyfin answers, and a test write from inside 104 worked. Downloads already in progress keep writing to the WD, because they already exist there. New ones land on the SSD.
- Reboot tested 2026-11-30 (memory-test boot): `/mnt/slow`, `/mnt/pool` and `/srv/pool-nfs` mounted and the NFS export was up before the guests started. All 13 guests came back, and Roon, Album Scout and slskd re-mounted the music over NFS by themselves.

**Rollback:** stop 104, 106, 107 and 108, copy each `/root/lxc-<id>.conf.bak-pool` back to `/etc/pve/lxc/<id>.conf`, start them again, then remove the three pool lines from `/etc/fstab`. The files are untouched on the WD, except anything new that landed on the SSD, which needs copying back first.

### Mover (installed 2026-11-28)

- Script `/usr/local/sbin/rhaus-mover.sh`, run by `rhaus-mover.timer` daily at 05:00 (`Persistent=true`, so a missed run happens at the next boot). Logs: `journalctl -u rhaus-mover`.
- For each mounted SSD branch (`/mnt/disks/fast*/pool`), it moves files under `media/`, `usenet/complete/` and `music/` that haven't changed for 3 days to `/mnt/slow`, using `rsync -aHX --remove-source-files` at idle I/O priority. Files that are open are skipped. `usenet/incomplete/` is never touched.
- If an SSD is still over 75% full after that, it moves the oldest files until it's under 60%. Empty folders older than an hour are removed afterwards.
- Dry run: `rhaus-mover.sh --dry-run`. Thresholds can be overridden with `AGE_MIN` (minutes), `HIGH` and `LOW`.
- Tested 2026-11-28 with a dummy file: it moved to the WD with its owner and date kept, and was still visible at the same path in `/mnt/pool`.
- Reserved blocks: `fast3` set to 0% (`tune2fs -m 0`). The WD was already 0%.
- The mover's last run, the pool's free space and the SSD tier's fill show on the dashboard's Storage pool tile and the [live Server page](live/server.md#storage-pool). Live transfers show on the Pool transfers and Pool jobs tiles on the dashboard's Performance tab (see [Transfer monitoring](#transfer-monitoring)).

## Transfer monitoring

Added 2026-11-30. Two dashboard tiles, **Pool transfers** and **Pool jobs** (on the Performance tab since 2026-12-02), show what is moving on the pool right now. They refresh every 5 seconds.

- **Pool transfers:** total read and write speed of the pool disks, the number of jobs, and the top job (its overall % when known, otherwise its speed).
- **Pool jobs:** one line per job: program, where it runs (LXC name, systemd unit, or the disk), speed, overall or file progress, current file, and how long it has run. Shows "Idle" when nothing is moving.

How it works:

- Script `/usr/local/bin/pool-transfers.py` on the P50 (Python 3, standard library only), run by `pool-transfers.service` (`Restart=on-failure`, `Nice=15`, idle I/O class, `CPUQuota=10%`). It uses about 1% of one CPU. Copies of both files are in `host/` in this repo.
- It serves JSON at **`http://192.168.4.50:9205/status`** (home network only, no login). Every 2 seconds it reads `/proc/diskstats` for the pool disks (`sda` SSD tier, `sdb` WD) and each process's I/O counters. Only processes moving data get their open files checked. A process counts as a job when it has a file open on a pool disk (a branch, `/mnt/pool`, `/mnt/slow` or `/srv/pool-nfs`) and moves at least 2 MB/s, or has a file of 512 MB or more open. Rates are averaged over about 6 seconds. Processes inside LXCs are found too, and named from `/etc/pve/lxc/<id>.conf`.
- Progress: for a file being read, the % is the read position against the file size. For an `rsync --info=progress2` run that logs to a file (like the LaCie music copy), the overall % and files left come from that log. For the mover, the overall % comes from its file list. Writes through NFS show as "NFS client" (the `pool-nfs` mergerfs process), since the NFS server itself has no files open.
- It only reads `/proc`, `/sys` and file sizes. It never writes to the pool.
- Useful fields for other tiles: `summary`, `read`, `write`, `job_count`, `top_job`, `disks[]` (per disk read/write MB/s, used and free GB), `jobs[]` (full detail) and `jobs_list[]` (the Pool jobs lines), and since 2026-12-02 `guests[]` and `guests_list[]` (per-guest load, see [Performance graphs](server.md#performance-graphs)).

Looking after it:

- Check: `systemctl status pool-transfers` on the P50, or `curl http://192.168.4.50:9205/status`.
- Restart: `systemctl restart pool-transfers`. Turn off: `systemctl disable --now pool-transfers` (the two tiles then show an error).
- Remove completely: `systemctl disable --now pool-transfers`, delete `/etc/systemd/system/pool-transfers.service` and `/usr/local/bin/pool-transfers.py`, run `systemctl daemon-reload`, then restore `homepage/config/services.yaml.bak-transfers-20261130` on LXC 110 (or delete the two tiles). The KB pages edited for this have `.bak-transfers-20261130` copies too.
- Tested 2026-11-29: the LaCie music copy showed as `rsync · rhaus-music-copy` at about 77 MB/s write, 81% overall. A 2 GB test file on the pool showed as `dd` at about 340 MB/s write, then reading with file progress; the test file was deleted.

### Disk check tile (added 2026-12-01)

A third tile, **20 TB disk check** (Performance tab), follows the burn-in of a new drive before it joins the pool. It refreshes every 60 seconds and shows:

- **Phase:** Write pass, Verify pass, SMART test, Passed, FAILED or Stopped.
- **Progress:** overall %. The write pass is the first half and the verify pass the second. During the SMART long test it shows that test's %.
- **ETA:** when the badblocks run should end, in Eastern time. It is a straight-line estimate, so it is early: a hard drive slows down toward its inner tracks, so the real finish is several hours later.
- **Errors:** "none", or the badblocks error count and bad blocks found.

The data comes from the same `pool-transfers.py` on the P50 (`burnin` in `http://192.168.4.50:9205/status`). Every 30 seconds it reads the new part of the badblocks log, and the drive's speed from `/proc/diskstats`. Every 10 minutes it reads SMART: reallocated, pending and uncorrectable sectors, temperature, and self-test progress. The JSON also has full detail: `rate`, `elapsed`, `smart_summary`, and the read, write and corruption error counts.

The 20 TB check (started 2026-11-30 19:09 Eastern, with Rowan's OK):

- **Drive:** WD Elements Desktop 20 TB. Inside: WDC WD200EDGZ-11CNKA0, serial V4G42LYC, 7200 rpm, helium. 512-byte logical and 4096-byte physical sectors, so a normal GPT partition still works after shucking.
- **Before the test:** only WD's installer files on it. SMART passed and the short self-test passed. Saved in `/root/20tb-smart-before-burnin.txt`.
- **Burn-in:** one random-pattern write pass plus a verify pass: `badblocks -wsv -b 8192 -c 512 -t random`, on `/dev/disk/by-id/ata-WDC_WD200EDGZ-11CNKA0_V4G42LYC`. It runs as the transient unit `rhaus-burnin-20tb`. Log: `/root/20tb-badblocks.log`; bad blocks: `/root/20tb-badblocks-bad.txt`. About 205 MB/s at the start. It wipes the whole drive, by design.
- **After it:** a SMART long test (about 35 h). The drive passes if badblocks reports 0 errors and SMART still shows 0 reallocated, pending and uncorrectable sectors. Then it's formatted ext4 `disk3` and added to `/mnt/slow`.

To point the tile at another drive, edit `BURNIN_JOBS` at the top of the script: name, by-id disk path, log and bad-block file. Then run `systemctl restart pool-transfers`. To remove it, set `BURNIN_JOBS = []`, restart, and delete the tile from `homepage/config/services.yaml`. Backups from this change: `/usr/local/bin/pool-transfers.py.bak-burnin-20261201` on the P50, and `services.yaml.bak-burnin-20261201` on LXC 110.

### Music and the NFS view (2026-11-30)

- The music folder is `media/music` in the pool (same level as `movies` and `tv`), owned 100000:100000. The 314 GB from the LaCie was written straight to the WD branch (`/mnt/storage/data/media/music`), not the SSD: the SSD tier had about 300 GB usable above `minfreespace`, and the mover would have shifted it all the next night anyway. New music (Lidarr, Album Scout) lands on the SSD first and the mover handles it like the rest.
- Copy: `rsync -rt --modify-window=1` over SSH from VM 101 (exFAT, so no owners or permissions), run as `rhaus-music-copy` with `systemd-run`. 13,616 files, 5,065 folders, 313,733,182,854 bytes in 70 minutes (75 MB/s). Log: `/root/music-copy-20261130.log` on the host.
- Check: file count, folder count and total bytes matched. A full checksum pass (`rsync -rcn --modify-window=1`, log `/root/music-verify-20261130.log`) found 2 files with one flipped bit each (see below). Both were copied again and then matched the LaCie byte for byte, read straight from the disk, and passed `flac -t`.
- **NFS needs its own mergerfs view.** mergerfs only works over NFS with `noforget,inodecalc=path-hash`, and changing `/mnt/pool` would have meant remounting it under every guest. So there is a second mount of the same branches, `/srv/pool-nfs` (fstab line marked "Second view of the pool"), with those options and the same create policy. Only `/srv/pool-nfs/media/music` is exported, to 192.168.4.20 (Roon) and 192.168.4.21 (musicworker): `rw,sync,no_subtree_check,all_squash,anonuid=100000,anongid=100000,fsid=<uuid>`. Backups: `/etc/fstab.bak-lidarr-20261130`, `/etc/exports.bak-lidarr-20261130`. The mount point folder is immutable, like the others.
- `.recycle` (Lidarr's recycle bin) and `usenet/complete/music` were also created on the WD branch, because the mover deletes empty folders on the SSD branch after an hour.

### Bit flips seen 2026-11-30

Four files written to the WD over two separate copies came out with exactly one bit wrong: two music files (this copy) and two photo-archive files (the archive copy). In all four, the bad byte sits at **offset 2003 (0x7D3) within a 4 KiB page**, and bit 0 went from 1 to 0 (music: 0x59 → 0x58 and 0x3d → 0x3c). The source files were fine, and the flips were stable across re-reads.

- SMART on 2026-11-30: WD short test passed, 0 reallocated, pending, uncorrectable or CRC errors (114 h). AKIRA short test passed (7,990 h), but it shows 8 CRC (link) errors. The music never touched AKIRA.
- RAM is 4 x 16 GB DDR4-2133 **without ECC**. The same position inside a page every time points to one bad memory cell that sometimes holds file data in the page cache, more than to the disk or USB.
- **Memory test, 2026-11-30 (Rowan's OK):** the P50 was rebooted with the kernel option `memtest=17` (17 test patterns over all free RAM at boot, about 95 s). It found exactly one bad spot: `bad mem addr 0x000000038c9fc7d0 - 0x000000038c9fc7d8 reserved` (about 14.2 GB in), failing only the `0x9999999999999999` pattern. That 8-byte range covers in-page offsets 2000 to 2007, so it includes 2003: this is the cell behind all four flips.
- **What protects the data now:** `memtest=17` stays in `GRUB_CMDLINE_LINUX_DEFAULT` (`/etc/default/grub`, backup `/etc/default/grub.bak-memtest-20261130`). On every boot the kernel tests again and reserves any bad address, so this cell is never used. It adds about 1.5 minutes to each boot. Check after a boot with `dmesg | grep -i "bad mem"`.
- **Which stick:** not known. The four sticks are identical Crucial Ballistix 16 GB DDR4 SO-DIMMs (BLS16G4S240FSD, slots ChannelA-DIMM0/1, ChannelB-DIMM0/1, running at 2133). The board interleaves addresses across channels and reports no address map, so the address can't be tied to a slot. Finding it means testing with sticks removed one at a time (needs someone at the P50). Leaving the reservation in place is a fine long-term fix too.
- **Rule from now on:** checksum-verify every large copy onto the pool (`rsync -rcn`, or `md5sum` on both sides), and re-copy anything that differs.

### LaCie added as `slow2` (2026-11-30)

With Rowan's OK, after a last dry run showed nothing on the LaCie was missing from the pool (13,728 files, 5,168 folders; only Roon backup files differed, by date, with identical checksums):

- Removed the USB passthrough from VM 101 (`qm set 101 --delete usb0`; old config `/root/qemu-101.conf.bak-lacie-20261130` on the host).
- The drive: LaCie P9223 enclosure with a **Seagate ST2000LM007, serial WDZ4J7DZ**, 2.00 TB, SMART passed. Checked against the WD and AKIRA serials before wiping.
- Wiped (`wipefs`, new GPT), one partition, ext4 label `slow2`, 0% reserved blocks, UUID `0a89b547-3216-497c-a8c4-9ad8f685a4a3`, mounted at `/mnt/disks/slow2` with `nofail` (mount point immutable). Branch folder `/mnt/disks/slow2/data`, owned 100000:100000.
- Added to `/mnt/slow` live (mergerfs control file, no remount) and in `/etc/fstab` (backup `/etc/fstab.bak-lacie-20261130`):

```
UUID=0a89b547-3216-497c-a8c4-9ad8f685a4a3 /mnt/disks/slow2 ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 2
/mnt/storage/data:/mnt/disks/slow2/data /mnt/slow fuse.mergerfs cache.files=off,category.create=mfs,moveonenospc=true,dropcacheonclose=true,fsname=slow,nofail,x-systemd.requires-mounts-for=/mnt/storage,x-systemd.after=mnt-disks-slow2.mount,x-systemd.before=pve-guests.service 0 0
```

- `/mnt/slow` only waits for the LaCie (`after`), it doesn't require it. If the LaCie is missing at boot, the pool still mounts without it (tested: mergerfs accepts a missing branch).
- New hard-drive writes go to whichever drive has the most free space (`mfs`), so the LaCie fills first for now. Nothing was moved onto it.
- Sizes after: `/mnt/slow` 5.4 TB (3.0 TB free), `/mnt/pool` 5.9 TB (3.4 TB free).
- Checked: a 200 MB test file written through `/mnt/slow` landed on the LaCie and read back with the same MD5 (read straight from the disk). Lidarr (7,360 files, health clean), Sonarr, Radarr, Jellyfin, Roon (8,127 tracks), Album Scout and slskd all still see their files.
- The pool transfer monitor (`/usr/local/bin/pool-transfers.py`, repo copy `host/pool-transfers.py`) now lists the LaCie as a third disk (backup `.bak-lacie-20261130`). The mover needed no change: it already writes to `/mnt/slow`.
- **Music now has no second copy.** It lives on the pool only (the WD today), like movies and TV, until the B2 backup exists.

