# Summit Camp pedestrian waystation

The original Cloud Dock → Summit Camp ferry was replaced by the four-stop
passenger circuit (Cloud Island → West Switchback → Mount Gloom → Bear East).
Summit Camp is still accessible on foot and still leads to the upper mountain;
it is not a current passenger dock. This distinction is now visible in the
world, not just in the checklist.

A small Chinese-style sheltered route board sits beside the retired landing,
without moving the public tread or checkpoint. It points north to Lantern
Pass and south to Ice Canyon and makes clear no ferry stops here. Grounded
stone post shoes, timber joinery, a snow-capped tiled roof, swinging real
paper lantern, honey jar and abandoned luggage give the former arrival
spot some identity. The penguins have claimed most of the lost property.
A tiny swept apron uses the existing deformable snow atlas.

During the scoped render the first placement intersected a nearby snowy
tree's branches; the final station was moved 1.45 m inward, clear of that
tree and still off the public center route. No tree or route was removed.
Four native floor rays confirm the stone feet are planted on the slab.

## Verification

- `tests/summit_camp_foot_qa.gd -- --sample --waystation`: actual assembled
  Main with mobile-budget settings; 48 native sampled ground points from
  the old landing (4, 13, -171) through camp, the north opening and up to
  the first switchback (14, 18, -232), then return. Both local heroes,
  no jump or respawn; Summit Camp map pin and five checkpoint seats.
- Baseline and station runs use actual player control and collision,
  not player teleportation between waypoints.
- `tests/summit_waystation_views.gd`: localized native Compatibility
  viewport using the actual terrain sample, production camp slab,
  authored trees/flags and production waystation. Not a full-map
  or hardware performance capture.

No passenger routes, saddle points, boarding triggers, other landmarks
or save positions changed; the already-tested four-stop circuit remains
as authored. Broader mountain relief and sky, fuller camp population,
and hardware verification remain open.
