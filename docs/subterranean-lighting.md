# Underground lighting

The viewing camera fades out outdoor sky fill and reflections when the
player goes underground. Caves retain a small diffuse bounce, and the
Jadeite Mine has a separate low floor so the rails still read in shadows.
Each split-screen camera owns its own transition; changing one view cannot
dim the surface player's world or the other viewport.

Completely buried static mine geometry uses the existing cave light layer
so it cannot receive direct sun. Surface doors, mixed surface/underground
meshes and moving minecarts keep their old layers. The Exchange's former
wide warm flood was reduced to a localized lantern bounce. Down in the
shaft the existing lanterns and five jade clusters light the rail in
pockets, with darker stretches between them.

`tests/subterranean_lighting_qa.gd` checks camera isolation, mine exit,
sky reflection cutoff, deep geometry masks and moving-platform exclusions.
`tests/subterranean_light_views.gd` renders the real shaft segment in an
isolated stage so matched lighting comparisons don't depend on the full
world. Does not certify handset lighting or every cavern route.
