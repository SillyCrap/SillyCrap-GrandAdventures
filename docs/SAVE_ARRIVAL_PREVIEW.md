# Selected save arrival preview — elevation-aware streaming admission

**Status:** additive read-only metadata helper, no production caller yet. No streaming activation, no change to actual save load or Main.

`scripts/world/save_arrival_preview.gd` uses the existing SaveGame selected record parser and exactly matches Game's checkpoint migration, quantized pad alias and numbered seat fallback. It never modifies the active slot, checkpoint, wallet, selected save bytes, Game signals or scene. It retains the actual x/y/z for each seat, including different floors at the same horizontal footprint. Legacy and named slots are explicit IDs only; names or arbitrary filesystem paths are not accepted.

Example future use after the user selects a specific save, before actual Load/connection/spawn:
```gdscript
var preview := SaveArrivalPreview.selected(selected_id, [1, 3], Game,
    audited_default_primary, audited_sidecar_pad_table)
if not preview.ok:
    # No valid admission intent: use intact non-streaming fallback or defer.
    return
# Pass physical XYZ candidate positions to per-generation/stratum admission.
# Include actual checkpoint center/required adjoining route and transport pins
# where necessary. Request collision and mesh cells, verify each native
# floor/headroom/route probe and await physical admission.
# Re-preview the explicit ID and compare save_sha256 just before actual Load;
# restart admission if content or selected seat list changed.
```
Load the script resource as usual; the name above is a local alias, not a registered class. `rows` includes seat, checkpoint_center, center_key, pad_candidate, source and has_survey. `candidate_positions` is PackedVector3Array for physical streaming interests. `has_survey` means the supplied/registered pad table contained structurally valid pads; it is **not** runtime residency, physics or route certification. Every row explicitly requires physical admission.

Missing/malformed secondary inherits the exact primary checkpoint center while keeping its numbered return-pad offset. Missing primary requires explicitly supplied audited default (mirrors Game's fallback without guessing Lantern Town). Missing surveyed pad table yields the same provisional numeric pad offset as Game, but `all_have_survey=false`; prove the floor before admission. Invalid save ID/schema, empty slot, malformed pad registry and overflow of the decimeter key fail closed. SHA guards against save changes between preview and actual Load.

## QA
Godot 4.8 native scoped **20/20** using byte-identical current Game script and actual Cheeks migration plus SaveGame's exact private read / slot helpers in a disposable project. Verified same x/z at y=-205 and y=154 remain distinct; named and legacy preview pads exactly match actual Game.restore_checkpoints + checkpoint_spawn_for; no Game/active-slot/save mutation or signals; changed save fingerprint, invalid choices, unsurveyed fallback. Actual assembled-world save/cave route collision, authored sidecars and full multiplayer streaming admission remain unverified pending original full project.

Re-run actual project metadata test with disposable data:
```bash
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/save_arrival_preview_qa.gd
```

Integrate only with an actual certified physical admission mechanism. The staged-title candidate branch is separate; this helper does not alter startup.
