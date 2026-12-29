# Cat Burglar Pirate Docks — first world landmark

- Concept: `assets/concept_atlas/pirate_docks.jpg`. This pass builds a recognizable east cliff freight stop, not the concept's full settlement.
- Find it on the climb from Two Falls Camp toward Lantern Pass: at the quiet bend near X 148 / Z −336, turn toward the low black cat pennant. The world anchor is `(176, 43.70, -336)`. The foot spur and upper timber quay share a continuous return route; the small lower freight ledge is scenery.
- Gunmetal cat pennants, a timber cargo shed, a sling crane and the load-bearing cliff braces separate this site from the existing Cloud Dock passenger port. The freight dolphin is scenery, with no passenger trigger or connection to any ferry. Part II, postgame departure, the cloud cities, and the full pirate settlement remain deferred.
- Update notes and the area score only against the real current map and a native viewpoint. The landmark does not add or reveal an atlas pin.
- The unnamed freight watch now checks the cargo, walks to the rail, and signals the outbound dolphin with a pennant before returning. It can wake for either local player, stops animating when they leave the area, and adds no collision, quest, passenger trigger or new named character.

## Freight surface pass

The deck and approach boards sample grain along each piece's long axis.
The finish samples a strip of the existing timber map rather than printing
whole seams or nail heads onto each plank; seeded strip variation and
mapped relief break repetition at walking distance. Local damp wear
changes roughness; it is not new dynamic snow or water. Stanchions and
braces stay darker than the handled deck boards.

Existing twisted rope, wool, and mineral textures supply weave and wear on
the guard lines, package canvas, cat flags, and iron bands. The imported
shed and freight dolphin retain their original materials. Collision, route,
hoist and dockhand animation, instancing and sailing behavior are unchanged.

- `tests/pirate_cat_docks_qa.gd` checks fitted materials and the actual
  walk to the guarded quay and back, plus non-boardable freight behavior.
- `tests/pirate_dock_texture_views.gd` uses the actual dock builders on
  a neutral cliff fixture for fixed-camera Compatibility comparisons.

## Reserved Part II berth (post-v0.4.1)

Walkable expanded timber quay, supported on the actual cliff slope, reserved black-sailed flying junk, and captain cat at its guarded boarding side. Proximity line is exactly ‘Another time Meowtee’; this is a teaser only, not a ferry, teleport, departure or map stop. Native actual Main test pirate_reserved_berth_qa.gd: Stiffles and Larry each walked the existing trail to the reserved berth and back without jumping, heard exactly one captain line per approach, guard physically blocks access, ship cannot board, scenic freight dolphin still flies out of the quay and clears. The full Part II adventure remains deferred.
