# Music

Playback and the library run on **Roon Server** (VM 101, 192.168.4.20). Album finding runs on **musicworker** (VM 102, 192.168.4.21).

| App | Address | Notes |
| --- | --- | --- |
| Roon Server | 192.168.4.20 | Library likely on the passed-through USB drive (guess). Shares it over SMB as `//192.168.4.20/Music` |
| Album Scout | http://192.168.4.21:8484 | Rowan's app; searches MusicBrainz and Soulseek. Code in `~/album-scout`, runs as `album-scout.service` |
| slskd | http://192.168.4.21:5030 | Docker compose in `~/services/slskd`; reads Roon's share at `/mnt/roon-music` (CIFS automount, nofail) |
| Music Assistant | http://192.168.4.15:8095 | Runs inside Home Assistant |

## slskd outage, 2026-11-27

The P50 rebooted for a kernel update at 21:21 ET. musicworker came up before Roon's SMB share, slskd's container failed on the mount, and Docker doesn't retry. Fix: Roon now boots first with a 60 s delay before musicworker; slskd restarted 2026-11-28.
