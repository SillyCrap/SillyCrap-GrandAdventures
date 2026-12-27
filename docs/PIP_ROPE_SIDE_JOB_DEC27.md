# Ordinary side job — Pip’s shadow skipping

**One gold**, repeatable. The named native rat child Pip offers a
short skipping challenge alongside his own existing Lantern Town
rope. The other two real children, Squeak and Nib, continue holding
and turning the actual rope, and Pip continues his ordinary small
hops. A full-size playable animal should NOT crowd the child-sized
rope or require the children to move out of the way. Stand on the
open square side of the rope’s midpoint, jump on Pip’s sparkle, and
land in the same place three times. Report back to Pip for one gold.
The offer uses the same private wiggling exclamation and randomized
window as the other side quests; accepted-only private journal,
ten active-minute timeout and repeat cooldown remain standard.
No extra visible objective pointer, except the optional existing
consumable map-fragment guide to the real Pip.

## Native placement and motion

The quest validates the exact ordinary named rat kids, actual
existing JumpRope parent, genuine named end holders with their
unchanged turning roles, Pip’s original jumping role, real movement,
and rope turn geometry. It checks a full-body first-jump column,
actual floor normals, symmetric footprint support and surface height
against native collision on the nearby plaza. No generated character,
new rope, collision volume, forced player movement, separate quest
NPC or fake hitbox is created. The authored current site surveys
the open plaza lane at approximately (4, .047188, 5.15), outside
the original rope midpoint (4, ~.058, 7.4). The helper computes
this from the actual rope endpoints and native floor at runtime;
it does not use this measured Y as a hard-coded teleport height.
The other side did not pass the scoped native footprint check, so
the journal directs the player toward the open square side.

A cue originates only in the actual rope's rotating phase
(radians .4π–.7π) and only for the grounded accepted player on
that surveyed spot. The real Pet's first ground-jump flag and rising
body velocity, at least .18 m actual height above the surveyed
landing level, and same-pocket grounded landing are all required.
A subsequent second boost, free flight, shove, substantial
displacement, missing resident rope/NPC, pause or timeout clears an
unfinished attempt. Standing during the cue or jumping offbeat pays
nothing. The finished skips alone persist in the existing seat
claim; no stale timing credit is serialized. The physical cue uses
the existing local sparkle and host-authoritative, seat-private LAN
cue RPC. Normal child actions, NPC motion, mesh, rig, animations,
story and all other quest payouts stay untouched.

## Scoped QA

Run tests/pip_rope_side_job_lan_qa.sh godot in an existing native
Godot 4.8 imported project. The test builds actual native Lantern
terrain, square/street paving, the authored bridge/market yard,
the three authentic original rat child definitions and actual
JumpRope held by their real native bodies. Placement initialization
uses the real authored actor homes and surveyed player lane. The
player then jumps from physical grounded controls, lands and
interacts normally. The local Stiffles and a real authenticated
ENet Larry guest each use the actual gameplay input path and native
Pet movement. It checks the original rope and Pip's native hopping
are still active, real floor support and complete first-jump column,
no offbeat/standing/early credit, actual three timed takeoffs/landings,
save/resume, cutscene cancellation, wrong seat, explicit paid map
fragment, authentic private guest cue and accepted/completed journal,
sole wallet reward, and replay rejection. The short challenge uses
the real actor/collision assets and host-authoritative mechanics;
full assembled world, streamed crowd traversal and rendered Android/
Windows/Steam Deck device playtests are not claimed.

No asset, original source model, voice, rig, ordinary motion or
Tarot/capture encounter is changed, and no build or release.

Final exact native result: **78/78** (32/32 authenticated ENet
host, 12/12 real guest, 34/34 local Stiffles), clean process exit
with no warnings/errors. Three genuine Stiffles timed jumps reached
about .709 m, three genuine Larry guest jumps reached .920–1.366 m,
all landed on the surveyed native square. A real offbeat Stiffles
jump reached .710 m and gave no credit. The guest received a fresh
private cue for each credited jump via native ENet. Local fixture
also exercised an actual repeat after the ordinary cooldown,
new zero score and 600 active seconds, no paused-owner time loss,
and actual quest expiry with no second reward. Previous native
local quests remain verified: Moo Shu 20/20, Ralph/Belton 21/21,
Walter/Casey 10/10. Scheduler contract 33/33 (same ambient-audio
cleanup warnings as previously observed on the short standalone
scheduler test; all gameplay and local regressions clean).
