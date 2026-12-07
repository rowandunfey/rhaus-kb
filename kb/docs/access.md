# Access

What Claude (and scripts) can reach, and where the keys live. **No secret is ever written in this KB.**
{ .kb-lead }

| Access | Scope |
| --- | --- |
| Proxmox API token `claude@pve!kb` (PVEAuditor) | Read-only: guests, configs, storage, disks |
| SSH key to `root@192.168.4.50`, `rowan@192.168.4.21` and `root@192.168.4.21` | Host and musicworker shells. Root on musicworker works because Rowan copied rowan's authorized keys to root |
| P50 host's root SSH key to `root@192.168.4.20` | Roon VM shell from the host. Old file: `/root/.ssh/authorized_keys.bak-lidarr-20261130` in VM 101. The guest agent also works |
| SSH key to `root@192.168.4.42` | The rhaus dashboard LXC |
| Radarr, Sonarr, Lidarr, Prowlarr, SABnzbd, Jellyfin API keys | App settings and status |
| Home Assistant long-lived token | Devices, integrations, automations |
| Pi-hole app password | DNS settings, lists, stats |
| Backup Pi-hole web password (`PIHOLE_BACKUP_PASSWORD`) | Full admin of the backup at .49; used by the hourly sync and the dashboard |
| GitHub deploy key on LXC 110 | Read/write to `rhaus-kb` only |
| eero | No API; reservations are in the eero app |

## App logins on the home network

The media apps open without a login prompt from devices on the home network. API keys still work, so Homepage and the apps' links to each other are unaffected.

| App | Login now | How it was done | Backup to revert |
| --- | --- | --- | --- |
| Sonarr, Radarr, Prowlarr (LXCs 107, 106, 105) | None from home addresses; outside addresses still get the Forms login (same username and password) | Settings, General, Security: Authentication Required = *Disabled for Local Addresses*. These versions also require **Allowed Hosts** (set to `<app>.local, <ip>, <app>, localhost`) and we set **Trusted Networks** = `192.168.4.0/22` so requests through Caddy count as local. Both take effect only after a restart | `/var/lib/<app>/config.xml.bak-auth-20261129` |
| Lidarr (LXC 112) | Same as Sonarr: none from home addresses, Forms login from outside | Allowed Hosts `lidarr.local, lidarr.lan, 192.168.4.59, lidarr, localhost`, Trusted Networks `192.168.4.0/22`. The login user was copied from Sonarr's database, so it's the same username and password | `/var/lib/lidarr/config.xml.bak-lidarr-20261130` |
| SABnzbd (LXC 104) | None | Username and password cleared in `[misc]` of `/root/.sabnzbd/sabnzbd.ini`. `inet_exposure = 0` keeps it to local addresses; `host_whitelist` has `sabnzbd.local` and `sabnzbd.lan` | `/root/.sabnzbd/sabnzbd.ini.bak-auth-20261129` |
| slskd (musicworker, VM 102) | None | `web.authentication.disabled: true` in `~/services/slskd/app/slskd.yml`; the Album Scout API key is kept | `~/services/slskd/app/slskd.yml.bak-auth-20261129` |
| Album Scout | None (it has no login) | Nothing changed | |
| Homepage (`rhaus.lan`) | None (it has no login) | Nothing changed | |
| Pi-hole (.48 and .49) | Still asks for a password | Left alone: nebula-sync and the dashboard use those passwords | |
| Proxmox, Home Assistant, Jellyfin | Still ask for a login | Left alone on purpose | |
| Backrest (`backups.lan`) | Asks for a login | Kept on: it can delete backups and run commands as root on the P50. User `rowan`, `BACKREST_USER` / `BACKREST_PASS` in `secrets.env` | |

A new hostname for an arr app (for example a new `.local` alias) must be added to its Allowed Hosts, or the app will refuse requests sent with that name.

**To revert one app:** stop its service, copy the `.bak-auth-20261129` file back over the live file, and start the service. For Sonarr on the P50: `pct exec 107 -- systemctl stop sonarr`, `pct exec 107 -- cp -p /var/lib/sonarr/config.xml.bak-auth-20261129 /var/lib/sonarr/config.xml`, `pct exec 107 -- systemctl start sonarr`. For slskd, on musicworker: copy the file back, then `docker compose restart` in `~/services/slskd`.

## Where keys live

- Windows PC: `C:\Users\rowan\.rhaus\secrets.env` and the SSH key, outside OneDrive, readable only by Rowan's account.
- LXC 110: `/opt/rhaus/secrets.env` (root-only, mode 600), used by Homepage and the nightly refresh. Not in git.

## Getting a key again

Prowlarr, Radarr, Sonarr: Settings, General, API Key. SABnzbd: Config, General, API Key. Jellyfin: Dashboard, API Keys. Home Assistant: your profile, Security, Long-lived access tokens. Pi-hole: Settings, Web interface/API, App password. Backup Pi-hole: set a new one with `pct exec 111 -- /usr/local/bin/pihole setpassword` on the P50, then update both `secrets.env` files.

## History

??? abstract "Dated changes (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-11-30 | Root SSH on musicworker. P50 host key added to VM 101 for the music copy. Lidarr set up with the same login rules as Sonarr. |
    | 2026-11-29 | Logins turned off on the home network for Sonarr, Radarr, Prowlarr, SABnzbd and slskd. |
