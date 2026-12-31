# Dedicated combat phase 2: native goat/llama strikes and recovery buffering

Original Godot rigs, no replacement models or changes to Astra animation
libraries. Offline Godot authoring tool `tools/rig/author_combat_hero_strikes.gd`
uses the exact imported original Stiffles/Larry Skeleton3D neutral pose,
measured two-segment leg lengths and the original knee pole. Three support
hooves remain physically planted while the selected hoof lifts, extends and
settles. The 19-track derivative libraries are separate under
`animations/combat/`; Stiffles front hoof jab (FR, .52 s, measured .25863 m
native extension), Larry rear mule kick (BR, .66 s, .29275 m extension).
At author sample times the max support-hoof deviation was <.000039 m.
Both start/end at the original neutral pose and restore every touched limb.

Controls: hold Dodge/RB and tap X (or press together) **in an admitted
fight**. No camera aim or directional lock is necessary; the current native
body heading determines the actual front/rear strike. The standard
headbutt/charge, scoot/flight, normal jump, powers and original dodge remain
outside combat. Host-only real encounter membership or an accepted incoming
player contact admits the chord; no context from a camera visualization.
The sweep uses the actual live weighted hoof bone world position and
bounded inter-tick samples, ordinary collision and line-of-sight, original
host enemy acceptance, one gesture epoch and deduplicated contact IDs. No
teleport, auto target or extra damage immunity. Larry may hold Dodge and
tap X during his original sidestep to buffer the kick until recovery.
A new late recovery buffer for existing character attacks/dodges accepts
one explicit edge, respects the original cooldown, keeps the old strike's
hit/recovery windows, clears on blocked/invalid context or leaving the fight.
It cannot manufacture repeated attacks or queue a stationary species special.

LAN protocol 23 adds held Dodge to the existing authenticated 30Hz input
packet (neutral/default false and modal input clears). Original edge counters,
authority, per-seat source, hit epochs and physical rig presentation remain.
Same-build peers only; the previously published 0.5.7 hotfix is unmodified.

Native tests:
- `tests/combat_hero_strikes_qa.gd`: 28/28 actual source, original imports,
  real control inputs, actual snow director accepts exactly one native
  Stiffles and Larry hoof impact each; exploration chord does not invoke
  combat, recovery returns, Larry held Dodge chord transitions after actual
  sidestep, Belton's existing late attack/dodge link, no repeat, context exit.
- `tests/soft_combat_camera_lan_qa.gd`: protocol23 actual two ENet processes
  37/37 host and 31/31 guest, exit0; the separate guest X edge plus held Dodge
  reached the actual authoritative host body; existing member-only soft
  camera and victim-private contact, injury, residence, rejoin and clear passed.
- Existing roster native test 1419/1419 verifies original movement, animations and
  species contacts; no original asset replacement.
Scope is native engine/real model rigs and LAN contacts, not yet a graphical
full-world replay or physical-device build. Additional unique alternate
strikes and richer defensive animations can expand this system without
replacing the existing roster.
