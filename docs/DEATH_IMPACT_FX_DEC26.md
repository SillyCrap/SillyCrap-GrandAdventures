# Hard lethal cartoon death impacts — Dec 26

Owner direction: if a hard hit kills a player, splat into honey, smoke,
bubbles or a jadeite lightning spark. The separately implemented physical
camera-contact option can claim the pending hard death presentation only
if its actual camera-contact guard succeeds before the world splat.

## Runtime contract

- Hard death does not replace ordinary deaths or damage. Only a real
  accepted, committed heavy General staff sweep (force >=1.0) or a
  true extreme solid-world fatal landing (drop >=22m and downward impact
  speed >=34m/s) opts into a world transformation. Nonlethal attacks,
  ordinary fatal landings, medium Pom-Eye roll/scratch, pit/void fallback,
  harmless stuns and manual checkpoint returns retain their prior behavior.
- Hard directional death has a genuine bounded launch of approximately
  5m/s rather than a camera-space trick. It starts normal fully articulated
  death physics. After >=.36s visible limp, at actual central rigid-body
  contact or already solved hard floor impact, choose the one-shot. A
  .78s bounded fallback applies if the real lethal strike leaves the
  body hanging/falling off a ledge. The camera may claim the undisplayed
  pending transformation; late or duplicate claims cannot double the gag.
- Host chooses one palette from region and character: true mine/bores/gloom
  override to jadeite; honey bog/cave/region override to honey; Larry,
  Walter and Cheeks bubbles; Casey, Alf, Ralph, Gomez smoke; Belton and
  Granny Ram jadeite; other heroes honey. No gameplay rewards, objects,
  score or damage change.
- Hide the original model exactly at transformation, release every corpse
  physics body immediately, and present the local effect at the real
  impact point. Honey pools conform to a real static surface normal; a
  midair burst has droplets but no floating puddle. The ordinary 1.45s
  guarded checkpoint lifecycle remains. All cosmetic effect nodes expire
  after at most 1.12s; there are no added gameplay bodies or emitters.
- Existing ordered player state carries host-selected effect identity,
  actual origin, direction, seed and floor normal. Guest draws only its
  authoritative current serial once. Repeated/late/alternative-kind
  packets cannot duplicate it or resurrect a recovered corpse. Ordinary
  death pose packing is unchanged. FX is cosmetic and deterministic from
  the same seed; no new client gameplay RPC. 
- Four distinct visual finishes: 22 glossy amber WaterFx-material globs
  with viscous ballistic settle, irregular expanding puddle/ripple;
  16 soft layered rolling smoke wisps with individual alpha/tint;
  15 genuine Bubble World iridescent film bubbles that wobble/rise and
  pop into small staggered rings; local branching jadeite mint/white
  dimensional-ink lightning plus 20 moving crystal sparks and one
  shadowless tiny flash (energy fades by .22s). Each effect uses small
  batched meshes, depth-tested graphics and existing positional Foley
  (no global thunder, weather, overlay or lengthy simulation).
- Original source character rigs, materials, animation and body hitboxes
  preserved; no attack health/force changes. The optional private screen
  impact is implemented separately and shares the validated pre-splat
  claim API.

## Validation

Native Godot 4.8 scope, actual production Pet and ordinary encounter
actors on controlled physical floor, not full rendered mountain/hardware.

- Final 51/51: real General staff hit on Stiffles (honey), Ralph (smoke),
  Walter (bubbles), Belton (jadeite); normal nonfatal heavy hit remains
  ordinary knockdown. Actual 18m fatal solid floor landing keeps full
  ragdoll; actual 26m hard impact transforms. Verified minimum limp
  window, actual local FX, body hidden, physics freed, no repeat damage
  or transformation, same checkpoint, effect cleanup. All four analytic
  batches' submitted native transforms move; headless dummy renderer
  cannot read GPU buffer/shader output, so this checks exact values
  fed to MultiMesh, material/mesh structure, bounded local jade light,
  ground-slope alignment and no midair puddle.
- Real ENet hard lethal staff 13/13 host +14/14 guest: remote original
  Larry final staff hit first shows full articulated corpse, then same
  authoritative bubble gag once; guest creates no physics and cannot
  duplicate/change/restart the visual, only requesting seat returns.
- Ordinary medium roll existing ENet death regression 11/11 host +
  11/11 guest still passes (ordinary full-body death, no splat required).
- Native source tests do not substitute for a rendered quality/hardware/
  full-world playtest. Attempted local dummy Xorg display for a visual
  preview, but the environment could not establish a local X server
  socket, so no rendered screenshot/video claimed.
