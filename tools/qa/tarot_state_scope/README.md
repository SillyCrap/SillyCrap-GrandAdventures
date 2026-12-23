# Tarot ownership / saving / developer preview scoped native QA

From the game repository root:

    bash tools/qa/tarot_state_scope/run.sh

Requires Godot 4.8 (set GODOT_BIN to a different executable if needed) and Linux timeout. Optional KEEP_SCOPE=1 retains isolated logs. REPO_ROOT can point at another checkout. Production Game, SaveGame, DevCheats and the actual deck manifest are copied verbatim to a fresh temporary project; never modify the source checkout, release, normal user:// profile, or game progress.

Non-Tarot dependencies are explicit minimal stubs in stubs/: Characters, NetCoop, Pet, GoldNugget, Weather, GameGraphics, chick camp checkpoint migration, surface optics, and honey pickup serialization. This permits actual native SaveGame file write/read and developer-code policy to execute without building the entire world. The test driver supplies 5 real production ownership slots and lightweight Main/seat objects to exercise policy; it is not a full multiplayer-world simulation.

Checks: all five own wallets, defensive read copies, sorted/deduplicated keys, authentic ID -1, nonexistent 16 and bounds rejection, native JSON serialization/restoration, malformed and legacy data, primary offline opt-in, private code activation/toggle, online/guest/remote/leaving rejection, slot reuse isolation, and no cheat keys persisted or awarded. Exit 0 only on success; expected result as of the implementation is 45/45. The .gdignore prevents production Godot imports from treating the test project's stubs as runtime global classes.
