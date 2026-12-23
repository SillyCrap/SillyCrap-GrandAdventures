# Character and creature rig coverage — Dec 22/23 overnight

Owner specifically asked for **all characters**, not just the 13 selectable ones, with high visual/technical standards. [Detailed anatomy audit/QA ledger](roster-rig-readiness.md). The initial 33 asset-form inventory includes alternate variants separately and one intended static guru sculpture; named NPCs sharing a source rig must still be tested in their individual role. “Verified pass” means a meaningful native-tested first repair on main, not every finger/cloth/accessory detail is finished. Outstanding mesh/role/physical hardware checks remain open. No release.

| Asset role/form | Verified source or current focus |
|---|---|
| Stiffles | Verified 31 controls (29 original binds + two fitted ear roots), measured hind-thigh and fore-knee skin repair, independent ear role motion, actual two-seat gait/charge/airborne passed |
| Larry | Verified 32 controls (28 original binds + two ear roots/tips), hind-thigh correction and independent ear role; actual gait plus five separate blink/scarf and foreleg tests passed |
| Carl | b261dbeb — ear/tag leakage and fitted hoof controls; two-seat flip passed |
| Belton | 9e8159e7 — prior boxer skin baked into source, extra jaw/hoof/ear/tail; role and strict stress passed |
| Alf | 29af523d — fetlocks, muzzle/ears/tail, distinct no-guitar variant matched and performance tested; flank high-strain 869→693 |
| Casey playable overdrive | Verified original 75-joint rig retained; elbow→belly leakage fixed, neck/mane same-shell seams closed, actual two-seat overdrive/hair/bottle passed; third pass closes final forelock seam and improves withers/neck strain; 13 withers and 1 head extreme edges remain |
| Cheeks playable | Verified 18 controls; two fitted toe fans, exact independently skinned horn + original clips and beak morph; source/role and jump QA |
| Walter playable | Verified second source pass — 24 joints, local torso/ankle leakage reduced 1,564→1,012; beak/feet/scarf preserved, role and flight passed. |
| Granny Ram | Heritage first source repair — 23 joints; fitted hooves, jaw, wrists, rigid cane and articulated chime; actual NPC/Pet and two-seat Main checks |
| Ralph | Verified second-pass 22 joints — actual raised fingertip, rigid head-held cigar, targeted eight-weight cuff/pocket/robe repair; third pass shoulder 14→1, thigh and spine/chest zero; current Pet/NPC/17 role clips verified |
| Gomez | Verified second-pass 27 controls: local forearm/wrist/paw; tested wrist/digit severe edges zero, actual Pet/NPC movement and original clips; extreme full-body poses open |
| Chef Whiskers | Verified first source pass — 28 joints, fitted elbow pivots, 8-weight skin, real duplicated player gait/jump/Honey Slap and NPC role |
| Super Slug | Authentic 42-joint source; ring/flight/sip/gloves verified; physically distinct wrist/belt surfaces unpinned, actual 40° flex without waist tearing, native source/pose and live ring passed; actual 40° shoulder flex 95→0 high-strain edges; left waist flight-region cloth leakage 525→7 peak high edges per frame; opposite shoulder extreme and other cloth/fine digits remain open |
| Badger / Officer Brock | 3de3bcd — real seated control, jaw/ear, wrist and toe-pads; role checks |
| Bear boss | 3de3bcd — actual paws/foot, jaw and ears; legacy boxing and role checks |
| Casey NPC base | d306f74a — 25 source joints, hoof/muzzle/tail, legacy 14 binds retained; actual NPC route/rope/drink/fall |
| Honey cat variant | Verified first source pass — 27 joints, 8 weights, rigid shared pot and separate grips; actual thief swap, den route and four carry clips |
| Cheeks base NPC | Verified 18 controls, original leader and act with fitted toe fans, separate playable horn unchanged |
| Chick/Baby Cheeks | Verified 21 controls, independently fitted toe fans/wing tips and party blower; 312 welded-vertex torso correction; source stress 51→1; actual Baby boost and squad action QA |
| Jui herder | Heritage first source repair — 26 joints; real wrist/pipe grip, jaw/ears, toe pads and curved tail; actual Ja-Wu role checks |
| Medusa | 70-joint third source pass; 12 independent two-control snake branches, jaw, wrist and curled tail retained; 9 actual sculpted digit branches now measured, 17 base/distal controls; six independent genuinely open snake jaws animate; native isolated/role and previous both hero return walks passed |
| Mountain Snail | 47341697 — actual 24-joint original, articulated snail foot and feelers, cave grounded |
| Queen Bee | 43 weighted joints and original wing/cape/honey shape system; second pass adds actual eyelid closure/reopen with no triangle inversion, native exact Queen live blink + old hover/seat/honey/boss progression passed |
| Adult rat | 0ff8373f — 27 joints, root-pinned tail repaired, actual crate walking role |
| Rat kid | 0ff8373f — 27 joints; prior tail repair and four-arm ±25° local/world strain all <1.6×, actual rope/play role |
| Walter NPC regular | Verified second source pass — 24 joints, 1,352→1,011 severe isolated edges, current native speech and independent playable beak/gaits retained. |
| Walter mini | 0a310433 — 13-joint compact proxy and full-detail close-rescue helpers; 10/10 route/contact tests rerun with the updated 24-joint source. |
| Harness yak | b261dbeb — harness no longer follows tail; four fitted fetlocks |
| Mine bee | ebcaeb7d — 30-joint real four-arm model, wings, antennae, pickaxe motion and actual worker route |
| Stiffles guru sculpture | Verified deliberate static shrine/scenic sculpture; not a moving actor |
| Live cave turtle | e8f967e0 — 17 joints, independently rigid shell and standing collider; actual Pet scoped cavern test, distant baked cloud turtle preserved |
| Angelwing giant dolphin | Verified first pass — 17 joints, real second fin pair, jaw/pectoral/fluke controls; native pose, actual scenic use, retained fly and service-clearance QA. |
| Seraphic giant dolphin | Verified first pass — 15 joints, jaw/pectoral/fluke controls; native pose, actual ferry deck/skin and service-spacing QA. |

### Integrated first-pass checkpoint
All 32 known live authored source forms now have meaningful native-tested first passes on main; the 33rd form is an intentionally static guru sculpture. The [combined native import and skin fixture](../tests/all_character_forms_qa.gd) passed all 33 resources with their authored textures, 845 joint references, 825 visibly weighted controls and normalized weights (maximum error 0.000107). The two-seat 12-starter gameplay sweep, conditional Super Slug ring path, 23 roster-card assertions, and 44 integrated pause-menu assertions pass. Fine facial/cloth/finger deformation, role-specific character animation and physical-device testing remain open. Not a release or a claim of final art completion.

### Other procedural actors
- Bog reed pollinators + four Bee-lantis couriers: new physically articulated, four-wing, six-legged procedural detail rig, actual route/constructor scoped tests pass. Current rebuilt Bog does not install its old reed-head flight nodes; Claude world handoff records that explicitly, no fake terrain restoration. Bee-lantis constructor API and courier path unchanged.
- Any distant particle/fog/scenic statue is not a live character; do not add human joints to static scenery. Re-scan latest main for new assets from Claude before closure.
- Test high-strain poses and specific original moves on all model variants; no claim of total completion until existing 33 forms (and any newly added live actors) have evidence or documented proper exemption.

### Additional live-role inventory and articulation
- See [live-role-inventory.md](live-role-inventory.md) for the second current-main API/source-constructor audit. No additional imported animal models outside the recorded forms were found; intentional distant proxies and static sculptures remain exempt.
- Two actual close scenic roles (SkyLife straggler and Glacier Tarn penguin) now use their weighted 24-joint source in previously frozen/rigid states. Actual scoped native role test: 15/15; existing fly clip, distant formation, landing path, pool wake, shelf and no-collision behavior retained.

- PirateCatDocks close-role check: actual 15-joint Seraphic freight and 28-joint captain now keep their authored clips alive under the local dock clock, instead of static departure/one-shot idle. Scoped native 14/14, exact crew signal, local sleep/resume, reserved line and nonboardable Part II ship preserved. See the [role audit](live-role-inventory.md).

- Further source refinements: [Medusa serpent jaws and Super Slug shoulder](roster-rig-readiness.md#medusa-snake-jaws-and-super-slug-shoulder--independent-secondthird-source-refinements-dec-23); native targeted pose/skin tests and visual comparisons passed. Fine cloth, extreme opposite bends, additional role and physical device checks remain open.

- Rat child localized shoulder/forearm correction: all four native stress tests zero high-strain edges, 16/16 source and 19/19 actual NPC role checks. See rig ledger; remaining extreme hips/tail/jaw/torso separate.

- Stiffles fore-knee refinement: all 12 isolated ±25° lower-leg axis bends zero high-strain edges (>8 mm rest edges, >1.6×), 22/22 actual Pet source/independent seat checks; original 31 controls, ear and hind repairs preserved.
- Fresh uncached raw Godot GLTFDocument import of all 33 exact forms (prior main plus final Stiffles candidate), 875 joint references, 855 visibly weighted controls, 759,268 weighted raw vertices, max weight-sum error 0.00010683. [Native raw audit fixture](../tests/all_character_forms_raw_qa.gd) / [source blob ledger](character-source-raw-audit.json). Raw generation count differs from the prior imported-scene count due to importer settings; no inferred mesh loss. Not a full current-world or platform run.

- Casey third pass and Baby/squad chick torso: [rig ledger](roster-rig-readiness.md#casey-and-baby-chicks--measured-thirdsecond-pass). Both authentic exact sources refined, all legacy/new joints and clip data preserved. Native Casey 18 neck, 8 limb, 9 scoped motion + 6 visual checks; chick 22 skin + 43 actual-role checks. Fresh uncached 33/33 model re-run after Stiffles, Casey and chick, [revised source blob ledger](character-source-raw-audit.json). No full current-world or hardware claim.

- Alf flank/alternate body, Ralph upper-body seam and Slug cape-waist source repairs: see [latest rig ledger](roster-rig-readiness.md#alf-ralph-and-super-slug--flank-robe-and-waist-deformation). All-authentic model sources rechecked without caches 33/33; new **116/116 current actual Pet role** regression exercises all 12 starters and conditional Slug in two independent local actors, current Pet source (includes Claude's playground hook). Separate flat test floor, no latest full-world/device certification or title/menu regression claim. [Native role test](../tests/playable_roster_raw_role_qa.gd).

- Gomez wrist/paw and paired high-detail Walter torso/ankle refinements: see [rig ledger](roster-rig-readiness.md#gomez-and-both-full-size-walter-variants--localized-pawankle-and-torso-refinement). Uncached raw 33/33, actual Pet 116/116 and actual scoped **NPC animation driver 234/234** over 22 source variants (44 NPC instances); no current-map/device claim. Mini Walter stress remains separately open.

- Carl source hoof/flank correction 637 localized rows; exact 17 source and 25 runtime controls; actual composed 141→58 severe edges, two-player flip/hind landing and NPC scope verified. Renewed 33/33 raw, 116/116 Pet and 234/234 NPC animation-driver. See [rig ledger](roster-rig-readiness.md#carl--actual-kickflip-weight-and-hoof-ownership). No world/device/release change.

- Chef ankles, Belton belt and secondary spring, mini Walter contact and mine worker bee hat/wing: see [latest rig ledger](roster-rig-readiness.md#chef-whiskers-belton-mini-walter-and-mine-bee--actual-role-refinement). Actual scoped native role tests verified, renewed 33/33 raw, 116/116 Pet, 234/234 actual NPC animation-driver. [Universal source bend screen](character-stress-inventory.json) records 5,250 source-space poses across all dynamic source forms with residual per-control metrics, not animation certification. No world/device/release change.

- First [part separation batch](roster-rig-readiness.md#character-part-separation--first-audited-batch): Casey hat/crown hair/jug, Stiffles brass bell body/clapper and Mine Bee woven brim independently named mesh nodes, five added objects, original triangles/art/binds preserved. 33 raw, 116 real Pet and 234 NPC checks pass, 5,250 source-screen metrics unchanged. [Part inventory](character-part-inventory.json) covers all 33 source forms; fused Granny cane/chimes require reconstruction. Mirror only demonstrated anatomical damage; no blanket mirroring. No release.

- [True fused geometry reconstruction](roster-rig-readiness.md#true-fused-geometry-reconstruction-and-animation-gates--owner-correction-dec-23-05560558-cst): original Stiffles tongue + closed tip/floor, Granny wind-chime caps, actual Carl independent ribbon/flutter. Native 18/16/40 plus 23 flip checks; all 33 raw, 116 Pet, 234 NPC. Walter mouth candidate rejected after actual production 32.875× closed fusion diagnostic. 5,256 source probes. Continue anatomy → unique walk/idle → face, no release.

- [Ralph/chick genuine prop extraction III](roster-rig-readiness.md#true-part-reconstruction-iii-ralphs-rolled-honey-weed-and-babysquad-chicks-party-blower): two truly detached closed assets, native 63 + 17 + prior 43 checks. Full Walter/Larry mouth prototypes failed visual quality, retained only as reproducible non-production tooling. 33 raw, 116 Pet, 234 NPC; 5,262 source probes. [Per-model gates](character-animation-gates.md) tracks all entities and remaining work.

- [True parts IV](roster-rig-readiness.md#true-part-reconstruction-iv--stiffles-eyes-granny-cane-chef-hat-crown): source Stiffles eyes closed independently and face skin leakage removed, Granny cane true extraction/capped, Chef hat crown true extraction/capped with comparable-cutoff stress unchanged. 23/17/45 actual native tests, 33 direct source imports, 116 Pet and 234 scoped NPC role checks. Walter sculpted contact prototype rejected visually again. Gate matrix updated. No release.

- [Carl attached gold ear tag](roster-rig-readiness.md#carl--attached-gold-ear-tag-articulation-scoped-source-pass): authentic 32 face component and 19th source control, 25/25 native source/visual, 7/7 saved gait source checks. All six welded contacts and older body/ribbon poses unchanged, new tag <1.208 stress/zero severe, global old source metrics unchanged, no latest full-world role or device re-run. 27 runtime controls expected when eight existing measured controls added. No release.

- [Carl mouth bouquet](roster-rig-readiness.md#carl--authentic-mouth-bouquet-articulation-and-speech-parity): actual 1,943-face component, 21 source/29 runtime controls; scoped native FacePose/CarlJump 29/29 and gait 7/7, added sway controls zero high strain, 60 welded fixed contacts. Historical full roster and device checks remain historical, no release.

- [Carl bell and clapper](roster-rig-readiness.md#carl--authentic-attached-bell-and-clapper-articulation): actual original geometry, 26 source/34 runtime controls, native scoped 34/34 and gait 7/7, two fixed grip contours, all five new source controls zero severe. Old rope foreleg coupling remains open. No release/full world re-run.

- [Carl collar ownership repair](roster-rig-readiness.md#carl--anatomical-collar-ownership-repair): bell direct leg drag 72.67mm→0, 718 bounded body rows and three existing pivots anatomically corrected, 40/40 native visual; original accessory and gait keys retained, signed native severe 3→2, source unchanged. No world/device/release claim.

- [Carl authentic bluebird](roster-rig-readiness.md#carl--authentic-bluebird-and-fixed-nest-articulation): 358 source faces, 46 fixed genuine nest contacts, 31/39 controls, native 39/39 and gait 7/7; unchanged older source poses/FacePose/CarlJump, new controls zero severe. Original nest/scalp and wing not arbitrarily cut. No full-world/device/release claim.

- [Carl authentic right pupil](roster-rig-readiness.md#carl--authentic-right-pupil-uv-repair): 26 original UV faces only, geometry and welded contour exact, native 31/31 plus actual editor import texture paths; all older controls and source stress unchanged. Original dedicated blink still open. No full-world/device/release claim.

- [Officer Brock waist-belt partial arm ownership repair](roster-rig-readiness.md#officer-brock--authentic-waist-belt--uniform-arm-weight-cleanup): 24 original controls and all 10,204 original triangles unchanged; native source and FacePose 15/15, actual signed arm high edges 294→172 with 45% less belt drag. Some moderate act/fidget/run strain counts still rise; no full live NPC/cart/world/device claim.

- [Gomez authentic cheek ownership](roster-rig-readiness.md#gomez--authentic-right-cheek-and-whisker-skin-ownership): source head severe edges 90→4; actual native 21/21 with all eight original authored clips and production playable gait/FacePose transforms exact. All original geometry/UV/texture/controls retained, no current full Pet/NPC/world/device claim.

- [Adult rat authentic distal tail and nominal floor](roster-rig-readiness.md#adult-rat-npc--true-distal-tail-ownership-and-restrained-grounded-pose-correction): 32 welded distal points, 27 source joints/8,477 triangles/textures exact. Native 22/22 + 400 dense grounded samples; genuine distal root pin eliminated, hips/tail severe edges sharply reduced. Only tail.tip correction in three grounded clips; actual native 291 pose distal-tail/body overlap zero (original run 30). Remaining existing dips/terrain and full world roles not certified.
