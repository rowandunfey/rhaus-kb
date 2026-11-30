---
name: home-network-inventory
description: "Rowan's home LAN, P50 Proxmox guests (IDs, IPs, ports), media stack config, and access status as of 2026-11-28"
metadata:
  node_type: memory
  type: project
  originSessionId: 86ffa3e4-ec46-4c71-89ca-fd361874f344
  modified: 2026-11-30T00:55:07.961Z
---

LAN 192.168.4.0/22, gateway .1 (eero: .1 main, .31/.57 satellites, confirmed by MAC 2026-11-29). DNS = Pi-hole 192.168.4.48.
Windows PC (this device) = 192.168.4.53. MacBook "RDMBP14" = .58. Hue Bridge = .25.

P50 = Proxmox VE 9.3.1, node "p50", 192.168.4.50, i7-6820HQ, 64 GB. Tailscale repo on host. Backups set up 2026-11-28, see [[backups]].
Disks: Micron 2450 512 GB NVMe (boot + local-lvm thin 348 GB, ~30% used), Samsung 950 PRO 512 GB nvme1n1 (holds an old Windows install, not mounted),
Guest data ~105 GB real (2026-11-28); VM 102 thin disk 95% allocated but 42% used inside (no discard).
WD 4 TB /dev/sdb ext4 -> /mnt/storage/data bind-mounted as /data into 104/106/107, /data/media ro into 108.
Guests (only 103 static IP, rest DHCP):
- VM 100 homeassistant .15 (:80, Music Assistant :8095)
- VM 101 roon .20 (USB 059f:1070 = LaCie Porsche Mobile 2 TB, exFAT "EversoloHDD" at /mnt/music, SMB share path /mnt/music/artists; has guest agent)
- VM 102 musicworker .21 (Album Scout 0.41.1 :8484; slskd linked, port unknown)
- LXC 103 shelflights .51 (Govee engine :8787)
- LXC 104 sabnzbd .39 :7777 (only download client)
- LXC 105 prowlarr .27 :9696 (indexer DrunkenSlug)
- LXC 106 radarr .29 :7878 (v7.0.3, root /data/media/movies, profiles "Remux + WEB 2160p", "UHD Bluray + WEB")
- LXC 107 sonarr .38 :8989 (v4.0.20, root /data/media/tv, profile "WEB-2160p")
- LXC 108 jellyfin .40 :8096 (12.4.0)
- LXC 109 recyclarr .41 (TRaSH sync)
- LXC 110 rhaus .42 (Homepage dashboard + KB, see [[rhaus-dashboard]])
- LXC 111 pihole-backup .49 (static in pct config, Debian 13, Pi-hole v6.6, startup order 1, nameserver 1.1.1.1). Created 2026-11-29. Synced hourly :20 from .48 by nebula-sync v0.11.3 (Docker, selective sync, not FULL_SYNC) via pihole-sync.timer on LXC 110; check with /opt/rhaus/scripts/pihole-compare.py. Password key PIHOLE_BACKUP_PASSWORD (HOMEPAGE_VAR_ on 110). pihole-backup.local = RHaus alias. KB runbook pihole-update.md. eero DHCP gave clients only .48 (IPv4) + eero IPv6 DNS fdf4:2efc:a856:1::1 until 2026-11-29, when Rowan set eero Custom DNS primary .48, secondary .49 (verified on PC). Whether an eero reservation for .49 exists is unknown (not visible outside the eero app).
LXCs from community-scripts installers.

SSH works (2026-11-28): root@192.168.4.50 and rowan@192.168.4.21 (musicworker) with -i C:\Users\rowan\.rhaus\id_ed25519_claude -o IdentitiesOnly=yes.
rowan on musicworker: sudo needs a password, not in docker group. slskd = docker compose in ~/services/slskd (port 5030), mounts
/mnt/roon-music (CIFS //192.168.4.20/Music, automount, nofail). Album Scout = ~/album-scout, systemd album-scout.service.
slskd outage 2026-11-28: P50 rebooted Nov 27 21:21 ET (kernel update); musicworker booted before Roon's SMB share was up,
container start failed on the mount and Docker doesn't retry. No Proxmox startup order set on any guest; no guest agent on VM 102.
Router = eero; guest IPs reserved in the eero app (Rowan, 2026-11-28). slskd lives on musicworker (.21) but was NOT running 2026-11-28; Rowan asked me to investigate.
HA 2026.11.2: 0 automations, 1 light (Govee H6004 floor lamp), Hue not integrated; Apple TV, DMP-A8, WiiM "The Yorkies", Music Assistant.
Jellyfin: TWO libraries "Movies" (/data/media/movies) and "Shows" (/data/media/tv), realtime monitor on, 12 h scan; user rowan, HW transcoding off. (PowerShell 7 Invoke-RestMethod pipes a JSON array as one object; use foreach.) 2026-11-28: Shows was empty because Jellyfin skips/never watches a library folder that was empty at scan time; fixed by a scan + Sonarr Connect "Jellyfin" (id 1, refresh on import). Radarr Connect "Jellyfin" added too. QUALITY (Rowan 2026-11-28: any quality, best first, upgrades): Recyclarr LXC 109 cron @daily owns the profiles, so edit /root/.config/recyclarr/configs/*.yml (qualities override, x265 (no HDR/DV) excluded, min score 0) then run /usr/local/bin/recyclarr sync; never edit in the arr UI. Old profile JSON on P50 /root/arr-profiles-before-20261128/, configs *.bak-quality-20261128. Sonarr TV: no remux. No python on the Windows PC; use PowerShell or python3 on the P50.

Access: Proxmox token claude@pve!kb (PVEAuditor), Radarr, Sonarr, Prowlarr, Jellyfin API keys, HA long-lived token, all in
C:\Users\rowan\.rhaus\secrets.env. SSH key C:\Users\rowan\.rhaus\id_ed25519_claude (pub given to Rowan for root@P50 and musicworker user, pending).
PowerShell quirks: -SkipHeaderValidation for PVEAPIToken; Jellyfin needs header Authorization: MediaBrowser Token="...".
Also in secrets.env: SABNZBD (v5.1.3, Newshosting, /data/usenet), PIHOLE_APP_PASSWORD (v6 API: POST /api/auth {password} -> sid header).
Pi-hole: upstream 8.8.8.8/8.8.4.4, DHCP off, HaGeZi TIF list URL had stray "]"; fixed with Rowan's OK 2026-11-28 (gravity now ~1.13M unique domains).
GITHUB_PAT in secrets.env authenticates but could NOT see album-scout as of 2026-11-28; read code on musicworker ~/album-scout instead.
Git installed via winget 2026-11-28 (C:\Program Files\Git\cmd\git.exe). Still needed: SABnzbd key, GitHub fine-grained PAT for album-scout, Pi-hole.

KB draft (Claude Doc): https://claude.ai/artifact/3Wp6T5popzAnuMsZ3CRQMM
Related: [[storage-archive]]

**Why:** future threads need this without re-scanning. **How to apply:** verify before acting; read-only by default, ask before any change/install/push.

Devices identified 2026-11-29 (Pi-hole /api/network/devices MAC makers + `avahi-browse -aprt` on LXC 110): Pi-hole = Raspberry Pi Zero W Rev 1.1 (Plugable USB NIC); .28 Eversolo DMP-A8 Gen 2; .36 Apple TV 4K "Listening Room"; .43 WiiM Mini "The Yorkies"; .23/.35 TP-Link Matter (model unknown); Govee (Intellirocks MAC) .30 shelf left, .32 shelf right, .26 and .37/.45 unmatched; .52 PlayStation; .46 Nintendo; .24 AMPAK unknown. SABnzbd Newshosting = 80 connections. HA REST is on port 80 (not 8123). LXC 110 secrets.env keys are prefixed HOMEPAGE_VAR_.

LOGINS (2026-11-29, Rowan OK): Sonarr/Radarr/Prowlarr = DisabledForLocalAddresses + AllowedHosts "<app>.local,<ip>,<app>,localhost" (required by these versions, else API 400) + TrustedNetworks 192.168.4.0/22 (needed so Caddy-proxied requests count as local); both need a service restart. A new hostname for an arr must go in AllowedHosts. SABnzbd [misc] username/password cleared; slskd web.authentication.disabled true (rowan on musicworker is now in docker group). Backups *.bak-auth-20261129. KB access.md "App logins on the home network", commit 089c261.
