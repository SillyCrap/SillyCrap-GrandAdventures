# Ordinary Boxing Bear: evolving corruption

Owner direction (Dec 27): The normal summit/campaign Bear grows progressively
dimension-corrupt as more checkpoint Bear battles are genuinely won.
Pink and jade-green coloration, particularly the eyes, and small lightning
should intensify. He gets quicker as that progression advances. Keep his
upright boxer guard/strikes and the deliberately gorilla-like knuckle-running
chase gait, not a generic upright jog. These original quirks must not be
removed in an animation overhaul. This is **The Bear**, authentic ordinary
bear.glb, not Belton the bull and not Tarot #8 Blood-Mad Boxer Bear or a
capture creature.

## Live visual implementation
- Reads only canonical unique cleared kettle reward IDs from the existing
  host-authoritative checkpoint receipt ledger. Normalized fraction is
  wins / (required kettle count - 1), clamped 0–1, matching the separately
  implemented pursuit speed/cadence progression. Final challenge can attain
  full intensity before awarding its own receipt. Neither unrelated normal
  honey pots nor hits, retries or death increase this appearance.
- Existing Story snapshot sends the vetted receipt set to LAN guests.
  The same visual lease derives appearance locally from it; no new wire
  schema, duplicate saved counter or guessed client progress.
- The authored original bear UV emission map is baked from the exact
  current ordinary Bear file (Git blob 527fafa012b8f15049703521692609c2449e4c03)
  and its embedded original texture. Asymmetric pink/jade eyes plus localized
  branching fur fissures front/rear. Original albedo, roughness, normal,
  boxing gloves and towel remain literally unchanged. Emission energy begins
  at zero, about 0.426 at first win, reaches 2.7 at final encounter. This is
  visual only, no stat/damage/skin/rig changes.
- At most three tiny cached crossed-ribbon arcs follow real head/chest bones.
  Later stages pulse more often, no dynamic lights, fullscreen effect or bodies.
  Color and occasional corruption persist as the same Bear rests or travels;
  after the existing peaceful summit ending the hue remains latent at 22%
  and all arc flashing stops. New adventure resets to the original material.
- Only the true ordinary actor's leased model within 48 m of a current
  matching-world local player camera mounts the effect (57 m release
  hysteresis). Exact prior material override is restored on release or Story
  teardown; visual unload/re-entry restores current stage from receipts.
  No other Bear instance, Belton or Tarot model receives this material.
- Combat speed and cadence are owned by the independently tested checkpoint
  Bear boxing controller. Appearance has no attack or movement logic.

Author tool: tools/rig/author_bear_corruption_emission.py, using numpy + Pillow
to bake the actual model UV mask, without editing the original source rig.
The review-only contact sheet is a source-model texture+emission compositing
study, not captured gameplay. In-engine emitted brightness depends on actual
lighting/tonemap; no hardware FPS or full posed visual fidelity is claimed.

## Native Godot QA
Actual imported normal Bear, actual Story receipt progression/validated
host-to-guest projection, native emitted texture+material preservation, separate
sentinel Bear and Belton, local camera lease/unload/remount and reset. All
stage monotonicity, visual ownership and real successive receipt tests run
without a modified Bear asset.

Final native result: **23/23** checks passed, including all three late arc
pulse meshes, original PBR resource isolation, 56 canonical kettle IDs,
actual host/guest Story projection, and teardown restoration of the live
actor. No runtime errors. This is not a new LAN protocol test; existing
receipt transport is reused unchanged.
