# Snow you can move

`Snow` (snow.gd) makes snow with some body to it. It's a grid of depths that behaves like snow: push it and it piles up ahead of you and to
the sides, stand it too steep and it slumps, land in it and it's thrown out. None of it's lost on the way.

```gdscript
add_child(Snow.bank({"size": Vector2(8, 2.2), "high": 0.7, "at": at, "yaw": 0.3}))      # along a wall or a road: plough through it
add_child(Snow.heap({"radius": 1.6, "high": 1.3, "at": at}))                            # deeper than about 0.75 m, so you can climb it
Snow.fall(any_node, where, 0.3)                                                         # 0.3 cubic metres comes down and lies where it lands
add_child(Snow.ball(at, 0.25, Vector3(3, 0, 0)))                                        # a snowball
```

| Option | What it does |
|---|---|
| `on` | `func(x, z)` giving how high the ground is under it. `Snow.on(level, at, yaw)` looks for itself |
| `lee` | 1 or -1: steeper on one side, the way wind leaves it |
| `regrow` | seconds to go back to how it was (240; 0 for never) |
| `melts` | seconds till it's sunk away (0 for never) |
| `seed` | same number, same shape |

**By itself.** Anybody in the groups `pet` or `folk` ploughs through and is slowed (`"snowed"` in their meta). Lumps fly when they run, scoot or
land. Snowballs grow as they roll over snow, leave a track, can be pushed, knock people over if they're big, and break on anything hard.

**Asking a heap for things.** `dig(where, radius, how_much_to_leave, going)`, `pour(where, volume)`, `burst(where, how)`, `depth(where)`, `top(where)`.

**Where it's used.** Snow that slides off a roof (scripts/buildings) and ploughed banks beside snowy roads (scripts/land/wayside.gd, `"banks"`).
Thin snow on the ground and its footprints are the land tool's (scripts/land/tread.gd).

Test: `godot --headless --path . --script res://tests/snow_heap_qa.gd`
