# Media stack

Prowlarr (indexer DrunkenSlug) feeds Radarr and Sonarr, which send to SABnzbd and hardlink finished files into `/data/media` for Jellyfin.
`/data` is the mergerfs storage pool (`/mnt/pool` on the host, SSD first then the WD disk; see [Storage pool](storage-pool.md)), bind-mounted into LXCs 104, 106, 107 and 112; Jellyfin (108) gets `/data/media` read-only.

| App | Address | Notes |
| --- | --- | --- |
| Prowlarr | http://192.168.4.27:9696 | Indexers DrunkenSlug and altHUB (Usenet). Apps: Radarr, Sonarr, Lidarr |
| SABnzbd | http://192.168.4.39:7777 | Only download client (no torrents). Newshosting, SSL, 80 connections (checked 2026-11-29). Downloads to `/data/usenet`; categories movies, tv and music (music added 2026-11-30 for Lidarr) |
| Radarr | http://192.168.4.29:7878 | Root `/data/media/movies`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Sonarr | http://192.168.4.38:8989 | Root `/data/media/tv`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Lidarr | http://192.168.4.59:8686 | Music, LXC 112. Root `/data/media/music/artists`. See [Music](music.md#lidarr). Recyclarr doesn't manage it |
| Recyclarr | LXC 109 | Pushes TRaSH custom formats and the quality lists below, daily at midnight (`/etc/cron.d/recyclarr`). Configs in `/root/.config/recyclarr/configs/`. **Change profiles there, not in the Sonarr/Radarr UI**, or the next sync undoes it |
| Jellyfin | http://192.168.4.40:8096 | Two libraries: "Movies" (`/data/media/movies`) and "Shows" (`/data/media/tv`), realtime monitoring on, full scan every 12 h, user rowan (admin), hardware transcoding off |

Versions and counts: [Apps (live)](live/apps.md).

## Quality profiles

Rule (Rowan, 2026-11-28): accept any quality, prefer the best available, upgrade when something better appears.
Each profile lists qualities best first; minimum custom format score 0. The TRaSH "unwanted" formats (LQ, upscaled, BR-DISK, extras, bad dual groups, AV1, wrong language) still block a release. "x265 (no HDR/DV)" is switched off so 1080p x265 encodes are allowed.

- Sonarr "WEB-2160p" (every series): Bluray-2160p > WEB 2160p > HDTV-2160p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p (Bluray, WEB, HDTV) > 576p/480p > DVD > SDTV. Upgrades until Bluray-2160p. Remuxes are not allowed for TV.
- Radarr "Remux + WEB 2160p": Remux-2160p > WEB 2160p > Bluray-2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD. Upgrades until Remux-2160p.
- Radarr "UHD Bluray + WEB": Bluray-2160p > WEB 2160p > HDTV-2160p > Remux-1080p > Bluray-1080p > WEB 1080p > HDTV-1080p > 720p > 576p/480p > DVD. Upgrades until Bluray-2160p.

Before 2026-11-28 Sonarr allowed WEB 2160p only, so shows with no 4K release (Fargo S1-S4, Patriot S1E1-2) were rejected with "is not wanted in profile". To revert: the Recyclarr configs have `.bak-quality-20261128` copies, and the API JSON of the old profiles is in `/root/arr-profiles-before-20261128/` on the P50.

## Naming

- Movies: `{Movie Title} ({Release Year}) {Quality Full}` in a `{Movie Title} ({Release Year})` folder.
- Episodes: `{Series Title} - S00E00 - {Episode Title} {Quality Full}`.
- Neither app has a recycle bin set.
