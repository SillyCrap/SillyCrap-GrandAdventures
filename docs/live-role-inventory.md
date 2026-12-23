# Live-role inventory follow-up — Dec 23

A second source inventory checked the current repository API at `f84ecbde27b06366197632d6637d1c6fa5cf44fc`: both hero GLBs, folk and sky directories, and the live-bee/turtle original and rigged resource pairs in props. The previously recorded 33-form checkpoint accounts for the real source art (including one deliberately static guru); no newly imported, unaudited live animal model was found. The original tiny Walter, original mine bee and original turtle are preserved as source/fallback or scenic art, not new independent authored characters. Other model-directory objects (bridge, crates, honey, signposts, plants and buildings) are not actors.

## Role constructors cross-checked

| Role/constructor | Source/behavior |
|---|---|
| `Npc.setup`, `Folk`, `MountainLocals`, city residents/ward locals, cow town, meadow workers | Existing modeled species; goats/llamas explicitly resolve Stiffles/Larry. Different routines/wardrobes are not new anatomical models. |
| `GlacierTarn` → `TarnShoreLife.add_to` | Regular Walter, previously disabled animation and rigid translations; actual waddle, paddling flipper/tip/web-toe movement and shore head/face pose now added. |
| `TownExt` → `SkyLife.build` → `straggle` | Distant MultiMesh flocks are shader/LOD impostors; close Walter uses original flap clip. Previously froze pose during belly-slide and dazed recovery; now weighted limbs/head move in those actual states before original flight resumes. |
| `Level` → `Flock.build` | Mini skeletal Walter proxy; full-size close rescue retains three individual authentic Walter rigs. Deliberate emergency capsule fallback only when source is unavailable. |
| `UpperRouteCheckpoints` → `SummitFlipperWarmers`, `HighLakeAdventure` → `HighLakeShoreResidents`, frostbite and Spires penguins | Existing Walter/other rigs, proximity-gated authored clips; no other imported species. |
| `PitColiseum` → `PitColiseumAudience` / `PitColiseumSparrer`, Boots & Pants patrons | Shared animal source rigs with venue-specific authored loops/actions. |
| `CatHeist.start`, `Level` → `PirateCatDocks.install`, farm cat caper and snow-play cat | Chef/cat-frantic and honey-cat source forms already in coverage; cat-frantic captain has its own dialogue and idle. |
| `JadeMine._bees`, revised pollinator builder, Bee-lantis couriers | Rigged actual mine worker plus distinct six-leg four-wing procedural pollinator; original reed flight caller is absent from rebuilt Bog, as already recorded. |
| `Valley._cavern`, SkyDolphins and ferries, `PirateCatDocks` freight dolphin | Actual rigged turtle and both audited giant dolphin variants. |
| `MedusaHollow` → `PetrifiedGuest.build`, Stiffles-guru shrine, distant baked cloud turtle, Bear Summit/cloud-wharf sky silhouettes | Deliberately frozen stone/baked or shader-painted scenic approximations. Preserve those visual assets; do not turn scenery into actor AI or duplicate high-detail skinned meshes. |

## Scoped actual-role upgrade

The shared local `walter_scenic_pose.gd` helper poses the actual 24-joint source with rest-relative local transforms. It handles a slow shore glance and hanging fins, alternating waddle hips/knees/feet, sculling shoulder/forearm/tips and alternating toes in water, steering flipper/foot movement on a slide and an expressive fading head shake while dazed. It also uses the proven bill-close and jaw-relative tongue tuck, plus independently weighted scarf tips. The full imported source, textures, original fly clip, movement equations, shelf choice, wake/ripple, collision, activation distance, camera and gameplay effects are unchanged. The proximity-gated shore model is still nonblocking and asleep when all players leave; explicit bone matrix refresh is limited to active poses. Far sky birds keep the original 36 slots.

`tests/walter_scenic_roles_qa.gd` exercises actual SkyLife and TarnShoreLife code with a scoped local witness. Fifteen checks pass, including original slide/recovery/takeoff, actual weighted shoulder tip and foot articulation, swim/wake, return to same shelf, and remote sleep. Measured waddle foot span 0.072 rad, swim distal fin 0.070 rad / toe 0.082 rad. Original `sky_close_penguin_qa` flyby gate remains intact. This is not another full terrain/route or platform run; the earlier combined all-source checkpoint remains separate.

## Pirate freight and captain follow-up

Actual `Level` installs `PirateCatDocks`. Its previously rigid OutboundFreightDolphin (Seraphic 15-joint source) traveled the existing 37-second freight timeline without starting its imported `fly` animation. The Captain (current 28-joint cat-frantic source) played a normally one-shot idle then stopped. Each now has a private copied looping clip; the captain is manually advanced only while watched and the dolphin seeks to the existing deterministic local launch clock, slower while waiting and slightly faster during the outbound stroke. Hidden freight does not skin-update, and both clocks freeze when the last local viewing seat leaves. The shared sources and other actor animation libraries are unchanged. Existing launch course, scale/visibility, crew's signal pennant, exact "Another time Meowtee" dialogue, reserved ship and no-passenger gating remain intact.

`tests/pirate_dock_articulation_qa.gd` uses actual production dock installation with a scoped ground provider and viewing seat. 14/14 native checks passed with exact current cat-frantic and honey-cat source blobs plus the articulated Seraphic: waiting 0.666 rad, captain 0.577 rad, outbound 0.424 rad pose spans; actual distal wingtip 0.311 rad / fluke 0.060 rad. It verifies independent clips, local wake/freeze/resume, real crew pennant, >40m departure, hidden animation sleep, captain text emitted once and no boarding Area3D or ship collision. Earlier full-world route coverage was not rerun because this is an isolated animation-only change.
