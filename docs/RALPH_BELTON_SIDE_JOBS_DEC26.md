# Ordinary side jobs — Ralph and Belton

These are two more ordinary character jobs using the same offer schedule,
private numbered-seat claim, active-play ten-minute accepted timeout,
repeat cooldown and wallet authority as previous quests. They do not
change the ordinary or Tarot character rig, the creature identity, the
town layout, the original shop prices, or the boss stories.

## Ralph’s missing fishing trap (1 gold)

This is the **named normal Ralph visiting Lantern Town**, not one of the
ambient bog residents or Riot-Croak. He left his little authentic woven
bamboo fish trap beside Canal Street, north of the glove stall. The visible quest object is the existing owner project model
`assets/shared/world_detail/bog_props/bamboo_fishing_trap.glb`, reduced
in scale as a portable creel, not a fabricated box. The authored Yards
and his existing stall must be present to offer the job. Three dry
street-side candidate places are surveyed against actual static native
floor normals, support samples, overhead clearance and the authored
water level. The chosen location index persists. The object is leased
only for the accepted owner within 24 three-dimensional metres;
it never builds the surrounding region. The player must interact close
by with clear sight, carry the real imported art attached to the pet,
and physically return to Ralph. He does his existing flip and chuckle
for the owner before the familiar reward sound. One gold, no paid
insult deduction, no automatic reward for walking past.

## Belton’s footwork drill (2 gold)

The ordinary gruff bull boxer, **not Punk Bear or Tarot Belton**, offers
a brief practice only while physically stopped at his actual existing
Lantern Town training routine at (-4.6, 26.4), near the glove stall.
No new NPC or training arena. Stand a few steps in front with grounded
feet and space on both sides; native ray/box clearance checks protect
the drill from walls, uneven floor and nearby railings. When Belton
turns toward the trainee, performs his genuine authored punch feint
and flashes an anime cue, the owner responds with the existing
signature dodge (RB/controller, C/keyboard, Dodge/touch; move for
context-sensitive characters). Every score requires a fresh start of
the production dodge clip/cooldown **and actual lateral body
displacement** while dodging, not a button press alone. Three
successful attempts, then return to report for two gold. Missed cues
can be retried. There is no fight, forced animation, invincibility,
damage, powerup or scripted player movement. Ordinary Belton remains
free to rescue someone bothered by a chick or continue his normal
schedule; a displaced coach or owner cancels the transient cue, not
the already-earned valid phase. Existing ordinary motion/clip sources
untouched. Larry's native side shuffle is accepted separately from the
other heroes' existing roster dodge, including Stiffles.

## Common safety, save and presentation

Only accepted jobs enter the private journal. Explicit chosen existing
map fragment can point at the currently leased real prop or actual
local NPC; no automatic pointer or imaginary offscreen anchor.
Unaccepted offers use the existing wiggling private anime exclamation
point. Durable phases and carrier ownership survive saves; a transient
Belton feint never survives save/reload, owner departure, death,
cutscene, paused input, or coach loss. The live gameplay callback is
host-authoritative for LAN and local play. Only the accepted seat
receives currency and quest item visuals; the authenticated guest sees
the authentic nearby trap and carried version, accepted journal,
completion, wallet and private real Belton cue. A guest cannot create
an objective or grant currency. The existing Ralph insult/Belton
glove shops reserve the accepted owner's conflicting B edge; normal
purchases are left intact outside an eligible quest interaction.
No use of Tarot or capture forms. No build or release.

## Scoped native QA

`tests/market_training_jobs_lan_qa.sh` runs a real two-process
localhost ENet host/guest and local Stiffles with the production
Pet/Npc/NetCoop/quest scripts, actual native source actors, authored
Lantern terrain, square/street paving, bridge, market stalls and rails.
Checks include actual continuous native Stiffles walk out and back
along Canal Street from Ralph's scheduled chat stop, actual merchant
interaction, model lease/pickup/attachment, accepted quest-only journal
and cargo, wrong seat, no early payment, private cue, real Stiffles
and Larry dodge motion, save/resume, no duplicate reward and no
guest-local authority. Native scene/physics and LAN scoped tests only;
not a full assembled mountain or physical-device/rendered playtest.

Final Godot 4.8 scoped result: **61/61** (31/31 authenticated host,
9/9 real guest, 21/21 local Stiffles). Actual owner forward
displacement observed during three Larry side shuffles was .262–.278 m,
Stiffles .250–.261 m. Cutscene explicitly cancels a transient cue and
requires a new cue after returning; unfinished quest phase is preserved.
Original Walter/Casey integration regression 40/40 on the preceding
same-helper candidate, and existing scheduler contract 33/33 on final
source; no script errors in the final native run. The additional
cutscene guard changes only Belton's transient cue state.
