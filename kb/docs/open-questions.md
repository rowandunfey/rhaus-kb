# Open questions

- [ ] Nothing backs up the P50's guests. Where should backups go: the WD, the spare 950 PRO, or a Proxmox Backup Server?
- [ ] Is Roon's music library on the USB drive passed into VM 101?
- [ ] Is musicworker's slskd meant to start on boot (and should its compose wait for the Roon mount)?
- [ ] What are .23/.35 ("SHIP 2.0"), .28 (:8000) and .43 (lighttpd)?
- [ ] Does anything besides media go on the WD `server-data` disk?
- [ ] Add a Pi-hole local DNS name like `rhaus.lan` for the dashboard?
- [ ] Off-site copy of the photo archive.
- [x] Settled 2026-11-28: the KB lives here (Markdown in git, served by the dashboard), not in the Claude Doc.
- [x] Settled: eero router, guest IPs reserved in the eero app.
- [x] Settled: slskd runs in Docker on musicworker, port 5030.
