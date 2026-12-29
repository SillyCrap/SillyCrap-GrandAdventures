# Trail enemy difficulty & readable combat — Dec 26

## Owner direction
Ordinary trail encounters vary by route and actual elevation. General Pom-Kai
patrols should scale from one to three commanders; normal Pom-Eye enemies and
the existing chance of a peaceful visit remain. The scripted opening is
separate; towns, Stiffles/Larry's home and Bee-lantis remain protected.
Do not mix with Tarot/dimension creatures.

## Runtime contract
- The existing entry roll remains 35–70% depending on elevation, once per
  real boundary crossing. No new timer or guaranteed battle.
- Following a successful entry roll, one composition draw selects a maximum
  of one general in lowland/early east routes; up to two in West and Spires
  (ground y>=65); and up to three in upper-east, high ridge, manor and mine
  approaches (ground y>=125). Mid tier is 78% two generals / 22% one;
  high tier 48% three / 30% two / 22% one. Two Pom-Eyes normally accompany
  generals, with a one-eye compact alternative on narrow paths.
- A maximum of five actors per ordinary pack, never more than three generals.
  Actual snow/trail support, body and bystander clearance, escape/safe
  boundaries and fair starting distances remain required for each member.
  If a larger formation fails, try a compact or lower tier; never spawn a
  partial unsupported group. The authored single-eye camper shoulder and
  one-off story encounter keep their existing pack sizes.
- Same existing player-count HP scaling, camp and encounter ledger, retreat,
  host ownership and replication. No new RPC or guest-controlled spawn/damage.
- Attack windows are now per occupied seat, not per actor or global scene:
  one committed scratch, rolling lunge or staff swing can start at a time
  against that target; its existing follow-through plus 0.38 s breathing
  room lets the player escape/counterattack. Other enemies can still close
  in and attack different co-op seats. Admission uses the same host-seat
  ownership, physical occupancy, fresh remote input and enemy ACK rules;
  a returning seat cannot be subjected to a second overlap while an old
  committed animation remains in flight. Existing exact hitboxes, damage,
  attack timing, stun/buck and individual attack cooldowns are unchanged.

## Validation scope
- Native actual Pet inputs on isolated physical combat floors: Stiffles
  cleared 3/4/5 enemies (1/2/3 generals) in 2.38/2.58/4.62 simulated s,
  7/10/13 actual hits, no respawn, at most one concurrent attack against
  the solo player; highest pack cost one player health point. This is scripted
  native input, not a human difficulty benchmark.
- Actual baked collision survey: 16 previously certified original road
  windows each support a full tier composition; three upper-east shoulders
  fit two commanders and one eye, six top mountain windows fit three
  commanders and two eyes, mine turn fits three commanders and one eye.
  Native support only; not a full assembled-world, Android, Windows or
  Steam Deck playtest. Rechecks still happen when spawning, after authored
  decor and other actors are present.
- Old lower-route 3-member encounter behavior and LAN wire protocol preserved.
- For subsequent human balance passes, test escape routes and readability on
  the actual high roads with multiple players before adjusting difficulty.
- All 13 playable characters retained solo clearance of the lower 2-eye/1-general
  pack, each with seven actual accepted hits and zero respawns.
- Original real loopback ENet host/guest suite: 22/22 + 19/19. New five-actor
  real loopback host/guest suite: 25/25 + 21/21; three general and two eye
  visual admissions, independent co-op attack lanes, no same-seat overlap,
  guest cannot claim attack authority, replication, stable actors, clear,
  removal, reconnect and retreat verified.
- Baked road chance/retreat suite: 15/15; one missed entry remains peaceful,
  new entry permits a fresh roll, genuine incomplete retreat removes collision,
  sinks and frees every actor, no defeat award, seat health resets. Existing
  fixture reports cleanup resource warnings at exit, but gameplay checks pass.
