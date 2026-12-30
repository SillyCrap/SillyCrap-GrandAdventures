# Honey-weed brazier checkpoints

Pass through the brazier’s arrival area to update **your own** checkpoint.
P1–P5 are numbered controller seats, not characters. Two players using the
same character can still have different checkpoints. Revisit an older
brazier later and it becomes your latest marker again. If more than one
player uses the same fire, the game stages them at separate stand positions.

Falling and **Pause → Game → Return to Checkpoint** send only that player
back. Arrival inside a campfire area during a ride is registered once the
player gets controls back, as long as they’re still there. A short notice
appears on the crossing player’s screen.

The existing **Save Game** action saves all active or previously used seats’
checkpoint locations. An older save with only the host checkpoint still
works: each unrecorded seat gets its own copy of that host position when it
joins. The locations are saved under the numbered seats, not under the
connected controllers or character names.

## Appearance

An old temple censer in cast bronze ([honey_censer.gd](../scripts/props/honey_censer.gd)): three lion's feet on a low slate pad, comb cast
into the belly with a jade cell here and there, two ears to carry it by, and honey up to the brim that's run down the outside. Over it, on a
bronze crook with a vine round it, hangs a honeycomb lantern. It hangs at 2.3 m, over the head of anybody who jumps on the bowl.

**Cold until you've been, lit after.** Before: a dark lantern, a green roll, no glow. The first time anybody gets there the roll catches, the
lantern lights, the bowl bounces, gold sprays up and a little tune climbs (`checkpoint_lit`). When another player banks one that's already
lit it's a smaller bounce and a shorter tune (`checkpoint_again`). The tunes are ours, made by
[checkpoint_jingle.py](../tools/sounds/checkpoint_jingle.py).

The rolled Honey Weed keeps its painted leaves. Lit, it burns at the end: a red rim that breathes, char behind it, and only the honey near it
glowing. The amber steam rises through pinched necks into uneven, hooked crests; a gust carries it sideways and thins it. Tiny honey droplets
rise inside the puffs, and within five metres of a camera up to two of them cast light, without shadows.

Only the low bowl is solid to players. The crook, the lantern, the ears and the smoke have no collision, and the save area and the five return
pads are as they were. The class is still called `Campfire`, and the save keys kept their names, so old saves work.

## Bubble World

Face the brazier and press the action button within striking range, or jump
and land on top of the bowl. Walking past it still saves but does not count
as a hit. Two deliberate contacts with the same bowl send only that player
to Bubble World; passing another checkpoint clears the first hit. You can
mix an action strike and a jump-on landing.

## Placement and validation

- A fire belongs on an actual approach or safe turnout, not the center of a
  map drawing, a moving ferry, fog, or a scenic/dormant location.
- The default five offsets are in `Game.CHECKPOINT_PADS`. Where the stock
  arrangement does not fit a sloping path or narrow deck, set
  `Campfire.seat_pads` before adding the fire to the tree: five ordered
  world-space character root positions, with floor support and headroom.
- Use the native Main scene for the split-screen regression:
  `godot --headless --fixed-fps 60 --rendering-method gl_compatibility --script tests/five_player_checkpoints_qa.gd`.
  The behavior fixture exercises five actual seats and Area3D crossings on a
  controlled ground pad independently of the world-placement audit.
- Run `tests/checkpoint_bonks_qa.gd` for the focused physics and per-seat
  Bubble World regression; it needs no full-map load.
- Leave network-device and controller hardware validation separate from these
  native local simulations.

### Current map coverage

**Since the world's rebuild (Dec 2026)** fires move with their towns; old saves find them again through `MOVED` in `scripts/upper_route_checkpoints.gd`. Lantern Pass, Wind-Bell Fortress and Carl's Quiet Terrace went up to the saddle with theirs.
Gomez, outside the East Gate now, has a fire of his own again instead of sharing the town's. And where Lantern Pass used to be, its old fire burns on as the monks' (`MonkForestFire`): whoever saved there wakes up where they were. What follows is the older count.

55 physical fires cover all 44 live atlas pins, the old low-route fires, and additional walkable stops. The December 22 density pass removed three clustered duplicate braziers: Casey’s tavern shares Lantern Town, Granny Ram shares the upper plaza, and Gomez shares Lantern Pass. Old serialized center keys still resolve to the retained five slots. The distant West Switchback Harbor gains one off-lane checkpoint (nearest earlier fire was 65.5 m away). Net count 57 → 55. The earlier map pass added:
- Pirate Docks' upper freight quay (not the unused departure platform).
- Granny Ram's Charm Lane and Gomez's warming porch (now shared as described above).
- The Ice Canyon bell-tower room, with five pads along the room and railed
  span instead of across the doorway.
- The west Honey Market and east Cliff Homes at the Spires, in addition to
  the existing center lookout.
- The Goat Shrine summit, off the moving lift.

The Bee Cave interior, mine branches, Old Survey Walk, Golden Honey Chasm
and Brassworks are already covered. The isolated developer Bee-lantis
overlook is not part of the campaign checkpoint map.
The authored list is in `scripts/upper_route_checkpoints.gd`. Scenic and
unreleased districts are not counted as playable locations.

Run `tests/checkpoint_coverage_qa.gd` through the same headless native command
to check the Main scene’s installed coverage, five grounded and
non-overlapping landing positions per fire, clear approaches for authored
sites, and separation from neighboring fires' triggers. The floor-drop check uses the
wider avatar collision box. Pass `-- --walk` to the same test to also walk
the new stops and five existing live approaches, including respawns for each seat. Northbound Glacier
Overlook uses the approach spur; West Pass uses the dry turnout; Watch
Terrace uses its existing deck.


Density QA: `tests/checkpoint_shared_routes_qa.gd` physically walked Stiffles and Larry from all three retired centers to the kept checkpoint and checked all five historical return seats for each. Both characters completed 25, 16 and 17 sampled points respectively. Full assembled Main coverage `tests/checkpoint_coverage_qa.gd` exited 0 with 55 physical fires, 44 live atlas pins, 50 traversable authored approaches and 17,355 checks. The old Boots & Pants turnout keeps its physical fire/coordinate but no longer duplicates the relocated club's coverage identity. West Switchback's new bowl sits off the passenger lanes on the surveyed north apron.
