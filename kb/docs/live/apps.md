# Apps (live)

!!! info "Generated"
    This page is rebuilt every night by `scripts/refresh.py` from the live systems. Last refresh: **2026-12-09 05:33 EST**. Edits here are overwritten; put notes in the other pages.

9 of 9 apps answered their API; 9 of 10 web endpoints are up.


## App status

| App | Open | Checked at | Version | Detail | Health |
| --- | --- | --- | --- | --- | --- |
| Radarr | [radarr.lan](https://radarr.lan/) | http://192.168.4.29:7878 | 7.0.3.10918 | 30 movies; root free 20.49 TB | 1 warning(s) |
| Sonarr | [sonarr.lan](https://sonarr.lan/) | http://192.168.4.38:8989 | 4.0.20.3014 | 9 series | OK |
| Lidarr | [lidarr.lan](https://lidarr.lan/) | http://192.168.4.59:8686 | 3.1.6.5079 | 233 artists | OK |
| Prowlarr | [prowlarr.lan](https://prowlarr.lan/) | http://192.168.4.27:9696 | 3.1.0.5799 | indexers: altHUB, DrunkenSlug | OK |
| SABnzbd | [sabnzbd.lan](https://sabnzbd.lan/) | http://192.168.4.39:7777 | 5.1.3 | 0 in queue, Idle, 178.95 GB free | OK |
| Jellyfin | [jellyfin.lan](https://jellyfin.lan/) | http://192.168.4.40:8096 | 12.4.0 | 29 movies, 9 series, 310 episodes | OK |
| Home Assistant | [homeassistant.lan](http://homeassistant.lan/) | http://192.168.4.15 | 2026.11.2 | 0 automations, 1 lights, 9 media players | 5 warning(s) |
| Pi-hole | [pihole.lan](http://pihole.lan/admin/) | http://192.168.4.48 | v6.6 | 310,606 queries/24h, 6% blocked, 1,104,552 domains on 3 lists | OK |
| Pi-hole (backup) | [pihole-backup.lan](https://pihole-backup.lan/admin/) | http://192.168.4.49 | v6.6 | 197,019 queries/24h, 0% blocked, 1,104,552 domains on 3 lists | OK |

## Web endpoints

| Service | Open | Checked at | State |
| --- | --- | --- | --- |
| Roon Server |  | http://192.168.4.20:9330/ | up |
| Album Scout | [albumscout.lan](https://albumscout.lan/) | http://192.168.4.21:8484/ | up |
| slskd | [slskd.lan](https://slskd.lan/) | http://192.168.4.21:5030/ | up |
| Shelf Lights | [shelves.lan](https://shelves.lan/) | http://192.168.4.51:8787/ | up |
| Music Assistant | [musicassistant.lan](https://musicassistant.lan/) | http://192.168.4.15:8095/ | up |
| Hue Bridge |  | http://192.168.4.25/ | down |
| Home Assistant | [homeassistant.lan](http://homeassistant.lan/) | http://192.168.4.15/ | up |
| Jellyfin | [jellyfin.lan](https://jellyfin.lan/) | http://192.168.4.40:8096/ | up |
| Pi-hole | [pihole.lan](http://pihole.lan/admin/) | http://192.168.4.48/admin/ | up |
| Pi-hole (backup) | [pihole-backup.lan](https://pihole-backup.lan/admin/) | http://192.168.4.49/admin/ | up |

## Warnings

- **Radarr:** Indexers unavailable due to failures: DrunkenSlug (Prowlarr)
- **Home Assistant:** media_player.listening_room_dmp_a8_gen_2 is unavailable
- **Home Assistant:** light.h6004 is unavailable
- **Home Assistant:** media_player.dmp_a8_gen_2 is unavailable
- **Home Assistant:** media_player.rdmbp14 is unavailable
- **Home Assistant:** media_player.patricks_laptop is unavailable
