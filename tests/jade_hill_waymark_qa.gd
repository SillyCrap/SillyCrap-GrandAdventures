extends SceneTree
## Run the actual route installer with a deterministic stand-in heightfield.
## Test scope: marker construction, not terrain height/route navigation.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var terrain = load("res://scripts/terrain.gd").new()
	terrain.w=2; terrain.d=2
	terrain.heights=PackedFloat32Array([0.0,0.0,0.0,0.0])
	scene.add_child(terrain)
	var route = load("res://scripts/bee_route_signs.gd")
	var trail: Array = load("res://scripts/valley.gd").TRAIL
	route.install(scene,terrain,trail.slice(0,trail.size()-1)+[Vector3(-79.5,-43.2,-30.8)])
	var built := scene.get_node("JadeValleyBeeRoute")
	var signs := 0
	var marks := 0
	var removed := [Vector2(-23.7,-5.55),Vector2(-34.3,-5.12),Vector2(-51.1,-7.1),Vector2(-60.0,-16.8),Vector2(-67.0,-31.5)]
	var remaining := [Vector2(-150.9,-104.0),Vector2(-156.4,-118.6),Vector2(-173.6,-132.1)]
	for c in built.get_children():
		if c.get_children().any(func(n):return n is Label3D):
			signs += 1
		elif c is MeshInstance3D and c.name != &"FeatheredDryLoam":
			marks += 1
			var at := Vector2(c.position.x,c.position.z)
			for gone in removed:
				assert(at.distance_to(gone)>1.0)
			assert(remaining.any(func(p):return at.distance_to(p)<0.8))
	print("ROUTE_MARK_COUNT signs=",signs," marks=",marks)
	assert(signs==8)
	assert(marks==6)
	assert(built.has_node("FeatheredDryLoam"))
	assert(built.get_node("FeatheredDryLoam").mesh.get_surface_count()==1)
	print("JADE_HILL_WAYMARK_PASS 5 uphill ground arrows removed; 3 cave chevrons, all 8 signs and road retained.")
	scene.free()
	quit()
