# Dedicated combat phase 1 — native soft framing and contact provenance

Owner boundary: combat awareness should turn the player's own view towards
nearby actual threats without forced lock-on. Move away, look manually, change
character, pause, or leave the encounter normally. This change does not change
enemy damage, hit windows, enemy spawn/retreat or character physics.

- Camera interest is per local PetCamera, bounded acquisition 10m and release
  13m, vertical layer/distance, line-of-sight, persistent target with hysteresis.
  Manual looking/touch hold, rear/lateral input, transport, cutscenes and menu
  win. No body-facing or movement-vector automation; ordinary camera recenter
  remains untouched outside assist. Checks are periodic not a per-frame world
  scan.
- Actual ordinary/opening snow director and dungeon combat group membership
  authorize interest. Local active Moldfang uses its existing player and
  authority guard. The separate Bear correction carries its own read-only
  checkpoint combat helper; the ordinary phase does not require it.
- Accepted actual PvP attack contacts (Stiffles charge/butt, Larry scoot,
  scripted character attacks, glove/force only when attributed to a real seated
  Pet) record the exact attacker for a short private presentation lease.
  Ordinary environmental knocks and passive bumps never manufacture this
  receipt. Camera rebases discard older events.
- LAN protocol 22 deliberately rejects mixed builds. Authenticated ordinary
  snow snapshots carry each recipient's actual seat membership (not proximity
  alone); stale/removed/dead actors stop framing. Reliable incoming PvP event
  is addressed to the actual victim's peer, monotonically sequenced and
  resolves only an existing exact puppet. No extra guest authority or client
  damage requests.

### Native evidence
- `tests/soft_combat_camera_qa.gd`: 27/27, actual five imported playable Pet
  and PetCamera instances, independent P1/P2/P5, uninvolved P3/P4,
  actual integrated camera yaw, real obstruction, manual hold and retreat,
  accepted charge contact exact victim, stale guest visual and member revoke.
- `tests/soft_combat_camera_lan_qa.gd`: actual two ENet processes 37/37 host,
  31/31 guest, exit0 both. Real host membership revoke/re-enroll retains the
  exact same admitted visual actor; authenticated victim-private attacker
  event plus original remote hit/health/residency, lease/clear/rejoin, splat
  and retreat tests.
- Existing `camera_directional_input_qa.gd` 12/12 and
  `roster_moves_qa.gd` 1419/1419; original camera input and native character
  animations/contacts preserved.

Scope is isolated native scene/ENet tests, not full-world, Android hardware or
a newly packaged release. This is the first enabled layer; character-specific
new combat strikes and responsive chains come separately.
