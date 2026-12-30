# Water exposure and anatomy-specific shake — candidate
Owner asks for a full idle reaction when genuinely leaving water, and a little
body shake while running through visible waterfall mist. This change only owns
presentation. It does not replace real movement/grounding, change water drag,
disable an attack, alter world dimensions, or affect post-fall recovery.

- The actual liquid wade path records frame, kind, raw world-space depth and
  source visibility. Honey remains its original stickiness/runoff; contact
  below 5 cm or over an invisible/roof-blocked liquid does not arm water.
  Non-volume water samples use the current authored water contact mesh and
  existing native edge/roof rejection, with no splash/counter side effects.
- Only existing water mist particle constructors are tagged. The estimator
  uses the actual current emission box, velocity range, travel direction,
  gravity, plume lifetime, spread and quad scale, followed by real source
  line-of-sight. A hidden, disabled, wrong-world or blocked mist cannot
  trigger. No dedicated arbitrary region or physics body is added.
- Wet dwell 0.18 s, dry confirmation 0.24 s; idle reaction may wait up to
  8 s without immobilizing the character. Ordinary running in actual mist
  gives a short 0.46 s upper-body/head/tail reaction, with 0.10 s confirmation,
  0.65 s genuine exit hysteresis and cooldown. Remaining in water cannot
  continually shake; attack, jump, control loss, KO, ragdoll and active
  character-specific authored actions win over the environmental visual.
- Exact source GLB skeleton header counts and landmarks: Stiffles 31,
  Larry 32 (both original shake clips, approximately 1.04 s), Carl 45,
  Casey overdrive 78 (NPC Casey has distinct 25-joint variant), Belton 26,
  Alf 22, Walter 24, Cheeks 18, Granny Ram 25, Ralph 25, Gomez 27,
  Chef Whiskers 29 and Super Slug 42 (procedural actual grown rig).
  The generic movement is NOT a universal root twist: each profile
  selects mapped head/neck/ear/tail or upper torso segments and bounded
  rotations. A limb support-chain ancestor is forbidden; quadruped chests
  therefore stay planted. Run-through mist never modifies support/torso
  chains or any hand/foot track. Starter idle shakes own their authored
  clip rather than being doubled. No original rig/clip assets rewritten.
- One bounded authentic water bead burst per event (14 full, six mist);
  existing water material, no fabricated sound or extra liquid splash.
- Narrow visual row [serial, mode, age seconds] is prepared for an
  authenticated ordinary resident LAN snapshot caller. Mode 0 = none,
  1 = full idle and 2 = moving mist. Wrong shape/age, old serial, closed
  same serial and duplicate burst fail closed. No streamed guest path,
  no guest water or mist physics. Host-only runtime until a synchronized
  caller lands; authored starter idle clips can retain existing network
  animation ownership.
- Tests: tests/water_shake_state_qa.gd (30/60/120 cadence, real emitter
  shape); tests/water_shake_native_qa.gd (shipped Pet entry, actual native
  imported profiles, mapped movement through a scoped real pool and tagged
  WaterFx emitter, hidden/blocked plume, visual row contract). Tests staged,
  not claimed passed before native execution. Full world, actual resident
  ENet integration and physical devices remain distinct validation gates.

## Verified native scope (Dec 30)
State machine45/45 exit0 at 30/60/120 update rates, and actual imported Pet/controller native78/78 exit0 (no SCRIPT ERROR) on the scoped physical floor. All thirteen genuine rig profiles mount, additive head motion changes actual source poses without root/leg/translation/velocity edits, real mapped Stiffles exit from actual nonfilled water receives a single existing authored shake, Larry's genuine honey contact does not trigger, real WaterFx mist preserves ordinary movement against matched dry actor, native wall/visibility and serial/replay checks pass. NPC static type inference fixed; initial fixture sampled an exact near-zero wave phase and a filled water surface coincident with the floor; final fixture uses actual peak sample and genuine submerged water without weakening checks. See qa_evidence/water_shake_state_45.log and water_shake_native_78.log. Full-world, rendered screen, physical devices, NPC live water path, actual LAN transport of the new visual subrow and streamed guest not verified. Compatible ordinary local/host presentation and bounded receive interface now enrolled; LAN transport follows separately. No release.
