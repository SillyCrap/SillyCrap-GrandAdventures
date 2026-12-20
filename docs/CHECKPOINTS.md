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

The bronze-and-jade brazier sits on a low dark slate pad, so the bowl and its
feet stand out on snow. The metal carries small fingerprint ridges,
tarnish and scratches. The original rolled Horny Weed model keeps its
painted UVs and matte leaf fibers. Only the amber honey glows when the
checkpoint lights, with a warm local light and honey-colored 3D smoke from
the rolled tip. The plume leans into the local mountain wind, and two
long, tapered ribbons ride the same moving spine as the volumetric plume.
The ribbons narrow, roll and dissolve into the vapor instead of peeling off
as a separate effect. Only the soft volume is drawn from farther away.
The timing and silhouette take cues from
[hand-drawn incense studies](https://draw.love-ink-llc.com/animatefx/BCAFXContent/BCAFX_Level-01/0103_03_Smoke.html)
and [Donna McAvoy’s wispy smoke study](https://www.donnamcavoy.com/2dfx).
The slate, bowl and roll are decorative: the trigger and
all five surveyed return pads are unchanged. The internal `Campfire`
class and save keys retain their names for compatibility.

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
- Leave network-device and controller hardware validation separate from these
  native local simulations.

### Current map coverage

43 fires cover all 23 live atlas pins, the old low-route fires, and additional
walkable destinations and stations (including the Bee Cave interior, the
mine branches, the Old Survey Walk, Golden Honey Chasm and the Brassworks).
The authored list is in `scripts/upper_route_checkpoints.gd`. Scenic and
unreleased districts are not counted as playable locations.

Run `tests/checkpoint_coverage_qa.gd` through the same headless native command
to check the Main scene’s installed coverage, five grounded and
non-overlapping landing positions per fire, clear approaches for authored
sites, and separation from neighboring fires' triggers. The floor-drop check uses the
wider avatar collision box. Pass `-- --walk` to the same test to also walk
a distinct live route and respawn with each of the five players. Northbound Glacier
Overlook uses the approach spur; West Pass uses the dry turnout; Watch
Terrace uses its existing deck.
