# Media stack

Prowlarr finds releases, Radarr (movies) and Sonarr (TV) pick them, SABnzbd downloads them, and Jellyfin plays them. Radarr and Sonarr hardlink finished files into `/data/media` when both land on the pool's NVMe tier (the usual case since 2026-12-06), and copy them otherwise.
{ .kb-lead }

`/data` is the mergerfs storage pool (`/mnt/pool` on the host, SSD first, then the hard drives; see [Storage pool design](storage-pool.md)). It is bind-mounted into LXCs 104, 106, 107 and 112. Jellyfin (108) gets `/data/media` read-only.

## Apps

| App | Address | Notes |
| --- | --- | --- |
| Prowlarr | http://192.168.4.27:9696 | Indexers DrunkenSlug and altHUB (Usenet). Apps: Radarr, Sonarr, Lidarr |
| SABnzbd | http://192.168.4.39:7777 | Only download client (no torrents). LXC 104, 2 cores, 4 GB. Newshosting, SSL, 80 connections. Downloads to `/data/usenet`. Categories: movies, tv, music (for Lidarr). Downloads go to its own NVMe. See [Download and unpacking speed](#unpacking-speed) |
| Radarr | http://192.168.4.29:7878 | Root `/data/media/movies`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Sonarr | http://192.168.4.38:8989 | Root `/data/media/tv`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Lidarr | http://192.168.4.59:8686 | Music, LXC 112. Root `/data/media/music/artists`. See [Music](music.md#lidarr). Recyclarr doesn't manage it |
| Recyclarr | LXC 109 | Pushes TRaSH custom formats and the quality lists below, daily at midnight (`/etc/cron.d/recyclarr`). Configs in `/root/.config/recyclarr/configs/`. **Change profiles there, not in the Sonarr/Radarr UI**, or the next sync undoes it |
| Jellyfin | http://192.168.4.40:8096 | Two libraries: "Movies" (`/data/media/movies`) and "Shows" (`/data/media/tv`), realtime monitoring on, full scan every 12 h, user rowan (admin), hardware transcoding off |

Versions and counts: [Apps (live)](live/apps.md).

## Download and unpacking speed { #unpacking-speed }

SABnzbd downloads to the internal NVMe and unpacks into the pool, which lands on the first pool SSD with room (`fast1`, then the NVMe, then `fast3`). Downloads peak at 200 to 227 MB/s.
{ .kb-lead }

| What | Where or value | Why |
| --- | --- | --- |
| Incomplete downloads | Samsung 950 PRO NVMe, host `/mnt/disks/scratch/usenet/incomplete`, mounted in LXC 104 over `/data/usenet/incomplete` (`mp1`, `backup=0`) | Fast internal disk with TRIM. Mounted at the old path because each queued job stores its full folder path |
| Complete (unpacked) | `/data/usenet/complete` in the pool, which lands on the first pool SSD with 100 GB free: `fast1` (internal SATA), then the NVMe, then `fast3` | Same disk as new library files, so Radarr and Sonarr hardlink instead of copying |
| LXC 104 | 2 cores, 4 GB RAM | Room for the bigger cache |
| Article cache | 2 GB | Rides over short disk stalls |
| Direct Unpack | On | Unpacks run during the download. Turning it off made downloads no faster |
| Pause downloading during post-processing | On | Unpacks get the disk to themselves |
| par2 | par2cmdline-turbo 1.5.0 | Fast multi-core build |
| Server | Newshosting, SSL, 80 connections | Speed varies by server and article. Drops to about 50 MB/s with an idle disk come from Newshosting's side |

Unpacks and imports land on the first pool SSD with 100 GB free (`fast1`, then the NVMe, then `fast3`) and stay there, so imports are renames on the same disk; the 05:00 mover takes them to the hard drives. When all three are under 100 GB free, new files fall through to the hard drives. The internet and the 2.5G link give about 215 MB/s raw.

Backups of the change: `/etc/fstab.bak-scratch-20261206` and `/root/104.conf.bak-nvme-20261206` on the P50, `/root/.sabnzbd/sabnzbd.ini.bak-nvme-20261206` and `sabnzbd.ini.bak-unpack-20261205` in LXC 104.

## Which profile to pick { #which-profile-to-pick }

Pick the profile in Radarr's **Add Movie** dialog. Radarr remembers the last one you used, per browser, so set it once on each device.

| Profile | When | Why |
| --- | --- | --- |
| **UHD Bluray + WEB** | Default for every movie | 4K WEB-DLs and 4K Blu-ray encodes, no 2160p remuxes. WEB-DLs carry Dolby Vision profile 5 or 8, which the Apple TV plays as real Dolby Vision. Usually 15 to 35 GB |
| Remux + WEB 2160p | Only when you want the full disc | UHD remuxes are 50 to 100 GB and usually carry Dolby Vision profile 7 (dual layer), which the Apple TV plays as HDR10. Paris, Texas is on it on purpose |
| Any, SD, HD-720p, HD-1080p, HD - 720p/1080p | Avoid | Radarr's built-in profiles. Recyclarr doesn't manage them, so no custom format scores: nothing blocks LQ, upscaled or fake-remux releases and nothing prefers Dolby Vision or Atmos |

Recyclarr manages only **UHD Bluray + WEB** (id 7) and **Remux + WEB 2160p** (id 8) in Radarr. The built-in **Ultra-HD** profile was deleted on 2026-12-05 after it let six remuxes through. See [History](#history).

!!! note "Repacks don't override scores"
    *Propers and Repacks* is **Do not Prefer** in Radarr and Sonarr (since 2026-12-05), set by Recyclarr (`media_management` in both configs). A REPACK or PROPER only gets the small Repack/Proper custom format bonus (+5 to +7), so it can't beat a better release. Before, **Prefer and Upgrade** let an untagged x265 REPACK (score 5) beat a Dolby Vision DTS:X encode (score 7800).

## Quality profiles

Rowan's rule: accept any quality, prefer the best available, and upgrade when something better appears.

!!! warning "Change profiles in Recyclarr, not in Sonarr or Radarr"
    Recyclarr (LXC 109) rewrites the profiles every night at midnight from `/root/.config/recyclarr/configs/`. Edits made in the apps are undone.

| App | Profile | Used for | Qualities, best first | Upgrades until |
| --- | --- | --- | --- | --- |
| Sonarr | WEB-2160p | Every series | Bluray-2160p > WEB 2160p > HDTV-2160p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p (Bluray, WEB, HDTV) > 576p/480p > DVD > SDTV. No remuxes | Bluray-2160p |
| Radarr | Remux + WEB 2160p | Only full-disc picks (Paris, Texas) | Remux-2160p > WEB 2160p > Bluray-2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD | Remux-2160p |
| Radarr | UHD Bluray + WEB | Every other movie (default) | Bluray-2160p > WEB 2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD | Bluray-2160p |

- Minimum custom format score is 0.
- The TRaSH "unwanted" formats still block a release: LQ, upscaled, BR-DISK, extras, bad dual groups, AV1, wrong language.
- *Propers and Repacks* is Do not Prefer, so repacks don't override scores.
- "x265 (no HDR/DV)" is switched off, so 1080p x265 encodes are allowed.
- To go back to the old profiles: the Recyclarr configs have `.bak-quality-20261128` copies, and the API JSON of the old profiles is in `/root/arr-profiles-before-20261128/` on the P50.

## Naming

- Movies: `{Movie Title} ({Release Year}) {Quality Full}` in a `{Movie Title} ({Release Year})` folder.
- Episodes: `{Series Title} - S00E00 - {Episode Title} {Quality Full}`.
- Neither app has a recycle bin set.

## Photos (Immich) { #photos-immich }

Immich is the home photo library: the iPhone app backs up new photos and videos to it, and it will also show the photo archive read-only as an External Library. It runs in Docker on LXC 113 at [immich.lan](https://immich.lan/). iCloud stays as it is; Immich is a second copy at home.
{ .kb-lead }

!!! warning "Still to do"
    - **Reserve .100 in the eero app** for LXC 113 (MAC `BC:24:11:5E:6B:28`), like Lidarr's .59.

| Setting | Value |
| --- | --- |
| Open | [https://immich.lan](https://immich.lan/) or `immich.local` (Caddy on RHaus to `192.168.4.100:2283`). Homepage tile **Immich** in the Media group, with photo and video counts |
| Users | `Rowan` (admin), created by Rowan |
| API key | `IMMICH_API_KEY` in `secrets.env` (all permissions, made by Rowan). Homepage uses it as `HOMEPAGE_VAR_IMMICH_KEY` in `/opt/rhaus/secrets.env` (widget `version: 2`) |
| External Library | "New External Library", import path `/mnt/archive` (the archive, read-only), exclusion patterns below |
| Job concurrency | Thumbnails 4, metadata 5, smart search 1, face detection 1, video conversion 1 (Administration > Settings > Job settings). **During the first archive import only:** 6 cores and 4 thumbnail jobs. Once the queues are empty (Administration > Job Queues), go back to 4 cores (`pct set 113 -cores 4`) and 2 thumbnail jobs, so Immich doesn't starve other guests |
| Phone app | Server URL `https://immich.lan` (needs the home certificate on the phone, see [HTTPS](https.md)) or `http://192.168.4.100:2283`. Away from home, with Tailscale on |
| Version | v3.4.2, pinned with `IMMICH_VERSION` in `/opt/immich/.env` |
| Guest | LXC 113 `immich`, Debian 13, unprivileged, nesting and keyctl, 6 cores during the first import (normally 4), 8 GB RAM, 2 GB swap, 48 GB root disk on `local-lvm` |
| Install | Docker CE from Docker's apt repo. `/opt/immich` (root only): the release's `docker-compose.yml` (one change: the archive mount), `.env`, and the release's `example.env` and `hwaccel.transcoding.yml` for reference. `docker-compose.yml.orig` is the unchanged file |
| Database | Postgres on the container's own disk, `/opt/immich/postgres`, never on the pool. Password `IMMICH_DB_PASSWORD` in `secrets.env` (also in `/opt/immich/.env`) |
| Machine learning | On the CPU (faces, smart search, OCR). Model cache in the Docker volume `immich_model-cache` |
| Video transcoding | On the CPU. No GPU is passed in; see below |

### Storage

| Path in Immich | Path in LXC 113 | P50 path | What | Offsite backup |
| --- | --- | --- | --- | --- |
| `/data/library`, `/data/upload` | `/data/immich/...` | `/mnt/pool/photos/immich/...` | Original photos and videos from the phones | Yes |
| `/data/profile` | same | same | Profile pictures | Yes |
| `/data/backups` | same | same | Immich's nightly database dump (02:00, keeps 14) | Yes |
| `/data/thumbs`, `/data/encoded-video` | same | same | Thumbnails and phone-friendly video copies. Immich can rebuild them | No |
| `/mnt/archive` | `/mnt/archive` (read-only, `mp1` `ro=1`) | `/mnt/slow/archive` | The photo archive, read-only twice (Proxmox mount and Docker mount) | Already in plan `files` |
| Postgres | `/opt/immich/postgres` | LXC 113 root disk | Database | In the nightly vzdump |

The photos folder is owned 100000:100000 (root in the unprivileged container), like the other pool folders. The pool mover only moves `media/`, `usenet/complete/` and `music/`, so photos that land on a pool SSD stay there until the mover is told about `photos/`.

### Backups

| What | How |
| --- | --- |
| LXC 113 (system, Docker, Postgres) | Nightly vzdump `nightly-guests` (all guests). Bind mounts are not in it |
| Originals, profile pictures, database dumps | Backrest plan `files`, nightly 03:30 to HostBrr: `/mnt/pool/photos/immich/library`, `upload`, `profile`, `backups` |
| Thumbnails, encoded video | Not backed up on purpose |

To rebuild: restore LXC 113 from its vzdump (or install it again from the table above with the same `.env`), make sure `/mnt/pool/photos/immich` is back, then `cd /opt/immich && docker compose up -d`. If only the database is lost, restore the newest dump from `/data/backups` with Immich's restore steps.

### Hardware acceleration

None for now. Video transcoding and machine learning run on the CPU.

??? info "Why the NVIDIA card isn't used, and what the Intel GPU needs"
    The P50's NVIDIA Quadro M2000M is a Maxwell card. Immich's CUDA machine learning needs a newer generation, so faces and search would stay on the CPU anyway. It could encode video (NVENC), but the NVIDIA driver in a container needs host and container drivers to match and tends to break on Proxmox kernel updates. Not worth it.

    The plan was the Intel GPU (Quick Sync) instead, but the host doesn't see it: `lspci` shows only the NVIDIA card, and `/dev/dri/renderD128` belongs to the NVIDIA card (`nouveau`). The BIOS is most likely set to *Discrete Graphics*. To use Quick Sync: set *Hybrid Graphics* in the BIOS (Config > Display) at the next planned reboot, check that `/dev/dri` gets a second render node driven by `i915`, pass that node into LXC 113 (`dev0` with the `render` group), and add `extends: file: hwaccel.transcoding.yml, service: quicksync` to `immich-server`.

### Archive exclusion patterns

Set on the External Library (Administration > External Libraries > the library > Exclusion patterns), with Immich's own defaults (`**/@eaDir/**`, `**/._*`, `**/#recycle/**`, `**/#snapshot/**`, `**/.stversions/**`, `**/.stfolder/**`). Chosen from a look at the archive's folders (2026-12-11). The archive also holds whole Mac and PC drive copies under `Other/`, with app icons, mail attachments and library caches.

| Pattern | Skips |
| --- | --- |
| `**/.DS_Store`, `**/._*`, `**/Thumbs.db`, `**/desktop.ini` | Mac and Windows system files |
| `**/@eaDir/**`, `**/#recycle/**`, `**/.Trashes/**`, `**/.Spotlight-V100/**`, `**/.fseventsd/**`, `**/$RECYCLE.BIN/**`, `**/System Volume Information/**` | NAS thumbnails, trash and drive system folders |
| `**/*.photoslibrary/resources/**`, `**/*.photoslibrary/Thumbnails/**`, `**/*.photoslibrary/database/**`, `**/*.photoslibrary/private/**` | Apple Photos thumbnails and previews (its `Masters` stay in) |
| `**/*.aplibrary/Previews/**`, `**/*.aplibrary/Thumbnails/**`, `**/*.aplibrary/Database/**` | Aperture previews (Masters stay in) |
| `**/iPhoto Library*/Data/**`, `**/iPhoto Library*/Thumbnails/**`, `**/iPhoto Library*/Previews/**` | iPhoto caches (none found, kept for safety) |
| `**/*.lrdata/**` | Lightroom previews and smart previews |
| `**/*.app/**`, `**/*.framework/**`, `**/*.kext/**`, `**/*.mpkg/**`, `**/*.lpdf/**` | Icons inside Mac apps and installers |
| `**/Library/Mail/**`, `**/Library/Caches/**`, `**/Library/Application Support/**` | Mail attachments and app caches in the copied Mac home folders |
| `**/Adobe Premiere Pro Auto-Save/**`, `**/Media Cache Files/**`, `**/Media Cache/**` | Premiere auto-saves and caches |
| `**/_Catalog/**` | The archive's own file lists |

Also excluded by default, because they aren't Rowan's photos. Remove the pattern in Administration > External Libraries to bring one back, then scan the library:

| Pattern | Skips |
| --- | --- |
| `**/Other/NASA Photo Archive/**` | The NASA photo collection |
| `**/Other/rowandunfey.com/**` | Website images |
| `**/Other/Music (VR PC)/**`, `**/Other/*/Music/**`, `**/Other/*/*/Music/**` | Album covers in the music folders of the drive copies (AKIRA Mac, P50 Windows NVMe, VR PC SATA SSD, RD Backup Drive, Rescued from failed WD Passport). Immich doesn't import audio, so the DJ sets aren't affected |

Files that match a pattern after they were imported are taken out of Immich at the next scan; the archive itself is never changed.

## History

??? abstract "Dated changes to the media stack (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-11 | Archive added as an External Library with exclusion patterns; Homepage widget; job concurrency lowered. |
    | 2026-12-11 | Immich v3.4.2 on LXC 113 for photos (phone uploads, archive read-only). See [Photos (Immich)](#photos-immich). |
    | 2026-12-05 | *Propers and Repacks* set to **Do not Prefer** in Radarr and Sonarr through Recyclarr. |
    | 2026-12-05 | Built-in Radarr profile **Ultra-HD** deleted. Seven movies (and the Dune and Bourne collections) moved to UHD Bluray + WEB. Six remux grabs on Ultra-HD (393 GB) cancelled, blocklisted and searched again; all six re-grabbed as 2160p Blu-ray encodes with Dolby Vision (15 to 47 GB). [Which profile to pick](#which-profile-to-pick) added. |
    | 2026-12-06 | SABnzbd downloads moved to the wiped old-Windows NVMe, RAM 4 GB, cache 2 GB. Downloads now peak at 200+ MB/s. |
    | 2026-12-05 | SABnzbd: Direct Unpack on and downloads pause during unpacking, because every stage was queueing on the USB SSD. See [Unpacking speed](#unpacking-speed). |
    | 2026-11-30 | SABnzbd `music` category added for Lidarr. |
    | 2026-11-29 | Sonarr, Radarr, Prowlarr and SABnzbd no longer ask for a login at home. See [Access](access.md#app-logins-on-the-home-network). Checked: SABnzbd uses 80 connections. |
    | 2026-11-28 | Quality profiles opened up to any quality. Before, Sonarr allowed WEB 2160p only, so shows with no 4K release (Fargo S1-S4, Patriot S1E1-2) were rejected with "is not wanted in profile". |
    | 2026-11-28 | Jellyfin "Shows" was empty because it last scanned before `/data/media/tv` had files. Rescanned, and Sonarr and Radarr now tell Jellyfin to refresh after each import. |
