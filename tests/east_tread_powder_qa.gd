extends SceneTree
func _initialize() -> void: run.call_deferred()

func value_at(patch, at: Vector3) -> float:
	var px:Vector2=patch.atlas._px(at)
	return patch.atlas.image.get_pixelv(Vector2i(px.round())).r

func run() -> void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(1,0)
	for i in 12: await physics_frame
	var terraces=g.level.terraces
	var world_snow=g.level.snow_ground
	var flights:=0
	for i in range(1,terraces.stairs.size()):
		var stair:StaticBody3D=terraces.stairs[i]
		var patch=stair.get_node_or_null("ReactiveTreadSnow")
		if patch==null: quit(1); return
		var mid:=stair.to_global(Vector3(0,patch._rise*.51,patch._run*.51))
		var out:=stair.to_global(Vector3(1.05,patch._rise*.51,patch._run*.51))
		var wrong_floor:=out+Vector3.UP*1.2
		world_snow.stamp(wrong_floor,.19,.87,.32)
		world_snow.stamp(mid,.19,.87,.32)
		if value_at(patch,out)>.001 or value_at(patch,mid)>.001: quit(2); return
		var down:=PhysicsRayQueryParameters3D.create(out+Vector3.UP*.37,out-Vector3.UP*.44,1)
		var hit:=root.world_3d.direct_space_state.intersect_ray(down)
		if hit.is_empty() or hit.collider!=stair:
			print("No authored stair floor below print site: ",i,hit)
			quit(3)
			return
		var seat=g.player(1+i%2)
		seat.pet.global_position=hit.position
		seat.pet.call("_press",hit.position,.19,.87,.32)
		if value_at(patch,out)<.24 or value_at(patch,mid)>.001:
			print("Tread did not pick up footprint: ",i," shoulder ",value_at(patch,out)," center ",value_at(patch,mid))
			quit(4)
			return
		var mats:=0
		for child in stair.get_children():
			if child is MeshInstance3D and child.material_override!=null:
				if child.material_override.get_shader_parameter("terrace_powder_tracks")!=patch.atlas.texture: quit(5); return
				mats+=1
		if mats<3 or patch.atlas.image.get_width()*patch.atlas.image.get_height()>3000: quit(6); return
		flights+=1
	if flights!=4: quit(7); return
	print("EAST TREAD POWDER PASS: ",flights," real flights; both seats dispatch prints; center, wrong height, and original collision unchanged")
	g.queue_free()
	await process_frame
	quit()
