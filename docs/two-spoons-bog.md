# Two Spoons Ice Cream: Honey Bog approach

The first station is on the existing side yard on the Jade Valley approach to Honey Bog, at `(-162,-31.15,-40)`. Walk off the existing trail onto its short stone spur. The main boardwalk is untouched. There is a solid shop shell, separate lit approach sign, owner's wagon, parked draft animal, scenic station attendant, and torn “Where is Karlson” notice behind the shop.

This is the Bog-side location only. The distinct snowy outpost has its own patrol crew and snow-yard activity, not another 2 Spoons storefront. The original named Officer Brock/Moo Shu town routine remains intact. The Bog counter's unnamed local officer now accepts one gold for honey milk; their ridiculous bribe arrest places only the paying player on the existing wagon for two seconds, then returns them safely to their original walking spot. The draft animal receives a visible milk pail; other players retain control. A no-gold interaction refuses payment. A public sign marks the side spur from the nearby trail. The 2 Spoons map pin becomes discoverable only upon grounded arrival.

Validation: `godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/two_spoons_qa.gd` mounts through normal `MountainLevel` assembly, checks model and lit poster imports, a shop wall ray, trail separation/no snowy skit, and walks Stiffles and Larry out and back without jumping in the desktop Godot fixture. Android/Windows end-user performance not verified.

`tests/police_counter_service_fixture_qa.gd` verifies the new timed service
with two local-seat fixtures: a refused no-gold request, one-gold purchase,
exact two-second confinement, release, other-seat independence and safe
cancel upon losing control. No named copies or extra station were placed.
`tests/police_stations_main_qa.gd` passed both actual local players walking
from the original Bog approach trail to the counter and back without jumping,
paying one gold and triggering the two-second cart release with independent
other-seat control; it also confirmed grounded discovery of the station pin.
Physical devices and LAN remain open.
