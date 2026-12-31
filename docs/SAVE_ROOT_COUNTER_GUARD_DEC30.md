# Save root-counter admission (Dec 30)

Valid JSON is not necessarily valid save data. The original SaveGame.load_into restored the exploration map and other early subsystems before converting the top-level currency, map-scrap, and Rocco counters with int(). A malformed value such as {"gold":{"bad":2}} raised Godot's "Nonexistent 'int' constructor" error after the actual exploration map had already been altered. Baseline scoped reproduction: 3/4; disk bytes and wallets were retained, but the map was not. The reported physical Android termination is **not** attributed to this repro.

Before any restoration, reject present malformed root counters (non-numeric, non-finite, fractional, outside exactly representable JSON integer range). Absent legacy fields still default as before. The existing title failure branch displays a read error and does not advance into the adventure; do not treat a damaged named save as a new game or overwrite it. No repair or deletion of existing saves, schema change, new gameplay feature, scenery, animation, or network change.

Tests: actual Godot SaveGame loader/writer, original Game wallet and actual ExplorationMap on a minimal native scene with isolated disposable profiles. Final guard 43/43 exit 0 covers direct, named and legacy paths, rejected data, map/wallet invariance, original file bytes, valid old payload and current writer round-trip to a separate slot. Existing title delete regression 18/18 exit 0. Existing side-job schedule 33/33 exit 0 (existing teardown resource warnings). This is a focused guard for the four root counters, not exhaustive validation of every nested save field or a fresh full-world/device playtest.

Evidence: qa_evidence/save_root_counter_guard.log.
