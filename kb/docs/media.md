# Media stack

Prowlarr (indexer DrunkenSlug) feeds Radarr and Sonarr, which send to SABnzbd and hardlink finished files into `/data/media` for Jellyfin.
`/data` is the mergerfs storage pool (`/mnt/pool` on the host, SSD first then the WD disk; see [Storage pool](storage-pool.md)), bind-mounted into LXCs 104, 106 and 107; Jellyfin (108) gets `/data/media` read-only.

| App | Address | Notes |
| --- | --- | --- |
| Prowlarr | http://192.168.4.27:9696 | One indexer, DrunkenSlug (Usenet) |
| SABnzbd | http://192.168.4.39:7777 | Only download client (no torrents). Newshosting, SSL, 20 connections. Downloads to `/data/usenet`; categories movies and tv |
| Radarr | http://192.168.4.29:7878 | Root `/data/media/movies` |
| Sonarr | http://192.168.4.38:8989 | Root `/data/media/tv`. Connect "Jellyfin" tells Jellyfin to refresh after each import, upgrade, rename or delete |
| Recyclarr | LXC 109 | Pushes TRaSH custom formats (Remux/UHD Bluray/WEB tiers, audio, streaming services) |
| Jellyfin | http://192.168.4.40:8096 | Two libraries: "Movies" (`/data/media/movies`) and "Shows" (`/data/media/tv`), realtime monitoring on, full scan every 12 h, user rowan (admin), hardware transcoding off |

Versions and counts: [Apps (live)](live/apps.md).

## Quality profiles

- Radarr "Remux + WEB 2160p": Remux-2160p and WEB 2160p.
- Radarr "UHD Bluray + WEB": Bluray-2160p, WEB 2160p, with 1080p Bluray/WEB as fallback. Both allow upgrades.
- Sonarr "WEB-2160p": WEB 2160p only, upgrades on.

## Naming

- Movies: `{Movie Title} ({Release Year}) {Quality Full}` in a `{Movie Title} ({Release Year})` folder.
- Episodes: `{Series Title} - S00E00 - {Episode Title} {Quality Full}`.
- Neither app has a recycle bin set.
