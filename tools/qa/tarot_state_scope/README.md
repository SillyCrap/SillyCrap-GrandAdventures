# Tarot ownership / saving / developer preview scoped native QA

From the game repository root:

    bash tools/qa/tarot_state_scope/run.sh

Requires Godot 4.8 (set GODOT_BIN to a different executable if needed) and Linux timeout. Optional KEEP_SCOPE=1 retains isolated logs. REPO_ROOT can point at another checkout. Production Game, SaveGame, DevCheats and the actual deck manifest are copied verbatim to a fresh temporary project; never modify the source checkout, release, normal user:// profile, or game progress.

Non-Tarot dependencies are explicit minimal stubs in stubs/: Characters, NetCoop, Pet, GoldNugget, Weather, GameGraphics, chick camp checkpoint migration, surface optics, and honey pickup serialization. This permits actual native SaveGame file write/read and developer-code policy to execute without building the entire world. The test driver supplies 5 real production ownership slots and lightweight Main/seat objects to exercise policy; it is not a full multiplayer-world simulation.

Checks: all five own wallets, defensive read copies, sorted/deduplicated keys, authentic ID -1, nonexistent 16 and bounds rejection, native JSON serialization/restoration, malformed and legacy data, primary offline opt-in, private code activation/toggle, online/guest/remote/leaving rejection, slot reuse isolation, and no cheat keys persisted or awarded. Exit 0 only on success; expected result as of the implementation is 70/70. The .gdignore prevents production Godot imports from treating the test project's stubs as runtime global classes.

The added chain checks cover the exact Game/SaveGame entry point: #1 found at the mansion, activation by normal Medusa, matching Honey Bog spur, ephemeral fight defeats, first seal and #2 award, per-seat save/reload, and idempotent boss-pot entitlements. No world/NPC/portal or combat victory callbacks are wired; the helper is a scaffold awaiting that work. Pot quantities and reward claims are intentionally absent. #2 entrance and later keys are not invented.

## Separate concept battle trial
The same scope also runs `test_battle.gd`: expected result 69/69. Proposed Moldfang and Serpent patterns, local collision identity/zero health checks, distinct defeat/seal, authoritative progression delegation, generation invalidation on reset, and no duplicate or unearned reward. No world placement or live boss behavior is wired; no gameplay balancing approval claimed. All existing 70/70 chain tests still pass.

Follow-up: encounter fixture now matches actual Main.Player wrapper shape (slot, pet, remote, leaving; Main.is_playing), Pet type and swapped actor identity. Scope 69/69 concept battle/authority; prior 70/70 chain tests unchanged. Dormant, no new caller.
