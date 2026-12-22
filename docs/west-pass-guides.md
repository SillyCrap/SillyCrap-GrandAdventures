# West Pass: continuous road and lantern guideposts

The public route now follows the real southern market alley, turns through
the western hillside, and uses the central bay of Jade Valley's ceremonial
gate. The initial live walk exposed the former road running into the solid
Market Lodge; the first reroute also exposed a collision with the existing
honey counter. The next route reached Jade Valley but met the inner gate
column, then Captain Hu's patrol in the middle of the entrance lane. Returning
uphill exposed the rotated tavern back corner; the final alley curves to
the clear side of that wall without moving the building. The
lodge, stall, gate collision, terrain silhouette, and guard identity remain.
Captain Hu's existing walking routine now follows the inner shoulder
instead of the narrow centerline.

- Narrow graded transition at the plaza edge; swept dynamic snow on the
  actual westbound alley, not the former inaccessible line.
- Twelve timber and stone guideposts with Chinese-style hanging lanterns,
  two directional signs, and a silly goats/llamas notice.
  Directional labels read from the correct approach. Only selected lanterns
  get real local lights. No blocking arm above the route.
- Three re-seated original scanned verge boulders use the actual low source
  vertices, original UVs and LODs, and matching solid trimesh collision.
- Existing five-seat turnout checkpoint and Medusa branch retained.

## Reproducible QA

`tests/west_pass_main_qa.gd -- --sample` loads actual Main in the mobile
budget, samples 66 native collision-floor waypoints, and walks each of
Stiffles and Larry from the original plaza to the inside of the Jade gate
and back. The only initial staging is the approach start; thereafter no
jump, teleport or respawn is allowed. Compared with the baseline heightfield,
27 height vertices change (maximum 1.222 m), all inside the narrow grade mask.
The full native run passed both heroes in both directions (262 waypoint
visits), with West Pass discovery through actual walking and the original
five-seat turnout fire present. The separate 14-waypoint alley-only run
also passed both heroes in both directions.

`tests/west_pass_guide_qa.gd` uses the sampled production terrain,
actual guide and rock builders, and checks 144 marker-footing points plus
798 rock-contact vertices. Twelve markers, minimum centerline clearance
3.882 m; three rocks, minimum outer clearance 3.275 m; maximum positive
footing or rock gap 0.000 m.

`tests/west_pass_art_views.gd` uses the sampled production terrain,
the real guide/rock/survey-perch builders and optional original market
geometry for local Compatibility-render views. This is a scoped visual
review, not a full gameplay camera, device performance claim or final
concept grade. Cliff relief, full vegetation, scenic skyline and local
population still need a broader art pass.
