# Ice Canyon crossing

The walk-in route runs from the Lantern Town shelf on the south to the
chasm ledge on the north. The blue ice is still a real gate. A shove
cracks it, and either the existing repeated shove or Stiffles's head-butt
opens it. The opening and ice collision are not moved.

Two solid props had occupied the main through-line. The checkpoint bowl
now sits on the east shoulder on the approach; its trigger still catches
players walking down the middle. The optional honey jar sits on the
opposite shoulder after the gate. Neither is now an accidental second
gate. The old checkpoint position is an alias for the new surveyed
five-player pads. The jar keeps its original collection ID and positional
save key.

`tests/ice_canyon_crossing_qa.gd` exercises the actual Main scene in
Godot Compatibility. It covers the approach, both walks after the gate
opens, the checkpoint and the old respawn position. Desktop movement
checks are distinct from scoped rendered views; handheld performance and
the full visual grade are not verified by this pass.

## Ice Canyon arch close-up repair

The old sculpted arch had outward-displaced side vertices, but the
arched underside still ended on its original undeformed rectangle.
Both visible lower seams could expose a strip of sky above the ice.
The repaired underside perimeter now evaluates the exact identical
rock bulge at its edge, fading the horizontal adjustment inward.
The native arch audit measured 118 of 118 original perimeter samples
separated (maximum 1.148 m), versus zero separated samples after the
repair (maximum 0.000008 m). Central underside minimum remained
10.42484 m, so the original gameplay headroom and the box collider are
unchanged.

The arch alone receives a world-aligned existing scanned headwall
color/normal finish with no shader displacement, preserving the sealed
seam. Twenty-one tapered pale frost formations use the actual bottom
edge points as roots, not approximate floating points. The native
mesh audit found zero attachment gap and the lowest tip above 10.82 m,
well above the existing underside minimum. The permanent frost stays
when the ice blocker is broken; the actual ice gate, reward ID,
collision, original walking route and checkpoint rules are independent.

Native cropped views from the real assembled terrain triangles compare
both approaches, overview, and unobstructed gate. The original
uninterrupted horizontal sky strip disappears; the close-up has
fractured scan relief instead of smeared rock. This is a focused
gateway repair, not a full Ice Canyon landscape overhaul or a new
device-performance rating.

Run `tests/ice_canyon_art_survey.gd` from native Main to export the
actual terrain and arch. Then use `tests/ice_canyon_art_views.gd --
<output-directory>` with graphical Compatibility renderer and
`tests/ice_arch_seam_qa.gd` for the exact geometry/clearance check.

For the matched south and north views, the original solid background
color occupied 16,709 and 28,761 pixels respectively in the upper
250-pixel-high seam inspection crop (x=100..1179). Both final crops
contained zero pixels of that background color. This verifies closure
from both approaches, not just vertex coincidence.

Native assembled Main regression: both original gate-opening modes passed
independently (Stiffles headbutt and repeated Larry shoves; exit 0 in
each). Both controllable heroes walked the canyon north and south in
both runs, banked their checkpoint and returned to its surveyed pad.
The real map pin discovered on foot; the original optional honey jar
retained its old location key and collectible ID, remained untouched on
straight traversals, and broke/rewarded normally when deliberately hit.

A third native assembled Main run with `--legacy` also passed. All five
seat-specific legacy checkpoint returns resolved the moved canyon fire
pads and landed on the real clear shoulder (exit 0).
