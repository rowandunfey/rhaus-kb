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

Pi-hole v6 at `http://192.168.4.48/admin/`. Upstream Google DNS (8.8.8.8, 8.8.4.4), DHCP off, no local DNS names yet.
Blocklists: StevenBlack hosts, HaGeZi Pro, HaGeZi TIF. The TIF URL had a stray `]` and never loaded; fixed 2026-11-28 (blocked domains went from about 323k to 1.13M).
Live query and list numbers are on [Apps (live)](live/apps.md).
