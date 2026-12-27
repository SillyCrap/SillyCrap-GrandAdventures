# Queen's honey: checkpoint Boxing Bear encounters

Owner instruction (Dec 27): physically discover a new checkpoint, the normal
Boxing Bear jumps in and challenges the party. Victory earns one of the
Queen's stolen honey pots. Collect **all** finite ordinary pots and all
checkpoint victory pots to unlock Grand Bee-Lantis. No additional random or
replenishing pot spawns. Gold, not honey, purchases cosmetics and other goods.

- The checkpoint catalogue derives from existing live legacy/SITES registry,
  excluding the three retired shared-location aliases. It has 56 genuine IDs,
  not one per seat or save spawn. Ordinary finite pot catalogue is 29
  (24 original + 5 validated new fixed locations), 85 total campaign receipts.
  Neither catalogue has a required Bee-Lantis interior location.
- Only an actual controlled player physically crossing a canonical **kettle**
  checkpoint can propose a fight. Recent sustained movement, seat registration
  and network ownership exclude load, death respawn, teleport, passenger
  transitions and guest puppets. A newly proposed kettle does **not** change
  the saved checkpoint or ignite. Exactly one unresolved campaign-wide kettle
  locks subsequent unearned kettles; earned kettles remain usable. Only local
  victory commits the proposed kettle for physically proposing participants
  still near it. Return pads remain per-seat; victory receipts are shared.
- If the Bear actually kills an involved hero, the native Pet death/respawn
  pipeline returns that hero to their still-unmodified prior saved kettle.
  A surviving nearby teammate keeps the same active fight. Once all nearby
  participants are gone after a Bear-caused death, the normal authentic Bear
  follows the defeated seat to that **real previous kettle** (safe connected
  shoulder if cramped), resets to full HP, and fights for the same original
  unresolved pot. The original ID and retry seat survive save/restore.
  Victory at the retry arena grants the original pot but does not teleport
  or save anyone at a faraway kettle. Actually revisit the cleared kettle
  to establish it with no repeat fight. Ordinary retreat without a Bear death
  preserves the proposal; physically re-enter that specific kettle to retry.
- Borrows the normal The Bear NPC and actual model/animations, never Belton or
  Tarot #8. The original summit honey-fed champion challenge and ending remain
  independent. Ordinary random snow route encounters and safe-town withdrawal
  rules unchanged. Checkpoint fight is the authored special combat exception.
  Supported landing leap, telegraphed paw strike (3 landed hits can defeat an
  individual player), genuine movement/attack response and five qualifying hero
  hits. No damage while descending. Previous spot and sleep state restored
  between retry arenas, after retreat or victory. Existing jar art celebrates the shared receipt;
  no duplicate wallet pickup.
- Most fights land beside the fire; constrained Chasm Bell Tower and Former
  Club Lookout queue a nearby fight on the real connected bank/ramp shoulder.
  Concise cue, no persistent marker. Actor only arrives when a participant
  approaches adjacent supported area. Native ray/capsule validation rejects
  insufficient headroom, ledges and unsafe support; no credit on failure.
- Finite ordinary pots only credit on authorized player pickup, not breakage,
  theft, lost item, emergency untagged honey blobs or mere presence. A Thief Cat
  that reaches den before chase is won recovers the same authored ID at its
  recorded safe origin. No new pot/extra credit. Ordinary receipt list and
  checkpoint victory list are separate durable save fields; wallet counters
  are not used to decide gate access.
- Old saves without the new receipt list cannot distinguish previously collected
  pots from stolen/lost ones and are **not compatible with the new all-pot
  gate**. Start a fresh adventure for this mechanic; do not infer credit from
  old honey_left, wallet totals or summit completion.
- LAN host owns physical encounter/reward decisions. Guests receive validated
  collected ordinary/checkpoint IDs and gate state through existing reliable
  Story world packet. Host-confirmed ordinary collection removes matching
  guest pot; transient loose drop and exact combat effects across physical
  network devices still need separate playtesting. Independent developer
  sandbox gate cheat unchanged.

Native QA and limits are recorded in the handoff/checklist when final combined
fixture completes. Full-world native checks are not real-device playtesting or
end-to-end playthrough of all 56 fights.

## Native evidence (Godot 4.8, isolated headless real Main)

- 54 normal checkpoint leap clearances passed using actual assembled world
  ground and collision. The two compact sites passed stricter connected
  alternative shoulder checks: Former Club Lookout ramp foot (96.261,
  51.984, -371.289), Chasm Bell Tower bank (-1.920, 8.440, -100.000).
- Real East Terraces walking trigger, actual authentic ordinary Bear landed.
  Withdrawal granted no receipt; direct teleport into checkpoint did not
  activate; actual re-entry retried. Earlier QA demonstrated five actual NPC
  hit callbacks, one exact receipt, partial collections kept gate closed and
  all initially catalogued receipts unlocked it.
- Exact added west-bend pot smash yielded an authored HoneyDrop, no credit
  while broken alone, then actual pickup callback recorded the same ID.
  Duplicate and unknown IDs rejected. Native final combined fixture used
  the finite agent's exact catalogue/level/pot/drop scripts and cat fix.

Two-process authenticated ENet loopback retake passed 41/41 (host 21, guest 20) with the latest kettle lock rule and final 85-ID catalogue:
real remote directional input traversed actual Campfire area with native Pet,
normal Bear landed and the same actor was projected to guest; five actual
remote X edges processed by the native input and Powers path hit the real
director, exactly one durable shared receipt, no local guest award; first kettle remained unsaved/unlit until victory, a second actual physical kettle entry was blocked while unresolved, then local victory established the original kettle; partial
gate closed, all 85 final authoritative IDs and open-gate bool projected. This is a
compact actual native actor/transport fixture, not two full mountain builds
or a physical-device LAN playtest.

Scope limits: native support/headroom surveys are not full gameplay traversal
of all 56 fights. Transient guest loose-drop and combat-effect presentation,
physical gate animation on guest, physical mobile and other device playback
remain separate playtests.


The first live full-Main census found one previously uncounted **existing**
authored pot (not a new spawn), pot:stump_home at (-273.8341,-27.15374,-20.77787),
created by world/stump_home.gd. It is required along with the other 23 original
pots and five new authored pots: 29 ordinary + 56 checkpoint = 85. The live
city gate origin is (-194.94,-50.16,-236.68); the Queen cave's interior
checkpoint is in front of the sealed arch before the gated ascent, and no
required pot is behind the gate. Earlier 84-ID fixture tests must not be
mistaken for the final 85-ID catalogue. The owner's subsequent kettle rule
also supersedes the earlier immediate checkpoint advancement behavior.


## Latest owner-rule native verification

The final actual Main post-start test verified all 29 ordinary authored pot
IDs and all 56 actual kettle IDs exactly against their canonical registries.
Every required location was outside the gated ascent and behind-arch exclusion.
Actual physical walk into East Terraces proposed a Bear battle but retained
the prior saved kettle and left the new kettle unlit. A physical walk into a
different kettle was blocked, and actual re-entry restarted the original
proposal. Three genuine Bear paw strikes lethally defeated the hero via the
normal Pet.die pipeline. Actual Pet respawn admission and the normal authentic
Bear full-health retry at the previous kettle both passed. Saving while
retrying retained the original unresolved reward ID and defeated seat. Five
native attack callbacks won the original pot; the old saved kettle stayed
unchanged and no forward teleport happened. Only a subsequent actual physical
revisit established the cleared kettle, without another Bear fight. All 85
unique receipts then unlocked the gate.

The focused two-process ENet test independently verified the new local-victory
commit rule, actual remote second-kettle overlap without progress, and exact
85-ID projection. Physical-device LAN and multi-seat simultaneous defeat
presentation still require playtesting; solo actual native lethal retry
passed. The headless dummy renderer emitted one material-null warning during
the full-world test; the gameplay checks completed successfully.
