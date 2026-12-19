extends SceneTree


func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.disable_3d = true
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene = game
	for k in 4: await physics_frame
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("render_scale",100)
	saves.set_setting("material_quality",1)
	saves.set_setting("shadow_quality",0)
	game.call("start",0)
	game.call("apply_graphics_settings")
	var level: Node3D = game.get("level")
	var g = level.get("terrain")
	var space := level.get_world_3d().direct_space_state
	var trail := [Vector2(-139,-34),Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154,-47),Vector2(-159,-50)]
	for site in [Vector2(-157,-36),Vector2(-158,-39),Vector2(-159,-42),Vector2(-162,-40),Vector2(-163,-44),Vector2(-142,-29),Vector2(-153,-26)]:
		var lo := INF
		var hi := -INF
		var bad := 0
		for x in [-2.6,-1.3,0.0,1.3,2.6]:
			for z in [-1.7,0.0,1.7,2.8]:
				var p: Vector2 = site+Vector2(z,-x)
				var y: float = g.ground_y(p.x,p.y)
				lo = minf(lo,y)
				hi = maxf(hi,y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+5,p.y),Vector3(p.x,y-3,p.y),1))
				if hit.is_empty() or absf(hit.position.y-y)>0.45: bad+=1
		var clearance := INF
		for i in trail.size()-1:
			for n in 31:
				var p: Vector2 = trail[i].lerp(trail[i+1],n/30.0)-site
				var local := Vector2(-p.y,p.x)
				clearance = minf(clearance, local.distance_to(local.clamp(Vector2(-3.65,-2.06),Vector2(3.56,3.06))))
		print("CANDIDATE ",site," MIN_MAX ", lo, " ",hi," OBSTRUCTIONS ",bad," TRAIL ", clearance)
	quit()
