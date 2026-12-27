# Three-hit injury reaction — original SillyPad paper dolls

Latest owner direction: first accepted damaging hit briefly spins original
**full-body 2D Stiffles and Larry** over the actual injured hero. Second hit
shows Stiffles alone. Third hit removes the reaction immediately and uses the
real existing death/ragdoll path. No permanent health icon. Only an accepted
damage event re-triggers the animation. The short orbit runs 2.65 seconds,
then a small amber honey-pop with fading/scaling dolls over the final .35
seconds. It disappears completely while the logical injury can remain.

## Native presentation

- The exact original SillyPad 12 modular WebPs from title/loading art are
  used directly, with the original authored positions, pivots and layer order
  from title_menu_mascot.gd. No new placeholder head art, composited or
  substituted 3D character render.
- Each full-body doll has six independently articulated parts. Damped springs
  make the original head, legs, tail, scarf and bell lag the orbit and the
  injured hero's actual movement/turning. Stiffles' bell is attached to the
  moving original head joint. Light whole-doll wobble preserves the art.
- The camera-facing quads are real world-space sprites, depth tested, bounded
  distance, no shadow, no HUD or collider; each split-screen camera resolves
  its own billboard view. At most 12 lightweight quads plus one tiny
  four-droplet MultiMesh used only for the brief ending pop. Only active
  effects exist; original textures are lazily cached. No extra subviewport,
  physical rigidbody or persistent updater. Parent model visibility/stream
  lease inherited. Seat badge briefly shifts up instead of overlapping art.
- Temporary giant scale compensates sprite world size. Death, actual respawn,
  fainting, dormant roster, attempt recovery/exit and actor cleanup remove
  the appropriate effect. Character swaps transfer source state and only
  remaining active lifetime to that player's replacement body; no new replay.

## Authoritative API and actual contacts

Pet.set_injury_health(remaining:int, source:StringName): accepted damage hooks
send 2 (both), 1 (Stiffles) or 0 (lethal/clear; actual Pet.die remains the real
ragdoll owner). Pet.clear_injury_health(source) / get_injury_health(source:StringName)
allow each encounter to recover independently (uninjured default 3).
Existing HP rules are not replaced with a visual timer; simultaneous active
sources cannot erase the other's remaining logical state. Townfolk accepted
health hooks use source &townfolk. Actual normal Bear accepted strikes, ordinary
snow enemy contacts and the opening ambush inheriting the same native
SnowEnemyEncounters path, and live Moldfang contact have narrow hooks.
Bear damage is keyed by real seat and recovery/swap state, not body identity.

The host sends a bounded [monotonic serial, visible doll count, remaining
time] in actor snapshot field 14, after existing gold/ferry fields. The guest
cannot issue damage or reward from this visual. Old or duplicate event serials
cannot restart or prolong an ended reaction. A late join sees only the
remaining time if the host is still playing that event; ordinary guests and
streamed guests discard stale/hidden presentation. Guest visual data is
separate from existing actual death/pose packet; death immediately wins.

## Native verification

- Script load and shader resource native compile passed.
- Native original-art and lifecycle QA 15/15: all 12 actual WebP textures,
  distinct six-piece dolls; measured independent springs across multiple
  frames (Stiffles front/back legs 0.116/0.139 radians, head 0.150, bell
  0.092; Larry legs 0.128/0.136, head 0.184, scarf 0.137); tiny pop then
  exact expiry, logical HP persists, second event only Stiffles; independent
  seats/seat swap/recovery; old/idle event serial rejection, death clearing.
- Real authenticated ENet native Bear path 27/27 (host15, guest12): actual
  remote directional contact, actual three Bear paw strikes, two original
  dolls then one then real ragdoll; host and guest expiry/no repeat on idle
  snapshots and unaffected other seat.
- Ordinary/opening native accepted contact QA 7/7: first/second feedback, duplicate-hit denial, ordinary reset and opening abort cleanup.
- Actual live Moldfang native battle QA 15/15, genuine accepted attack events
  produce two and one dolls, third causes real death/card drop, actual
  checkpoint respawn clears injury source.

Native tests exercise the actual source material/shader resource and real
gameplay hooks. No physical-device graphics/FPS, rendered camera-quality or
Steam Deck/Android performance claim; the headless dummy driver does not
establish real GPU shader rendering or final camera composition.


## Exact current source rebase

Verified all nine base blobs against main 082e9d0226f5607b4b74e1cae3bba6238f04a7d0.
Pet base is 294fe6dbd8d0d3a5f457aa80e770ea6839502aaf; the merged blob
0b6f07009f5011df3dbaf62c106dba42a4c20d14 differs in exactly the four original
injury-only hunks. Astra's Carl-contact and stride/gait changes remain
byte-for-byte intact outside these hunks. The isolated native fixture uses
the exact latest Carl jump helper 712102909ca16d480d571d274737aeb5bd4f2983
for compilation compatibility; no Astra asset/animation/helper is changed
by the injury patch. Injury tests exercise actual Stiffles/Cheeks/Larry
actors, not a Carl rig review (the local historic Carl binary is not current).
