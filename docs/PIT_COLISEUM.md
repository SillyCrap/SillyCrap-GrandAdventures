# Pit Coliseum · Western mountain

The arena lies in the marked western snow valley, centered at (-160, 109,
-644). A new curved native spur leaves the existing switchback at (-132,
92.15, -538), east of the patrol outpost, travels round the rock shoulder,
and reaches the roofed rim gate. A broad curving ramp descends around the
stone terraces, and a secondary west ramp connects the arena floor with the
spectator/reward recess. No teleports or special moves are required. The
mountain is shaped directly into the original 4 m heightfield; no separate
floating terrain slab. The large erosional arch is a continuous solid snow
rock mesh with buried feet and outward normals. The upper rim has real
stone and timber structures, continuous carved terrace surfaces, sheltered
seating, paver/curb treads, textured retaining walls, snow layers and woven
wind-animated flags. The seated rows are clipped against the physical
terrain before mesh creation, with closed stone ends. They are not
floating where the native bank has a notch.

The gong (B / Interact) starts an optional **local/offline** practice bout.
Other local heroes may join the same challenge by ringing it. Three
anonymous rigged training opponents spawn only during a bout; each takes
two qualifying actual combat hits. Existing ordinary hits, powered boxing
punches, giant stomps and appropriate signature hits are accepted through
the normal player combat code. Their attacks have visible wind-up and
nonfatal knockback. Nonparticipants cannot score or be targeted by these
opponents. Leave the fighting circle or ring the gong again to opt out;
if everybody leaves (or the practice timer expires) the bout ends without
penalties. A completed bout is a local practice win only, not a duplicate
story boss or a shortcut to campaign honey-pot progression.

Twelve deliberate, fixed-kind actual regional berries are spread around
the fighting floor, approach and spectator tier. Boxing gloves, honey rush
and giant mode use the game's existing power effects, pickup Area3D,
25-second regeneration and settling animation. Only controlled players
can take them. In the pit, the familiar existing power icon floats just
above each live berry to identify the strategic pickup; it hides and
returns with the berry. The separate checkpoint shoulder has five
actual respawn pads and the original solid contact bowl. The chart
discovers the new landmark from the actual registered gate, linked to
the snowy ridge outpost rather than a fictional map-only location.

## Validation

- Native cropped heightfield + real geometry: 4,935 approach, descent and
  side-ramp floor/headroom samples, no collision obstructions; minimum
  ground normal Y 0.729. All 64 circular floor samples physically walkable
  and 62 meet the stricter flat-floor check. All five actual checkpoint
  seats and 12 pickup shelves pass. Native seat art audit sampled 1,272
  actual top vertices: zero ground clips, minimum +0.185 m clearance.
  Arch crown outward normal averaged +0.834.
- Independent native real-hero combat fixture: both genuine hero rigs kept
  their two fitted boxing glove attachments from actual fixed-kind pickups;
  a nonparticipant cannot target the sparrers, three powered strikes from
  each participating hero completed the six-hit practice, and an opponent
  retaliated in a second bout. No quest actors were duplicated.
- Assembled Main initial validation verified the built arena, map entry,
  five actual seats, 12 player-only berries, and both local heroes walked
  from the original road to the rim, the entire curling descent to the
  fight floor, and the west side spur to the spectator tier. A targeted
  second real Main staged the two characters at that previously verified
  tier endpoint and then physically walked both back to the fighting floor,
  obtained real honey, giant and boxing glove pickups, joined by pressing
  the gong interaction, landed actual powered action hits and completed a
  six-hit bout with real opponent retaliation. The stock honey berry
  regenerated; both heroes physically climbed to the rim and returned
  to the original public road. 26 recorded checks passed, including every required route, pickup and combat outcome. One optional
  mid-bout West glove-replenish attempt by Larry did not collect, then
  Stiffles took West and Larry East; the test was corrected to log a
  contested optional pickup rather than a missing required feature. The
  corrected full regression remains available; result evidence is from
  two native Main runs, not one uninterrupted run. Floor probes exclude
  moving hero bodies and preserve each physical lane at turnarounds.


## Spectators and Honeyhorn

Twenty nonblocking scenic spectators from seven existing animal models
occupy actual surveyed stone tread seats (no root placed inside a bench,
arch or missing seat). When a local player approaches within 61 m, the
spectators build their authentic rigs, loop their imported idle animation,
and play individually staggered real gestures. During bouts the audience
cheers more frequently. The rat official, Honeyhorn, watches near the gong
and calls out silly honey-themed official lines with real voice and
speech presentation only to nearby players. The cast never enters the
game-wide Folk or LAN roster. At distance it pauses and hides immediately,
then releases the meshes, rigs and voices after 12 seconds. Native scope
validated 20 seated spectators + one official, 44 actual cheering gestures,
20–36 genuine fidget skeletal samples per fan, local speech, and distant
pause and release. No extra collisions or changed combat logic.

## Snow-crown and tournament art pass

The eroded mountain arch now has a much stronger native slope-driven snow
cover. Its original grounded shoulder locations, mesh geometry, collider,
and opening are unchanged. Warm weathered rock remains exposed on the
steeper vertical faces. The taller existing flags, larger wall standards
and individual shader wind phases make the venue easier to recognize from
its approach. The entrance has two fixed, outward-facing timber nameplates
with gold trim instead of intersecting billboard labels. A low-relief
amber-stone seven-cell honeycomb tournament emblem and contrasting stone
scoring rings sit on the existing packed fight floor, and do not affect
the player collision surface or scoring.

Native scene crop rendered all five camera angles (overview, entrance,
fight floor, grandstand and honeycomb crest). Native scoped geometry check
passed 4,935 route samples without obstructions, 64/64 walkable fight points,
five checkpoint pads, 12/12 power-up shelves, no clipped seating vertices,
and 252 crest vertices at maximum 0.094 m above the native fight floor.
The two fixed entrance label planes face opposite directions and clear
their support beam. No gameplay changes, new release, or hardware FPS claim.

Final assembled Main regression (same working forest component draft,
no terrain changes): one uninterrupted two-player run passed all 28 required
checks, including the real public road, descent, side tier and return, both
heroes taking power-ups, voluntary gong interaction, both action punches,
opponent retaliation, six-hit victory, actual honey regeneration and
walk-back to the original road. One optional contested north glove pickup
did not collect on Stiffles' first attempt; Larry collected north and
Stiffles collected west. The required results all passed (exit 0).
