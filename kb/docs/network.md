# Network

One flat home network behind an eero mesh. Pi-hole does DNS, the eero does DHCP, and `.lan` names reach every app, at home and over Tailscale.
{ .kb-lead }

| | |
| --- | --- |
| Subnet | **192.168.4.0/22** |
| Gateway, DHCP | **192.168.4.1** (eero). Guest IPs are reserved in the eero app |
| DNS | **Pi-hole 192.168.4.48**, backup Pi-hole **192.168.4.49** |

## Wired layout

```
Modem ── eero Pro 7 (gateway, .1)
            └── 2.5G switch
                  ├── P50 (2.5G USB adapter nic2; built-in port as spare, kept down)
                  ├── eero Pro 6E satellite (.31 or .57), wired backhaul on its 2.5 GbE port
                  └── eero Pro 6E satellite (.31 or .57), wired backhaul on its 2.5 GbE port
```

Every wired link in this tree can run at 2.5 Gb/s, because the Pro 7's ports are 5 GbE and the switch is 2.5G. Internet speed is limited by the internet plan. Set up 2026-12-05.

## Devices

Proxmox guest IPs are in [Server (live)](live/server.md). Other devices, identified from Pi-hole's device list (MAC maker) and mDNS on 2026-11-29. Filter by maker or room, or sort by IP.

| IP | What | Evidence |
| --- | --- | --- |
| 192.168.4.1 | eero Pro 7 gateway (main mesh node; two 5 GbE ports). The 2.5G switch connects to it, so that link can run at 2.5 Gb/s | Gateway; eero MAC, mDNS `_eerogw` |
| 192.168.4.31, .57 | eero Pro 6E mesh satellites (one 2.5 GbE and one 1 GbE port each) | eero MACs, mDNS `_eero` |
| 192.168.4.25 | Philips Hue Bridge | Philips Lighting MAC |
| 192.168.4.48 | Pi-hole on a Raspberry Pi Zero W Rev 1.1 | Pi-hole API host info; its network adapter is a Plugable USB adapter (MAC) |
| 192.168.4.49 | Backup Pi-hole, LXC 111 on the P50 (static IP set in the container) | Proxmox |
| 192.168.4.50 | P50 Proxmox host | Confirmed |
| 192.168.4.59 | Lidarr, LXC 112 on the P50 (static IP set in the container) | Proxmox. Also reserved in the eero app |
| 192.168.4.100 | Immich, LXC 113 on the P50 (static IP set in the container) | Proxmox. Picked because .60 to .69 were already handed out by the eero. **Reserve it in the eero app** (MAC `BC:24:11:5E:6B:28`) |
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

Two Pi-holes, both v6. Live versions are on [Apps (live)](live/apps.md).

| | Primary | Backup |
| --- | --- | --- |
| Runs on | Raspberry Pi Zero W | LXC 111 "pihole-backup" on the P50 (Debian 13, 1 core, 512 MB) |
| IP | 192.168.4.48 | 192.168.4.49 |
| Admin | `http://pihole.lan/admin/` | `http://pihole-backup.lan/admin/` |
| Password (key in `secrets.env`) | `PIHOLE_APP_PASSWORD` | `PIHOLE_BACKUP_PASSWORD` |

!!! tip "Make changes on the primary only"
    Every hour at about :20, LXC 110 copies the Pi's lists, domains, groups, clients and DNS settings to the backup with nebula-sync (`pihole-sync.timer`). Changes made on the backup are overwritten. Steps for updating the Pi without losing DNS: [Updating the Pi-hole safely](pihole-update.md).

| Setting | Value |
| --- | --- |
| Upstream DNS | Google, 8.8.8.8 and 8.8.4.4 |
| DHCP | Off (the eero does it) |
| Listening mode | Local network |
| Local DNS records | The `.lan` names, see [.lan names](#lan-names). The `.local` names use mDNS instead |
| Blocklists | StevenBlack hosts, HaGeZi Pro, HaGeZi TIF (about 1.13M blocked domains) |
| What the eero hands out | Custom DNS in the eero app (Settings > Network settings > DNS): Primary `192.168.4.48`, Secondary `192.168.4.49` |
| IPv6 | **Off** in the eero app (Settings > Network settings > IPv6) since 2026-12-11. With it on, the eero handed out Comcast IPv6 DNS (`2001:558:feed::1`, `::2`), which answers "no such name" for every `.lan` name, so `.lan` failed at home while `.local` kept working. If `.lan` breaks again, check this first: a device should list only `192.168.4.48` and `.49` as DNS. The eero app manages more than one network; make sure it is set on the home one |
| Backup container's own DNS | 1.1.1.1, so it doesn't depend on either Pi-hole |

Live query and list numbers are on [Apps (live)](live/apps.md).

## Friendly names (.local)

Use the `.lan` names as the main address: they work at home and over Tailscale, see [.lan names](#lan-names). The `.local` names below are the older set and work only at home. No IP or port needed. In Chrome, type the trailing slash (`jellyfin.lan/`), otherwise Chrome may treat it as a search.

The RHaus names work over both `https://` and `http://` (no redirect). Use `https://` on devices that have the home certificate installed, see [HTTPS and the home certificate](https.md); install it from `http://rhaus.lan/cert/`. The `.local` names work on Windows, Mac, iPhone/iPad and recent Android, which all look up `.local` names with mDNS (Pi-hole isn't involved).

| Name | Opens | How |
| --- | --- | --- |
| `https://rhaus.local` | This dashboard (KB at `/kb/`, certificate page at `http://rhaus.local/cert/`) | RHaus |
| `https://kb.local` | Redirects to `rhaus.local/kb/` (keeps http or https, whichever you came in on) | RHaus |
| `http://speedtest.local` | LAN speed test. Redirects to `http://speedtest.local:3000/` (OpenSpeedTest on RHaus, 192.168.4.42:3000), see [LAN speed test](#lan-speed-test) | RHaus. The test page itself is plain HTTP on port 3000 |
| `http://homeassistant.local` | Home Assistant (192.168.4.15:80) | Home Assistant advertises it itself; RHaus must never publish it. Plain HTTP only |
| `https://musicassistant.local` | Music Assistant (192.168.4.15:8095) | RHaus |
| `https://jellyfin.local` | Jellyfin (192.168.4.40:8096) | RHaus |
| `https://sonarr.local`, `radarr.local`, `prowlarr.local`, `sabnzbd.local` | Sonarr .38:8989, Radarr .29:7878, Prowlarr .27:9696, SABnzbd .39:7777 | RHaus |
| `https://lidarr.local` | Lidarr (192.168.4.59:8686) | RHaus |
| `https://immich.local` | Immich photos (192.168.4.100:2283) | RHaus |
| `https://backups.local` | Backrest, the offsite backup UI (P50 host, 192.168.4.50:9898) | RHaus |
| `https://albumscout.local`, `slskd.local` | Album Scout .21:8484 and slskd .21:5030 (musicworker) | RHaus |
| `https://shelves.local` | Shelf Lights (192.168.4.51:8787) | RHaus |
| `https://proxmox.local` | Proxmox (Caddy proxies to `https://192.168.4.50:8006`) | RHaus. `http://proxmox.local` redirects to `https://`, because Proxmox sets its login cookie Secure. The console works through the proxy |
| `https://pihole-backup.local` | Backup Pi-hole admin (192.168.4.49) | RHaus |
| `http://pihole.local/admin` | Pi-hole | Pi-hole (192.168.4.48) advertises it itself, so RHaus can't publish it; the bare name gives a 404. Plain HTTP only |

??? info "How the RHaus names work, and how to add one"
    LXC 110 runs avahi-daemon (host name `rhaus`, eth0 only) plus one `avahi-alias@<name>.service` per name, each running `avahi-publish -a -R <name>.local 192.168.4.42`. Caddy (`/opt/rhaus/Caddyfile`) then sends each name to its app by host name. Unit file copy: `systemd/avahi-alias@.service` in this repo.

    To add a name: pick one nobody else uses (`avahi-resolve -4 -n <name>.local` should find nothing), add an `http://<name>.local, https://<name>.local { reverse_proxy <ip>:<port> }` block to the Caddyfile, run `docker exec caddy caddy reload --config /etc/caddy/Caddyfile` (Caddy issues the HTTPS certificate by itself), then `systemctl enable --now avahi-alias@<name>`. Apps with a host check need the name allowed too: SABnzbd has `sabnzbd.local` in `host_whitelist` (`/root/.sabnzbd/sabnzbd.ini` in CT 104), and Homepage has `rhaus.local` in `HOMEPAGE_ALLOWED_HOSTS` (`compose.yaml`).

!!! note "If the names stop working"
    RHaus is down, or avahi isn't running there. Check with `systemctl status avahi-daemon 'avahi-alias@*'` on LXC 110. The IP addresses always still work.

## .lan names (home and away) { #lan-names }

Every friendly name also has a `.lan` twin, for example `https://jellyfin.lan`. At home it works on any device. Away from home it works on a device with Tailscale on (see [Away from home](#away-from-home)).
{ .kb-lead }

The `.lan` names are Local DNS records on Pi-hole (192.168.4.48, copied to the backup at .49 by the hourly sync), not mDNS. Caddy answers them on `http://` and `https://` with certificates from the same RHaus Home CA, so a device that trusts it gets a padlock on `.lan` too.

| Name | .local | .lan | Target |
| --- | --- | --- | --- |
| RHaus dashboard + KB | `rhaus.local` | `rhaus.lan` | RHaus 192.168.4.42 |
| KB (redirect) | `kb.local` | `kb.lan` | Redirects to `rhaus.lan/kb/` (or `rhaus.local/kb/`, matching the name you used) |
| Speed test (redirect) | `speedtest.local` | `speedtest.lan` | Redirects to port 3000 on the same name |
| Proxmox | `proxmox.local` | `proxmox.lan` | RHaus, proxied to 192.168.4.50:8006. `http://` redirects to `https://` |
| Jellyfin | `jellyfin.local` | `jellyfin.lan` | RHaus, proxied to .40:8096 |
| Sonarr | `sonarr.local` | `sonarr.lan` | RHaus, proxied to .38:8989 |
| Radarr | `radarr.local` | `radarr.lan` | RHaus, proxied to .29:7878 |
| Prowlarr | `prowlarr.local` | `prowlarr.lan` | RHaus, proxied to .27:9696 |
| Lidarr | `lidarr.local` | `lidarr.lan` | RHaus, proxied to .59:8686 |
| Backrest | `backups.local` | `backups.lan` | RHaus, proxied to .50:9898 |
| Immich | `immich.local` | `immich.lan` | RHaus, proxied to .100:2283 (large uploads and websockets pass through) |
| SABnzbd | `sabnzbd.local` | `sabnzbd.lan` | RHaus, proxied to .39:7777 |
| Album Scout | `albumscout.local` | `albumscout.lan` | RHaus, proxied to .21:8484 |
| slskd | `slskd.local` | `slskd.lan` | RHaus, proxied to .21:5030 |
| Shelf Lights | `shelves.local` | `shelves.lan` | RHaus, proxied to .51:8787 |
| Music Assistant | `musicassistant.local` | `musicassistant.lan` | RHaus, proxied to .15:8095 |
| Backup Pi-hole | `pihole-backup.local` | `pihole-backup.lan` | RHaus, proxied to .49. When .49 answers the lookup, it gives its own address (.49) instead, which opens the same admin page directly |
| Home Assistant | `homeassistant.local` | `homeassistant.lan` | Straight to 192.168.4.15:80. Plain HTTP only |
| Pi-hole | `pihole.local` | `pihole.lan` | Straight to 192.168.4.48. Use `http://pihole.lan/admin/`; the bare name gives a 404 |

### Away from home { #away-from-home }

Turn Tailscale on, with **Use Tailscale subnets** on (Windows: tray menu; Mac/iPhone: Settings in the app; Linux: `tailscale up --accept-routes`). The P50 carries the home subnet. The tailnet DNS settings send `lan` lookups to Pi-hole (split DNS: `lan` to 192.168.4.48 and 192.168.4.49). Then the `.lan` names work as at home. The `.local` names never work away from home.

Pi-hole's listening mode is **LOCAL**, which accepts tailnet lookups because the P50 passes them on from its own home address (192.168.4.50).

??? info "Adding a .lan name"
    Add `http://<name>.lan, https://<name>.lan` to the site's address list in the Caddyfile and reload Caddy. Add a Pi-hole Local DNS record `192.168.4.42 <name>.lan` on .48 (Settings > Local DNS Records, or the `dns.hosts` setting); the hourly sync copies it to .49. Apps with a host check need the name too: SABnzbd `host_whitelist` (set it through the SABnzbd web UI or API, since SABnzbd rewrites its ini), the arrs' `AllowedHosts` in `config.xml` (then restart the app), Homepage `HOMEPAGE_ALLOWED_HOSTS` in `compose.yaml`.

## LAN speed test

Open `speedtest.lan` (or the **Speed test** tile in the dashboard's Network group) on any phone, tablet or computer at home and press Start. It measures download, upload, ping and jitter between that device and the P50, over Wi-Fi or cable. The internet isn't involved.
{ .kb-lead }

| | |
| --- | --- |
| Address | `http://speedtest.lan:3000/` (or `http://192.168.4.42:3000/`). `speedtest.lan` or `speedtest.local` without the port redirects there |
| Runs on | OpenSpeedTest container `speedtest` in LXC 110 (`compose.yaml`, image `openspeedtest/latest`), host port 3000 |
| Path measured | Device > eero (Wi-Fi or wired) > 2.5G switch > P50 (`nic2`, 2.5 Gb/s) |
| Internet speed | Use the speed test in the eero app instead |
| Wi-Fi link rate per device | eero app, tap the device |

??? info "Why port 3000 and not through Caddy, and why the P50 and not the eero"
    The test talks to the container directly. Passing gigabit traffic through Caddy on this 1-core container would add CPU work and lower the result, so Caddy only redirects `speedtest.lan` and `speedtest.local` to port 3000. The page is plain HTTP for the same reason (no TLS cost).

    The eero can't host a speed test: it only runs its own internet test in the app. The P50 is wired to the 2.5G switch next to the eero Pro 7 gateway, so a result here is very close to what the device gets to the gateway. On a wired device the most you can see is about 2.3 Gb/s (the P50's 2.5 GbE link). On Wi-Fi the device's link rate (eero app) is the ceiling, and real throughput is usually about half to two thirds of it.

    A test uses LXC 110's single CPU core lightly; the dashboard keeps working during it.

## Tailscale (remote access) { #tailscale }

Tailnet `rowandunfey@me.com`, MagicDNS suffix `tailb6b73c.ts.net`. On it: the P50 host (`p50`, 100.79.228.80), Roon (`roonserver`), musicworker, the parents' Apple TV (`apple-tv`), the iPhone, Macs and a Windows PC. RD-G16 is not on it.

- The P50 advertises the home subnet `192.168.4.0/22` (approved). Not an exit node.
- Service names away from home: use the `.lan` names, see [Away from home](#away-from-home).
- **Jellyfin for remote players** (Infuse on the parents' Apple TV): use **`100.79.228.80`, port `8096`, HTTP**, or `p50.tailb6b73c.ts.net:8096`. The P50 forwards that port to Jellyfin (LXC 108, 192.168.4.40) with `tailscale serve --bg --tcp 8096 tcp://192.168.4.40:8096`, which survives reboots. This avoids the subnet route, which can clash when the other house's network is also 192.168.4.x.
- An HTTP-mode serve (`--http 8096`) answers only to the name, so a bare IP got "404 page not found". Use the TCP form.
- Check: `tailscale serve status`. Undo: `tailscale serve --tcp=8096 off`.
- Infuse always plays the original file (no transcoding), so the far end needs more download speed than the file's bitrate: about 20 Mb/s for 4K WEB, 40 to 80 Mb/s for 4K Blu-ray encodes. On 2026-12-06 the Apple TV got only 1 to 3 Mb/s with home upload at about 104 Mb/s.
- Jellyfin: remote access on, no IP filter, no KnownProxies. All forwarded clients show up as 192.168.4.50 (the P50).

## History

??? abstract "Dated changes to the network (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-12-11 | `.lan` fixed at home by turning IPv6 off in the eero. Immich at .100 with `immich.lan` and `immich.local`. |
    | 2026-12-07 | Dashboard and KB links switched to `.lan`. `backups.lan` Pi-hole record added. |
    | 2026-12-06 | `.lan` names for every service (Pi-hole Local DNS records + Caddy), for use at home and over Tailscale. |
    | 2026-12-06 | LAN speed test added (OpenSpeedTest on RHaus port 3000, `speedtest.local`). |
    | 2026-11-30 | Lidarr at .59 (static, reserved in the eero app by Rowan). `lidarr.local` added. |
    | 2026-11-29 | `.local` names added for all main services. Backup Pi-hole at .49. eero DNS set to .48 primary, .49 secondary (a Windows PC got both after renewing). HTTPS for the `.local` names. Devices identified from Pi-hole and mDNS. Pi-holes at core 6.6, FTL 6.9. Local DNS records checked: none. |
    | 2026-11-28 | HaGeZi TIF list fixed: its URL had a stray `]` and never loaded. Blocked domains went from about 323k to 1.13M. |

