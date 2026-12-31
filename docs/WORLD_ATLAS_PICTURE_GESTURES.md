# Mountain Atlas picture controls and gestures

The atlas's discovered location pins, labels, player marker, zoom, pan and geographic projection remain active at all times. **Hide pictures / Show pictures** is independent of the landmark category filter. Each pause menu/seat retains its own view and picture preference. While hidden, selecting a pin still examines its discovered location; no picture is shown. Restoring pictures reopens the last selected discovered illustration if still visible, without changing the map position, zoom or category filter. Exiting the atlas cancels its transient animations.

The Stiffles foreleg swipe uses the existing authentic `assets/ui/loading_stiffles/stiffles_legs_front.webp` picture. Larry peeks from the side using `assets/ui/title_larry/larry_head.webp`, `larry_legs_front.webp` and `larry_scarf.webp` as the map table briefly shakes. The table's transforms reset, and features remain aligned with the actual image during that gesture. No new generated character art, new locations, or new world geometry are added.

Every fifth departing print swings briefly from a thread (one-second hold) before falling. New input interrupts the outgoing print safely; only one departing Polaroid can be retained at a time. The user's view is never blocked while a print hangs.

`tests/world_atlas_ui_qa.gd` is a scoped native graphical test of the production PauseMenu atlas page with the actual survey and concept picture assets, using sample discovery data. No full-world playthrough, mobile hardware, or LAN-seat physical interaction is claimed by that test.
