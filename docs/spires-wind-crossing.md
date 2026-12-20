# Spires Wind Launch (west market > central lookout only)
The first west market → center lookout crossing is installed on main. No changes to the original rope bridges, save format or room interiors.

Walk west gallery, use the two gold posts and jump **forward** on the marked
lip. The directional wind gives that character about two seconds of existing glide
steering at 17 m/s. Pull back to cancel. The receiver is a separate short ledge
on the center bank, not an invisible surface. The plunge uses ordinary fall
physics and that local seat's checkpoint. Walter's stock flutter and Larry's
normal glide are untouched away from the marked lip.

Both banks have explicit fixed Marker3D anchors:
- WaltersPenguinTown/WestHoneyMarket/WindLaunchPoint
- WaltersPenguinTown/WalterFlightLookout/WindLandingPoint

These are clean endpoints for later background penguins, cameras and route
wayfinding, not gameplay teleports. This patch covers neither honeyfalls nor
the upper covered bridge nor the east gorge or any town-palette overhaul.

Native full-Main regression: Stiffles and Larry each steered from the marked west lip to the physical landing. Larry then deliberately missed, hit solid ground around y57 and recovered only his local checkpoint. Stiffles stayed in the town. The original rope geometry did not change; its separate end-to-end walk remains an open check. The scoped screenshots replay the logged route poses and are not footage.
