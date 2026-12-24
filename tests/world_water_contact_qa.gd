extends SceneTree
## Drop the two real controlled heroes and a real rigid body through authored
## open water under Main. No injected splash calls for the live contact tests.
var game: Node
var contacts: Node3D
var passes := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ",note)
	if ok: passes+=1
	else: failures+=1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _samples(surface: MeshInstance3D, many := 240) -> Array[Vector3]:
	var points: Array[Vector3]=[]
	var arr:=surface.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var stride:=maxi(3,((indices.size() if not indices.is_empty() else verts.size())/many)*3)
	if not indices.is_empty():
		for i in range(0,indices.size()-2,stride):
			points.append(surface.to_global((verts[indices[i]]+verts[indices[i+1]]+verts[indices[i+2]])/3.))
	else:
		for i in range(0,verts.size()-2,stride):
			points.append(surface.to_global((verts[i]+verts[i+1]+verts[i+2])/3.))
	return points

func try_landing(actor, surface: MeshInstance3D, room := .32) -> bool:
	# Select room for the player's hull instead of dropping through adjacent
	# rocks, and never count a higher water surface over this one.
	var dry := Rect2(Vector2(-room,-room),Vector2(room,room)*2.0)
	var used := 0
	for point in _samples(surface,240 if room>.2 else 1500):       # (a stream's narrow, and full of stones: it takes more looking)
		var w:Dictionary=contacts._water(point,point.y-.09,point.y+.12)
		if w.is_empty() or w.mesh!=surface or contacts._blocked(w,point.y+1.65,RID()):
			continue
		if game.level.farm.is_ancestor_of(surface) and game.level.terrain.ground_y(point.x,point.z)>point.y: continue      # (the sheet runs on under the banks: that's not water you can jump into)
		var suitable := true
		for offset in [dry.position,dry.end,Vector2(dry.position.x,dry.end.y),Vector2(dry.end.x,dry.position.y)]:
			var q:=point+Vector3(offset.x,0,offset.y)
			var wet:Dictionary=contacts._water(q,q.y-.17,q.y+.19)
			if wet.is_empty() or wet.mesh!=surface or contacts._blocked(wet,q.y+1.60,RID()):
				suitable=false
				break
		if not suitable: continue
		used+=1
		actor.global_position=point+Vector3.UP*1.16
		actor.velocity=Vector3.ZERO
		actor.forced={"move":Vector3.ZERO}
		var before: int=contacts.impact_count
		for i in 28:
			await physics_frame
			if contacts.impact_count>before:
				print("LANDED ",actor.char_name,", ",surface.get_path(),", ",point)
				if contacts.last_surface==surface.name: return true
				break                                                             # (the lake runs on into the gorge: that was the other one. Another try)
		print("  tried ",point," and ",actor.char_name," is at ",actor.global_position,", ",actor.velocity)
		if used>=(8 if room>.2 else 24): break
	print("NO LANDING ",surface.get_path(),", tries ",used,", last actor at ",actor.global_position)
	return false

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	game.start(1)
	await frames(11)
	contacts=get_first_node_in_group("world_water_contact")
	check(is_instance_valid(contacts),"contact system attached to shipping level")
	if not is_instance_valid(contacts):
		quit(1)
		return
	var level: Node3D=game.level
	var farm: Array[MeshInstance3D]=[]                                       # (the lake, the gorge and the stream on the farm terraces: the land tool made them)
	for item: MeshInstance3D in contacts._surfaces:
		print("WATER ",item.get_path(),", triangles ",contacts._surfaces[item])
		if level.farm.is_ancestor_of(item) and item.name!=&"FlumeWater": farm.append(item)          # (the flume's a trough no wider than they are)
	check(farm.size()>=3,"the farm's lake, its gorge and its stream are registered (%d)"%farm.size())
	var jade: MeshInstance3D
	var drawn:=0
	for item: MeshInstance3D in contacts._surfaces:
		if not item.is_in_group("land_water"): drawn+=1
		elif item.name.begins_with("River") and level.get_node("Valley/JadeValley").is_ancestor_of(item): jade=item
	check(drawn>=6,"the authored surfaces, including the High Mountain lake and swamp puddles; ice and honey stay separate (%d)"%drawn)
	check(jade!=null,"and Jade Valley's river, which the land tool made")
	var optics: Script=load("res://scripts/surface_optics.gd")
	var glass: Array=optics._standard.map(func(ref: WeakRef): return ref.get_ref()).filter(func(mat): return mat!=null)
	optics.apply(true)
	check(not glass.is_empty() and glass.all(func(mat): return mat.refraction_enabled),"glass bends what's behind it when that's switched on (%d)"%glass.size())
	optics.apply(false)
	check(glass.all(func(mat): return not mat.refraction_enabled),"refraction off avoids reading the screen")
	var st=game.player(1).pet
	var la=game.player(2).pet
	la.forced={"move":Vector3.ZERO}
	st.forced={"move":Vector3.ZERO}
	for i in farm.size():
		check(await try_landing(st if i%2==0 else la,farm[i],.32 if farm[i].name==&"Lake" or farm[i].name==&"River" else .12),"an actual player lands in the farm's water: "+str(farm[i].name))
	st.global_position=Vector3(48.3,3.6,37.0)
	st.velocity=Vector3.ZERO
	st.forced={"move":Vector3.ZERO}
	await frames(8)
	var waded:=0
	st.forced={"move":Vector3(-.95,0,.24)}
	for i in 40:
		await physics_frame
		if st.has_meta(&"wading"): waded+=1                                     # (then its splashes are liquid.gd's, not footprints in snow)
	st.forced={"move":Vector3.ZERO}
	print("WET FOOT end=",st.global_position,", floor=",st.is_on_floor(),", stride=",st.step_dist,
		", sampled ",contacts._water(st.global_position,st.global_position.y-.045,st.global_position.y+.57))
	check(waded>20,"walking down the farm's stream you wade (%d of 40)"%waded)
	check(await try_landing(la,jade),"Larry wades into the river round Jade Valley")
	var down=load("res://scripts/world/farm_land.gd").land().rivers[0].line
	var on=load("res://scripts/world/lantern_land.gd").land().rivers[0].line
	check(down.y[0]-down.y[-1]>12.0 and absf(down.y[-1]-on.y[0])<.2 and down.at[-1].distance_to(on.at[0])<1.5,
		"the lake's water falls through the gorge into Lantern Town's river, at the height that starts at (%.2f, %.2f)"%[down.y[-1],on.y[0]])
	st.global_position=Vector3(33.8,1.2,30.0)
	st.velocity=Vector3.ZERO
	var splashed: int=contacts.contact_count
	await frames(60)
	print("RIVER at ",st.global_position,", water ",contacts._water(st.global_position,-3.0,1.0))
	check(contacts.contact_count>splashed,"Stiffles jumps into the river below Lantern Town")
	var dry_at:=Vector3(7.0,1.6,3.8)
	st.global_position=dry_at
	st.velocity=Vector3.ZERO
	var before: int=contacts.contact_count
	await frames(25)
	check(contacts.contact_count==before,"dry town snow landing creates no splash")
	check(not contacts.step(Vector3(-91.,-30.6,-57.5),Vector3.FORWARD,RID()),"no splash on the stone bridge above the water")
	# Use a real falling rigid body with the debris opt-in used by broken
	# boulders, pots and ice, not a scripted crossing callback.
	var debris:=RigidBody3D.new()
	debris.add_to_group("open_water_debris")
	debris.collision_layer=0
	debris.collision_mask=1
	var collider:=CollisionShape3D.new()
	var ball:=SphereShape3D.new()
	ball.radius=.08
	collider.shape=ball
	debris.add_child(collider)
	level.add_child(debris)
	debris.global_position=Vector3(-123.1,-31.6,-33.54)
	before=contacts.impact_count
	await frames(45)
	check(contacts.impact_count==before+1,"one real rigid-body drop makes one impact")
	debris.queue_free()
	var wet_point:=Vector3(-123.1,-33.44,-33.54)
	check(not contacts.crossing(wet_point+Vector3.UP*4.,wet_point,Vector3.DOWN*12.,RID()),"teleport-like displacement is ignored")
	print("WORLD WATER CONTACT ", "PASS" if failures==0 else "FAIL",": ",passes," passed, ",failures," failed")
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
