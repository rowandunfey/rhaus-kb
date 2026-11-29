# Changelog

Changes made to the setup, newest first.

| Date | Change |
| --- | --- |
| 2026-11-28 | RHaus nightly refresh: the systemd unit had no HOME, so git could not find its identity and the commit step failed (the 05:30 run would have failed too). Added Environment=HOME=/root |
| 2026-11-28 | Friendly names: avahi on LXC 110 publishes rhaus.local, jellyfin.local, sonarr.local, radarr.local, prowlarr.local, sabnzbd.local, albumscout.local, slskd.local, shelves.local, musicassistant.local and proxmox.local; Caddy routes each to its app (proxmox.local redirects to :8006). Homepage links now use them. SABnzbd host_whitelist gains sabnzbd.local (backup sabnzbd.ini.bak-localnames-20261128) |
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
