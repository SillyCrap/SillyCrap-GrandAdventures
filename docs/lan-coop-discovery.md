# Nearby Games and LAN hosting

Open **Online Co-op** at the title to host a new or existing save. For an
adventure already in progress, use **Pause → Network Play → Host**. The
host and joiner should run the same build on the same home network.
A shared Wi-Fi name alone does not guarantee that devices can see each
other: guest Wi-Fi and some routers isolate clients. This is not public
matchmaking or a relay between different networks.

If the list stays empty, check that the host shows **Hosting**, then
type the host's local address in **Host IP address**. The game uses
UDP 47810 for ENet. Nearby Games uses UDP 47811 (discovery queries) and
47812 (passive announcements). No firewall rules are changed by the game.

Discovery replies go to each client's own ephemeral UDP port; clients
no longer reserve the host's discovery port. The network poll keeps
running in pause menus. After a host opens a game, the host world also
keeps running behind the menu, while that player's controls stay blocked.
Hosts keep issuing legacy announcements on the old discovery port.

- `godot --headless --script res://tests/lan_discovery_socket_qa.gd`:
  real UDP request/reply and passive announcement, including while paused.
- `sh tests/title_online_coop_qa.sh`: two game processes, real menu,
  named host save, cancel a pending manual join, discover and click the
  game in Nearby Games, host menu remains open, and guest save isolated.
- Not yet verified on two separate devices or on Android hardware. The
  existing snapshot is still large enough for ENet to warn about UDP
  fragmentation; packet-loss tuning is separate from listing and joining.

Once a guest joins, a small colored corner roster shows the online herd and
which seat is yours. The badge is hidden before anyone joins or when the
session ends. It never takes focus from a controller or a touch button.
The ordinary title-screen two-process test covers both players' badges;
`tests/online_presence_qa.gd` also checks the five-slot overflow and hide/reset.
