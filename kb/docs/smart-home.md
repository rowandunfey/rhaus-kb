# Smart home

Home Assistant runs on the P50 (VM 100, http://192.168.4.15) but does little yet: no automations, one light, and the Hue Bridge isn't connected to it.

| Thing | Where | Notes |
| --- | --- | --- |
| Home Assistant | http://192.168.4.15 | Integrations: Apple TV, Music Assistant, WiiM, DLNA, Matter, Thread, Met weather, mobile app |
| Govee Floor Lamp (H6004) | `light.h6004` in HA | The only light in HA; was unavailable 2026-11-28 |
| Media players | HA | Listening Room: Apple TV, DMP-A8 Gen 2. Project area: WiiM "The Yorkies" (3 entries, likely duplicates) |
| Philips Hue Bridge | 192.168.4.25 | Not added to HA |
| Shelf Lights (Govee engine) | http://192.168.4.51:8787 | LXC 103, Python web app, installable on a phone as "Shelves" |
| Govee LED shelf strips | Not identified | Possibly quiet devices .26/.30/.32 (guess) |

Live counts and unavailable devices: [Apps (live)](live/apps.md).
