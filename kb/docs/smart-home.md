# Smart home

Home Assistant runs on the P50 (VM 100, http://192.168.4.15) but does little yet: no automations, one light, and the Hue Bridge isn't connected to it.
{ .kb-lead }

| Thing | Where | Notes |
| --- | --- | --- |
| Home Assistant | http://192.168.4.15 | Integrations: Apple TV, Music Assistant, WiiM, DLNA, Matter, Thread, Met weather, mobile app |
| Govee Floor Lamp (H6004) | `light.h6004` in HA | The only light in HA. Its IP isn't matched yet (Govee devices are .26 and .37/.45, see [Network](network.md#devices)) |
| Media players | HA | Listening Room: Apple TV 4K (.36), Eversolo DMP-A8 Gen 2 (.28). Project area: WiiM Mini "The Yorkies" (.43). The Yorkies has 3 entries and the DMP-A8 has 2. They are not duplicates: each integration (WiiM, DLNA, Music Assistant) makes its own entry |
| Philips Hue Bridge | 192.168.4.25 | Not added to HA |
| Shelf Lights (Govee engine) | http://192.168.4.51:8787 | LXC 103, Python web app, installable on a phone as "Shelves" |
| Govee LED shelf strips | 192.168.4.30 (left), 192.168.4.32 (right) | From the Shelf Lights config in LXC 103; Govee MACs |

Live counts and unavailable devices: [Apps (live)](live/apps.md).

## History

??? abstract "Dated checks (newest first). Full details are in the [Changelog](changelog.md)."
    | Date | Change |
    | --- | --- |
    | 2026-11-29 | Floor Lamp available again (it was unavailable on 2026-11-28). Media player entries checked: one per integration. Shelf strip IPs confirmed. |
