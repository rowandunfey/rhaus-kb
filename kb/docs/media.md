# Media stack

Prowlarr finds releases, Radarr (movies) and Sonarr (TV) pick them, SABnzbd downloads them, and Jellyfin plays them. Radarr and Sonarr copy finished files into `/data/media` (downloads sit on the SSD and the library on the hard drives, so a hardlink isn't possible).
{ .kb-lead }

`/data` is the mergerfs storage pool (`/mnt/pool` on the host, SSD first, then the hard drives; see [Storage pool design](storage-pool.md)). It is bind-mounted into LXCs 104, 106, 107 and 112. Jellyfin (108) gets `/data/media` read-only.

## Apps

| App | Address | Notes |
| --- | --- | --- |
| Prowlarr | http://192.168.4.27:9696 | Indexers DrunkenSlug and altHUB (Usenet). Apps: Radarr, Sonarr, Lidarr |
| SABnzbd | http://192.168.4.39:7777 | Only download client (no torrents). LXC 104, 2 cores, 2 GB. Newshosting, SSL, 80 connections. Downloads to `/data/usenet`. Categories: movies, tv, music (for Lidarr). Direct Unpack on, downloads pause while unpacking. See [Unpacking speed](#unpacking-speed) |
| Radarr | http://192.168.4.29:7878 | Root `/data/media/movies`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Sonarr | http://192.168.4.38:8989 | Root `/data/media/tv`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Lidarr | http://192.168.4.59:8686 | Music, LXC 112. Root `/data/media/music/artists`. See [Music](music.md#lidarr). Recyclarr doesn't manage it |
| Recyclarr | LXC 109 | Pushes TRaSH custom formats and the quality lists below, daily at midnight (`/etc/cron.d/recyclarr`). Configs in `/root/.config/recyclarr/configs/`. **Change profiles there, not in the Sonarr/Radarr UI**, or the next sync undoes it |
| Jellyfin | http://192.168.4.40:8096 | Two libraries: "Movies" (`/data/media/movies`) and "Shows" (`/data/media/tv`), realtime monitoring on, full scan every 12 h, user rowan (admin), hardware transcoding off |

Versions and counts: [Apps (live)](live/apps.md).

## Unpacking speed { #unpacking-speed }

The limit is the disk, not the CPU. `/data/usenet` (incomplete and complete) lands on `fast3`, the AKIRA SSD on the USB hub, because the pool writes new files to the SSD first. Downloading, the par2 check, unrar and Radarr's import copy all read and write that one disk. It gets no TRIM over its USB bridge, so under steady writes it slows to about 40 MB/s at 99% busy.

| Setting (SABnzbd) | Value | Why |
| --- | --- | --- |
| Direct Unpack | On (since 2026-12-05) | Unrar runs during the download, so little is left to do after it |
| Pause downloading during post-processing | On (since 2026-12-05) | Unrar gets the SSD to itself instead of fighting 80 download connections |
| par2 | par2cmdline-turbo 1.5.0 | Already the fast multi-core build |
| ionice / nice | Empty | Not needed while downloads pause |

Measured 2026-12-05: Arrival (13.7 GB) unpacked in 40 minutes (about 6 MB/s) with downloads running. Bourne Identity (17 GB) took 9 minutes (about 32 MB/s) with downloads paused. IO pressure on the P50 fell from about 85% to 40%. About 33 MB/s is still the ceiling, because unrar reads and writes the same USB SSD.

Download speed (checked 2026-12-06): the internet and the 2.5G link are not the limit (about 215 MB/s raw from the P50). SABnzbd swings between 6 and 46 MB/s because its 512 MB article cache fills while the USB SSD is busy, and Direct Unpack still writes to the SSD during downloads (the pause setting doesn't cover it). With the SSD quiet, downloads reached 60 to 70 MB/s. One server (Newshosting, 80 connections, SSL), CPU nearly idle.

To undo: set both settings back to off in SABnzbd (Config > Switches). Backup `/root/.sabnzbd/sabnzbd.ini.bak-unpack-20261205` was taken just after the change.

Not done yet (needs Rowan's choice): move SABnzbd's working folder off the USB SSD, either to the spare internal NVMe (old Windows Samsung 950 PRO, still holding an old Windows install) or to a volume on the main NVMe (about 255 GB free in local-lvm). Pointing `complete` at the same hard drive as `media/movies` would also let Radarr move files instead of copying them.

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

## History

??? abstract "Dated changes to the media stack (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-05 | *Propers and Repacks* set to **Do not Prefer** in Radarr and Sonarr through Recyclarr. |
    | 2026-12-05 | Built-in Radarr profile **Ultra-HD** deleted. Seven movies (and the Dune and Bourne collections) moved to UHD Bluray + WEB. Six remux grabs on Ultra-HD (393 GB) cancelled, blocklisted and searched again; all six re-grabbed as 2160p Blu-ray encodes with Dolby Vision (15 to 47 GB). [Which profile to pick](#which-profile-to-pick) added. |
    | 2026-12-05 | SABnzbd: Direct Unpack on and downloads pause during unpacking, because every stage was queueing on the USB SSD. See [Unpacking speed](#unpacking-speed). |
    | 2026-11-30 | SABnzbd `music` category added for Lidarr. |
    | 2026-11-29 | Sonarr, Radarr, Prowlarr and SABnzbd no longer ask for a login at home. See [Access](access.md#app-logins-on-the-home-network). Checked: SABnzbd uses 80 connections. |
    | 2026-11-28 | Quality profiles opened up to any quality. Before, Sonarr allowed WEB 2160p only, so shows with no 4K release (Fargo S1-S4, Patriot S1E1-2) were rejected with "is not wanted in profile". |
    | 2026-11-28 | Jellyfin "Shows" was empty because it last scanned before `/data/media/tv` had files. Rescanned, and Sonarr and Radarr now tell Jellyfin to refresh after each import. |
