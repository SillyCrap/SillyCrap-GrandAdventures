# Honey and water

One tool, `Liquid` (liquid.gd), for any honey or water you want somewhere. It draws it, makes it move, and makes it notice people.

```gdscript
add_child(Liquid.pool({"kind": "honey", "radius": 2.4, "at": Vector3(3, 0, 1)}))   # a fat puddle on the ground
add_child(Liquid.pool({"kind": "water", "outline": points, "at": top}))            # filling a hollow you've made: "at" is the top of it
add_child(Liquid.drips([Vector3(0, 3, 0)], 0.0, "honey"))                          # from each point down to that height
add_child(Liquid.ooze(a, b, 1.2, Vector3.BACK, 0.0))                               # over the edge from a to b, in tongues up to 1.2 m, facing BACK, dripping to 0.0
add_child(Liquid.eaves([a, b, c, d, e], street_y, 4))                             # over the edge of a roof from a to b, and down the tiles from e by d and c; a house does this itself: "honey_eaves" (buildings/README.md)
add_child(Liquid.pour(Vector3(0, 3, 0), 0.4))                                      # a rope of honey, and the coils it lands in
add_child(Liquid.blob(0.2))                                                        # a wobbling lump
add_child(Liquid.spill([[Vector3(0, 0, 0), 0.4], [Vector3(1, 0, 0.3), 0.2]]))         # left lying on a floor: [where, how far across]. Only to look at, all in one draw
Liquid.puddle(parent, where, 0.7, 30.0)                                            # spilt: spreads, stays sticky for 30 s, soaks away
Liquid.splash(where, 0.6, "water")                                                 # something's gone in (0..1)
Liquid.under(at)                                                                   # what there is there: ["honey", how high its top is], or []
Liquid.fell_in(at, Liquid.under(at), 0.4, speed)                                   # something 0.4 m across went in there, that fast
```

| `pool` option | what it does |
|---|---|
| `kind` | `"honey"` or `"water"` |
| `radius` or `outline` | round (and a bit lumpy: `ragged`), or your own shape in x, z |
| `deep` | how high honey stands up off the ground |
| `filled` | honey that fills something, level with `at`, with no fat edge |
| `seed` | same number, same shape |

**What it does by itself.** Anybody in the groups `pet` or `folk` who walks into a pool is slowed (honey more than water), leaves dents or rings,
pulls strings of honey up with their feet, and splashes if they jump in. Drips leave a mark where they land.

**A splash of honey** (`honey_splash.gd`) is a fat sheet that comes up all round, pulls out into fingers with lumps on the ends, hangs there, topples and folds
back in; lumps fly off on threads and make small splashes of their own. How hard it was sets how big and how slow. Runners kick some up in front of their feet, and
whoever climbs out has it running off them for a few seconds. The shapes are worked out in `shaders/honey_crown.gdshader` and `honey_fling.gdshader`, so it's one draw
each and nothing at all while there isn't one. Put loose things (a `RigidBody3D`) in the group `falls_in`, with the meta `size`, and they go in with a splash and
get stuck; `Bits` do so by themselves. Something that bursts in mid-air: `Liquid.splash(where, 1.0, "honey", true)`.

**Lily pads** (`lily_pads.gd`): pads, curled ones, parasol leaves, lotus and buds, floating on whatever level you say.

```gdscript
add_child(preload("res://scripts/liquid/lily_pads.gd").new().build({"level": -32.35, "patches": [[Vector2(4, 2), 3.0, 14]], "big": [Vector2(0, 0)], "free": room}))
```

A patch is [middle, how far, how many]. `free` is your own `func(q: Vector2) -> float`: metres of open water round there, so none end up on the bank. The small ones get out of the way
of anyone in `pet` or `wader` and drift home; `gust(from, how hard)` pushes the lot. The big ones carry somebody: they dip, play a note that climbs as you hop from one to the next, and
go under after about 2.5 seconds. Put them 3.2 to 4 m apart. All the small ones of a sort are one draw.

**Honey that's running.** `Liquid.run(points, wide, out)` lays a stream of it down a wall along any points you give, `Liquid.hang(at, long, fat)` is an icicle of it with a bead on the end,
`Liquid.pour(from, to, fat)` a rope of it that folds up where it lands: on the ground, or on the head of whoever's under it. It sways, stretches after them and lets go (`honey_rope.gd`). A mesh of your own (UV: metres across and down; COLOR.a: how thick) looks the same with `Liquid.running(fat)` (one that lies along something instead of hanging: `running(fat, light, speed, 0.0)`, or the far end of it sinks out of its trough), and
`Liquid.feet(node, places)` has rings coming off it where it goes in. The comb it runs out of is `shaders/honeycomb.gdshader`: UV in metres, and every cell has an inside.
`Liquid.smeared(pet, secs)` covers somebody in it without their having been in.

**Honey or water that's made some other way** (a river, the bog):

- `Liquid.sea(node, func(at): return ["honey", how_high_its_top_is] if it_is_there else [])` makes it notice people.
- `#include "res://shaders/liquid_rings.gdshaderinc"` in its shader, use `ripples(world.xz)` (water) or `dents(world.xz)` (honey), each giving
  height and slope, and call `Liquid.tell(its_material)` once. High Lake, the river spring, the swamp puddles, the land tool's rivers and the
  honey bog do this.

**How it looks real.** `shaders/liquid_light.gdshaderinc` does the light: what's behind is seen through it, bent and coloured by how far the light had to
come (`through`), and what's in front is mirrored on it by following a ray across the screen (`mirrored`). `shaders/honey_light.gdshaderinc` is honey on top of that: gold where
it's thin, red amber where it's deep, wet and shiny. Every honey shader calls its `honey()`, so all of it is the same honey. The ripples, the light they throw on the bottom
and the foam come out of a simulation: `python3 tools/liquid/paint_liquid.py` (`ice` after it for the ice alone). Ice of any sort is lit by `shaders/ice_light.gdshaderinc`. Ice you can't see through says `#define SOLID` before including it, or it's drawn after the water in front of it, over it. A mesh of your own for `running_water.gdshader` needs COLOR, UV and UV2 as the
top of that file says, and `Liquid.fill_in(material)` for its textures.

**Look at it in both renderers.** A PC draws with Forward+, a phone with Compatibility, and they don't treat colour the same way. Something that looks fine in one
can look like paint in the other. With no graphics card, `apt-get install mesa-vulkan-drivers` and `--rendering-method forward_plus --rendering-driver vulkan`
draws what a PC would.

Test: `godot --headless --path . --script res://tests/liquid_qa.gd`
