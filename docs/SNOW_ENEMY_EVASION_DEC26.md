# Enemy evasions, attack pressure and counterplay

Owner request: increase ordinary snow enemy attacks and dodges. Keep the
previous location/elevation tiers, chance, retreat, three-hit player health,
crown stomp and host authority. No new player control or HP/damage inflation.

## Behavior
- Only authoritative real, eligible occupied Pet bodies can provoke an
  evasion. The enemy perceives actual facing, pawing windup, committed
  body-charge/headbutt/scoot/glide/slug bodycheck or Casey bottle pose,
  and moving approach direction, rather than reading input buttons or
  predicting an uncommitted attack. Out-of-range/sideways/up-high/passive
  proximity does not count. Remote actor ACK/fresh controls are required.
- Pom-Eye uses a short physically solved lateral hop, genuine run animation
  and existing snow puff. General Pom-Kai uses a grounded diagonal back/side
  step with native walk/coat/staff motion. The chosen direction is committed;
  it is not a homing flee. Terrain/support, bounds, checkpoint/town and
  collision clearance are checked along the entire path and at movement.
- One reaction per visible hero gesture, 2.7 s enemy-local cooldown, .55 s
  planted vulnerable recovery. At most one nearby enemy starts an evasion
  simultaneously. Actual touching rams and crown contacts still work;
  getting hit/stomped, defeat or retreat cancels the evasion. No immunity,
  no damage during dodge/recovery, no new gameplay RPC or health ledger.
- After emergence, attack anticipation starts a little sooner. Staff
  personal re-arm interval becomes 1.85s (was 3.20), scratch 1.45s
  (was 2.25), roll 1.40s (was 2.10), post-ram re-arm 1.10s (was 1.65).
  Existing impact timing, capsule/shaft hitboxes, attack speed/force,
  per-seat attack window and escape beat are unchanged. At medium distance
  the enemy may use a small flanking walk while another actor holds that
  target's attack lane. At close range it preserves a reachable opponent.
- Guest visuals use the existing 12-field actor pose/clip/transform;
  no guest evasion logic, physical collision or independent attack.

## Native validation and balance
- Real Pet input on physical combat floor: 21 focused checks verify
  passive approach gives no dodge, visible windup triggers actual lateral
  motion, a straight committed strike misses, a fresh normal attack can
  punish the relocated enemy, one reaction per gesture and no attack
  window while evading. Round moved 1.67m sideways with .117m actual lift;
  general 1.11m sideways and .95m backwards without lifting. No trail-edge
  bypass. Both use their actual native walk/run animation.
- Existing blind-rush difficulty benchmark demonstrated a meaningful
  challenge: lower selected trial increased 2.38s to 5.33s, mid/high blindly
  charging could die. With ordinary real movement/sprint lateral dodges
  on visible enemy windups, then deliberate normal contact, the same native
  Stiffles input driver cleared all tiers (7/10/13 hits) with no deaths.
  This is a scripted controller, not a human reaction-time benchmark.
- Real two-process ENet 9/9 host + 8/8 guest: guest normal action creates
  actual host Pet windup, host enemy moves physically, guest receives the
  running source clip and position; guest replica can't evade/collide and
  the same remote gesture cannot trigger a second evasion.
- Preserve lower patrol accessibility for every playable character; see
  final roster regression. Full-world/device/human playtest still needed.

Final native roster regression: all 13 playable heroes clear the lower
2-eye/1-general pack in 2.83–9.85 simulated seconds, all seven legitimate
hits per character, zero respawns. Larry/Carl/Walter lost one health;
all others stayed full. The revised tier QA uses ordinary directional
dodges when seeing windups: 7.38/4.08/4.13 seconds for 3/4/5 actors,
9/3/3 sidesteps, 7/10/13 accepted hits, no deaths, at most one concurrent
attack against the solo player. Existing crown-stomp regression: 70/70,
including all 13 playable bodies, solved top contacts, no false side
contacts, no invulnerability, network pose and retreat.
