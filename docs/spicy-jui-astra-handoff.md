# Spicy Jui Jui — Astra handoff (2026-12-29)

Owner reassigned this feature to Astra. This is read-only engineering evidence, **not an implementation or an approved recipe**. No runtime files or assets changed, and no new tests or release are requested by this handoff.

## Owner design

A character eats Spicy Jui Jui, its eyes water and redden, steam vents from its ears, and it gets a brief aim window before firing one seed from its mouth. The seed must actually be able to hit airborne as well as grounded enemies. Add it to random wild Jui Jui powers (immediate effect, never stored), and support a future Doc-converted stored/equipped kind; conversion costs ten stored ordinary berries, uses an approved earned dungeon tool, and consumes its converted charge on valid activation. No tool-to-Spicy mapping has been assigned by the owner. Ordinary berry collection remains separate.

## Native source survey

`spicy-jui-rig-sources.json` gives exact repository-relative GLB names and Git blob SHA-1s from the then-current 13-character clone. `spicy-jui-native-rig-survey.txt` is existing actual Godot 4.8 GLTFDocument native import output. It enumerates the first Skeleton3D's named face/head bones and world-rest coordinates; the AABBs are imported model bounds. Coordinates are before gameplay scale/turn, not universal mouth sockets or posed world points. Recompute from current animated bones, verify actual skin and facial geometry, and use per-hero offsets where applicable. Some characters have no explicit eye, jaw or ear bones. Super Slug has genuine `head`, `jaw`, `eye.L`, `eye.R` but no external ears; use side-head steam rather than inventing ears. Walter has a beak/jaw and no surveyed ears. Chef's latest jaw and tongue points differ from older cat sources. Do not place effects using a universal head-height guess or change the character's intentional anatomy.

## Integration seams / cautions

These snapshot blob hashes identify the inspected source. Recheck against current main before changing anything; Astra has ongoing independent rig work.

| File | Git blob SHA-1 |
| --- | --- |
| `scripts/jui_conversion_state.gd` | `d1f3175453e4ebe71a09107481df69989540e3ec` |
| `scripts/jui_conversion_runtime.gd` | `18f514059e9c2b1c314ddb6fac52163780ec6eb1` |
| `scripts/snow_enemy.gd` | `c91d515a636dc682e63f10677dbf4c77e46f9ca5` |
| `scripts/snow_enemy_encounters.gd` | `5d3fc4ab34e40995af01ce168ff928bbecdf5643` |
| `scripts/props/power_up.gd` | `9a2cffd320dae01c4d823d902a8726dbfcf3f861` |
| `scripts/jui_power_lan.gd` | `cc623f8536e6717ae80d06feb3707d00d3e5dc9e` |
| `scripts/pet.gd` | `88485834bc0d4cbfac230f78c7f5a5d5060263d1` |
| `scripts/powers.gd` | `86f0b435f367eaeab8916aca593db940deebfcd4` |

- Wild selection happens in `PowerUp._pick_kind`; consumption is `PowerUp.take`. Generic `Powers.KINDS`, grants, UI colors/titles and LAN wire acceptance assume the existing timed powers. Do not blindly add an aimed projectile kind to these shared dictionaries. Preflight the actual eligible owner and finite aim window before removing a fruit or spending a converted charge. Use a distinct effect lifecycle and avoid simultaneous powers; never convert a random wild fruit into an inventory charge.
- Actual aimed direction must be from the owning local camera/seat including pitch; derive physical muzzle origin from current posed head/jaw, not camera center. Require narrow swept collision along the seed's actual trajectory, physical obstruction and bounded lifetime/range. No aim magnet, area hit, false melee ram, arbitrary NPC damage or automatic flight cancellation. Existing SnowEnemyEncounters owns pack/seat membership, life and death; integrate a projectile-specific one-shot contact receipt so guard, hit feedback and genuine defeat still work. Dimension-beast or room-boss adapters require explicit actual actor support, not blanket calls to generic `get_hit`.
- LAN host must own damage and inventory. Current wire input does not establish authenticated vertical aiming for a guest; do not trust guest-supplied hit targets or pretend offline camera input proves network authority. Fail closed without losing a pickup/charge until a proper replicated aim, projectile and receipt path is available. Avoid creating unusable random powers in unsupported sessions. Aim effect/reticle belongs to its owning local viewport; remote actors must not hijack the active camera. Cancel promptly on death, actor swap, pause/cutscenes/ride or teardown.
- Preserve original rig/material geometry, reuse authentic face/chew and species reactions where suitable, use subtle brief tear/red-eye/steam effects and avoid permanent material changes. The native survey proves the listed bones and model bounds at the sampled hashes; it does **not** prove animation fitting, projectile gameplay, damage, LAN, device rendering or performance.
