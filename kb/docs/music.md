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

The LaCie was wiped on 2026-11-30 and is now part of the pool (`slow2`), so the pool holds the only copy of the music. Its old fstab line in VM 101 is still there, commented out.

| App | Address | Notes |
| --- | --- | --- |
| Roon Server | 192.168.4.20 | Library at `/mnt/music/artists`: the pool over NFS since 2026-11-30 (before that, the LaCie). 8,127 tracks, 636 albums, 232 artists before and after the switch. Shares `/mnt/music/artists` over SMB as `//192.168.4.20/Music` (user rowan only) |
| Album Scout | http://192.168.4.21:8484 | Rowan's app; searches MusicBrainz and Soulseek. Code in `~/album-scout`, runs as `album-scout.service` |
| slskd | http://192.168.4.21:5030 | Docker compose in `~/services/slskd`; reads the pool at `/mnt/roon-music` (NFS automount since 2026-11-30; before that, Roon's SMB share. Old fstab: `/etc/fstab.bak-lidarr-20261130`). Starts on boot: Docker is enabled and the container has `restart: unless-stopped` (checked 2026-11-29) |
| Music Assistant | http://192.168.4.15:8095 | Runs inside Home Assistant |

## How Roon notices new music

Roon watches its library folder for changes (inotify). That only reports changes made on the Roon VM itself. Album Scout and slskd (VM 102) and Lidarr (P50) write over NFS from other machines, so Roon never hears about their albums. Before 2026-12-01 that meant a manual *Force rescan* (Roon had missed 15 Album Scout albums from the night before).

**Fix (2026-12-01): `roon-nudge.timer` on VM 101.** Every 2 minutes `/usr/local/sbin/roon-nudge.sh` finds files and folders under `/mnt/music/artists` that changed since its last run and have been quiet for 60 s. In each changed folder, and every folder above it, it creates and deletes a hidden `.rhaus-nudge` file, then puts the folder date back. That local change makes Roon rescan the folder. New albums show up about 2 minutes after they land. Script and units are in this repo under `host/roon/`. Log: `journalctl -u roon-nudge` (one "nudged: /Artist/Album/" line per folder).

Tested 2026-12-01: an album added under an existing artist and a brand-new artist, both written on the P50, were imported within 2 minutes with nothing done on VM 101. Removals are picked up the same way.

**The one gap.** Roon only watches folders that existed when it last started (watch count stays at the startup number). The nudge reaches new artists through the top folder, and new albums under artists Roon was watching at startup. It cannot reach a new album under an artist folder created *after* Roon's last start. A Roon restart, or a manual *Force rescan*, fixes that. So Roon restarts every night at 2:45 AM Eastern (`roon-nightly-restart.timer` on VM 101, Rowan's choice 2026-12-01; about a minute down). It was 3:00, the same minute as Roon's own backup, so the 2026-12-02 audit moved it 15 minutes earlier with a drop-in, `/etc/systemd/system/roon-nightly-restart.timer.d/audit-20261202-time.conf` (delete it to go back to 3:00). The startup scan picks up anything missed and re-creates watches for every folder.

What doesn't work: `touch` on files (Roon ignores date-only changes), nudging a folder Roon isn't watching, and Roon's periodic rescan. Roon 2.75 has a rescan interval (`rescandelay`), but it only runs for network-share locations, not a local folder like this NFS mount. Getting it would mean re-adding the library as an SMB location, which we decided against.

When testing, use a track with dummy tags. A copy of a real track can make Roon split that album when the copy is removed.

## Roon backups

Roon backs up its database every night at 3:00 AM Eastern (Roon Settings, Backups) to `/mnt/music/Roon Database Backups/RoonBackups`. That folder is chosen in Roon and lived on the LaCie with the music.

Since 2026-12-02 that path on VM 101 is its own NFS mount: `192.168.4.50:/mnt/storage/backup/roon` (plain ext4 on the WD, next to the other backups, not in the pool). It sits inside the music mount, so Roon still sees the same path and no Roon setting changed. fstab line on VM 101:

```
192.168.4.50:/mnt/storage/backup/roon /mnt/music/Roon Database Backups nfs4 vers=4.2,hard,_netdev,nofail,x-systemd.requires-mounts-for=/mnt/music,x-systemd.mount-timeout=30 0 0
```

Why not the pool: on 2026-12-01 the backup failed with *Stale file handle*. Roon rewrites small id files in the backup folder each run, and through mergerfs over NFS that changes the file's id under the client ("NFS: server error: fileid changed" in VM 101's kernel log). The music itself is fine with that; the backup is not. The mover would also have spread backup files across disks.

The old backups (2026-11-11 to 11-30) were copied over, so Roon still lists them. The original copy is still in the pool at `media/music/Roon Database Backups` (about 2 GB, hidden on VM 101 by the mount); it can be deleted once new backups show up. The **Backups & jobs** tile goes red if the newest backup is more than 36 hours old. Roon can only start a backup from its own app (Settings, Backups, *Back up now*); there is no command line for it.

## slskd outage, 2026-11-27

The P50 rebooted for a kernel update at 21:21 ET. musicworker came up before Roon's SMB share, slskd's container failed on the mount, and Docker doesn't retry. Fix: Roon now boots first with a 60 s delay before musicworker; slskd restarted 2026-11-28.

## slskd config rejected, 2026-12-02

Symptom: errors in Album Scout, and slskd's log fills with `Error resolving search response ... A validation error has occurred`.

Cause: slskd reads share lines as `[alias]path` and takes the alias up to the bracket. An album title with `[` or `]` in it (here "Reflections Hard Drive [Exclusive Access]") leaves a line slskd can't parse, and it rejects the whole `slskd.yml`. slskd keeps running and stays logged in, but anything that reads its settings fails: every incoming search, and the `/api/v0/options` and `/api/v0/session` calls (HTTP 500). Restarting won't help and may stop it starting at all.

Check: `docker logs slskd 2>&1 | grep -A3 "Invalid configuration"` names the bad line. Fix the line in `~/services/slskd/app/slskd.yml`; slskd reloads the file on its own (look for `Options updated successfully`), then rescan shares.

Rules for share lines: no `[` or `]` in an alias, and a path that contains `]` must have no alias at all (slskd then names the share after the folder). Album Scout follows both since commit `9b579a1`. It also now looks up the folder's current spelling before sharing, because an album folder renamed only in case after import (`Charli XCX` to `Charli xcx`) left a share slskd skipped with "Could not find a part of the path".

## Album Scout playlists

Album Scout 0.42.0 (2026-12-02) turns a public Apple Music playlist link into one zip to download. Paste the link on the **Playlists** page (list icon in Album Scout's header) or in the home search box. Nothing is written into the library. { .kb-lead }

| Step | What happens |
| --- | --- |
| Read | The public playlist page (music.apple.com) is read from musicworker. No Apple account. Title, curator and each song's artist, title, album and length come from the page's own JSON |
| Library | Songs already in `/mnt/roon-music` are used as they are (read only). Match: title from the file name, or the title tag when the name says nothing, plus length within 4 s of Apple's. Copies on the playlist's own album come first, then the best format |
| Soulseek | The rest are searched one at a time. A file must name the artist in its path, fit the title without being another version (live, remix, edit) and agree on length. Lossless first, then highest resolution. If no lossless copy exists, the best MP3 is taken. A peer that never starts, stalls or fails is dropped and the next copy tried (up to 5) |
| Store | Finished downloads pass the decode check and move out of slskd's downloads folder to `~/.local/share/album-scout/playlists/<id>/files/` on musicworker (VM disk, not the pool) |
| Zip | `NN - Artist - Title.ext` in playlist order, an `.m3u8`, and `Missing songs.txt`. Built while it downloads, so it takes no extra disk space |

<div class="kb-nofilter" markdown>

| Button | Does |
| --- | --- |
| Download zip | Everything ready so far (works before the playlist finishes) |
| Skip / Try again | Per song |
| Look again for missing | Searches Soulseek again for every song not found |
| Update from Apple Music | Reads the playlist again; new songs are added |
| Share link | A link a friend outside the home can open to download this zip (see below) |
| Delete | Removes the playlist and its downloaded songs. Library files are never touched |

</div>

??? info "First run (Rowan's 67-song playlist, 2026-12-02)"
    19 songs came from the library, 44 were downloaded, 4 were not on Soulseek. About 20 minutes, 1.9 GB zip. 10 downloads are MP3 because no FLAC was shared. Playlist id `p3ebf8cfacc`. Code: github `rowandunfey/album-scout` PR #1 (branch `claude/project-thread-9auhsq`).

### Share links

"Share link" on a playlist (Album Scout 0.43.0, Rowan's choice 2026-12-03) gives an `https://<words>.trycloudflare.com/s/<code>` link a friend can open from anywhere. They get a small page with the playlist name and a **Download zip** button.

| Point | How |
| --- | --- |
| What is reachable | Only that page and its zip. They come from a separate tiny server on musicworker (`127.0.0.1:8485`) that answers nothing else. Album Scout itself stays home-only |
| Tunnel | Cloudflare quick tunnel: `~/.local/bin/cloudflared` on musicworker, outbound only, no router ports. It runs only while a link is live and stops by itself after |
| Expiry | 7 days (`[share] days` in `~/album-scout/config.toml`). "Stop sharing" ends a link at once. Each link counts its downloads |
| Address | Changes whenever Album Scout restarts, so older links stop working. Make a new link then |
| Turn off | `[share] enabled = false` in config.toml and restart Album Scout. Backup of the config before: `config.toml.bak-share-20261203` |

Notes: `sudo` on musicworker needs a password, so restart Album Scout from its own Settings page (or `POST /api/system/restart`). `/tmp` on musicworker is a 1.7 GB tmpfs, too small to save a big zip there for testing.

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
