# Hard dungeon guardians — shared visit-scoped native adapter

No campaign site activated. No ordinary snow enemy, Pet, encounter director,
Astra model/animation source, dungeon room, reward, recipe, save or checkpoint
code overwritten. The new adapter is an opt-in authenticated room coordinator
dependency. It instantiates the actual pre-existing SnowEnemy/PomEye scene and
existing native pursuit, emergence, roll/attack, stagger, dodge, native visual
phase, defeat and network row machinery. No Tarot, capture, or substitute
enemy model.

## Integration contract

The room coordinator owns host/local authority and the authenticated visit
ID. Initialize the adapter after the actual room instance is resident:

```gdscript
var guard = preload("res://scripts/dungeons/dungeon_enemy_encounter.gd").new()
room.add_child(guard)
var arenas = guard.reviewed_arenas(dungeon_id)
guard.begin_visit(visit_id,dungeon_id,is_local_or_host,room,admitted_seat_bodies,arenas,host_seat_ready,host_actor_seen)
```

Host callbacks must establish the same actual remote input readiness and
actor visibility as the overworld director, never guest-authored hits.
Seat membership is at most five authoritative controlled CharacterBody3D
actors. Do not treat arbitrary guest input or packet data as authority.
Track current seat body on character switch (update_seat), remove departing
seat (remove_seat), end_visit on outside exit/visit teardown. No new kettle.
The final scene pickup requires both genuine physical/puzzle completion and
guard.may_claim_reward() **before** calling receipt logic. This cannot
grant anything itself and no guest can call it successfully. Do not use a
visual host complete row as a reward.

Host snapshot() returns bounded ordinary enemy native rows and revision
for authenticated existing host transport. Guest apply_host_snapshot()
requires exact visit/revision, expected actor IDs and commander flags,
constructs actual native visual-only replicas (no AI/damage collision).
The adapter declares no RPC and never exposes damage/receipt admission
to the network. Transport must confirm sender is the current host and
appropriate current visit. No direct new guest messages may mutate health.

Call handle_fall(body) before a room's temporary puzzle hazard recovery
when recent legitimate combat shove may have caused a fall; a legitimate
fall invokes existing Pet.die, which preserves normal outside checkpoint
recovery. Do not mark a temporary interior recovery as a new checkpoint.
A guard doesn't start during entry grace (2s), outside authored arena,
on a protected moving route/lever/reward/exit, or when an occupant is
closer than 2.7m. Actual floor, four perimeter supports, capsule clearance,
body and line-of-sight checks precede movement/strike admission. Protected
path is a safe movement/attack exclusion, not an artificial wall.
A real visible committed attack is required for a bounded physical
gusted shove; no direct position edits, invulnerability stripping or
arbitrary forced escape through existing rails. Three-hit per-seat
health, 1.4s hit cooldown, per-seat attack window and recovery breath.
Ledges remain ordinary collision + gravity. Reward eligibility requires
all configured live guards actually defeated, not only an empty array.
An obstructed reviewed spawn remains visibly diagnostically blocked/retries,
never free-completes; player may exit/re-enter. No guard locks entrance.

## Profiles and native marker evidence

- Hall: two harder ordinary PomEyes on actual wide receiver island, outside
  center optics and reward/return route. Exact room-local bounds
  Rect2(-10.5,20,21,8), anchors (-8.4,0,21.1), (8.4,0,25.6),
  protected central Rect2(-2,20,4,8).
- Knives: one in first stable refuge and one at final temple side after
  actual timed course, never on blade/wind transit. Existing native site
  survey 52/52 supported capsule locations. 
- Cauldron: one harder guardian on each actual dry bell side island;
  no guard on initial entry deck or hot crossing. Independent 36/36
  native floor/capsule survey. Two stronger guardians, not three crowded
  bodies on cramped circular landings.
- Dragon: two in actual stable second court right side; no guard on moving
  raft, bridge, lever, reward/exit. Independent exact native anchors
  (3.35,0,15), (3.5,0,17.8), plus reserve candidate (3.8,0,16.3)
  tested 30/30 floor ray/perimeter and capsule checks.
- Weaver: one guardian at each of Jade Workshop, Maiden's Loom and
  Selvedge Gallery stable landings; no guard on moving bridges, first
  entry/return or shuttle altar. Independent 57 candidate floor survey.
  The sequential bridge puzzle and guardian pressure stay distinct.

All five local review markers are proposals for actual coordinator
integration, not campaign placement approvals. Full Main enters actual
Pet, streaming, menus, remote seats and real room interaction hooks
still must be tested before release.

## Exact native review scope, results

Godot 4.8 headless local Hall: **42/42** actual original Hall scene and
authentic current PomEye GLTF, all original buffers/image hashes verified,
unchanged SnowEnemy source. Native rig + attack/emergence/death clips,
actual pursue/telegraph, legitimate attack calls finite Pet.gusted
equations, collision solved body shove, one-hit debit, duplicate rejection,
actual Hall edge retained, recent combat-tagged physical probe fall
calls die once, other seat safe, rematch no old credit, authenticated
source take_ram life decrement/dedup, one surviving guard blocks,
both defeated permit combat-side receipt, guest no grant/spawn.
Probe CharacterBody3D uses exact starter bounding box, copied gusted
equations and callback recorder; **not full Pet rig/actual kettle respawn**.
Fall starts beyond actual existing Hall lip in test after legitimate
hit because Hall rails properly block shove through rails. No removed
rail or fake enemy toss claim.

Actual loopback two-process ENet review: **host6/6 guest9/9**. Real
host original enemy rows make real native animated visual replicas,
no collision, stale revision rejected, guest completion denied, no
guest reward; host still has actual living pack. This exercises adapter
packet contract, **not production NetCoop/Main**.

Fixture only: unexercised pre-existing power-contest and stomp helper
dependencies (Sfx/PowerUp/JuiGrove/Anime/Powers) are fixture-scoped
stubs that explicitly fail if the unreviewed branch is entered. No
fixture class or modified autoload belongs in project; .review files
document isolated reproduction only. The actual PomEye model and source
scripts remain unmodified. In complete project use real original globals.
No full production physical-Pet/LAN room coordinator, hardware or
campaign release claims.

Final combined detached native test used all five exact current main room
source blobs as of 1450d7bf:
- Hall fccfd675435f5d6697961f6d11238e743a10051c
- Knives 629d8b0666c9f00164d737684f8277520ddc2e38
- Cauldron ace391bc8cf12840c63bb4133cd3d6e04cec3e10
- Dragon 76f6eef1e118091e998f417610c700e76dda5ade
- Weaver 9ac822851e5d788232fc4b932106ada7837b8f95

**59/59** all-room exact native floor/capsule support, safe player
trigger location, no entry spawn, actual original source SnowEnemy
spawn and original attack rig at every configured anchor, live pack
keeps combat receipt blocked. These are real unchanged authored room
collision and source enemy models, not fabricated rooms.

A separate **8/8** Weaver exact real-edge test places the probe on
the actual first Jade Workshop ledge, after the actual guardian
emerges. Native source enemy pursues, visible attack commits, actual
attack callback applies the bounded physical gust, body crosses the
existing unguarded workshop lip under solved physics/gravity, and
combat fall invokes ordinary outside-checkpoint die callback exactly
once. No collision or guard rail removed; outside checkpoint identity
stays unchanged. Scoped protocol body still not an actual full Pet.
This supplements Hall's genuine guarded-edge behavior with a real
native unguarded-edge shove rather than a fabricated fall.
Final-script ENet rerun host6/6, guest9/9. No production scene or network
integration claim.
