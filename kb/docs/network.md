# Network

One flat LAN, **192.168.4.0/22**, gateway **192.168.4.1** (eero mesh). DNS is **Pi-hole at 192.168.4.48**, with a backup Pi-hole at **192.168.4.49**. DHCP is done by the eero; guest IPs are reserved in the eero app.

## Devices

Proxmox guest IPs are in [Server (live)](live/server.md). Other devices, checked 2026-11-29 against Pi-hole's device list (MAC maker) and mDNS:

| IP | What | Evidence |
| --- | --- | --- |
| 192.168.4.1 | eero router / main mesh node | Gateway; eero MAC, mDNS `_eerogw` |
| 192.168.4.31, .57 | eero mesh satellites | eero MACs, mDNS `_eero` |
| 192.168.4.25 | Philips Hue Bridge | Philips Lighting MAC |
| 192.168.4.48 | Pi-hole on a Raspberry Pi Zero W Rev 1.1 | Pi-hole API host info; its network adapter is a Plugable USB adapter (MAC) |
| 192.168.4.49 | Backup Pi-hole, LXC 111 on the P50 (static IP set in the container) | Created 2026-11-29 |
| 192.168.4.50 | P50 Proxmox host | Confirmed |
| 192.168.4.59 | Lidarr, LXC 112 on the P50 (static IP set in the container) | Created 2026-11-30. Reserved in the eero app (Rowan, 2026-11-30) |
| 192.168.4.53 | Windows PC RD-G16 (Wi-Fi) | Confirmed |
| 192.168.4.58 | MacBook Pro RDMBP14 | Confirmed |
| 192.168.4.23, .35 | Two TP-Link Matter devices, web on 80 (server "SHIP 2.0") | TP-Link MACs, mDNS `_matter`. Model unknown |
| 192.168.4.28 | Eversolo DMP-A8 Gen 2 streamer (Listening Room) | mDNS `_eversolo`, Spotify, Tidal and Qobuz Connect |
| 192.168.4.36 | Apple TV 4K "Listening Room" (model AppleTV6,2) | AirPlay mDNS |
| 192.168.4.43 | WiiM Mini "The Yorkies" (lighttpd is its HTTPS API) | AirPlay and LinkPlay mDNS |
| 192.168.4.30, .32 | Govee shelf strips, left and right | Govee (Shenzhen Intellirocks) MACs; IPs in the Shelf Lights config |
| 192.168.4.26, .37/.45 | Two more Govee devices. The Govee Floor Lamp (H6004) is not yet matched to an IP | Govee MACs. Open question |
| 192.168.4.52 | Sony PlayStation | Sony Interactive MAC, Spotify Connect |
| 192.168.4.46 | Nintendo console | Nintendo MAC |
| .22/.47, .33, .34 | Apple devices (phones, iPads or Macs) | Apple MACs |
| 192.168.4.24 | Device with an AMPAK Wi-Fi chip, no open ports | Unknown |
| .44 .54 .55 .56 | Devices using private (random) MAC addresses, usually phones and tablets | Random MACs |

## Pi-hole

Two Pi-holes, both v6 (core 6.6, FTL 6.9 on 2026-11-29):

| | Primary | Backup |
| --- | --- | --- |
| Runs on | Raspberry Pi Zero W | LXC 111 "pihole-backup" on the P50 (Debian 13, 1 core, 512 MB) |
| IP | 192.168.4.48 | 192.168.4.49 |
| Admin | `http://pihole.local/admin/` | `http://pihole-backup.local/admin/` |
| Password (key in `secrets.env`) | `PIHOLE_APP_PASSWORD` | `PIHOLE_BACKUP_PASSWORD` |

Make changes on the primary only. Every hour at about :20, LXC 110 copies its lists, domains, groups, clients and DNS settings to the backup with nebula-sync (`pihole-sync.timer`). Details, and the steps for updating the Pi without losing DNS, are in [Updating the Pi-hole safely](pihole-update.md).

Settings on both: upstream Google DNS (8.8.8.8, 8.8.4.4), DHCP off, listening mode "local network", no local DNS records (checked 2026-11-29). Friendly names use mDNS instead (below). The backup container itself resolves through 1.1.1.1, so it doesn't depend on either Pi-hole.

How devices get DNS: the eero's DHCP hands out the DNS servers set in the eero app (Settings > Network settings > DNS). The eero is set to Custom DNS, Primary `192.168.4.48`, Secondary `192.168.4.49` (set 2026-11-29; a Windows PC got both after renewing). Devices also get the eero's own IPv6 address (`fdf4:2efc:a856:1::1`) as DNS, which bypasses both Pi-holes.
Blocklists: StevenBlack hosts, HaGeZi Pro, HaGeZi TIF. The TIF URL had a stray `]` and never loaded; fixed 2026-11-28 (blocked domains went from about 323k to 1.13M).
Live query and list numbers are on [Apps (live)](live/apps.md).

## Friendly names (.local)

Type these in a browser on the home network (they don't work away from home); no IP or port needed. In Chrome, type the trailing slash (`jellyfin.local/`), otherwise Chrome may treat it as a search.

The RHaus names work over both `https://` and `http://` (no redirect). Use `https://` on devices that have the home certificate installed, see [HTTPS and the home certificate](https.md); install it from `http://rhaus.local/cert/`. They work on Windows, Mac, iPhone/iPad and recent Android, which all look up `.local` names with mDNS (Pi-hole isn't involved).

| Name | Opens | How |
| --- | --- | --- |
| `https://rhaus.local` | This dashboard (KB at `/kb/`, certificate page at `http://rhaus.local/cert/`) | RHaus |
| `https://kb.local` | Redirects to `rhaus.local/kb/` (keeps http or https, whichever you came in on) | RHaus |
| `http://homeassistant.local` | Home Assistant (192.168.4.15:80) | Home Assistant advertises it itself; RHaus must never publish it. Plain HTTP only |
| `https://musicassistant.local` | Music Assistant (192.168.4.15:8095) | RHaus |
| `https://jellyfin.local` | Jellyfin (192.168.4.40:8096) | RHaus |
| `https://sonarr.local`, `radarr.local`, `prowlarr.local`, `sabnzbd.local` | Sonarr .38:8989, Radarr .29:7878, Prowlarr .27:9696, SABnzbd .39:7777 | RHaus |
| `https://lidarr.local` | Lidarr (192.168.4.59:8686) | RHaus |
| `https://albumscout.local`, `slskd.local` | Album Scout .21:8484 and slskd .21:5030 (musicworker) | RHaus |
| `https://shelves.local` | Shelf Lights (192.168.4.51:8787) | RHaus |
| `https://proxmox.local` | Proxmox (Caddy proxies to `https://192.168.4.50:8006`) | RHaus. `http://proxmox.local` redirects to `https://`, because Proxmox sets its login cookie Secure. The console works through the proxy |
| `https://pihole-backup.local` | Backup Pi-hole admin (192.168.4.49) | RHaus |
| `http://pihole.local/admin` | Pi-hole | Pi-hole (192.168.4.48) advertises it itself, so RHaus can't publish it; the bare name gives a 404. Plain HTTP only |

How "RHaus" names work: LXC 110 runs avahi-daemon (host name `rhaus`, eth0 only) plus one `avahi-alias@<name>.service` per name, each running `avahi-publish -a -R <name>.local 192.168.4.42`. Caddy (`/opt/rhaus/Caddyfile`) then sends each name to its app by host name. Unit file copy: `systemd/avahi-alias@.service` in this repo.

To add a name: pick one nobody else uses (`avahi-resolve -4 -n <name>.local` should find nothing), add an `http://<name>.local, https://<name>.local { reverse_proxy <ip>:<port> }` block to the Caddyfile, run `docker exec caddy caddy reload --config /etc/caddy/Caddyfile` (Caddy issues the HTTPS certificate by itself), then `systemctl enable --now avahi-alias@<name>`. Apps with a host check need the name allowed too: SABnzbd has `sabnzbd.local` in `host_whitelist` (`/root/.sabnzbd/sabnzbd.ini` in CT 104), and Homepage has `rhaus.local` in `HOMEPAGE_ALLOWED_HOSTS` (`compose.yaml`).

If the names stop working, RHaus is down or avahi isn't running there: `systemctl status avahi-daemon 'avahi-alias@*'` on LXC 110. The IP addresses always still work.
