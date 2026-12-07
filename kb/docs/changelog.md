# Changelog

Every change to the setup, newest first. Sort by a column or filter, for example `Music` or `2026-11-29`. Long entries have their full notes in [Details](#details) at the bottom.

| Date | Area | Change |
| --- | --- | --- |
| 2026-12-07 | Backups | **Offsite backup** to a 3 TB HostBrr storage box: restic over rclone (FTPS, port 21; the box has no SFTP) to repo `p50-restic`. Nightly 03:00: newest guest backups (keep 7), then the photo archive (`/mnt/slow/archive`), Roon backups, host config, Home CA and archive records (keep 7 daily, 4 weekly, 12 monthly). Weekly re-read of a quarter of the data (Sundays 12:00). Music, movies and TV are left out on purpose (can be downloaded again). Test: 5 to 10 MB/s upload, full check and restore OK. First upload (about 1.3 TB) started 2026-12-06 21:59 and takes 2 to 3 days. Passwords in `secrets.env` (`HOSTBRR_*`, `RESTIC_PASSWORD`); keep `RESTIC_PASSWORD` in Bitwarden too. See [Offsite copy](backup-rebuild.md#offsite-copy) |
| 2026-12-07 | Dashboard | New **Offsite backup** tile in the Status row: state, progress, speed and time left, last good run. Reads `http://192.168.4.50:9205/offsite`, a new route on `pool-transfers.service`. See [Status tiles](runbook.md#status-tiles) |
| 2026-12-07 | Backups | Backblaze Computer Backup running on RD-G16 (licence moved from an unused computer), covering `C:` and `D:` including `D:\Archive`. See [Backups](backup-rebuild.md#what-gets-backed-up) |
| 2026-12-06 | Network | Added .lan names for all services (Pi-hole records + Caddy), for use over Tailscale. See [.lan names](network.md#lan-names) |
| 2026-12-06 | Network | Checked slow Infuse start at the parents' house (Andor S01E01, 4K HEVC, 19.7 Mb/s, direct play, no transcoding). Tailscale path is direct (no relay, 30 ms). Home upload about 104 Mb/s (Cloudflare test from the P50), disk read 80 MB/s. The Apple TV only took 1 to 3 Mb/s while data queued up in tailscaled on the P50, so the limit is on the far side (their internet, Wi-Fi or the Apple TV). Nothing changed. See [Tailscale](network.md#tailscale) |
| 2026-12-06 | Network | Jellyfin reachable over **Tailscale** at `100.79.228.80:8096` (or `p50.tailb6b73c.ts.net:8096`) for Infuse on the parents' Apple TV: `tailscale serve --bg --tcp 8096 tcp://192.168.4.40:8096` on the P50 (persists; undo `tailscale serve --tcp=8096 off`). No subnet route needed on the far end. Tested from musicworker over the tailnet. See [Tailscale](network.md#tailscale) |
| 2026-12-06 | Storage | NVMe (`/mnt/disks/scratch/pool`) added as the **first SSD branch** of `/mnt/pool` and `/srv/pool-nfs`, ahead of `fast3`, live through the mergerfs control file (no downtime). fstab updated (`x-systemd.requires-mounts-for=/mnt/disks/scratch`), mover now drains the NVMe too, pool monitor shows it. New files from every app land on internal NVMe; Radarr hardlinks tested OK. Backups `*.bak-pool-nvme-20261206`. See [Storage pool design](storage-pool.md#drives) |
| 2026-12-06 | Media | Deleted the stale 27 GB copy of SABnzbd's old incomplete folder on `fast3` (`/mnt/disks/fast3/pool/usenet/incomplete`, now empty; Rowan's OK). LXC 104 has the NVMe mounted over that path, so SABnzbd couldn't see it |
| 2026-12-06 | Media | SABnzbd downloads moved off the USB SSD: Samsung 950 PRO NVMe (old Windows) wiped with Rowan's OK, ext4 `sabscratch` at `/mnt/disks/scratch`, mounted in LXC 104 over `/data/usenet/incomplete`. 24.6 GB of partial downloads moved, all 15 queued jobs kept. LXC 104 RAM 2 to 4 GB, SAB cache 512 MB to 2 GB. Direct Unpack tested off and left on. Downloads now peak at 200 to 227 MB/s (were 6 to 46). See [Download and unpacking speed](media.md#unpacking-speed) |
| 2026-12-06 | Media | Checked SABnzbd download speed after the 2.5G move: the link and internet give about 215 MB/s, but SABnzbd gets 6 to 46 MB/s because the USB SSD `fast3` is the limit. Nothing changed. Options offered: NVMe download folder, Direct Unpack off for now, bigger article cache. See [Unpacking speed](media.md#unpacking-speed) |
| 2026-12-06 | Network | **LAN speed test**: OpenSpeedTest container `speedtest` in LXC 110 (`compose.yaml`), published directly on port 3000 (not through Caddy, which would slow it). `speedtest.local` (new `avahi-alias@speedtest`) redirects to `http://speedtest.local:3000/`. New **Speed test** tile in the Network group. First check from RD-G16 on 6 GHz Wi-Fi (link 1441 Mb/s): about 530 to 700 Mb/s download; LXC 110 CPU stayed low. See [LAN speed test](network.md#lan-speed-test) |
| 2026-12-05 | Network | P50 moved to 2.5 GbE: `vmbr0` now bridges the USB adapter `nic2` (RTL8156B, 2500 Mb/s full duplex, to the new 2.5G switch) instead of the built-in `nic0`, keeping IP .50 and MAC 50:7b:9d:fa:87:67. Done with a 5-minute automatic rollback armed, cancelled after checks (gateway, internet, RHaus, Jellyfin, HA, Roon, Album Scout, Lidarr, both Pi-holes, NFS clients, Tailscale). New `rhaus-net-fallback.service` puts `nic0` back in the bridge at boot if `nic2` has no link. Before the switch the P50 was offline about 50 minutes (14:41 to 15:32) because the built-in port's cable was unplugged first. See [Server](server.md#ports-and-connections) |
| 2026-12-05 | Media | SABnzbd unpacking was slow: downloads, par2, unrar and Radarr's import copy all hit `fast3` (AKIRA SSD on USB, no TRIM), 99% busy at about 40 MB/s, so 4K unpacks took 18 to 40 minutes. Turned on **Direct Unpack** and **Pause downloading during post-processing** (SAB API, no restart). Unpacking went from about 6 MB/s to about 32 MB/s (17 GB in 9 minutes). Moving the download folder off the USB SSD is still open. See [Unpacking speed](media.md#unpacking-speed) |
| 2026-12-05 | Media | Radarr and Sonarr *Propers and Repacks* set to **Do not Prefer** (TRaSH), through Recyclarr (`media_management: propers_and_repacks: do_not_prefer` in both configs, backups `*.bak-repacks-20261205`). Repacks now only get the +5 to +7 custom format bonus instead of beating higher scores. See [Media](media.md#which-profile-to-pick) |
| 2026-12-05 | Media | Radarr's built-in **Ultra-HD** profile deleted: it allowed 2160p remuxes with no custom format scores, and grabbed six remuxes (393 GB, three of them NAHOM "BDRemux" x265 re-encodes). Those six cancelled and blocklisted; seven movies and the Dune and Bourne collections moved to **UHD Bluray + WEB**; searched again. New grabs: 2160p Blu-ray encodes with Dolby Vision, 15 to 47 GB. See [Which profile to pick](media.md#which-profile-to-pick). [Details](#d-radarr-ultrahd) |
| 2026-12-05 | Server | Health scan: all clear. No kernel or failed-unit errors, 13/13 guests running and backed up, every app answers through Caddy, SMART passed on every disk (CRC counts unchanged: AKIRA 8, slow2 2). Still open: nic2 has no link (2.5 GbE switch due), VM 102 has no guest agent, old `Roon Database Backups` folder still in `media/music`, no SMART long test on `disk3` |
| 2026-12-04 | Storage | 20 TB burn-in **passed**: badblocks write and verify finished 03:36 after 80 h 27 min, 0 bad blocks, 0 reallocated, pending or CRC. Formatted and added to `/mnt/slow` as `disk3` (pool now 25 TB). Disk check tile removed. The SMART long test was skipped (Rowan's choice); a short test passed at 83 h. UUID `d9619f3f-9efd-47f3-86b4-18d2eef517c0`, on a USB-A port. See [Storage pool design](storage-pool.md#drives) |
| 2026-12-03 | Music | Album Scout 0.43.0: **share links**. "Share link" on a playlist makes a 7-day link a friend outside the home can open to download its zip, through a Cloudflare quick tunnel that runs only while a link is live (`cloudflared` in `~/.local/bin` on musicworker, no router ports). `[share] enabled = true` in Album Scout's config.toml (backup `config.toml.bak-share-20261203`). See [Music](music.md#share-links) |
| 2026-12-02 | Music | Album Scout 0.42.0: **playlists**. Paste a public Apple Music playlist link; songs in the library are used as they are, the rest come from Soulseek, and the result downloads as a zip. Nothing goes into the library. First test: 67 songs, 19 from the library, 44 downloaded, 4 not found. Deployed from branch `claude/project-thread-9auhsq` (PR #1). See [Music](music.md#album-scout-playlists) |
| 2026-12-02 | Dashboard | Dashboard tidy: three Status tiles (Backups tiles merged), new **Performance** tab with live Glances graphs and a Guest load list, quick launch, one Admin row of links. Glances on the P50 (port 61208). See [Performance graphs](server.md#performance-graphs). [Details](#d-dashboard-tidy) |
| 2026-12-02 | KB | KB pages reformatted for scanning: sortable tables with filter boxes, a summary at the top of each page, current state in the body, and dated history folded at the bottom. Changelog gained an Area column. Format rules: [Runbook](runbook.md#how-to-write-a-kb-page) |
| 2026-12-02 | Music | **Roon backups were failing** after the music moved into the pool (*Stale file handle*). Moved them to their own NFS share at the same path; Roon nightly restart moved to 2:45 AM; new **Backups & jobs** tile. See [Music](music.md#roon-backups). [Details](#d-roon-backups) |
| 2026-12-02 | Music | slskd rejected its whole config because of brackets in an album title, so every Soulseek search failed. Share line fixed, Album Scout patched (`9b579a1`). See [Music](music.md#album-scout-and-slskd). [Details](#d-slskd-brackets) |
| 2026-12-01 | Music | Roon now notices music written from other machines: `roon-nudge.timer` every 2 minutes, plus a nightly Roon restart. See [Music](music.md#how-roon-notices-new-music). [Details](#d-roon-nudge) |
| 2026-12-01 | Storage | New 20 TB drive on the P50; burn-in started (about 2.5 days) before it joins the pool as `disk3`. New **20 TB disk check** tile; powered hub on the Thunderbolt port. See [Storage pool design](storage-pool.md#disk-check-tile-added-2026-12-01). [Details](#d-20tb) |
| 2026-12-01 | Server | LaCie (`slow2`) and AKIRA (`fast3`) moved to the powered hub on the Thunderbolt port (own 10 Gbps bus, both UAS), with the pool guests shut down for about 10 minutes; all apps checked healthy after. 2.5G USB adapter (RTL8156B) prepared as `nic2`: name pinned by MAC, USB power-saving off, `iface nic2 inet manual`, not in a bridge yet (no cable). See [Server](server.md#ports-and-connections) |
| 2026-11-30 | Archive | Old Windows NVMe archived: 1,336 new files (29.9 GB), verified on D: and the P50. **Not on the T7 Shield yet.** See [report](archive/p50-oldwin-nvme-report.md). [Details](#d-oldwin-nvme) |
| 2026-11-30 | Storage | LaCie wiped and added to the pool as `slow2`. Music now has only the pool copy. See [Storage pool design](storage-pool.md#lacie-added-as-slow2-2026-11-30). [Details](#d-lacie) |
| 2026-11-30 | Archive | Third photo archive copy on the P50, verified by SHA-256; 2 bit-flipped files re-copied. See [Storage](storage.md#refreshing-the-p50-archive-copy). [Details](#d-p50-archive) |
| 2026-11-30 | Server | P50 rebooted with `memtest=17` (Rowan's OK): one bad RAM address found and reserved (`0x38c9fc7d0`, in-page offset 2000 to 2007, the cause of the bit flips). `memtest=17` kept in GRUB so it's reserved at every boot. First full reboot since the pool was built: pool, NFS and all guests came back cleanly |
| 2026-11-30 | Music | Lidarr added (LXC 112, .59): library indexed in place, no renames, only albums with files monitored. See [Music](music.md#lidarr). [Details](#d-lidarr) |
| 2026-11-30 | Network | `lidarr.local` (http and https), Lidarr dashboard tile in Media, Lidarr row on the live Apps page. Login like Sonarr (none at home) |
| 2026-11-30 | Music | Music moved into the pool: LaCie copied to `media/music` (13,616 files, 313.7 GB) and checksum-verified. Roon (`/mnt/music`), Album Scout and slskd (`/mnt/roon-music`) now read it over NFS from the P50 (`/srv/pool-nfs`). Roon library unchanged (8,127 tracks). LaCie unmounted, **not wiped** |
| 2026-11-30 | Server | Two single-bit flips found in the music copy, same spot as two in the photo-archive copy (offset 2003 in a 4 KiB page, bit 0 cleared). Bad files re-copied and verified. SMART clean on the WD; likely a RAM fault (non-ECC). See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30) |
| 2026-11-30 | Access | Root SSH access to musicworker (Rowan) |
| 2026-11-30 | Storage | Pool transfer monitoring: `pool-transfers.service` on the P50 serves live pool disk speeds and active copy/move jobs at `http://192.168.4.50:9205/status`; new **Pool transfers** and **Pool jobs** tiles in the dashboard's Status row (5 s refresh). See [Transfer monitoring](storage-pool.md#transfer-monitoring) |
| 2026-11-29 | Archive | Copies of PC-only files: archive plans in the KB, scripts in `archive-scripts/`, records on the P50. Secrets go to Bitwarden. [Details](#d-g16-copies) |
| 2026-11-29 | DNS | eero DNS set to Custom DNS, Primary 192.168.4.48, Secondary 192.168.4.49 (Rowan, in the eero app); a Windows PC got both after renewing |
| 2026-11-29 | HTTPS | Home root certificate installed on RD-G16 (Current User store), checked by thumbprint |
| 2026-11-29 | HTTPS | HTTPS for the `.local` names: Caddy runs its own CA "RHaus Home CA" (root valid to 2036-10-07, SHA-256 starts `ED:51:7F:E9`). Every RHaus name answers on both `http://` and `https://`, no redirect. Port 443 (tcp+udp) published. See [HTTPS and the home certificate](https.md) |
| 2026-11-29 | HTTPS | Caddy data (incl. the CA key) moved to a bind mount `/opt/rhaus/caddy/data` (root-only, gitignored); before, it lived only inside the container |
| 2026-11-29 | HTTPS | `proxmox.local` now proxies to Proxmox over HTTPS (with the home cert) instead of redirecting to `https://192.168.4.50:8006`; `http://proxmox.local` redirects to `https://proxmox.local`. Login and console websocket tested |
| 2026-11-29 | HTTPS | Certificate install page at `http://rhaus.local/cert/` (`/opt/rhaus/cert/`), plus an "Install certificate" tile in the dashboard's Knowledge base group (now 4 columns) |
| 2026-11-29 | HTTPS | Dashboard tile links and the Proxmox bookmark switched to `https://<name>.local` (Home Assistant and Pi-hole stay `http://`); KB `site_url` now `https://rhaus.local/kb/` |
| 2026-11-29 | HTTPS | New nightly CA backup on the P50: `rhaus-caddy-ca-backup.timer` 02:20, keeps 7 in `/mnt/storage/backup/caddy-ca/`. Backups page has the CA restore step |
| 2026-11-29 | Access | Sonarr, Radarr, Prowlarr: Authentication Required = Disabled for Local Addresses, plus Allowed Hosts and Trusted Networks `192.168.4.0/22`; services restarted. See [Access](access.md#app-logins-on-the-home-network) |
| 2026-11-29 | Access | SABnzbd: web username and password cleared (`inet_exposure = 0`, API key unchanged) |
| 2026-11-29 | Access | slskd: web login turned off (`web.authentication.disabled: true`), Album Scout API key kept |
| 2026-11-29 | DNS | Backup Pi-hole: LXC 111 "pihole-backup" at 192.168.4.49 (Debian 13, Pi-hole v6.6, static IP, starts first). Password in `PIHOLE_BACKUP_PASSWORD`. Covered by the nightly guest backup (the job backs up all guests) |
| 2026-11-29 | DNS | Backup Pi-hole: hourly one-way sync from the Pi with nebula-sync v0.11.3 on LXC 110 (`pihole-sync.timer`, :20); first sync verified with `pihole-compare.py` |
| 2026-11-29 | DNS | Backup Pi-hole: `pihole-backup.local` name, dashboard tile with Pi-hole widget, and a row on the live Apps page |
| 2026-11-29 | DNS | New runbook page: [Updating the Pi-hole safely](pihole-update.md). Network, Server and Backups pages updated for LXC 111 |
| 2026-11-29 | Storage | KB check (Storage pool): SABnzbd `usenet/incomplete` is empty; the 240 GB and 430 GB figures were wrong. Warning box, data table and Phase 0 cleanup item corrected |
| 2026-11-29 | Storage | KB check (Storage pool): WD figures now 985 GB used (TV 740, movies 116, backups 130 GB), SMART 102 h clean; thin pool 30.4%; mergerfs installed, snapraid not yet; reboot test still pending (last boot 2026-11-27) |
| 2026-11-29 | Storage | KB check (Storage pool): third archive copy size 850 GB → 1.14 TB |
| 2026-11-29 | Storage | KB check (Storage): LaCie confirmed as Roon's music drive (Porsche Mobile 2 TB, 294 GB used); T7 Shield free space ~25 → 24.6 GB |
| 2026-11-29 | Server | KB check (Server, Music): VM 101's USB passthrough confirmed as the LaCie, mounted `/mnt/music`, share path `/mnt/music/artists`; VM 102 still has no guest agent |
| 2026-11-29 | Music | KB check (Music, Open questions): slskd starts on boot (Docker enabled, `restart: unless-stopped`) |
| 2026-11-29 | Network | KB check (Network): Pi-hole is a Raspberry Pi Zero W Rev 1.1; eero satellites confirmed; .28 Eversolo DMP-A8 Gen 2, .36 Apple TV 4K, .43 WiiM Mini, .23/.35 TP-Link Matter devices; quiet devices listed by maker |
| 2026-11-29 | Smart home | KB check (Smart home): shelf strips are .30 (left) and .32 (right); Floor Lamp available again; The Yorkies' 3 HA entries are one per integration, not duplicates |
| 2026-11-29 | Media | KB check (Media): SABnzbd uses 80 Newshosting connections, not 20 |
| 2026-11-29 | Backups | KB check (Backups): app config sizes re-measured |
| 2026-11-29 | Other | KB check (Open questions): Home Assistant's first automatic backup succeeded 02:00; SABnzbd and device questions closed; new questions added for the remaining unknown devices and the 2.5-inch bay |
| 2026-11-29 | Archive | Silicon Power 2 TB backup drive imported (216,044 new files, 230 GB) into both archive copies; archive now 330,613 files, 1.14 TB. T7 Shield nearly full |
| 2026-11-29 | Network | Added friendly .local names for all main services (avahi aliases + Caddy on LXC 110). |
| 2026-11-28 | Dashboard | RHaus nightly refresh: the systemd unit had no HOME, so git could not find its identity and the commit step failed (the 05:30 run would have failed too). Added Environment=HOME=/root |
| 2026-11-28 | Media | Quality: Sonarr and Radarr profiles now accept any quality, best first, with upgrades (Sonarr was WEB 2160p only, so shows with no 4K release never downloaded). Changed in the Recyclarr configs. Radarr Connect "Jellyfin" added. Searched all missing episodes |
| 2026-11-28 | Media | Jellyfin "Shows" was empty: it had last scanned at 11:59 when `/data/media/tv` was still empty, so it never watched that folder. Ran a library scan (87 episodes found) and added a Sonarr Connect "Jellyfin" that refreshes the library on every import |
| 2026-11-28 | Dashboard | Dashboard: Status tiles (Needs attention, Backups, Storage pool) fed by a 15-minute host status script on the P50; live Server page gains backup results and a pool section; KB refresh moved to 05:30, after the mover |
| 2026-11-28 | Storage | Storage pool: AKIRA SSD formatted ext4 `fast3`, mergerfs `/mnt/pool` (SSD + WD), media containers 104/106/107/108 now mount the pool. Nightly mover at 05:00 |
| 2026-11-28 | Server | VM 102 musicworker: disk discard + SSD emulation on, so weekly fstrim shrinks its thin disk and backups |
| 2026-11-28 | Backups | Backups: Proxmox storage `backup` on the WD disk, nightly job `nightly-guests`, host config timer, HA daily backups |
| 2026-11-28 | Dashboard | Created LXC 110 "rhaus" (Homepage dashboard + this KB) at 192.168.4.42 |
| 2026-11-28 | DNS | Pi-hole: fixed the HaGeZi TIF list URL (stray `]`) |
| 2026-11-28 | Server | Boot order: Roon (101) before musicworker (102) with a 60 s delay; restarted slskd |
| 2026-11-27 | Storage | WD My Passport 4 TB wiped and formatted ext4 `server-data` for the P50 |

## Details

<a id="d-radarr-ultrahd"></a>

??? note "2026-12-05: Radarr Ultra-HD profile removed, remuxes re-grabbed"
    Seven of nine movies were on Radarr's built-in **Ultra-HD** profile (id 5), probably because the Add Movie dialog remembered it. Recyclarr doesn't manage built-in profiles, so it had no custom format scores and allowed Remux-2160p. At 01:15 to 01:19 UTC it grabbed six remuxes, 51 to 107 GB each, 393 GB in all: Arrival (FGT, matched LQ), Dune (SGF), the three Bourne films (NAHOM "BDRemux ... Ita.Eng.x265", re-encodes) and Warfare (CiNEPHiLES). With Rowan's go: removed from the queue and SABnzbd with blocklist (Arrival had finished downloading and was unpacking; unrar stopped and its 57 GB deleted by hand); all seven Ultra-HD movies, and the Dune and Bourne collections, moved to UHD Bluray + WEB; profile 5 deleted; MoviesSearch run. New grabs: Arrival W4NK3R DV DTS-HD MA 15 GB (5800), Dune Part One REPACK2 W4NK3R DV TrueHD Atmos 47 GB (8306), Bourne Identity MainFrame DV DTS:X 17.8 GB (7800), Ultimatum MainFrame DV DTS:X 21 GB (7800), Warfare MainFrame DV TrueHD Atmos 26.4 GB (8300). Supremacy first grabbed an EMERALD REPACK x265 with no HDR or DV tags (score 5) because *Propers and Repacks* is set to Prefer and Upgrade; cancelled, blocklisted, and the MainFrame DV DTS:X release (23.4 GB, 7800) grabbed instead.

<a id="d-dashboard-tidy"></a>

??? note "2026-12-02: Dashboard tidy and performance graphs"
    Dashboard tidy and performance graphs. The Status row now has three tiles: Needs attention, **Backups** (the old Backups and Backups & jobs tiles merged) and Storage pool. New **Performance** tab with live Glances graphs (CPU, memory, CPU temperature, network, each disk), a **Guest load** list (per-guest CPU, memory and disk, from `pool-transfers.service`), the pool tiles and links to Proxmox's history graphs. Also group icons, equal-height rows, type-to-search quick launch, and one Admin row of quick links (the duplicate KB links removed). Glances installed on the P50 in `/opt/glances` (`glances.service`, port 61208). See [Performance graphs](server.md#performance-graphs)

<a id="d-roon-backups"></a>

??? note "2026-12-02: Audit after the storage changes: Roon backups"
    Audit after the storage changes. **Roon backups were failing** ("directory unavailable"): Roon backs up to `/mnt/music/Roon Database Backups/RoonBackups`, which after the music move sat inside the mergerfs pool over NFS. Roon rewrites its backup id file each run, the NFS client saw "fileid changed" and Roon got *Stale file handle*, so the 2026-12-01 3:00 AM backup failed (last good one 2026-11-30). Fix: the 19 existing backups (2.0 GB, 2026-11-11 to 11-30) copied to plain ext4 at `/mnt/storage/backup/roon`, exported over NFS to VM 101 only, and mounted in VM 101 **at the same path** Roon already uses, so nothing changes in Roon. The old copy in the music folder is left in place (hidden on VM 101 by the mount). Roon's nightly restart moved from 3:00 to 2:45 AM so it can't kill the 3:00 backup (drop-in on VM 101). Jellyfin LXC: broken `motd-news.timer` disabled (its script is missing in the container). New **Backups & jobs** dashboard tile: Roon backup age, Pi-hole export age, failed systemd units on the P50, every LXC and VM 101; red when a backup is over 36 h old (Pi-hole 8 days) or a unit has failed. Report: `rhaus-audit-20261202.md` on Rowan's PC. See [Music](music.md#roon-backups) and [Backups](backup-rebuild.md)

<a id="d-slskd-brackets"></a>

??? note "2026-12-02: slskd config broken by brackets"
    slskd broken by one share line: Album Scout shared "Hannah Diamond - Reflections Hard Drive [Exclusive Access]" and the brackets in the title ended slskd's `[alias]` early, so slskd rejected its whole config ("does not specify a path"). From 00:49 UTC every incoming Soulseek search failed ("A validation error has occurred", ~49,000 warnings) and the `/api/v0/options` and `/session` calls returned 500. Fixed with Rowan's OK: that share is now listed without an alias, and the Charli xcx "how i'm feeling now" share points at the real `Charli xcx` folder (was `Charli XCX`, renamed after import). Backup `slskd.yml.bak-20261202-brackets`. Album Scout commit `9b579a1` (local on musicworker, not pushed): aliases use parentheses, paths containing `]` get no alias, and sharing finds a folder renamed only in case. NFS was fine. See [Music](music.md#when-something-goes-wrong)

<a id="d-roon-nudge"></a>

??? note "2026-12-01: Roon notices new music"
    Roon now picks up music written by other machines without a manual rescan: new `roon-nudge.timer` on VM 101 (every 2 min) nudges changed folders so Roon's watcher fires. Tested with an album under an existing artist and a new artist, both imported within 2 minutes. 15 Album Scout albums Roon had missed were imported on the first nudge. Plus a nightly Roon restart at 3:00 AM Eastern (`roon-nightly-restart.timer`) so new artist folders get watched too. Scripts in `host/roon/`. See [Music](music.md#how-roon-notices-new-music)

<a id="d-20tb"></a>

??? note "2026-12-01: New 20 TB drive"
    New 20 TB (WD Elements, WD200EDGZ, serial V4G42LYC) on the P50: only factory files, SMART and short test passed. Burn-in started with Rowan's OK: one badblocks random write and verify pass, about 2.5 days, then a SMART long test, before it joins the pool as `disk3`. New dashboard tile **20 TB disk check** (Phase, Progress, ETA, Errors), fed by `pool-transfers.py`. Powered 7-port hub on the USB-C/Thunderbolt port: the Thunderbolt controller works and gives the hub its own 10 Gbps USB bus. See [Storage pool design](storage-pool.md#disk-check-tile-added-2026-12-01)

<a id="d-oldwin-nvme"></a>

??? note "2026-11-30: Old Windows NVMe archived"
    Old Windows install on the P50's Samsung 950 PRO NVMe compared with the archive (read-only mount) and imported: 1,336 new files (29.9 GB), mostly 335 Pentax raws from 2016-17 (into `2016`/`2017 Pentax (Tivoli, Etna)`); the rest under `Other\P50 Windows NVMe (2016-2021)`. 1,100 files were already archived; 95 GB of game data, caches and installers left out. Verified by SHA-256 on D: and on the P50 copy (1,336/1,336 each). Archive now 331,949 files, 1,170.7 GB. **Not on the T7 Shield yet** (no space). NVMe unmounted, unchanged. See [report](archive/p50-oldwin-nvme-report.md)

<a id="d-lacie"></a>

??? note "2026-11-30: LaCie added to the pool"
    LaCie (Seagate ST2000LM007, serial WDZ4J7DZ) wiped with Rowan's OK and added to the pool's hard-drive tier as `slow2` (ext4, `/mnt/disks/slow2`). USB passthrough removed from VM 101. `/mnt/slow` now 5.4 TB, `/mnt/pool` 5.9 TB. Pool transfer monitor shows it. Music now has only the pool copy. See [Storage pool design](storage-pool.md#lacie-added-as-slow2-2026-11-30)

<a id="d-p50-archive"></a>

??? note "2026-11-30: Third archive copy on the P50"
    Third photo archive copy on the P50 at `/mnt/slow/archive`: 330,636 files, 1.23 TB, verified by SHA-256 against `_Catalog/files.csv`. The first full verify found 2 files with one flipped bit each (bit 0, byte 2003 of a 4 KiB page: the RAM fault); both re-copied after the `memtest=17` reboot and re-checked twice from disk. See [Storage](storage.md#refreshing-the-p50-archive-copy)

<a id="d-lidarr"></a>

??? note "2026-11-30: Lidarr added"
    Lidarr: new LXC 112 "lidarr" at 192.168.4.59 (Debian 13, static IP, onboot, pool bind mount), version 3.1.6. SABnzbd download client with a new `music` category, Prowlarr app (indexers synced), "Best Available" profile (all qualities, lossless first), root folder `/data/media/music/artists`. Library indexed in place (176 artists), no renames or tag writes; only the 578 albums with files monitored, no bulk search, recycle bin 30 days. See [Music](music.md#lidarr)

<a id="d-g16-copies"></a>

??? note "2026-11-29: Copies of PC-only files"
    Copies off the G16: archive plans in the KB ([Archive plan](archive/Archive-Plan.md), [Drive consolidation plan](archive/Drive-Consolidation-Plan.md)), archive scripts in `archive-scripts/`, Claude memory notes in `notes/claude-memory-g16/`, HDD_Archive `data\` records on the P50 at `/mnt/storage/backup/hdd-archive-records/`. Secrets go to Bitwarden (folder "RHaus", Rowan imports)
