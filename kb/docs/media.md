# Media stack

Prowlarr finds releases, Radarr (movies) and Sonarr (TV) pick them, SABnzbd downloads them, and Jellyfin plays them. Finished files are hardlinked into `/data/media`.
{ .kb-lead }

`/data` is the mergerfs storage pool (`/mnt/pool` on the host, SSD first, then the hard drives; see [Storage pool design](storage-pool.md)). It is bind-mounted into LXCs 104, 106, 107 and 112. Jellyfin (108) gets `/data/media` read-only.

## Apps

| App | Address | Notes |
| --- | --- | --- |
| Prowlarr | http://192.168.4.27:9696 | Indexers DrunkenSlug and altHUB (Usenet). Apps: Radarr, Sonarr, Lidarr |
| SABnzbd | http://192.168.4.39:7777 | Only download client (no torrents). Newshosting, SSL, 80 connections. Downloads to `/data/usenet`. Categories: movies, tv, music (for Lidarr) |
| Radarr | http://192.168.4.29:7878 | Root `/data/media/movies`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Sonarr | http://192.168.4.38:8989 | Root `/data/media/tv`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Lidarr | http://192.168.4.59:8686 | Music, LXC 112. Root `/data/media/music/artists`. See [Music](music.md#lidarr). Recyclarr doesn't manage it |
| Recyclarr | LXC 109 | Pushes TRaSH custom formats and the quality lists below, daily at midnight (`/etc/cron.d/recyclarr`). Configs in `/root/.config/recyclarr/configs/`. **Change profiles there, not in the Sonarr/Radarr UI**, or the next sync undoes it |
| Jellyfin | http://192.168.4.40:8096 | Two libraries: "Movies" (`/data/media/movies`) and "Shows" (`/data/media/tv`), realtime monitoring on, full scan every 12 h, user rowan (admin), hardware transcoding off |

Versions and counts: [Apps (live)](live/apps.md).

## Quality profiles

Rowan's rule: accept any quality, prefer the best available, and upgrade when something better appears.

!!! warning "Change profiles in Recyclarr, not in Sonarr or Radarr"
    Recyclarr (LXC 109) rewrites the profiles every night at midnight from `/root/.config/recyclarr/configs/`. Edits made in the apps are undone.

| App | Profile | Used for | Qualities, best first | Upgrades until |
| --- | --- | --- | --- | --- |
| Sonarr | WEB-2160p | Every series | Bluray-2160p > WEB 2160p > HDTV-2160p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p (Bluray, WEB, HDTV) > 576p/480p > DVD > SDTV. No remuxes | Bluray-2160p |
| Radarr | Remux + WEB 2160p | | Remux-2160p > WEB 2160p > Bluray-2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD | Remux-2160p |
| Radarr | UHD Bluray + WEB | | Bluray-2160p > WEB 2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD | Bluray-2160p |

- Minimum custom format score is 0.
- The TRaSH "unwanted" formats still block a release: LQ, upscaled, BR-DISK, extras, bad dual groups, AV1, wrong language.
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
    | 2026-11-30 | SABnzbd `music` category added for Lidarr. |
    | 2026-11-29 | Sonarr, Radarr, Prowlarr and SABnzbd no longer ask for a login at home. See [Access](access.md#app-logins-on-the-home-network). Checked: SABnzbd uses 80 connections. |
    | 2026-11-28 | Quality profiles opened up to any quality. Before, Sonarr allowed WEB 2160p only, so shows with no 4K release (Fargo S1-S4, Patriot S1E1-2) were rejected with "is not wanted in profile". |
    | 2026-11-28 | Jellyfin "Shows" was empty because it last scanned before `/data/media/tv` had files. Rescanned, and Sonarr and Radarr now tell Jellyfin to refresh after each import. |
