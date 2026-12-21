# Golden Honey Chasm: secret minecart routes

The usual Jadeite descent and Exchange express lines retain their stable
cart IDs. The two new wagons are appended after them. The old four normal
travel teleports are replaced by real rail rides with open boarding ends.
The Survey room, Super Slug island, saves and fall recovery stay in place.

| Route | Connection | Track distance |
|---|---|---:|
| Survey Branch | Cliffworks lower walkway ↔ the Old Survey Walk entrance | 1,251.1 m |
| Chasm Branch | Mount Gloom ore wharf ↔ the rear Golden Honey Chasm catwalk | 1,134.6 m |

At each painted boarding sign, hop into the stopped cart. The two wagons
dispatch separately. The Mount Gloom track passes over the existing ore
trestle; a short ramp joins the existing wharf walking level to the
loading platform. There are no parallel walking lanes along the routes.
The designated board crossings and open stations are not cave cuts that
remove the outer terrain wholesale.

## Native checks

- `tests/jade_secret_platform_qa.gd` walks the two public approaches and
  both room approaches onto their actual platforms, without a jump.
- `tests/jade_secret_rail_qa.gd` uses two local players on separate wagons.
  Each hops aboard, travels both ways, and dismounts onto a grounded
  platform. Existing shuttles remain present and no approach teleports them.
- `tests/ring_island_qa.gd` verifies the ring spur, occupied timer, local
  save/reload and playable Super Slug sequence.

Run with a disposable Godot profile. These are desktop Godot checks, not
Windows or Android export, device frame rates, or LAN verification.
