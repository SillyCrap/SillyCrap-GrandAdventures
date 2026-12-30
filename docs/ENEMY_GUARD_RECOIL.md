# Ordinary enemy guard recoil · Dec 30

Pom-Eye and General Pom-Kai (ordinary snow enemies only, not Tarot variants) now have an explicit successful-block presentation phase. An accepted block drives a fast recoil, a smaller settling overshoot, and a return to the authored idle during the existing 0.52-second punishable recovery. Pom-Eye's paws, head, ears and whiskers react; the General's free gauntlet, fingers, head and jaw react while the staff arm stays untouched. An expired or interrupted guard does not generate the block pulse. The effect is an additive visual layer; no health, collision, movement, legal attack windows, loot, or AI changes, and no new geometry or animation clips.

The host sends the new phase through the already-existing presentation field in the ordinary enemy snapshot. This keeps the packet's structure unchanged, but a same-build live LAN test is still needed; a guest may see the recoil phase slightly later than the host. Do not treat the phase as an authoritative hit or new invulnerability window.

## Scoped native evidence

Godot 4.8 headless `-s tests/enemy_guard_recoil_qa.gd`: 84/84 checks. The test reconstructs the authored glTF joint hierarchy/rest transforms (Pom-Eye 23 joints, General 67), calls the real production modifier and FX at 30/60/120 update rates, and checks the distinct successful-contact pose versus an expired guard, bounded art, no root/feet/staff chain change, complete pose recovery, one pulse, idle and defeat cancellation, and unmodified body transform and velocity. This is not a skinned mesh/animation-clip import, a full SnowEnemy collision/AI test, a rendered preview, a live LAN test or a physical Android/Windows/Deck test. No world or release change.

Before merging, run the existing ordinary encounter/footwork/guard and ENet regressions with the complete imported project, check the two actual skinned rigs during a real block and counter, and verify the host/guest cue in combat. The change is isolated from the playable dynamic-motion work.
