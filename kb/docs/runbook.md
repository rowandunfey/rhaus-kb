# Runbook: the RHaus dashboard

LXC **110 "rhaus"** on the P50, **192.168.4.42**, Debian 13, 1 core, 1 GB RAM, 8 GB disk, starts on boot last (order 9).

## Layout (`/opt/rhaus`, a clone of `rhaus-kb`)

| Path | What |
| --- | --- |
| `compose.yaml` | Homepage + Caddy (ports 80 and 443). Caddy serves `/kb/`, `/status/` and `/cert/` and proxies the rest to Homepage |
| `Caddyfile` | The `.local` names, each on `http://` and `https://`, and Caddy's own certificate authority. See [HTTPS and the home certificate](https.md) |
| `cert/` | The certificate install page (`http://rhaus.lan/cert/`) and the public root certificate |
| `caddy/` | Caddy's data, including the HTTPS CA private key. Root-only, **not in git** |
| `homepage/config/*.yaml` | Dashboard tiles, widgets, bookmarks |
| `kb/` | This KB (MkDocs Material). `kb/docs/live/` is generated |
| `scripts/refresh.py` | Regenerates the live pages from the APIs |
| `scripts/nightly.sh` | Pull, refresh, build the site, commit and push |
| `scripts/pihole-sync.sh` | Copies Pi-hole settings from the Pi (.48) to the backup (.49) with nebula-sync, hourly (`pihole-sync.timer`). `scripts/pihole-compare.py` checks the two match |
| `scripts/status.py` | Builds `status/summary.json` for the Status tiles every 15 minutes (`rhaus-status.timer`). Thresholds for Needs attention are at its top |
| `status/` | `host.json` (pushed by the P50) and `summary.json`. Served at `/status/`. Not in git |
| `host/` | Copies of the scripts and timers installed on the P50 host |
| `secrets.env` | Keys for Homepage and the refresh (root-only, not in git) |

## Common tasks

- **Refresh the KB now:** `ssh root@192.168.4.42 /opt/rhaus/scripts/nightly.sh`
- **Edit a note:** edit the Markdown on GitHub (or in any clone). The next nightly run pulls and rebuilds; run the nightly script to see it at once.
- **Add a dashboard tile:** edit `homepage/config/services.yaml`; Homepage reloads it by itself.
- **Find a tile fast:** start typing anywhere on the dashboard. Quick launch searches tile names and descriptions; press Enter to open the first match.
- **Dashboard look:** tabs, group icons, equal-height rows and quick launch are set in `homepage/config/settings.yaml`. Homepage can be slow to notice a settings change; run `docker restart homepage` before judging one. Quick links (Proxmox, Pi-hole, Hue, KB repo) are in `bookmarks.yaml`. Groups show in the order of the `layout:` list: on Home that is Status, Server, Media, Music, Smart home, Network, Admin, then **Knowledge base** last, at the bottom of the page.
- **Update Homepage and Caddy:** `cd /opt/rhaus && docker compose pull && docker compose up -d`
- **Logs:** `journalctl -u rhaus-refresh` and `docker logs homepage`.
- **Rotate a key:** change it in `/opt/rhaus/secrets.env` and in the Windows PC's `secrets.env`, then `docker compose up -d`.

## Status tiles

- The P50 runs `/usr/local/sbin/rhaus-status.py` every 15 minutes (`rhaus-status.timer` on the host, source in `host/`). It reads pool and disk space, backup results, the mover's and host backup's last runs, the SABnzbd incomplete size, the newest Roon backup, and failed systemd units on the host, every running LXC (`pct exec`) and VM 101 (guest agent; VM 100 is HAOS and 102 has no agent, so they aren't checked), and copies `host.json` into this container with `pct push`. It changes nothing else.
- Two minutes later `scripts/status.py` here adds Home Assistant's last backup, checks the thresholds and writes `summary.json`. The three tiles in the Status row read it through Caddy: **Needs attention**, **Backups** and **Storage pool**. Backups shows a green or red Status (stale backups and failed services), when the guests were last backed up (with how many are current), and the Home Assistant and Roon backup ages. The host backup and Pi-hole export are checked too; if either is late it turns the Status red and shows in Needs attention. (On 2026-12-02 the old Backups and Backups & jobs tiles were merged into this one.)
- The nightly refresh (05:30) uses the same data for the Needs attention, Storage pool and Backups sections of the live Server page.
- If the tiles look stale: `systemctl status rhaus-status.timer` on both the P50 and this container.
- **Needs attention** is hidden when there is nothing to report (`attention_count` is 0 in `summary.json`), and the other three Status tiles (Backups, Storage pool, Offsite backup) then fill one row of three. It comes back as soon as something is listed. This is done by `homepage/config/custom.js`, which Homepage loads on every page: it reads `/status/summary.json` every 5 minutes (falling back to the tile showing "All clear" if that fails) and re-checks whenever the page redraws. To always show the tile, empty `custom.js` and reload the page.
- The dashboard has two tabs. **Home** has the apps and the Status row. **Performance** has the live graphs, Guest load and the pool tiles; see [Performance graphs](server.md#performance-graphs).
- The **Offsite backup** tile (Status row) reads `http://192.168.4.50:9205/offsite` every 30 seconds, served by the same `pool-transfers.service` from `/var/lib/rhaus/offsite-backup.json`, which `rhaus-offsite-backup.sh` writes. It shows uploading (with progress, speed and time left), idle, cleaning up, failed, interrupted or stale (no good run for 36 hours), and the last good run with the size stored. See [Offsite copy](backup-rebuild.md#offsite-copy).
- The **Pool transfers** and **Pool jobs** tiles (Performance tab) are different: they read `http://192.168.4.50:9205/status` directly every 5 seconds, served by `pool-transfers.service` on the P50 (source in `host/`). See [Transfer monitoring](storage-pool.md#transfer-monitoring).

## Keeping the KB current

Any change to the setup gets a row in the [Changelog](changelog.md) and an update to the related Notes page, in the same commit. A changelog row is `| date | area | one or two sentences, with a link to the page |`. Areas in use: Access, Archive, Backups, Dashboard, DNS, HTTPS, KB, Media, Music, Network, Server, Smart home, Storage, Other. Longer notes go on the page itself, or in the Details section at the bottom of the changelog. The Needs attention list catches some drift by itself: a guest that exists in Proxmox but isn't in the [Server](server.md) table shows up there.

## How to write a KB page

The pages are for scanning, not reading top to bottom.

| Part | How |
| --- | --- |
| Top | One or two sentences on what this is, tagged `{ .kb-lead }` on the next line. Then a `!!! warning` box for anything risky or missing |
| Lists | A table with columns you'd want to sort or filter by. Every table with a header row can be sorted by clicking a heading, and tables with 6 or more rows get a filter box (`assets/tables.js`). To turn the filter off, wrap the table in `<div class="kb-nofilter" markdown>` |
| Settings | A two-column table: Setting, Value |
| Body text | Describe how things are now. Leave out "since 2026-11-30" and "before that" |
| Problems | A Symptom / Likely cause / Fix table, not one section per incident |
| Long explanations | Fold them: `??? info "Title"` with the text indented 4 spaces |
| History | Last section, folded: `??? abstract "..."` holding a Date / Change table, newest first. Details stay in the Changelog |

Keep the guest table in [Server](server.md) as `| 1NN | name | ...`: `status.py` reads the IDs from it.
