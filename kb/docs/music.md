# Music

Playback and the library run on **Roon Server** (VM 101, 192.168.4.20). Album finding runs on **musicworker** (VM 102, 192.168.4.21). **Lidarr** (LXC 112, 192.168.4.59) watches for better copies of albums you already have.

Since 2026-11-30 the music lives in the storage pool at `/mnt/pool/media/music` on the P50, with the artist folders in `music/artists`. Every app reads that one folder:

| App | Sees the music at | How |
| --- | --- | --- |
| Roon (VM 101) | `/mnt/music` (library folder `/mnt/music/artists`) | NFS from the P50, `192.168.4.50:/srv/pool-nfs/media/music`. fstab: `nfs4 vers=4.2,hard,_netdev,nofail,x-systemd.automount` |
| Album Scout, slskd (VM 102) | `/mnt/roon-music` (= `music/artists`) | NFS from the P50, `.../media/music/artists`. Same path as before, so neither app's config changed |
| Lidarr (LXC 112) | `/data/media/music/artists` | Pool bind mount, like Sonarr and Radarr |
| Music Assistant (HA), Eversolo | `//192.168.4.20/Music` | Still Roon's SMB share, which now sits on top of Roon's NFS mount |

Files written over NFS are owned by 100000:100000 (`all_squash`), the same owner as the rest of the pool, so Lidarr can manage them.

The LaCie is no longer mounted. It is still passed through to VM 101 and still holds the old copy. Its fstab line in VM 101 is commented out (backup `/etc/fstab.bak-lidarr-20261130`). It is **not wiped**: that needs Rowan's OK.

| App | Address | Notes |
| --- | --- | --- |
| Roon Server | 192.168.4.20 | Library at `/mnt/music/artists`: the pool over NFS since 2026-11-30 (before that, the LaCie). 8,127 tracks, 636 albums, 232 artists before and after the switch. Shares `/mnt/music/artists` over SMB as `//192.168.4.20/Music` (user rowan only) |
| Album Scout | http://192.168.4.21:8484 | Rowan's app; searches MusicBrainz and Soulseek. Code in `~/album-scout`, runs as `album-scout.service` |
| slskd | http://192.168.4.21:5030 | Docker compose in `~/services/slskd`; reads the pool at `/mnt/roon-music` (NFS automount since 2026-11-30; before that, Roon's SMB share. Old fstab: `/etc/fstab.bak-lidarr-20261130`). Starts on boot: Docker is enabled and the container has `restart: unless-stopped` (checked 2026-11-29) |
| Music Assistant | http://192.168.4.15:8095 | Runs inside Home Assistant |

## slskd outage, 2026-11-27

The P50 rebooted for a kernel update at 21:21 ET. musicworker came up before Roon's SMB share, slskd's container failed on the mount, and Docker doesn't retry. Fix: Roon now boots first with a 60 s delay before musicworker; slskd restarted 2026-11-28.

## Lidarr

Lidarr (LXC 112, `https://lidarr.local`, http://192.168.4.59:8686) was added 2026-11-30.

- **Quality profile "Best Available"**, the default: every quality allowed, best first: Lossless (FLAC, ALAC, APE, WavPack, 24-bit) > WAV > high, mid, low, poor and trash lossy > Unknown. Upgrades on, until Lossless.
- **The existing library is indexed in place.** Root folder `/data/media/music/artists`. Rename Tracks is off and Write Metadata to Audio Files is Never, so Lidarr doesn't rename, move or retag your files. The first scan found 176 artists and mapped 7,360 files (615 unmapped). Afterwards a compare against the LaCie found no changed sizes or dates, and 40 random files had identical checksums.
- **Monitoring:** every artist is monitored with *new albums = none*, and only the 578 albums that already have files are monitored. No bulk search was run. Upgrades come from RSS only: an MP3 or AAC album is replaced when a lossless release shows up. Albums that are already lossless are left alone.
- **Recycle bin:** `/data/media/music/.recycle`, emptied after 30 days. It sits beside `artists`, so Roon, slskd and Album Scout don't see it.
- Artists found in the root folder later are added unmonitored (default monitor = None).
- Library watching and "rescan after refresh" are off. The daily *Rescan Folders* task picks up new folders.
- Downloads go to SABnzbd, category `music` (`/data/usenet/complete/music`). Indexers come from Prowlarr (app "Lidarr", full sync).
- Login: none from home addresses; Forms login from outside, same user as Sonarr. See [Access](access.md).
- Installed by hand, not with a community script: `/opt/Lidarr`, data in `/var/lib/lidarr`, `lidarr.service`, Debian 13. It updates itself (branch master).
