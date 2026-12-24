# Pom-Eye authentic production role motion
The original 179,657 source-derived triangles, owner 2048² PNG (SHA-256 ccf095eeec190815e8c38486fa0154b01c7337692c97c0da0fb1191333ac5743), 19 joints, skin weights, inverse binds, node transforms, materials, UVs and all pre-existing external buffers remain bit-identical. The glTF adds a single 65,280-byte animation-only buffer. Existing clip identifiers and durations retained: idle 1.60, walk 1.00, run 0.667, attack 1.00, hit .60, defeated .80 seconds; new emerge .90 seconds.

- Idle: asymmetrical ear flicks, moving whiskers, softly delayed gold tail, grounded feet.
- Walk/run: separate alternate hind-foot contacts, physically measured sole support and recovery, run uses twice the gait cadence, no generic bounce.
- Attack: crouch then forward claw-jab at existing .48 sec production damage marker, retraction; leaning via root joint preserves body sculpture.
- Hit: brief recoil, head/ears/paws follow, return.
- Defeated: terminal side/rear roll rests on actual body fur and holds until the actor's existing snow retirement; no false pop back to standing.
- Emerge: short ears/head/whiskers/tail shake, preserving existing cap attachment and director timing; integration is a separate small actor hook.

## Actual Godot 4.8 QA
Native 33/33 corrected exact count/body-contact checks, 800/800 actual source sole samples mapped, every clip has native articulation. All tested native strain samples over actual mesh triangles: zero >1.6x; maximum 1.54467x attack. Entire walk/run native cycles: max real paw lift .01776/.02197; min support -0.000897/-0.000284; max support gap .000897/.002753. Loop seams at most .000977 rad. Defeat terminal joint change 1.33657 rad; 497 genuine fur contact points at final ground, zero body gap; full surface min floor −.000179 and max absolute gap .000179. Peak native defeat 1.334952×, no >1.6x edges. A complete actual native render of all seven clips was visually reviewed; initial renderer QA had the same mistaken expected source triangle count (180,000 rather than exact 179,657) and all 30 role assertions passed. Final corrected fresh uncached headless 33/33.

Dense source-space linear skin at all 204 authored frames: zero >1.6x edges, maximum 1.551537x. Exact measured per-clip sample metrics in docs/pom-eye-motion-metrics.json. Native actual asset tests: godot --headless --path . --script res://tests/pom_eye_motion_qa.gd (append -- render under a real display). Source-fit scripts use original glTF and append track buffer; run pom_eye_motion.py, tune_dense.py, tune_emerge.py and defeat_contact.py in order. Final glTF metadata motion_revision ensures external buffer edits force a native resource reimport. No extra texture or geometry copy. Source array/skin/material parity explicitly compared against prior glTF.

**Scope:** conservative scurry motion supports the exact short-legged sculpture and existing gameplay speeds. The original rapid controller translation is considerably longer than the geometric gait stride, so world-locked foot sliding at full chase speed is not certified. No gameplay timing, speed, strike force, life, damage, encounter location, cap, collision, AI or rewards changed. Further limb-topology work may permit larger silhouette motions; no claim of extreme pose certification.

Actual side roll was selected from tested source orientations to maximize real body support; unaffected clips retained.

## Owner follow-up: jump/bounce/claw attack
Visual-only spring-hop in the existing attack clip with a staggered little two-paw rake; first claw and opposite claw follow-through share the original single .48 second damage marker. Actual source peak hop .209869m, near-hit floor .000522m; no HP, force, actor vertical velocity, capsule or director change. Primary jump lands by the damage marker and small recovery bounce is cosmetic, no second damage event. Final native actual hop .209866m, exact first and last contact; native role tests preserve previous .48 windup, damage, hit, fall and crown shedding. Shared source scripts motion/attack_hop.py and boost_hop.py. See docs/general-pom-kai-motion-qa.md for both figures and scope.
