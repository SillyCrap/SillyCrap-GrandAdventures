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

## Owner refinement: six bands, hands and feet
The accepted first corruption atlas is unchanged byte for byte. As the 56
real kettle victories accumulate, later bands advance narrow fissures across
the pink left glove/wrist, jade right glove/wrist, jade left paw/ankle and
pink right paw/ankle. Face/body art remains the original accepted layer.
The normalized receipt denominator is still 55, so both speed and visuals
reach their maximum before the final challenge.

| Cleared genuine kettle victories | Visual atlas band |
|---|---|
| 0–8 | 0: original approved early mask (zero wins has no material) |
| 9–19 | 1: first subtle limb fissures |
| 20–30 | 2: additional forks and brightness |
| 31–40 | 3: additional branch extent |
| 41–49 | 4: strong branching wrists/gloves and ankles/paws |
| 50–56 | 5: complete complementary limb fissures |

Five additional 1024px RGB masks are authored from the same exact ordinary
Bear UV atlas; combined PNG source size ~716 KiB. The original early mask
SHA-256 remains ab2c04d4b4b0ed12308c60bfc36d9296ee6f5ec6f8ceaa13a406a2c34c39725e.
Each subsequent mask is pixelwise nondecreasing, retains the original
face/body layer and adds narrow limb-only paths. Only the current stage
texture is held by the leased material, switching at a stable threshold
rather than loading all stages or modifying a material every frame. No new
geometry, light, shader, combat effect, or permanent model/source change.
Existing local lightning arcs and progressive energy stay as before.

Final actual composed native QA **29/29**, no errors, on current main
570243f19adf2328e17d3a5b7f6810c00358f4fe. Actual imported mesh triangle-UV
samples at each stage count increasing visible matching-color pixels in
all four regions (glove/wrist L, glove/wrist R, paw/ankle L, paw/ankle R):
[67,37,0,0] → [230,123,102,52] → [316,189,170,181] →
[430,257,246,226] → [531,359,342,262] → [619,385,416,358].
All 56 wins exercise exact stage transitions, duplicate/invalid receipt
filtering, agreement with actual boxing controller speed and cadence,
same-material/no-reload within a band, early bitmap equality, LAN receipt
projection, local release and teardown. Six-stage comparison is a
source-model UV compositing study, not rendered gameplay capture.
