# Music

Roon plays the library. Album Scout and slskd find new albums. Lidarr watches for better copies of albums already in the library. All of them read one folder in the storage pool on the P50.
{ .kb-lead }

!!! warning "The music has only one copy"
    It lives in the pool. There is no second copy until the Backblaze B2 offsite backup is set up.

## Apps

| App | Runs on | Open | What it does |
| --- | --- | --- | --- |
| Roon Server | VM 101, 192.168.4.20 | Roon app | Library and playback. 8,127 tracks, 636 albums, 232 artists |
| Album Scout | VM 102 musicworker, 192.168.4.21 | [albumscout.local](https://albumscout.local/) (:8484) | Rowan's app. Searches MusicBrainz and Soulseek |
| slskd | VM 102 musicworker, 192.168.4.21 | [slskd.local](https://slskd.local/) (:5030) | Soulseek client used by Album Scout |
| Lidarr | LXC 112, 192.168.4.59 | [lidarr.local](https://lidarr.local/) (:8686) | Upgrades lossy albums to lossless |
| Music Assistant | Inside Home Assistant, 192.168.4.15 | [musicassistant.local](https://musicassistant.local/) (:8095) | Music player inside Home Assistant. Reads the library through Roon's SMB share |

## Where the music lives

The library is `/mnt/pool/media/music` on the P50. Artist folders are in `music/artists`. Each app sees it at its own path:

| App | Path inside the app | How it gets there |
| --- | --- | --- |
| Roon (VM 101) | `/mnt/music`, library folder `/mnt/music/artists` | NFS `192.168.4.50:/srv/pool-nfs/media/music` |
| Album Scout, slskd (VM 102) | `/mnt/roon-music` (= `music/artists`) | NFS `.../media/music/artists`, automount |
| Lidarr (LXC 112) | `/data/media/music/artists` | Pool bind mount, like Sonarr and Radarr |
| Music Assistant, Eversolo | `//192.168.4.20/Music` | Roon's SMB share of `/mnt/music/artists` (user rowan only) |

- Roon's fstab options: `nfs4 vers=4.2,hard,_netdev,nofail,x-systemd.automount`.
- Files written over NFS are owned by 100000:100000 (`all_squash`), like the rest of the pool, so Lidarr can manage them.
- VM 101's fstab still has the old LaCie line, commented out. slskd's old fstab is `/etc/fstab.bak-lidarr-20261130` on VM 102.

## Roon

### How Roon notices new music

Roon only notices changes made on its own VM. Album Scout, slskd and Lidarr write from other machines over NFS, so two timers on VM 101 fill the gap:

| Timer on VM 101 | When | What it does |
| --- | --- | --- |
| `roon-nudge.timer` | Every 2 minutes | Touches each changed folder so Roon rescans it. New albums appear about 2 minutes after they land |
| `roon-nightly-restart.timer` | 2:45 AM Eastern | Restarts Roon (about a minute down). The startup scan catches anything missed and watches new artist folders |

??? info "How the nudge works, and its one gap"
    `/usr/local/sbin/roon-nudge.sh` finds files and folders under `/mnt/music/artists` that changed since its last run and have been quiet for 60 s. In each changed folder, and every folder above it, it creates and deletes a hidden `.rhaus-nudge` file, then puts the folder date back. That local change makes Roon rescan the folder. Removals are picked up the same way. Script and units are in this repo under `host/roon/`.

    **The gap.** Roon only watches folders that existed when it last started. The nudge reaches new artists through the top folder, and new albums under artists Roon already watched. It can't reach a new album under an artist folder created after Roon's last start. The nightly restart (or a manual *Force rescan*) covers that.

    The restart time is set by a drop-in, `/etc/systemd/system/roon-nightly-restart.timer.d/audit-20261202-time.conf`. Delete it to go back to 3:00, which clashes with Roon's own backup.

    **What doesn't work:** `touch` on files (Roon ignores date-only changes), nudging a folder Roon isn't watching, and Roon's periodic rescan. Roon 2.75's rescan interval (`rescandelay`) only runs for network-share locations. Using it would mean re-adding the library as an SMB location, which we decided against.

    **When testing,** use a track with dummy tags. A copy of a real track can make Roon split that album when the copy is removed.

### Roon backups

| | |
| --- | --- |
| When | Every night, 3:00 AM Eastern (set in Roon, Settings, Backups) |
| Path Roon uses | `/mnt/music/Roon Database Backups/RoonBackups` on VM 101 |
| Where it really goes | `192.168.4.50:/mnt/storage/backup/roon`: plain ext4 on the WD, beside the other backups, not in the pool |
| Alert | The **Backups** tile goes red if the newest backup is over 36 hours old |
| Run one now | Only from the Roon app: Settings, Backups, *Back up now* |

The backup share is mounted inside the music mount, at the path Roon already used. fstab line on VM 101:

```
192.168.4.50:/mnt/storage/backup/roon /mnt/music/Roon Database Backups nfs4 vers=4.2,hard,_netdev,nofail,x-systemd.requires-mounts-for=/mnt/music,x-systemd.mount-timeout=30 0 0
```

!!! note "Don't move Roon backups into the pool"
    Roon rewrites small id files in the backup folder each run. Through mergerfs over NFS that changes the file's id under the client ("NFS: server error: fileid changed" in VM 101's kernel log), and the backup fails with *Stale file handle*. The mover would also spread backup files across disks.

An older copy of the backups (about 2 GB, 2026-11-11 to 11-30) is still in the pool at `media/music/Roon Database Backups`, hidden on VM 101 by the mount. It can be deleted once new backups show up.

## Album Scout and slskd

- **Album Scout:** code in `~/album-scout` on musicworker, runs as `album-scout.service`.
- **slskd:** Docker compose in `~/services/slskd`, config `~/services/slskd/app/slskd.yml`. Starts on boot (Docker is enabled, container has `restart: unless-stopped`).
- **Share line rules.** slskd reads share lines as `[alias]path`. An alias can't contain `[` or `]`. A path that contains `]` must have no alias, and slskd names the share after the folder. Album Scout follows both rules (commit `9b579a1`). It also looks up a folder's current spelling before sharing, so folders renamed only in case still work.

## Album Scout playlists

Album Scout turns a public Apple Music playlist link into one zip to download. Paste the link on the **Playlists** page (list icon in Album Scout's header) or in the home search box. Nothing is written into the library.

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

"Share link" on a playlist gives an `https://<words>.trycloudflare.com/s/<code>` link a friend can open from anywhere. They get a small page with the playlist name and a **Download zip** button.

| Point | How |
| --- | --- |
| What is reachable | Only that page and its zip. They come from a separate tiny server on musicworker (`127.0.0.1:8485`) that answers nothing else. Album Scout itself stays home-only |
| Tunnel | Cloudflare quick tunnel: `~/.local/bin/cloudflared` on musicworker, outbound only, no router ports. It runs only while a link is live and stops by itself after |
| Expiry | 7 days (`[share] days` in `~/album-scout/config.toml`). "Stop sharing" ends a link at once. Each link counts its downloads |
| Address | Changes whenever Album Scout restarts, so older links stop working. Make a new link then |
| Turn off | `[share] enabled = false` in config.toml and restart Album Scout. Backup of the config before: `config.toml.bak-share-20261203` |

Notes: `sudo` on musicworker needs a password, so restart Album Scout from its own Settings page (or `POST /api/system/restart`). `/tmp` on musicworker is a 1.7 GB tmpfs, too small to save a big zip there for testing.

## Lidarr

Installed by hand, not with a community script: `/opt/Lidarr`, data in `/var/lib/lidarr`, `lidarr.service`, Debian 13. It updates itself (branch master).

| Setting | Value |
| --- | --- |
| Quality profile | "Best Available" (default). Every quality allowed, best first: Lossless (FLAC, ALAC, APE, WavPack, 24-bit) > WAV > lossy, high to trash > Unknown. Upgrades until Lossless |
| Root folder | `/data/media/music/artists`. Indexed in place: 176 artists, 7,360 files mapped, 615 unmapped |
| Renaming and tags | Rename Tracks off, Write Metadata Never. Lidarr never renames, moves or retags files |
| Monitoring | Every artist monitored with *new albums = none*. Only the 578 albums that have files are monitored |
| Upgrades | From RSS only, no bulk search. An MP3 or AAC album is replaced when a lossless release appears. Lossless albums are left alone |
| New artists in the folder | Added unmonitored (default monitor = None) |
| Scanning | Library watching and "rescan after refresh" off. The daily *Rescan Folders* task finds new folders |
| Recycle bin | `/data/media/music/.recycle`, emptied after 30 days. Roon, slskd and Album Scout don't see it |
| Downloads | SABnzbd, category `music` (`/data/usenet/complete/music`) |
| Indexers | From Prowlarr (app "Lidarr", full sync) |
| Login | None from home addresses. Forms login from outside, same user as Sonarr. See [Access](access.md) |

## When something goes wrong

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| A new album doesn't show in Roon | Album is under an artist folder created since Roon's last start | Wait for the 2:45 AM restart, or *Force rescan* in Roon. Check the nudge with `journalctl -u roon-nudge` (one "nudged: /Artist/Album/" line per folder) |
| Album Scout shows errors; slskd log full of `A validation error has occurred` | A share line in `slskd.yml` that slskd can't parse, often brackets in an album title. slskd then rejects its whole config | Search `docker logs slskd` for "Invalid configuration": it names the bad line. Fix it in `slskd.yml`; slskd reloads by itself (`Options updated successfully`). Rescan shares. Don't restart slskd: it may not start |
| slskd skips a share with "Could not find a part of the path" | Album folder renamed only in case after import | Point the share at the folder's current spelling |
| **Backups** tile red for Roon | Backup failed or the backup mount is missing | Check the mount on VM 101 (`findmnt "/mnt/music/Roon Database Backups"`), then *Back up now* in Roon |
| slskd down after a P50 reboot | Its music mount wasn't ready | Restart the container. Roon boots 60 s before musicworker |

## History

??? abstract "Dated changes to the music setup (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-03 | Album Scout 0.43.0: share links (Rowan's choice). |
    | 2026-12-02 | Album Scout 0.42.0: Apple Music playlists. |
    | 2026-12-02 | Roon backups moved to their own NFS share after the pool caused *Stale file handle* failures. Nightly restart moved from 3:00 to 2:45 AM. |
    | 2026-12-02 | slskd rejected its config because of brackets in "Reflections Hard Drive [Exclusive Access]". Fixed; Album Scout patched (`9b579a1`). |
    | 2026-12-01 | `roon-nudge.timer` and the nightly Roon restart added. Before this, a manual *Force rescan* was needed; Roon had missed 15 Album Scout albums. Tested with a new album and a new artist, both imported within 2 minutes. |
    | 2026-11-30 | Music copied from the LaCie into the pool and verified. Roon, Album Scout and slskd switched to NFS from the P50 (slskd used Roon's SMB share before). Roon's counts were the same before and after. LaCie wiped and added to the pool as `slow2`. |
    | 2026-11-30 | Lidarr added. After the first scan, a compare against the LaCie found no changed sizes or dates, and 40 random files had identical checksums. |
    | 2026-11-29 | Checked: slskd starts on boot. |
    | 2026-11-27 | The P50 rebooted for a kernel update at 21:21 ET. musicworker came up before Roon's SMB share, and slskd failed on the mount (Docker doesn't retry). Roon now boots first with a 60 s delay. slskd restarted 2026-11-28. |
