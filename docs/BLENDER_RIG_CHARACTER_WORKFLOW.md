# Blender character rigging and animation authoring — candidate workflow

Owner direction 25 Dec 2026: all characters, not only the two heroes. Use headless Blender's actual bpy armature, mesh weights, pose, Action, NLA and exporter APIs. Do not hand-edit glTF/GLB/FBX/Godot bone or keyframe data. This is authoring work, not replacement of the existing runtime characters or their authored animation libraries.

## Run

From the Godot project's root, with Blender 4.x (tested 4.3.2):

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --manifest tools/blender/rig_roster.json --project-root .
```

The manifest lists the real existing repository sources with SHA-256 pins and the per-anatomy profiles in `tools/blender/rig_profiles/`. For each character the single script runs an isolated Blender process, writes `assets/characters/<id>_rigged.glb` and an adjacent verification JSON, records a batch report, and continues after a failed job. Outputs are non-destructive derivatives. For a new pose or re-run, explicitly use `--overwrite` only for the derivative. If the input hash changed, inspect the new source, update its profile and pin; never silently use an old guide.

For one character:

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --model assets/models/stiffles.glb --character Stiffles --body quadruped \
  --facing +Z --landmarks stiffles --rebind-existing --project-root .
```

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --model assets/models/larry.glb --character Larry --body quadruped \
  --facing +Z --landmarks existing --rebind-existing \
  --profile tools/blender/rig_profiles/larry.json --project-root .
```

For a genuinely unrigged OBJ/GLB, omit `--rebind-existing` and `--landmarks`. Choose biped or quadruped (normalized bounding-box template) or provide a measured ordered `--anatomy` JSON and `--profile` using `--body custom`. The anatomy list defines name, head and tail normalized within measured body bounds, parent, deform and accessory flags. With Meshy Y-up OBJ input use `--obj-y-up --facing +Z`; Blender Z-up OBJ uses horizontal +Y or -Y. Review anatomy before exporting. For a pre-rigged source, existing rest-joint landmarks and roll are measured and retained (no invented generic skeleton); the script explicitly refuses rebinding an existing rig unless requested.

Profile roles refer to normalized lowercase source bones. Signed local-axis rotations or an exact local hinge axis vector, optional gain and a measured neutral pose accommodate legless coils, wings, tails, four arms and non-walking creatures. Their `walk` clip represents the appropriate locomotion, not an invented humanoid gait. Automatic bone heat is attempted; on failure nearest-source-vertex weight transfer is used when a real fitted source exists and vertices are coincident, otherwise nearest-bone distance weighting. Separate facial meshes remain attached to their own fitted controls. No remesh is required for preserved source topology.

Both loops are keyed at 30fps; `idle` 1–60 and `walk` 1–30, identical first/last, Bezier interpolation. Root remains stationary; glTF export uses Y-up, apply transforms, skinning, animation and unmuted NLA tracks named idle/walk. Actual GLB round-trip checks animation names, frame ranges, nonzero motion, loop seams, bones, weight coverage and deformation. The report includes maximum edge extension and count of edges that both doubled and grew over 1 cm. Finite and fully weighted does not equal visually approved; inspect actual poses, facial pieces, cloth, hoof contacts and texture parity before adopting a derivative.

The source content is retained, including original texture masters, all original animation libraries and source runtime paths. Do not introduce large duplicate models into the shipped game or change its spawn paths until reviewed. Keep these derivatives in a separate review project or distribute the authoring review archive if the runtime doesn't need them yet. Never edit `.godot/` or `.import` in this workflow.

## Coverage and pending sources

The roster includes repository-backed heroes, character variants, ordinary folk, narrator pair, Doc/Marty, snow enemies, flyers/swimmers, beasts and available Tarot boss rigs. Static Stiffles shrine sculpture is not a living character. Pirate cat uses the existing cat source; unrigged duplicates of mine bee, turtle and miniature Walter use authentic fitted derivatives. Walter/Walter playable, Casey/Overdrive and Cheeks/airhorn are genuinely separate source files. Locally authored Tarot variants not yet in main have pinned entries in `external_source_jobs`; obtain those exact authentic sources before adding them to `jobs`. Pending unrigged/newly unlabelled Drive source archives require identity and anatomical intake, not guesswork. Do not mark absent forms complete. Refer to the shared checklist for batch progress and limits.

No new release or runtime replacement is part of this authoring commit.

### Expanded native review, Dec 25

The revised script supports optional targeted weight smoothing on the actual mesh adjacency and coincident UV seam, retaining no more than four normalized influences. This is a *review derivative* refinement, not a silent change to the original source. The measured hero retakes preserved the same walk peak displacement and cut major stretch (ratio >2 and >1 cm actual growth) Stiffles 88→1, Larry 89→0. Specialized and dimension profiles include their preferred local gains and seam settings; inspect `rig_review_results.json` for residual deformation rather than assuming a successful export makes a finished character. Marty needs source leg separation. For some authentic unrigged props/pedestals with independent connected topology, use the measured `rigid_regions` AABB (no crossing edge allowed) or `rigid_components` seed with expected component vertex count, not an arbitrary partial mesh cut. The initial upside-down Alpaca source was provisionally rolled upright during authoring review; the owner explicitly superseded that decision on Dec 25. Retain the inverted floating Tarot silhouette.

The authoring manifest can run only selected IDs with `--only Stiffles Larry` and can opt into exact external input jobs with `--include-external` after placing their complete source files and referenced textures/buffers under `external_sources/` (paths and input SHA256 are pinned). For raw masters, unpack the exact original archive first, retaining the original OBJ/MTL/PNG layout. `--job-timeout` limits an individual isolated Blender process; an overrun or missing source remains a failed job. The full-density Tyrant Belton raw source did actually export all 1,303,982 original triangles and the identical 2048×2048 source albedo, 27 joints, exact idle/walk and zero missing weights; local deformation is not acceptable yet. The unrigged masters and named new Drive archives are authoring backlog, not fabricated completed assets. Nothing is integrated into the production runtime as part of these passes.

### Full-density external models

The newest six actual named raw character meshes (Black Bull, Plague Rat Villager, Textured Rat Villager, RiotCroak Ralph, Badger Officer and Berry Mad Jui Jui) have source-measured anatomy and motion profiles with exact archive and OBJ SHA-256. The Black Siren Patrol Wagon is one connected vehicle mesh, not a biped. Card assignments beyond authenticated file identities are provisional. Do not create humanoid bones for its carriage. The original downloaded archives are not committed into main and should remain unchanged.

For high-density raw input, the measured Rot-Carapace Turtle 833,732-vertex full native bone-heat attempt was killed by the host after importing actual geometry. The optional `--auto-proxy-vertices 60000` resource fallback attempts Blender Automatic Weights on a temporary working proxy, transfers normalized nearest-vertex influences to the full original mesh, then deletes the temporary proxy. It does not decimate the exported character; full source vertices, faces, UV data and textures remain. This is a bounded fallback, not proof of attractive deformation. Each raw model must independently pass genuine exporter/reimport evaluation and visual review. The six newly identified masters are queued separately from the fitted-source candidates; do not mark them complete until actual verification files exist.

Rot-Carapace Turtle native proxy retry succeeded: Blender Automatic Weights on 59,801 temporary proxy vertices, nearest-proxy vertex assignment to all 833,732 original source vertices, strict disconnected pedestal assignment 27,476 vertices, 26 controls, native GLB reimport 985,533 UV-seam-split vertices, zero unweighted, idle1–60/walk1–30 exact. The exported full-density GLB is a review-only candidate; localized skin and gait deformation is not yet production-ready. This validates the resource fallback on the exact source where unbounded bone heat was killed.

## Structural export round complete — 25 Dec 09:10 CST

**65 authenticated source variants** now have actual native Blender GLB authoring exports. Every generated candidate has exact 30fps idle/walk ranges and zero unweighted vertices. All 11 raw masters retain exact full source triangle counts and original embedded texture bytes; true native Auto Weights were attempted directly where feasible and tested proxy transfer was used after resource failure. The last six raw characters have localized severe stretch (Plague Rat 31/108, Riot Croak Ralph 958/1118, Textured Rat 13/21, Black Bull 0/27, Berry Mad Jui Jui 4401/4712, Badger Officer 132/148 idle/walk). Treat them as review candidates, NOT production swaps. Stinky Mine Bees passed 0/0 on this numerical test, but visual approval remains open. Other source variants retain their exact documented per-model caveats. The [65-entry actual review register](../tools/blender/rig_review_results.json) binds source/output hashes and sampled deformation findings. This is structural completion, not completion of all final character animations or approval of every skeleton. Four as-yet unidentified Tarot model sources (#11, #23, #24, Feral -1) remain an intake question; don't invent substitutes or confuse character card identities.

Owner also explicitly wants animation previews while authoring. Render the actual exported candidate using the optional native Blender review script; the output is a sequence of actual pose renders at 10 samples/sec from the 30fps actions (no synthetic interpolation), labeled previews may repeat an in-place loop for inspection:

```sh
blender --background --python-exit-code 1 --python tools/blender/render_rig_review.py -- \
  assets/characters/stiffles_rigged.glb /tmp/stiffles-review
```

Stiffles, Larry, Pom-Eye and the narrator daughter have actual motion previews delivered to the owner for critique. Future improvements should present appropriate anatomy-specific side/three-quarter views and distinguish basic locomotion from bespoke combat/story animations. The original production animations, textures, models and v0.5.1 release remain unchanged. Await feedback while continuing focused localized seam/pivot/bend corrections; never drop the high fidelity source masters.

### Native local seam retakes

Black Bull and Textured Rat Villager passed the independent final emitted GLB reimport pose sampling with zero major edges. Actual imported same-evaluator baseline → refined: Bull idle 0/walk 27 → 0/0, Rat 18/26 → 0/0. Exact peak walk displacement preserved (.205285534 m Bull, .248705 m Rat), with no Action key changes, rest geometry/UV changes, triangle count reduction, or decoded texture change. 26/47 joints, zero unweighted, original idle/walk NLA ranges retained. Exact output/source candidate SHA and retake details are in the reviewed result register. Actual textured walk MP4s delivered to the owner. The optional supplemental `polish_rig_seams.py` uses only native Blender skinning weight API, actual severe-edge neighborhoods and coincident split seams on an exported review derivative; it does not replace the standalone original authoring workflow or edit a GLB directly. Example:

```sh
blender --background --python-exit-code 1 --python tools/blender/polish_rig_seams.py -- \
  assets/characters/black_bull_rigged.glb /tmp/black_bull_refined.glb tools/blender/rig_character.py
```

Use separate output and check final emitted pose samples independently. Passing the numerical threshold is only one review criterion; no production swap. Preserve original game behavior and textures.

### Newest six raw models — localized second pass

All six new raw variants now have an additional measured native Blender skin-weight pass. Black Bull, Textured Rat and Plague Rat are strict numerical review passes after independently reimported native pose evaluation (zero unique major stretching edges); none is a production-ready visual approval. Plague Rat original same-evaluator 54/144 severe idle/walk → 0/0 with true motion unchanged, 28 bones and exact source triangles/texture. Badger original same-evaluator 169/225 → 21/59 peak-frame; independent final emitted unique counts 21/81, dominant spine-to-spine torso/costume edge neighborhoods. Ralph same-evaluator 1080/1237 → 474/717 peak-frame, final unique 479/1045 over sampled frames, predominantly spine/chest. Berry 4649/4945 → 416/506 peak-frame, final unique 446/565, predominantly left thigh/hip, spine/costume. These three improved with full original triangles and decoded pixel parity, exact animation movement/loop timing and zero missing weights; **remaining major deformation is a concrete production blocker**. Localized torso/armor/costume seam separation/weight work should replace repeated indiscriminate smoothing. Preserve the detached source props, with intentional grip/placement later. Owner received actual native textured walk clips and revised candidate packs. No production change or new release.


### Owner correction — Tarot #12 is inverted and floating

The previous upright `tarot_12_raw` review export and its localized weight pass remain archived solely for reproducibility; they are **superseded, not preferred or game-ready**. The original sculpt's upside-down attitude is intentional. Keep the exact fitted rig and original guitar geometry and source data. Author a subtle suspended idle and slow in-place floating travel, with no normal planted-foot gait. The `walk` compatibility name can remain, but it must be the hover travel loop. A corrected native bpy derivative and actual preview are in progress; until that passes, the superseded upright source job is not part of the default external queue.


### Owner motion critique — visible joint flexion (Dec 25)

The owner saw the real review clips and explicitly noted missing visible joint motion, especially elbows and knees. Merely having bones, exact loops and zero unweighted vertices is not enough. The priority is genuine anatomical knee/hock and elbow bending, measured hip/shoulder counter-motion, grounded stance, leg extension/push-off and swing recovery, with character-specific timing. In-place roots stay stationary; limb stance may use a virtual backward treadmill path and foot placement from actual measured leg lengths, not world translation. A legless or intentionally flying/inverted character must not be given invented ground steps. Preserve all existing bespoke production motion until a new derivative is genuinely improved. Measured baseline from actual 30 frame reimport of current hero walk: Stiffles front L13.29°/R11.20° vs hind23.86°/24° included-angle excursion; Larry front L12.76°/R12.82° vs hind23.86°/24°. This objectively supports the owner's critique of insufficient front-leg flex. Measured analytic leg-chain retakes are underway. Use `tools/blender/audit_joint_motion.py` for native read-only sample auditing (explicit joint names available); confirm actual child joint heads and physical sole contact separately before declaring a gait natural. No fake frame interpolation or flattened movement to pass numerical checks. Native previews and user feedback remain central.

### First owner-reviewed measured hoof-contact retake — Larry

Run from the repository with a previously verified authoring GLB (not a production asset):

```sh
blender --background --python tools/blender/plant_walk.py -- /path/to/larry_rigged.glb /path/to/larry_contact_walk.glb tools/blender/rig_character.py larry
blender --background --python tools/blender/audit_contact_native.py -- /path/to/larry_contact_walk.glb /path/to/larry_contact_walk.contact.json /path/to/larry_contact_walk.native_audit.json
blender --background --python tools/blender/render_contact_walk.py -- /path/to/larry_contact_walk.glb /path/to/review_frames
```

This supplemental native bpy retake builds on `rig_character.py` and the existing fitted rig. The two-segment solve uses actual hip, knee and hoof heads from the rest pose, a measured hoof-surface contact offset, a 62% stance, virtual treadmill motion, deliberate toe roll, limb extension and pelvis/shoulder/spine counter-motion. No root travel, manual GLB edits or invented hardcoded absolute joint positions. Larry's final native 90-frame audit preserves the original 26,957 triangles, texture, 33 controls, zero unweighted vertices and exact seams; knee flexion ranges 34.6–81.8°, 36.1–81.9° front and 35.4–83.2°, 29.5–83.0° hind; actual stance sole error <0.5 micrometers at sampled frames and lift ~8.5cm. Zero severe edge violations in the emitted file across all 90 frames. Owner saw actual 30fps comparison and said 'So much better'. Use this as a quality direction, not a universal motion profile. Stiffles is an independent retake with different stride and seam checks; no production swaps.

### Inverted Tarot #12 first hover review

`blender --background --python tools/blender/rig_inverted_hover.py -- /path/to/verified_upright_review.glb /path/to/inverted_hover.glb tools/blender/rig_character.py` uses exact known refined source native bpy, not manual GLB changes. Source hash required in script. Fresh emitted pose samples prove all 24 bones and 1,797,598 original triangles, unchanged native geometry/UV and texture pixels, no zero weights or severe sampled deformation, exact loop, head below feet by at least 1.317m and 0.359m ground clearance. Exact rigid original guitar surface: 121,057 unique positions and 242,214 triangles, all UV corners and rigid weights, 3.38e-7m max position error. The real preview was delivered. Owner said not bad but wants more ragdoll effect. Follow-up must visibly introduce gravity-driven loose limbs and delayed neck/elbow/knee/foot movement rather than increasing only root oscillation. Keep distinct in-place hover travel and no production swaps.

### Stiffles companion contact walk review

Use `plant_walk.py` with final argument `stiffles`, then `blender --background --python tools/blender/optimize_hero_edges.py -- /path/to/stiffles_contact_walk.glb /path/to/stiffles_contact_walk_optimized.glb tools/blender/rig_character.py` and independently `audit_contact_native.py` with original contact recipe JSON. The exact native optimizer changes only weights around measured edges, retains four or fewer influences and protects actual sole markers. 8→1 per-frame severe walk edges, 21 edited vertex iterations, two unique hip edges remain, so review-only. Fresh native audit of all 90 frames preserves substantial limb bends rather than artificially flattening the action: front flexion excursions 55°/47°, stance floor error ≤2.29mm, swing lift 7.7–7.8cm, virtual stance drift ≤9.1mm, exact loop and in-place root. Native all-part parity confirms original 24,506 triangles, 32 controls, nine skinned meshes, decoded textures and no unweighted vertices. Owner saw native 30fps before/after and said 'Souch better.' No runtime substitution.

### Casey/Carl anatomy-specific grounded ordinary walks

Native Blender inputs are the exact known fitted authoring derivatives (hash-locked by each profile), never the production originals. Casey uses actual three articulated segments, unlike Carl's two actual segments to measured weighted sole endpoints. Casey walkthrough:

```sh
blender --background --python tools/blender/plant_walk_folk.py -- /path/casey_rigged.glb /path/casey_contact_walk.glb tools/blender/rig_character.py tools/blender/rig_profiles/casey_contact_profile.json
blender --background --python tools/blender/optimize_folk_edge_pairs.py -- /path/casey_contact_walk.glb /path/casey_contact_walk_optimized.glb tools/blender/rig_character.py
blender --background --python tools/blender/audit_folk_contact_native.py -- /path/casey_contact_walk_optimized.glb tools/blender/rig_profiles/casey_contact_profile.json /path/casey_final_audit.json
```

Carl uses `plant_walk_folk_contact_y.py` with `carl_contact_profile.json`, same arguments, and independent contact auditor. Four beat phases; Casey stance .72/8.5cm half stride/6.5cm clearance, Carl heavier .74/7.5cm/5cm. Casey actual fetlock compression/extension, knee range now ≈37–50° compared with weak left fore ≈3.8° previously. 2 targeted weights resolved remaining severe edges; actual stance contact drift≤4.971mm. Carl solves the true weighted sole marker in vertical and fore-aft directions, not invented hoof joints, drift ≤0.159mm and floor error ≤0.294mm. Both fresh 90 native frames zero severe, exact source triangle and original texture parity, weighted bones 26/32, exact loops/no root drift. Actual comparison renders delivered. Ordinary gait authoring only: leave Casey's special sprint/bottle attack and Carl's kick/backflip untouched in production.

### Biped narrator articulation review

See [actual native narrator handoff and exact command recipes](NARRATOR_ARTICULATION_RETAKE.md), with portable `tools/blender/retake_narrator.py`, `audit_narrator_contact.py`, `audit_asset_identity.py` (read-only), and `render_ground_comparison.py`. Both use the actual child joint heads instead of display tails, true weighted sole minimum as reference, constant virtual rearward 58% stance, lifted swing and measured shoulder/arm counter-motion, still in-place. Daughter/son independently measured elbow excursion grows to 28.94° both sides, knee excursion 38.4°/33.3°, true hip-ankle extension .092m/.062m, stance marker vertical drift 1/2μm, rest minimum delta zero; exact original texture pixels, face/blink morph names and skin counts. Actual native clips delivered. Daughter zero severe sampled; son one small localized shoulder seam remains after only ten vertices changed, review-only. Existing unique salute/shadow giggle/dialogue/facial/gameplay clips unchanged. Do not overwrite production assets.

### Belton and Gomez measured biped contact gait

Use the same repo-native workflow, now a distinct existing-bone profile per biped: `blender --background --python tools/blender/plant_biped.py -- /path/to/verified_biped_rigged.glb /path/to/biped_contact_walk.glb tools/blender/rig_character.py tools/blender/rig_profiles/belton_biped_contact.json` (or Gomez). `optimize_biped_edges.py` subsequent native local weights, args input/output/common helper; `audit_biped_native.py` args final GLB/profile/JSON report. Actual child-head elbow and knee chains, true 3-axis sole correction. Native 90-frame fresh audit zero severe after localized edits. Actual matched ground before/after videos delivered. Belton heavier stance; Gomez lighter alert gait; keep all bespoke production moves. Preserve original gear/textures, no runtime swap.

### Dread-Chord Alpaca dangling owner review

Native bpy exact known refined input from initial upright authoring derivative for canonical inverse transformation. `rig_inverted_hover_dangling.py` args input/output/common. Then `polish_dangling_props.py` same CLI on actual output and `moderate_dangling_bias.py` same CLI on actual cleaned output (exact source SHA locked). All three preserve original rig/geometry and textures. `render_dangling_comparison.py` takes one verified GLB and output frame directory; prior and new rendered separately on matched ground. Dynamic independent limb/neck lag preserved: idle wrist10–12cm, foot8–24.8cm, head7.2cm relative to root, shins folded 36–44°, true floating orientation; strong dangling baseline 1,344/1,133 peak severe improved to70/29, final 78/32 unique edges, not production-ready. Rigid guitar exact original topology/UV within positional tolerance 5.70e−7m and original high-density 1,797,598 tri/24 controls/texture. Owner preview delivered. Clean old hover retained; new review is stronger but residual torso/right shin seam work pending. No production replacement. See exact evidence/profile.

### Authentic four-armed / four-wing guide review
See [guide motion handoff](GUIDE_ARTICULATION_HANDOFF.md) and exact native `retake_guides.py`, `audit_guide_motion.py` plus existing profile/source hash. Doc upper pair retains scanner/scroll attachment and lower elbows swing, true grounded stride and fused coat synchronized; six residual seams review-only. Marty true hover through four independent wing hinges, paired tucked leg movement avoids fused leg tearing; no fabricated footfalls. Fresh native zero severe for Marty; original equipment and identity preserved. Actual 30fps preview both delivered.

### Authentic Tarot additions preserve original combat and >4 weights
Use `tools/blender/augment_native_locomotion_all_influences.py` with the exact fitted native source + measured profile, actual new locomotion in separate action, not replacement of original uppercase Idle/combat. Critical discovery: source GLTF contains JOINTS_1/WEIGHTS_1 (>4 source skin influences). Default four-weight glTF export changes deformation even when native bone pose appears unchanged; require native Blender exporter `export_all_influences` support and exact source skin/geometry parity. Internal 120fps common timebase allows original 24fps samples and new 30fps key times; verify actual original clip endpoint timestamps and original native per-action joints and deformations on fresh reimport, not only names. #1 Moldfang exact original combat and body preserved, new16 unique walk skin-seam defects remain; #2 Serpent native coil travel clean30 frames, original combat preserved, no invented ground gait. See exact per-source profiles and `review_evidence/*_native_locomotion.json`, no production substitution.

### Five additional folk measured native retakes
[Five folk handoff](FIVE_FOLK_CONTACT_RETAKES.md) and measured `tools/blender/rig_profiles/*_small_contact.json` document source-specific profiles, `plant_small_biped.py` and `plant_yak.py` take input/output/shared `rig_character.py`/profile; `audit_ram_props.py` takes output JSON and actual GLBs, independent cane/spectacles/chime verification. Verify original source meshes, actual joint chains and rendered contact visually, not a single numeric marker. Badger native localized skin fix only; Ram retains original separate props, adjusts existing wrist for actual cane floor and corrects spectacle weights to fitted head control. No generic arm transfer. See actual native all-frame and decoded texture identity evidence, review-only.

### Whole-sole visual QA overrides single-marker contact
Ralph owner explicitly rejected prior numerical zero-severe/marker contact because actual broad webbed sole rocked onto heel. The corrective native `plant_ralph_full_sole.py` uses measured whole-foot geometry and true toe-control orientation, `audit_full_sole_zones.py` independently checks heel/mid/toe/lateral lower envelopes and broad support count/footprint through flat stance (excluding toe-off), and `render_sole_close.py` supplies actual low side/front comparison. Right maximum tip-to-heel/side zone spread .0745→.00130m, support count11→55–57 and minimum footprint spans .047×.045→.216×.237m. Fresh native all90 zero severe/root/loop; actual toe-off only late transition. Original source mesh and texture intact. Visual comparison delivered. Apply comparable whole-surface real anatomy/prop contact checks to any subsequent retake; do not equate a single weighted contact point with natural stance. Badger owner flagged actual seated source posture despite numeric gate; genuine hip-chain rest-fit and visually greater leg extension required, not stretching the original skin/torso.
