extends RefCounted
## A real, distant mountain hamlet for the isolated title theatre. The
## original hero summit remains intact so the carved letters, creek and
## performer choreography keep their established heights and sightlines.
const LAND := preload("res://scripts/land/land_maker.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const SNOW := preload("res://scripts/snow/snow.gd")

static func build(parent: Node3D, summit_height: Callable) -> Node3D:
	var scenery := Node3D.new()
	scenery.name = "TitleMountainHamlet"
	parent.add_child(scenery)
	# A separate range behind the logo stage, made by the shared land tool.
	# Its foreground is deliberately well below the title letters and creek.
	var land = LAND.plan({
		"form": "pillars", "seed": 2807, "size": Vector2(110, 74),
		"at": Vector2(3, -71), "high": 41.0, "step": 2.0,
		"edge": 9.0, "place": "snowfield", "mist": 0.12,
		"mend": func(_p: Vector2, y: float) -> float: return y - 19.0,
		"scatter": {"pine": {"share": 0.55}, "crag": {"share": 0.45},
			"boulder": {"share": 0.25}, "spire": {"share": 0.25},
			"leaning pine": {"share": 0.30}, "grass": false,
			"winter grass": false, "flowers": false, "plumes": false,
			"fern": false, "reeds": false, "stones": false, "cobbles": false,
			"pebbles": false, "icicles": false, "cornice": false, "drift": false},
		"with": [
			{"add": "flat", "at": Vector2(-17, -49), "size": Vector2(10, 8), "turn": -0.24, "level": -5.0},
			{"add": "flat", "at": Vector2(20, -51), "size": Vector2(12, 10), "turn": 0.31, "level": -5.0},
		]
	})
	var range_node: Node3D = land.build()
	range_node.name = "ErodedTitleRange"
	scenery.add_child(range_node)
	# Separate recognizable silhouettes, grounded on the level yards made above.
	# Native maker supplies tiled eaves, woodwork, warm windows and snow.
	var shelter := MAKER.make({"style": "teahouse", "seed": 93,
		"place": "snowfield", "shape": "plain", "bays": 3, "deep": 2,
		"bay": 2.1, "storeys": 2, "walk_in": false, "lit": 0.8,
		"tiles": "green", "garden": 0.0, "trade": "honey", "name": "Honey Rest"})
	shelter.name = "DistantHoneyRest"
	shelter.position = Vector3(-17, land.height(-17, -49) + 0.02, -49)
	shelter.rotation.y = -0.24
	scenery.add_child(shelter)
	var pagoda := MAKER.make({"style": "pagoda", "seed": 45,
		"place": "snowfield", "shape": "plain", "storeys": 3, "sides": 8,
		"bays": 3, "deep": 3, "bay": 1.8, "high": 2.7,
		"walk_in": false, "lit": 0.65, "tiles": "grey", "garden": 0.0})
	pagoda.name = "DistantSnowPagoda"
	pagoda.position = Vector3(20, land.height(20, -51) + 0.02, -51)
	pagoda.rotation.y = 0.31
	scenery.add_child(pagoda)
	# Real snow volumes in quiet corners; not over the carefully placed letters,
	# performers, existing single Jui-Jui shrub, creek or its moving ice.
	for p: Vector2 in [Vector2(-3.34, -1.75), Vector2(8.85, -0.85)]:
		var center_y: float = summit_height.call(p.x, p.y)
		var drift := SNOW.heap({"radius": 0.65, "high": 0.32,
			"at": Vector3(p.x, center_y, p.y),
			"on": func(x: float, z: float) -> float: return summit_height.call(p.x + x, p.y + z) - center_y - 0.015, "seed": 212 + int(p.x * 3.0)})
		drift.name = "LeewardSnowHeapWest" if p.x < 0.0 else "LeewardSnowHeapEast"
		scenery.add_child(drift)
	return scenery
