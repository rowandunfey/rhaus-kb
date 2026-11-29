# Network

One flat LAN, **192.168.4.0/22**, gateway **192.168.4.1** (eero mesh). DNS is **Pi-hole at 192.168.4.48**. DHCP is done by the eero; guest IPs are reserved in the eero app.

## Devices

Proxmox guest IPs are in [Server (live)](live/server.md). Other devices:

| IP | What | Evidence |
| --- | --- | --- |
| 192.168.4.1 | eero router / main mesh node | Gateway; DNS + port 3001 |
| 192.168.4.31, .57 | eero mesh satellites | DNS + 3001 (guess) |
| 192.168.4.25 | Philips Hue Bridge | Confirmed |
| 192.168.4.48 | Pi-hole (separate box, probably a Raspberry Pi (guess)) | Confirmed |
| 192.168.4.50 | P50 Proxmox host | Confirmed |
| 192.168.4.53 | Windows PC RD-G16 (Wi-Fi) | Confirmed |
| 192.168.4.58 | MacBook Pro RDMBP14 | Confirmed |
| 192.168.4.23, .35 | Two of the same device, web on 80, server "SHIP 2.0" | Unknown |
| 192.168.4.28 | Something on :8000 | Unknown |
| 192.168.4.36 | AirPlay device, Apple TV or HomePod (guess) | |
| 192.168.4.43 | HTTPS device (lighttpd) | Unknown |
| .22 .24 .26 .30 .32 .33 .34 .46 .52 | Quiet devices, no open TCP ports | Phones, TVs, plugs or Govee strips (guess) |

## Pi-hole

Pi-hole v6 at `http://192.168.4.48/admin/`. Upstream Google DNS (8.8.8.8, 8.8.4.4), DHCP off, no local DNS records. Friendly names use mDNS instead (below).
Blocklists: StevenBlack hosts, HaGeZi Pro, HaGeZi TIF. The TIF URL had a stray `]` and never loaded; fixed 2026-11-28 (blocked domains went from about 323k to 1.13M).
Live query and list numbers are on [Apps (live)](live/apps.md).

## Friendly names (.local)

Type these in a browser on the home network (they don't work away from home); no IP or port needed. In Chrome, type the trailing slash (`jellyfin.local/`), otherwise Chrome may treat it as a search. They work on Windows, Mac, iPhone/iPad and recent Android, which all look up `.local` names with mDNS (Pi-hole isn't involved).

| Name | Opens | How |
| --- | --- | --- |
| `rhaus.local` | This dashboard (KB at `rhaus.local/kb/`) | RHaus |
| `kb.local` | Redirects to `rhaus.local/kb/` | RHaus |
| `homeassistant.local` | Home Assistant (192.168.4.15:80) | Home Assistant advertises it itself; RHaus must never publish it |
| `musicassistant.local` | Music Assistant (192.168.4.15:8095) | RHaus |
| `jellyfin.local` | Jellyfin (192.168.4.40:8096) | RHaus |
| `sonarr.local`, `radarr.local`, `prowlarr.local`, `sabnzbd.local` | Sonarr .38:8989, Radarr .29:7878, Prowlarr .27:9696, SABnzbd .39:7777 | RHaus |
| `albumscout.local`, `slskd.local` | Album Scout .21:8484 and slskd .21:5030 (musicworker) | RHaus |
| `shelves.local` | Shelf Lights (192.168.4.51:8787) | RHaus |
| `proxmox.local` | Redirects to `https://192.168.4.50:8006` | RHaus (redirect only: Proxmox sets its login cookie Secure, so login can't work over plain HTTP) |
| `pihole.local/admin` | Pi-hole | Pi-hole (192.168.4.48) advertises it itself, so RHaus can't publish it; the bare name gives a 404 |

How "RHaus" names work: LXC 110 runs avahi-daemon (host name `rhaus`, eth0 only) plus one `avahi-alias@<name>.service` per name, each running `avahi-publish -a -R <name>.local 192.168.4.42`. Caddy (`/opt/rhaus/Caddyfile`) then sends each name to its app by host name. Unit file copy: `systemd/avahi-alias@.service` in this repo.

To add a name: pick one nobody else uses (`avahi-resolve -4 -n <name>.local` should find nothing), add an `http://<name>.local { reverse_proxy <ip>:<port> }` block to the Caddyfile, run `docker exec caddy caddy reload --config /etc/caddy/Caddyfile`, then `systemctl enable --now avahi-alias@<name>`. Apps with a host check need the name allowed too: SABnzbd has `sabnzbd.local` in `host_whitelist` (`/root/.sabnzbd/sabnzbd.ini` in CT 104), and Homepage has `rhaus.local` in `HOMEPAGE_ALLOWED_HOSTS` (`compose.yaml`).

If the names stop working, RHaus is down or avahi isn't running there: `systemctl status avahi-daemon 'avahi-alias@*'` on LXC 110. The IP addresses always still work.
