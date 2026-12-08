# Open questions

Things still to decide or find out, and the ones already settled. Filter for `Open` to see only what's left.
{ .kb-lead }

| Status | Area | Question | Answer or next step |
| --- | --- | --- | --- |
| Answered | Storage | Which Brydge dock? ExpressCard slot? 2.5-inch caddy? | Thunderbolt Brydge Stone Pro (TB3 or TB4), ExpressCard/34 present, caddy and cable on hand (Rowan, 2026-12-08). See [Drive connections plan](drive-connections.md) |
| Open | Storage | USB 10 Gbps or Thunderbolt 4-bay enclosure for the hard drives? | Recommendation: TerraMaster D4-320. See [Drive connections plan](drive-connections.md#which-enclosure) |
| Open | Storage | Run the SMART long test on `disk3`? | Planned after the burn-in but not run. About 35 h; safe while the disk is in use |
| Open | Music | Delete the old `Roon Database Backups` folder in `media/music`? | Backups moved to `/mnt/storage/backup/roon` on 2026-12-02; the old copy is still there (2026-12-05) |
| Open | Backups | Off-site copy of the backups and the photo archive | Backblaze B2. Rowan to set up the account |
| Open | Backups | Encrypted backup of the secrets folder | Waiting on a password manager (Rowan uses Bitwarden) |
| Open | Server | Replace the bad memory stick? (optional) | One of four identical 16 GB SO-DIMMs. Needs sticks pulled one at a time at the P50. Until then `memtest=17` reserves the bad cell at every boot. See [Storage pool design](storage-pool.md#bit-flips-seen-2026-11-30) |
| Open | Server | Does the P50's empty 2.5-inch bay have its bracket and rails? | SATA ports still empty (checked 2026-11-29) |
| Open | Storage | Storage pool decisions: third archive copy on the P50, and a second 20 TB for parity | See [Storage pool design](storage-pool.md#decisions-for-rowan) |
| Open | Storage | Does anything besides media go on the WD `server-data` disk? | |
| Open | Network | Which TP-Link products are .23 and .35 (plugs, switches, something else)? | Known: TP-Link Matter devices. See [Network](network.md#devices) |
| Open | Network | What is .24? | AMPAK Wi-Fi chip, no open ports |
| Open | Network | Govee .26 and .37/.45: which is the Floor Lamp, and what is the other? | .30 and .32 are the shelf strips |
| Done | Network | Add a Pi-hole local DNS name like `rhaus.lan` for the dashboard? | Yes, 2026-12-06: every service has a `.lan` name, at home and over Tailscale. See [.lan names](network.md#lan-names) |
| Done | Media | Should repacks override custom format scores? | No. *Propers and Repacks* set to Do not Prefer in Radarr and Sonarr through Recyclarr (Rowan, 2026-12-05) |
| Done | Backups | Are backups set up? | Yes, 2026-11-28: local, on the WD disk. See [Backups and rebuild](backup-rebuild.md) |
| Done | Backups | Does the Pi-hole Teleporter export work? | Yes, after turning on `app_sudo` (2026-11-28) |
| Done | Backups | Does Home Assistant's automatic backup work? | Yes. First one ran 2026-11-29 at 02:00 (15 MB); daily at 02:00 |
| Done | Music | Should the Roon music be backed up? | No, it's replaceable (Rowan, 2026-11-28). It now lives only in the pool |
| Done | Storage | Wipe the LaCie and add it to the pool? | Done as `slow2` with Rowan's OK, 2026-11-30 |
| Done | Server | What caused the bit flips in pool copies? | One bad RAM cell, found by a `memtest=17` boot on 2026-11-30. The kernel reserves it at every boot |
| Done | Music | Does slskd start on boot? | Yes: Docker is enabled on musicworker and the container has `restart: unless-stopped` (checked 2026-11-29) |
| Done | Music | Does slskd still depend on Roon's share? | No. It mounts the pool over NFS from the P50 (2026-11-30) |
| Done | Network | What are .28, .43, .23 and .35? | .28 Eversolo DMP-A8 Gen 2, .43 WiiM Mini "The Yorkies", .23 and .35 TP-Link Matter devices (2026-11-29). See [Network](network.md#devices) |
| Done | Dashboard | Where does the KB live? | Here: Markdown in git, served by the dashboard, not the Claude Doc (2026-11-28) |
| Done | Network | Which router, and where are IPs reserved? | eero; guest IPs are reserved in the eero app |
| Done | Music | Where does slskd run? | Docker on musicworker, port 5030 |
| Done | Media | Is SABnzbd's `usenet/incomplete` filling the disk? | No, it was empty on 2026-11-29. The earlier 240 GB and 430 GB figures were wrong. Needs attention flags it above 300 GB |
