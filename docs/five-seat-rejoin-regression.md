# Five-seat resident LAN save/rejoin regression

Baseline main: `b80fac57e1e2afc2519067daa52039b5f8cd1b1b`. Main
preimage `c5e0319c6cf8b8b38d1be48efc057ec7aa33d08d`.
The actual resident LAN host's numbered `Main.join` previously excluded
every remote device from its saved-seat checkpoint restore condition.
A returning seat therefore retained wallet and quest progress but woke near
the host, rather than its own durable kettle/checkpoint.

The minimal correction lets a previously established numbered resident
LAN seat follow the same checkpoint restoration condition as a local seat.
First-time joins still seed normally and join near the host. The existing
streamed remote checkpoint admission and private dungeon safety overrides
are unchanged. No transport protocol changes or gameplay/world changes.

## Native test evidence

The scoped test uses two real local Godot 4.8 processes, production
`NetCoop` authentication and transport, actual authoritative
`Main.join`/disconnect/leave and finalizer, five imported Pet instances,
production Game state and SaveGame disk serialization. The host occupies
four local seats (1,3,4,5); one actual ENet guest occupies P2. Title reload,
large world, cameras and local leave animation are scoped out. Progression
seed values are controlled fixture inputs to the real state methods, not
claims that the quests were physically completed.

Baseline reproduced the actual P2 post-rejoin position (9.5, .7, 13.5) while
the restored pad was (56.5, .5, -21.55): host 22/23, guest 12/12. Baseline
fixture omitted the unrelated compass/bubble setup and printed fixture
errors; final fixture initializes those actual subsystems and expands
guest private progression and local seat reuse checks.

Final candidate `72c396e7806b000456d6b3315de3d0c8d5b74e13`:
**host 26/26, guest 14/14, both exit 0, no script/engine errors or warnings**.
Both actual and required spawn exactly (56.5, .5, -21.55). Five distinct
wallets, berries and Doc quest state, Marty investigation rows, Tarot,
wardrobe and checkpoints survived save with all seats present, real guest
disconnect, save with seat absent, Game reset and actual disk reload.
Mapped guest input and stale-input timeout worked, old authenticated peer
was removed, the returning peer was independently authenticated, local
seat 3's real departure finalizer/rejoin returned to its own saved pad,
duplicate occupied/out-of-range seats were rejected, guest received only
its own private projections and could not save the host's adventure.

Run on an imported project (shared default ENet port must be available):
```sh
sh tests/five_seat_rejoin_qa.sh godot
```

The scope does **not** certify five independent network devices, a complete
world/title cold restart, actual save UI, stream package admission,
controller hardware, Android/Windows/Deck installation, or physical quest
completion. Those remain separate acceptance checks. No release performed.

Native logs: [host](qa/five_seat_rejoin_host.log),
[guest](qa/five_seat_rejoin_guest.log).
