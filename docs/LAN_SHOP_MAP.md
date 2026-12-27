# LAN map fragments, markets and optional compass

A remote player's genuine controlled host Pet uses B at a real counter, as
before. No purchase RPC. All merchandise now validates a registered visible
keeper, controlled living numbered seat, non-puppet host Pet, proximity and
play state before spending. Fresh B selects the eligible pressed player instead
of the closest idle player; one edge cannot be spent at multiple counters.
Host stock ledger still reserves synchronously, protects the map merchants,
uses the original prices, and owns the deterministic theft/restock clock.
Legacy unmetered treats remain unmetered; the inventory stock card describes
nearby **metered** vendors, not invented stock for every old role.

The guest receives an independent changed-only reliable private map projection
(up to 5 Hz; host's own guest table selects recipient). It contains that seat's
fragment count, chosen accepted/paid quest, active selectable quest IDs, the
one selected target position if available, shared plot scrap mask and collected
travel papers, and at most eight nearby metered counter rows. Each row is
bounded and validated on receipt. Host never receives a claimed seat, money,
stock, reward, objective coordinate, or inventory from guest. The only new
guest request is an authenticated, ascending request serial plus quest ID
(or empty to put it away); the host validates seat, controlled live Pet, actual
accepted quest, currently reachable authored target and one available credit.
One paid selection can be reattached without paying twice. A guest's local
menu uses local view slot 1 but ownership on the host remains its assigned
numbered seat. Guest projections are not written to any local save or real quest
stocks. Existing host save fields keep seat-numbered credits and paid selection.

There is no automatic compass on acceptance or purchase, no route/HUD overlay,
and no free map use. From Inventory, explicitly spend one usable fragment to
select an active objective; the physical compass on the guest's own local avatar
points toward the host-authored target. Put away without refund. No marker for
that remote owner is constructed on host; absence, teardown and reconnect
discard the guest visual, while the host's paid selection remains tracked
until genuine quest completion or explicit put away. Nearby shop inventory card
appears in the existing inventory, not a HUD, and reads the nearest real counter's
price, quantity and stockout cause/timer. Guest merchant speech is still the
host's actual existing NPC speech path.

## Scope and native QA

Godot 4.8, two actual ENet processes using production NetCoop, actual author
market plan Ren and Mugsy, imported Npc/Pet, physical B input through host
Pet/Powers/Npc service, real Game wallet/statistics, Story and QuestCompass:
`sh tests/lan_shop_map_qa.sh godot`

Host 20/20, guest 17/17, both exit 0 with no script errors. Two legitimate
players compete for Ren's last map, only guest is charged 2g; repeat press and
last-item double charge blocked; no story discovery or unsolicited compass.
Explicit guest paid selection consumes only its own credit, real needle dot
product >.98 to authority coordinate, no host ghost marker, no guest save
mutation; serial replay ignored, voluntary put away no refund. Ordinary Mugsy
cocoa purchase charges 1g only; Thief Cat stockout denies sale, shows 180s and
restocks from actual host clock; remote guest sees both. The isolated fixture
does not construct the complete mountain or run the full PauseMenu visual
layout; its chooser uses the same QuestCompass calls, and the real UI scripts
also compile. Previous host-only full-world shop/save and map/save tests are
not rerun here; physical map and market device playtest still desirable.

The three new network methods and a single snapshot cadence hook are independent
of general side-job and police wire; merge adjacent NetCoop and PauseMenu hunks
rather than replace those files if other work is already applied. Protocol
version is left unchanged for the same-build integration candidate.
