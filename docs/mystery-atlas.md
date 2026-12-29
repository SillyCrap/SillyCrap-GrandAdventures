# Mystery atlas

The assembled game has **39 destinations and 15 illustrations**. Every discovery requires a grounded player. The shared chart remembers visits and each local player gets their own marker and one-time illustration notices. Hover over or tap a crowded pin to give its name priority. Use the Art button to browse the illustrations with a controller.

## What changed

- The original 23 sites are joined by Granny Ram’s Chime Lane, Gomez’s Warming Stop, the Goat Shrine, Cheeks’s Chick Camp, Boots and Pants Club, Snowy Ridge Outpost, Casey’s Tumbledown Tavern, Chasm Settlements, Cat Burglar Pirate Docks, Carl’s Quiet Terrace, Belton’s Brassworks, Cliffworks, Honeyvein Lower Works, Ash Adit, Old Survey Walk and Golden Honey Chasm.
- The tavern, crossing, pirate quay, terrace and brassworks use five more of the owner’s offline concept plates. These show the design target. Some details, including the tavern wheel and Carl’s stream, are still in development.
- Both crossings and both survey houses share one discovery. The prize pillar stays separate. Reaching a mine branch leaves the Exchange marker intact for players still in the hall. The Goat Shrine, hidden walk, honey chasm and pirate docks have no rumor. The pirate spur is on foot only.
- Only the anonymous sealed district remains on Plans. The isolated Grand Bee-lantis study cannot count toward completion or grant its illustration. Integrate the real ending gate and arrival before enabling that discovery.

Main calls `ExplorationMap.register_landmarks` before restoring the saved IDs. It derives arrivals from the installed buildings and route geometry. The 23-site chart still works in isolation. Register only built floors and connect them to existing routes. Keep the original paintings on Drive.

Run `tests/illustrated_atlas_main_qa.gd` in an isolated profile to check the scene, floor contacts, discovery, restore, menu navigation and independent local menus. Set `ATLAS_SHOTS` to an existing directory in a desktop run for the real menu frames and pointer checks.

## Stitched monochrome survey and wide-camera plates

The chart is now a composition of 12 overlapping, slightly rotated monochrome scraps above a dark grayscale base derived from the original world painting. A restrained screen-space grain is confined to the scraps, behind the route and label layer. Pin positions are redrawn against the concept projection; world trip/discovery coordinates and links did not move. A discovered original color concept floats above that same chart as an inset tied back to the pin, not a separate page.

The twelve survey tiles now use 1440×810 source flyovers of the running game, captured in Godot 4.8 Compatibility on desktop with normal fog, weather, lighting, townsfolk and the player characters retained. Only the reduced atlas copies are monochrome; the original PNGs remain untouched. The atlas UI was verified at 1440×810 using the actual pause menu, including a grounded Honey Bog discovery, reviewing unlocked art, and independent split-screen controls. These tests do not establish Android performance.

To refresh a changed area, follow the [shared atlas screenshot guide](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/main/docs/ATLAS_SCREENSHOTS.md). Recheck framing and discovery behavior after changes. Never fabricate a game screenshot for an unbuilt location; use the optional Plans layer for references. This feature is on main; neither the existing Windows preview nor the pinned Android APK was replaced.

## World view

The World toggle shows a single 1600×900 orthographic photograph from the live mountain. Only charted landmark labels are drawn, projected onto that photograph; schematic route ink stays in Atlas mode. Weather, characters and clouds were kept on. The aerial camera uses a longer fog sightline; gameplay fog is unchanged. Verified opening and returning from World View in the desktop pause menu, plus normal grounded discovery and local split-screen checks.
