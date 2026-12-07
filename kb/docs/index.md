# RHaus KB

Everything about the home network, the P50 server, the media and music stacks, smart devices and storage, in one place.
The dashboard is at [https://rhaus.lan](https://rhaus.lan/) (or [http://192.168.4.42](http://192.168.4.42/)) and this KB at `/kb/`. The `.lan` names work at home and over Tailscale; the old `.local` names (`rhaus.local`) still work at home. New device? Install the home certificate from [http://rhaus.lan/cert/](http://rhaus.lan/cert/) first, see [HTTPS and the home certificate](https.md).

- **Live status** pages are rebuilt every night at 5:30 AM, after the backups and the pool mover, from the systems themselves (Proxmox, the *arr apps, Jellyfin, Home Assistant, Pi-hole). Trust them for versions, IPs, disk use and health. The dashboard's Status tiles (Needs attention, Backups, Storage pool) update every 15 minutes.
- **Notes** pages are hand-written: how things fit together, why they are set up that way, and anything an API can't tell us.
- **Upkeep** holds the open questions, the runbook for this dashboard, and a changelog of changes made.

Tables can be sorted by clicking a column heading, and longer tables have a filter box. Each page ends with a folded History section; everything dated is also in the [Changelog](changelog.md).

Markers used in Notes: **(guess)** = inferred, please correct; **(from notes)** = from an earlier session, not re-checked.

Source: the private GitHub repo `rowandunfey/rhaus-kb`. No passwords, keys or tokens are ever written here.
