# Access

What Claude (and scripts) can reach, and where the keys live. **No secret is ever written in this KB.**

| Access | Scope |
| --- | --- |
| Proxmox API token `claude@pve!kb` (PVEAuditor) | Read-only: guests, configs, storage, disks |
| SSH key to `root@192.168.4.50` and `rowan@192.168.4.21` | Host and musicworker shells |
| SSH key to `root@192.168.4.42` | The rhaus dashboard LXC |
| Radarr, Sonarr, Prowlarr, SABnzbd, Jellyfin API keys | App settings and status |
| Home Assistant long-lived token | Devices, integrations, automations |
| Pi-hole app password | DNS settings, lists, stats |
| Backup Pi-hole web password (`PIHOLE_BACKUP_PASSWORD`) | Full admin of the backup at .49; used by the hourly sync and the dashboard |
| GitHub deploy key on LXC 110 | Read/write to `rhaus-kb` only |
| eero | No API; reservations are in the eero app |

## Where keys live

- Windows PC: `C:\Users\rowan\.rhaus\secrets.env` and the SSH key, outside OneDrive, readable only by Rowan's account.
- LXC 110: `/opt/rhaus/secrets.env` (root-only, mode 600), used by Homepage and the nightly refresh. Not in git.

## Getting a key again

Prowlarr, Radarr, Sonarr: Settings, General, API Key. SABnzbd: Config, General, API Key. Jellyfin: Dashboard, API Keys. Home Assistant: your profile, Security, Long-lived access tokens. Pi-hole: Settings, Web interface/API, App password. Backup Pi-hole: set a new one with `pct exec 111 -- /usr/local/bin/pihole setpassword` on the P50, then update both `secrets.env` files.
