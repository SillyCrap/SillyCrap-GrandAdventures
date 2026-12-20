extends "res://tests/summit_ferry_qa.gd"
## godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/bog_wet_apron_qa.gd

func check(ok: bool, why: String) -> bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,9)
	game.join(2,10)
	for f in 9: await physics_frame
	var bog := game.find_child("HoneyBog",true,false)
	var active := 0
	for i in 6:
		var layer := bog.get_node("MarshShore%d" % (i+1)) as MeshInstance3D
		if layer.get_instance_shader_parameter("bog_wet_apron") > 0.0:
			active+=1
	if not check(active==1 and bog.has_node("AmberBasin1"),"Film pilot is not limited to exactly one existing shore layer"):
		return
	var shore := bog.get_node("MarshShore1") as MeshInstance3D
	var arr := shore.mesh.surface_get_arrays(0)
	var ps: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var basin := bog.get_node("AmberBasin1") as MeshInstance3D
	var wetted := 0
	var broad_min := Vector3.INF
	var broad_max := -Vector3.INF
	for i in ps.size():
		var v := ps[i]
		var uv := Vector2(v.x,v.z).normalized()
		var c := colors[i]
		var arc := smoothstep(.882,.974,uv.dot(Vector2(.86,.510294)))
		var fade := smoothstep(.15,.28,c.g)*(1.-smoothstep(.48,.79,c.g))
		var h := smoothstep(-.31,-.265,v.y)*(1.-smoothstep(.08,.43,v.y))
		if arc*fade*h*c.b <= .15:
			continue
		wetted+=1
		var p := shore.to_global(v)
		broad_min=broad_min.min(p)
		broad_max=broad_max.max(p)
		if not check(c.b > .98 and p.y-basin.global_position.y < .71,"A dry trail or high bank leaked into the film mask"):
			return
	if not check(wetted>12 and wetted<100 and shore.material_overlay==null,"Wet depth/shore mask lacks coverage or introduced an extra overlay"):
		print("WET VERT COUNT ",wetted," box ",broad_min," to ",broad_max)
		return
	print("BOG WET COVERAGE ",wetted," of ",ps.size()," vertices; edge AABB ",broad_min," to ",broad_max)
	var p2: CharacterBody3D = game.player(2).pet
	place(p2,Vector3(-171,-30.10,-114))
	for f in 9: await physics_frame
	if not await walk(p2,Vector2(-172,-121),"Bog P2 walkway near wet-only apron"):
		quit(2)
		return
	var water := basin.material_override as ShaderMaterial
	if not check(water != shore.material_override,"Water and sediment accidentally share a finish"):
		return
	print("BOG WET APRON PASS: six unchanged shore surfaces, one clipped edit, nearby supported, distinct honey material")
	game.queue_free()
	await process_frame
	quit()
