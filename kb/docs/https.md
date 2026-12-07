# HTTPS and the home certificate

The home names (`rhaus.lan`, `jellyfin.lan` and the rest, plus their `.local` twins, see [Network](network.md#lan-names)) open over HTTPS with a padlock on any device that trusts the **RHaus Home Root CA**. Install it once per device from the certificate page:

**[http://rhaus.lan/cert/](http://rhaus.lan/cert/)** (also the "Install certificate" tile at the top of the dashboard)
{ .kb-lead }

## How it works

- Caddy on LXC 110 (`/opt/rhaus/Caddyfile`) runs its own small certificate authority (global options `local_certs` and `pki { ca local {...} }`). It signs a short-lived certificate (12 hours, renewed automatically) for each `https://<name>.lan` and `https://<name>.local` site through a 7-day intermediate that it also renews by itself.
- Devices only need to trust the **root** certificate, which is valid for 10 years. Nothing has to be redone on devices when the short-lived certificates renew.
- Every name answers on **both** `http://` and `https://`, with no redirect. A device without the certificate keeps working over plain HTTP, and gets a warning only if it follows an `https://` link (the dashboard tiles use `https://`).
- Exception: `proxmox.lan` (and `proxmox.local`). Caddy proxies it to `https://192.168.4.50:8006` (Proxmox's own certificate is skipped on that hop), so it gets the home certificate. Its `http://` address redirects to `https://`, because Proxmox's login cookie only works over HTTPS. The noVNC console works through the proxy.
- Not covered: `homeassistant.lan` and `pihole.lan` (and their `.local` names). Those names go straight to the devices, which serve their own pages, so they stay plain `http://`. Plain IP access (`http://192.168.4.42`) also stays HTTP.
- The certificate page itself must stay plain `http://`, because a new device can't open `https://` without a warning until the certificate is installed. Caddy serves it from `/opt/rhaus/cert/` (in git: the public `rhaus-home-ca.crt` and `index.html`) with type `application/x-x509-ca-cert`, which makes iPhones offer to install it as a profile.

## The root certificate

| | |
| --- | --- |
| Name | RHaus Home Root CA (intermediate: RHaus Home Intermediate CA) |
| Created | 2026-11-29 |
| Expires | **2036-10-07** |
| SHA-256 fingerprint | `ED:51:7F:E9:9B:BB:23:9F:56:71:35:0F:4D:C5:F9:A0:22:05:C2:56:62:A9:E4:EC:93:E6:52:1E:47:48:4A:9F` |
| SHA-1 thumbprint (shown by Windows) | `33:EC:5E:82:2F:D1:63:FD:26:9C:0C:28:AF:6C:C1:F8:7A:E8:CC:34` |

## Install on a device

The certificate page has the same steps. In short:

- **Windows:** double-click the file > Install Certificate > Current User (or Local Machine) > "Place all certificates in the following store" > Trusted Root Certification Authorities > Finish > Yes. Restart Chrome or Edge.
- **Mac:** double-click to open in Keychain Access (login or System keychain) > find "RHaus Home Root CA" > double-click > Trust > When using this certificate: Always Trust > close and enter your password. Restart the browser.
- **iPhone/iPad:** open `http://rhaus.lan/cert/` in Safari > tap Download > Allow > Settings > Profile Downloaded (or General > VPN & Device Management) > Install. Then Settings > General > About > Certificate Trust Settings > turn on full trust for RHaus Home Root CA.
- **Firefox (any OS):** Settings > Privacy & Security > Certificates > View Certificates > Authorities > Import > tick "Trust this CA to identify websites". Or set `security.enterprise_roots.enabled` to `true` in `about:config` if the OS already trusts it.
- **Check:** open `https://rhaus.lan`; there should be a padlock and no warning.
- **Command line (curl on Windows):** curl's Windows TLS checks revocation and the home CA has no revocation list, so add `--ssl-no-revoke`.

| Device | Installed |
| --- | --- |
| RD-G16 (Windows PC) | Yes, 2026-11-29 (Current User store) |
| Mac | Not yet |
| iPhone / iPad | Not yet |

## Add a new name

1. Publish it with avahi and add it to the Caddyfile as described in [Network](network.md#friendly-names-local). Use both addresses in one block:
   ```
   http://<name>.local, https://<name>.local {
   	reverse_proxy <ip>:<port>
   }
   ```
2. Check and reload: `docker exec caddy caddy validate --config /etc/caddy/Caddyfile` then `docker exec caddy caddy reload --config /etc/caddy/Caddyfile`. Caddy issues the new certificate by itself; devices need nothing new.
3. Use `https://<name>.local/` for the dashboard tile's `href`. Widget and `siteMonitor` URLs stay on IP addresses, because the Homepage container can't look up `.local` names.

## Where the CA key lives

- `/opt/rhaus/caddy/data/caddy/pki/authorities/local/` on LXC 110 (`root.key`, `root.crt`, `intermediate.*`). Inside the Caddy container this is `/data/caddy/pki`. `/opt/rhaus/caddy/` is root-only (mode 700) and in `.gitignore`.
- **The root key can sign a certificate for any website**, not only the home names, and every device that installed the certificate would trust it. It must never go into git, GitHub, chat, a cloud drive or anywhere new. If it ever leaks: remove "RHaus Home Root CA" from every device, delete `/opt/rhaus/caddy/data/caddy/pki`, restart Caddy (it makes a new CA), and reinstall the new certificate everywhere.

## How it is backed up

| Copy | How | Where | When |
| --- | --- | --- | --- |
| Whole LXC 110 | Proxmox job `nightly-guests` (vzdump). LXC 110 has no mount points, so `/opt/rhaus/caddy` is inside the backed-up root disk | `/mnt/storage/backup/dump/` on the P50's WD disk | Nightly 02:30 |
| Just the CA | `/usr/local/sbin/rhaus-caddy-ca-backup.sh` on the P50 (timer `rhaus-caddy-ca-backup.timer`), runs `pct exec 110 -- tar` of the `pki` folder, keeps 7, files mode 600 | `/mnt/storage/backup/caddy-ca/caddy-pki-<date>.tar.gz` (folder mode 700) | Nightly 02:20 |

Copies of the script and units are in `host/` in this repo.

## Restore the CA

Put the `pki` folder back **before Caddy starts**. If Caddy starts without it, it creates a brand-new CA and every device would have to install a new certificate.

1. Stop Caddy: `cd /opt/rhaus && docker compose stop caddy`.
2. On the P50, copy the newest archive into the container and unpack it:
   ```
   pct push 110 /mnt/storage/backup/caddy-ca/caddy-pki-<date>.tar.gz /root/caddy-pki.tar.gz
   pct exec 110 -- sh -c 'mkdir -p /opt/rhaus/caddy/data/caddy && rm -rf /opt/rhaus/caddy/data/caddy/pki && tar -C /opt/rhaus/caddy/data/caddy -xzf /root/caddy-pki.tar.gz && rm /root/caddy-pki.tar.gz && chmod 700 /opt/rhaus/caddy'
   ```
3. Start Caddy: `docker compose up -d caddy`.
4. Check the fingerprint matches the one above: `openssl x509 -in /opt/rhaus/caddy/data/caddy/pki/authorities/local/root.crt -noout -fingerprint -sha256`.

Restoring the whole LXC 110 from vzdump brings the CA back too, so this is only needed when rebuilding LXC 110 by hand.

## History

??? abstract "Dated changes (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-11-29 | Home CA created; every RHaus name on both `http://` and `https://`. Certificate page and dashboard tile added. Caddy data moved to a bind mount (before, the CA key lived only inside the container). `proxmox.local` proxied over HTTPS, console tested. Nightly CA backup added. Certificate installed on RD-G16. |
