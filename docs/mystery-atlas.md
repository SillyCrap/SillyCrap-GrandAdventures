# Mystery atlas
The normal World Map only shows known pins and real links. Anonymous marks appear after charting a neighboring location; arriving on foot triggers that player's one-time ink-and-plate reveal. Previously charted art can be browsed by pointer, touch, or controller. The Plans button is an explicit extra layer: dashed/colored references, no artwork unlocks, and no completion-count inflation.

Ten existing places use the original project concepts: Lantern Town, Jade Valley, Honey Bog, Bee Cave, Cloud Dock, Medusa’s Hollow and Hidden Shrine (separate crops of the combined painting), Wind-Bell Fortress, Jadeite Mine, and Bear’s Peak. Sites without matching artwork retain their normal pins. Keep private concept originals on Drive; the atlas ships smaller offline plates.

`ConceptAtlas.RESERVED` holds the chart positions of eight unbuilt locations. They have no fabricated world anchor and no live route. Grand Bee-latis is anonymous even on Plans. To enable a built site, use `ExplorationMap.register_atlas_site(id, verified_walkable_arrival, connected_site_id)` from the assembled world before save restoration. Use the third argument only for a verified, playable connection; never add a ferry route for the pirate-dock scenery. For Grand Bee-latis, wire registration to the real gated postgame location; standing in the real arrival area, not the ending alone, reveals the city plate.

The isolated test checks the anonymous planning/rumor data, original saved discoveries, grounded discovery, replay/cross-seat behavior, and postgame registration. The same probe boots Main and opens the real pause menu in a desktop Godot run. Android hardware and future location integration remain separate checks.

## Stitched monochrome survey and wide-camera plates

The chart is now a composition of 12 overlapping, slightly rotated monochrome scraps above a dark grayscale base derived from the original world painting. A restrained screen-space grain is confined to the scraps, behind the route and label layer. Pin positions are redrawn against the concept projection; world trip/discovery coordinates and links did not move. A discovered original color concept floats above that same chart as an inset tied back to the pin, not a separate page.

The twelve survey tiles now use 1440×810 source flyovers of the running game, captured in Godot 4.8 Compatibility on desktop with normal fog, weather, lighting, townsfolk and the player characters retained. Only the reduced atlas copies are monochrome; the original PNGs remain untouched. The atlas UI was verified at 1440×810 using the actual pause menu, including a grounded Honey Bog discovery, reviewing unlocked art, and independent split-screen controls. These tests do not establish Android performance.

To refresh a changed area, follow the [shared atlas screenshot guide](https://github.com/SillyCrap/SillyCrap-GrandAdventures/blob/main/docs/ATLAS_SCREENSHOTS.md). Recheck framing and discovery behavior after changes. Never fabricate a game screenshot for an unbuilt location; use the optional Plans layer for references. This feature is on main; neither the existing Windows preview nor the pinned Android APK was replaced.

## World view

The World toggle shows a single 1600×900 orthographic photograph from the live mountain. Only charted landmark labels are drawn, projected onto that photograph; schematic route ink stays in Atlas mode. Weather, characters and clouds were kept on. The aerial camera uses a longer fog sightline; gameplay fog is unchanged. Verified opening and returning from World View in the desktop pause menu, plus normal grounded discovery and local split-screen checks.
