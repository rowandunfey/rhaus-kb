# Changelog

Changes made to the setup, newest first.

| Date | Change |
| --- | --- |
| 2026-12-01 | Roon now picks up music written by other machines without a manual rescan: new `roon-nudge.timer` on VM 101 (every 2 min) nudges changed folders so Roon's watcher fires. Tested with an album under an existing artist and a new artist, both imported within 2 minutes. 15 Album Scout albums Roon had missed were imported on the first nudge. Plus a nightly Roon restart at 4:30 AM Eastern (`roon-nightly-restart.timer`) so new artist folders get watched too. Scripts in `host/roon/`. See [Music](music.md#how-roon-notices-new-music) |
| 2026-12-01 | New 20 TB (WD Elements, WD200EDGZ, serial V4G42LYC) on the P50: only factory files, SMART and short test passed. Burn-in started with Rowan's OK: one badblocks random write and verify pass, about 2.5 days, then a SMART long test, before it joins the pool as `disk3`. New dashboard tile **20 TB disk check** (Phase, Progress, ETA, Errors), fed by `pool-transfers.py`. Powered 7-port hub on the USB-C/Thunderbolt port: the Thunderbolt controller works and gives the hub its own 10 Gbps USB bus. See [Storage pool design](storage-pool.md#disk-check-tile-added-2026-12-01) |
| 2026-11-30 | Old Windows install on the P50's Samsung 950 PRO NVMe compared with the archive (read-only mount) and imported: 1,336 new files (29.9 GB), mostly 335 Pentax raws from 2016-17 (into `2016`/`2017 Pentax (Tivoli, Etna)`); the rest under `Other\P50 Windows NVMe (2016-2021)`. 1,100 files were already archived; 95 GB of game data, caches and installers left out. Verified by SHA-256 on D: and on the P50 copy (1,336/1,336 each). Archive now 331,949 files, 1,170.7 GB. **Not on the T7 Shield yet** (no space). NVMe unmounted, unchanged. See [report](archive/p50-oldwin-nvme-report.md) |
| 2026-11-30 | LaCie (Seagate ST2000LM007, serial WDZ4J7DZ) wiped with Rowan's OK and added to the pool's hard-drive tier as `slow2` (ext4, `/mnt/disks/slow2`). USB passthrough removed from VM 101. `/mnt/slow` now 5.4 TB, `/mnt/pool` 5.9 TB. Pool transfer monitor shows it. Music now has only the pool copy. See [Storage pool design](storage-pool.md#lacie-added-as-slow2-2026-11-30) |
| 2026-11-30 | Third photo archive copy on the P50 at `/mnt/slow/archive`: 330,636 files, 1.23 TB, verified by SHA-256 against `_Catalog/files.csv`. The first full verify found 2 files with one flipped bit each (bit 0, byte 2003 of a 4 KiB page: the RAM fault); both re-copied after the `memtest=17` reboot and re-checked twice from disk. See [Storage](storage.md#refreshing-the-p50-archive-copy) |
| 2026-11-30 | P50 rebooted with `memtest=17` (Rowan's OK): one bad RAM address found and reserved (`0x38c9fc7d0`, in-page offset 2000 to 2007, the cause of the bit flips). `memtest=17` kept in GRUB so it's reserved at every boot. First full reboot since the pool was built: pool, NFS and all guests came back cleanly |
| 2026-11-30 | Lidarr: new LXC 112 "lidarr" at 192.168.4.59 (Debian 13, static IP, onboot, pool bind mount), version 3.1.6. SABnzbd download client with a new `music` category, Prowlarr app (indexers synced), "Best Available" profile (all qualities, lossless first), root folder `/data/media/music/artists`. Library indexed in place (176 artists), no renames or tag writes; only the 578 albums with files monitored, no bulk search, recycle bin 30 days. See [Music](music.md#lidarr) |
| 2026-11-30 | `lidarr.local` (http and https), Lidarr dashboard tile in Media, Lidarr row on the live Apps page. Login like Sonarr (none at home) |
| 2026-11-30 | Music moved into the pool: LaCie copied to `media/music` (13,616 files, 313.7 GB) and checksum-verified. Roon (`/mnt/music`), Album Scout and slskd (`/mnt/roon-music`) now read it over NFS from the P50 (`/srv/pool-nfs`). Roon library unchanged (8,127 tracks). LaCie unmounted, **not wiped** |
| 2026-11-30 | Two single-bit flips found in the music copy, same spot as two in the photo-archive copy (offset 2003 in a 4 KiB page, bit 0 cleared). Bad files re-copied and verified. SMART clean on the WD; likely a RAM fault (non-ECC). See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30) |
| 2026-11-30 | Root SSH access to musicworker (Rowan) |
| 2026-11-30 | Pool transfer monitoring: `pool-transfers.service` on the P50 serves live pool disk speeds and active copy/move jobs at `http://192.168.4.50:9205/status`; new **Pool transfers** and **Pool jobs** tiles in the dashboard's Status row (5 s refresh). See [Transfer monitoring](storage-pool.md#transfer-monitoring) |
| 2026-11-29 | Copies off the G16: archive plans in the KB ([Archive plan](archive/Archive-Plan.md), [Drive consolidation plan](archive/Drive-Consolidation-Plan.md)), archive scripts in `archive-scripts/`, Claude memory notes in `notes/claude-memory-g16/`, HDD_Archive `data\` records on the P50 at `/mnt/storage/backup/hdd-archive-records/`. Secrets go to Bitwarden (folder "RHaus", Rowan imports) |
| 2026-11-29 | eero DNS set to Custom DNS, Primary 192.168.4.48, Secondary 192.168.4.49 (Rowan, in the eero app); a Windows PC got both after renewing |
| 2026-11-29 | Home root certificate installed on RD-G16 (Current User store), checked by thumbprint |
| 2026-11-29 | HTTPS for the `.local` names: Caddy runs its own CA "RHaus Home CA" (root valid to 2036-10-07, SHA-256 starts `ED:51:7F:E9`). Every RHaus name answers on both `http://` and `https://`, no redirect. Port 443 (tcp+udp) published. See [HTTPS and the home certificate](https.md) |
| 2026-11-29 | Caddy data (incl. the CA key) moved to a bind mount `/opt/rhaus/caddy/data` (root-only, gitignored); before, it lived only inside the container |
| 2026-11-29 | `proxmox.local` now proxies to Proxmox over HTTPS (with the home cert) instead of redirecting to `https://192.168.4.50:8006`; `http://proxmox.local` redirects to `https://proxmox.local`. Login and console websocket tested |
| 2026-11-29 | Certificate install page at `http://rhaus.local/cert/` (`/opt/rhaus/cert/`), plus an "Install certificate" tile in the dashboard's Knowledge base group (now 4 columns) |
| 2026-11-29 | Dashboard tile links and the Proxmox bookmark switched to `https://<name>.local` (Home Assistant and Pi-hole stay `http://`); KB `site_url` now `https://rhaus.local/kb/` |
| 2026-11-29 | New nightly CA backup on the P50: `rhaus-caddy-ca-backup.timer` 02:20, keeps 7 in `/mnt/storage/backup/caddy-ca/`. Backups page has the CA restore step |
| 2026-11-29 | Sonarr, Radarr, Prowlarr: Authentication Required = Disabled for Local Addresses, plus Allowed Hosts and Trusted Networks `192.168.4.0/22`; services restarted. See [Access](access.md#app-logins-on-the-home-network) |
| 2026-11-29 | SABnzbd: web username and password cleared (`inet_exposure = 0`, API key unchanged) |
| 2026-11-29 | slskd: web login turned off (`web.authentication.disabled: true`), Album Scout API key kept |
| 2026-11-29 | Backup Pi-hole: LXC 111 "pihole-backup" at 192.168.4.49 (Debian 13, Pi-hole v6.6, static IP, starts first). Password in `PIHOLE_BACKUP_PASSWORD`. Covered by the nightly guest backup (the job backs up all guests) |
| 2026-11-29 | Backup Pi-hole: hourly one-way sync from the Pi with nebula-sync v0.11.3 on LXC 110 (`pihole-sync.timer`, :20); first sync verified with `pihole-compare.py` |
| 2026-11-29 | Backup Pi-hole: `pihole-backup.local` name, dashboard tile with Pi-hole widget, and a row on the live Apps page |
| 2026-11-29 | New runbook page: [Updating the Pi-hole safely](pihole-update.md). Network, Server and Backups pages updated for LXC 111 |
| 2026-11-29 | KB check (Storage pool): SABnzbd `usenet/incomplete` is empty; the 240 GB and 430 GB figures were wrong. Warning box, data table and Phase 0 cleanup item corrected |
| 2026-11-29 | KB check (Storage pool): WD figures now 985 GB used (TV 740, movies 116, backups 130 GB), SMART 102 h clean; thin pool 30.4%; mergerfs installed, snapraid not yet; reboot test still pending (last boot 2026-11-27) |
| 2026-11-29 | KB check (Storage pool): third archive copy size 850 GB → 1.14 TB |
| 2026-11-29 | KB check (Storage): LaCie confirmed as Roon's music drive (Porsche Mobile 2 TB, 294 GB used); T7 Shield free space ~25 → 24.6 GB |
| 2026-11-29 | KB check (Server, Music): VM 101's USB passthrough confirmed as the LaCie, mounted `/mnt/music`, share path `/mnt/music/artists`; VM 102 still has no guest agent |
| 2026-11-29 | KB check (Music, Open questions): slskd starts on boot (Docker enabled, `restart: unless-stopped`) |
| 2026-11-29 | KB check (Network): Pi-hole is a Raspberry Pi Zero W Rev 1.1; eero satellites confirmed; .28 Eversolo DMP-A8 Gen 2, .36 Apple TV 4K, .43 WiiM Mini, .23/.35 TP-Link Matter devices; quiet devices listed by maker |
| 2026-11-29 | KB check (Smart home): shelf strips are .30 (left) and .32 (right); Floor Lamp available again; The Yorkies' 3 HA entries are one per integration, not duplicates |
| 2026-11-29 | KB check (Media): SABnzbd uses 80 Newshosting connections, not 20 |
| 2026-11-29 | KB check (Backups): app config sizes re-measured |
| 2026-11-29 | KB check (Open questions): Home Assistant's first automatic backup succeeded 02:00; SABnzbd and device questions closed; new questions added for the remaining unknown devices and the 2.5-inch bay |
| 2026-11-29 | Archive: Silicon Power 2 TB backup drive imported (216,044 new files, 230 GB) into both archive copies; archive now 330,613 files, 1.14 TB. T7 Shield nearly full |
| 2026-11-29 | Added friendly .local names for all main services (avahi aliases + Caddy on LXC 110). |
| 2026-11-28 | RHaus nightly refresh: the systemd unit had no HOME, so git could not find its identity and the commit step failed (the 05:30 run would have failed too). Added Environment=HOME=/root |
| 2026-11-28 | Quality: Sonarr and Radarr profiles now accept any quality, best first, with upgrades (Sonarr was WEB 2160p only, so shows with no 4K release never downloaded). Changed in the Recyclarr configs. Radarr Connect "Jellyfin" added. Searched all missing episodes |
| 2026-11-28 | Jellyfin "Shows" was empty: it had last scanned at 11:59 when `/data/media/tv` was still empty, so it never watched that folder. Ran a library scan (87 episodes found) and added a Sonarr Connect "Jellyfin" that refreshes the library on every import |
| 2026-11-28 | Dashboard: Status tiles (Needs attention, Backups, Storage pool) fed by a 15-minute host status script on the P50; live Server page gains backup results and a pool section; KB refresh moved to 05:30, after the mover |
| 2026-11-28 | Storage pool: AKIRA SSD formatted ext4 `fast3`, mergerfs `/mnt/pool` (SSD + WD), media containers 104/106/107/108 now mount the pool. Nightly mover at 05:00 |
| 2026-11-28 | VM 102 musicworker: disk discard + SSD emulation on, so weekly fstrim shrinks its thin disk and backups |
| 2026-11-28 | Backups: Proxmox storage `backup` on the WD disk, nightly job `nightly-guests`, host config timer, HA daily backups |
| 2026-11-28 | Created LXC 110 "rhaus" (Homepage dashboard + this KB) at 192.168.4.42 |
| 2026-11-28 | Pi-hole: fixed the HaGeZi TIF list URL (stray `]`) |
| 2026-11-28 | Boot order: Roon (101) before musicworker (102) with a 60 s delay; restarted slskd |
| 2026-11-27 | WD My Passport 4 TB wiped and formatted ext4 `server-data` for the P50 |
