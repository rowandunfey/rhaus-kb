# Runbook: the RHaus dashboard

LXC **110 "rhaus"** on the P50, **192.168.4.42**, Debian 13, 1 core, 1 GB RAM, 8 GB disk, starts on boot last (order 9).

## Layout (`/opt/rhaus`, a clone of `rhaus-kb`)

| Path | What |
| --- | --- |
| `compose.yaml` | Homepage + Caddy (port 80). Caddy serves `/kb/` and proxies the rest to Homepage |
| `homepage/config/*.yaml` | Dashboard tiles, widgets, bookmarks |
| `kb/` | This KB (MkDocs Material). `kb/docs/live/` is generated |
| `scripts/refresh.py` | Regenerates the live pages from the APIs |
| `scripts/nightly.sh` | Pull, refresh, build the site, commit and push |
| `secrets.env` | Keys for Homepage and the refresh (root-only, not in git) |

## Common tasks

- **Refresh the KB now:** `ssh root@192.168.4.42 /opt/rhaus/scripts/nightly.sh`
- **Edit a note:** edit the Markdown on GitHub (or in any clone). The next nightly run pulls and rebuilds; run the nightly script to see it at once.
- **Add a dashboard tile:** edit `homepage/config/services.yaml`; Homepage reloads it by itself.
- **Update Homepage and Caddy:** `cd /opt/rhaus && docker compose pull && docker compose up -d`
- **Logs:** `journalctl -u rhaus-refresh` and `docker logs homepage`.
- **Rotate a key:** change it in `/opt/rhaus/secrets.env` and in the Windows PC's `secrets.env`, then `docker compose up -d`.
