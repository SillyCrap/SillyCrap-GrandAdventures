# The hidden gates and what they do to the place they're in

Owner, December 30: "It's supposed to be literally sucking in smoke and have lightning jolting out of its side. Rocks getting moved", "Make sure those portal effects look high grade", "Give it that tiny bit of debris as well", and "They are supposed to be spread out across the world so move them if you need to".

| What you see | Where it's made |
| --- | --- |
| The hole: a funnel of smoke rings, one behind the other, with a torn edge that's jade on one side and violet on the other, and that goes round | `shaders/dungeons/shadow_portal.gdshader`, `scripts/dungeons/shadow_portal.gd` |
| Smoke off the rocks, loose snow (or dust) off the ground and sparks, all dragged in, faster and faster, round and into the dark | `shaders/dungeons/portal_smoke.gdshader` |
| Small debris: grit, splinters, crumbs of ice, dead leaves and now and then a bit of glowing jade. It lies there trembling, skitters off, takes off and goes in | `shaders/dungeons/portal_grit.gdshader` |
| Stones that shake loose, slide over the snow (and leave a track), lift off and go in; a few that hang there and circle | `scripts/dungeons/portal_pull.gd` |
| Lightning out of the sides at the posts and steps all the time, and every 2 to 8 seconds a big one at the ground: a bang, a flash, and every stone jumps | `portal_pull.gd`, `shaders/dungeons/portal_bolt.gdshader` |
| The gate's stone: old dark blocks, snow on what faces up (moss in the Cauldron's cave), soot round the doorway, and cracks that the light runs through towards the hole | `scripts/dungeons/gate_stone.gd`, `shaders/dungeons/gate_stone.gdshader` |
| The cliffs the Dragon's and the Weaver's gates stand in: leaning beds broken in blocks, grown over the gate, with some of it lying about | `tools/land/sculpt_gate_rock.py` and `.gd`, `assets/models/dungeons/gate_rock/`, put up by `gate_stone.gd` `outcrop()` |
| Steps and pads: rough blocks in rows with worn tops. What's stood on is a plain box | `gate_stone.gd` `steps()` |
| Somebody goes through: it all gets blown back out for a moment | `portal_pull.gd` `surge()` |

- It looks round once, the first time somebody comes within 32 m: it feels for the rock, the ground and the doorway that are really there. So a gate can stand anywhere and nothing has to be set by hand.
- It's only to be looked at. It moves nobody, opens nothing and isn't saved; every machine in a network game runs its own.
- Banners, chimes and grass near it lean towards it (`Wind.draughts`).
- Phones get fewer of everything and three funnel rings in place of six. The gate's old 4096 x 4096 picture sheet isn't kept in memory any more.
- Tests: `tests/hidden_dungeon_portal_qa.gd`, and each dungeon's own.

## Where they stand

For whoever works on the game, not for players: no sign, map pin or line of talk may give one of these away. `scripts/dungeons/dungeon_catalog.gd` has the exact places.

| Gate | Place | Next one's at |
| --- | --- | --- |
| Weaver Maiden's Loom | up on the rocks over Two Falls Camp | 230 m |
| Cauldron of Reincarnation | the Golden Chasm, deep under the east side | 230 m |
| Hall of Mirrors | the hollow below Lantern Pass, round behind Auntie Ginger's | 290 m |
| Mountain of Knives | the snow hollow behind Frostbite, west of Bear's Peak: over the saddle from the trail and down | 225 m |
| Dragon King's Vault | High Lake | 225 m |

- The Mountain of Knives used to stand on a ledge right over Lantern Pass, 95 m from the Hall's gate. It was moved on December 30; saved progress hangs on the dungeon, not on the place, so nobody loses anything.
- Moving one: `dungeon_catalog.gd` (`surface_world_transform`, a new `site_id`), its smoke trail in `dungeon_surface_owner.gd`, then `tools/land/open_mountain.gd` (it sweeps rocks and grass off every gate's steps), and a new walking route in `docs/asset-audits/` for the dungeon's tests.
- The rock round the Dragon's and the Weaver's gates is as big as `strata()` in their scripts says, which is how it hides them from the roads, and it leaves the way in open that their tests walk. After moving one of these, or changing the ground there, sculpt it again: the three commands are at the top of `tools/land/sculpt_gate_rock.py`.
- The way to the Hall's gate that the tests walk is `docs/asset-audits/hall-site-lantern-pass-route.json` now, and the one to the Knives `knives-site-hollow-route.json`. The older route files are only history.

