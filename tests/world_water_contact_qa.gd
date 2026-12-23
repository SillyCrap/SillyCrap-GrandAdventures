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

func _samples(surface: MeshInstance3D) -> Array[Vector3]:
	var points: Array[Vector3]=[]
	var arr:=surface.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var stride:=maxi(3,((indices.size() if not indices.is_empty() else verts.size())/240)*3)
	if not indices.is_empty():
		for i in range(0,indices.size()-2,stride):
			points.append(surface.to_global((verts[indices[i]]+verts[indices[i+1]]+verts[indices[i+2]])/3.))
	else:
		for i in range(0,verts.size()-2,stride):
			points.append(surface.to_global((verts[i]+verts[i+1]+verts[i+2])/3.))
	return points

func try_landing(actor, surface: MeshInstance3D) -> bool:
	# Select room for the player's hull instead of dropping through adjacent
	# rocks, and never count a higher water surface over this one.
	var dry := Rect2(Vector2(-.32,-.32),Vector2(.64,.64))
	var used := 0
	for point in _samples(surface):
		var w:Dictionary=contacts._water(point,point.y-.09,point.y+.12)
		if w.is_empty() or w.mesh!=surface or contacts._blocked(w,point.y+1.65,RID()):
			continue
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
				return contacts.last_surface==surface.name
		if used>=8: break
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
	var pools: Array[MeshInstance3D]=[]
	var sheets:=0
	for item: MeshInstance3D in contacts._surfaces:
		print("WATER ",item.get_path(),", triangles ",contacts._surfaces[item])
		if item.name==&"CascadeCatchpool": pools.append(item)
		elif item.get_parent()==level.terraces: sheets+=1
	check(pools.size()==4 and sheets==5,"all four catchpools and five spillways registered")
	var jade: MeshInstance3D
	var drawn:=0
	for item: MeshInstance3D in contacts._surfaces:
		if not item.is_in_group("land_water"): drawn+=1
		elif item.name.begins_with("River") and level.get_node("Valley/JadeValley").is_ancestor_of(item): jade=item
	check(drawn==23,"23 authored surfaces, including the High Mountain lake and swamp puddles; ice, honey and the sluice stay separate (%d)"%drawn)
	check(jade!=null,"and Jade Valley's river, which the land tool made")
	var optics: Script=load("res://scripts/surface_optics.gd")
	var tarn: MeshInstance3D=level.find_child("GlacierTarn",true,false)
	optics.apply(true)
	check(tarn.material_override.shader.code.contains("hint_screen_texture"),"Glacier lake supports optional refraction")
	optics.apply(false)
	check(not tarn.material_override.shader.code.contains("hint_screen_texture"),"refraction off avoids reading the screen")
	var st=game.player(1).pet
	var la=game.player(2).pet
	la.forced={"move":Vector3.ZERO}
	st.forced={"move":Vector3.ZERO}
	for i in pools.size():
		check(await try_landing(st if i%2==0 else la,pools[i]),"actual player touches East Terrace catchpool "+str(i+1))
	st.global_position=Vector3(46.83,3.010,32.28)
	st.velocity=Vector3.ZERO
	st.forced={"move":Vector3.ZERO}
	await frames(8)
	var foot_before: int=contacts.step_count
	st.step_dist=.36
	st.forced={"move":Vector3.BACK}
	for i in 25:
		await physics_frame
		if contacts.step_count>foot_before: break
	st.forced={"move":Vector3.ZERO}
	print("WET FOOT end=",st.global_position,", floor=",st.is_on_floor(),", stride=",st.step_dist,
		", sampled ",contacts._water(st.global_position,st.global_position.y-.045,st.global_position.y+.57))
	check(contacts.step_count>foot_before,"controlled walking through a terrace pool switches to splashes")
	var lower: MeshInstance3D=level.find_child("ChasmCatchpool",true,false)
	check(await try_landing(la,jade),"Larry wades into the river round Jade Valley")
	check(await try_landing(st,lower),"Stiffles enters Glacier catchpool")
	var source: Node3D = level.river.get_node("GlacierMeltwaterSource")
	var spring: MeshInstance3D=source.get_node("HeadSpringBasin")
	var start: Vector3=source.get_meta("upwell")
	var crest: Vector3=source.get_meta("crest")
	var toe: Vector3=source.get_meta("receiver")
	var join: Vector3=source.get_meta("river_join")
	check(absf(start.y-crest.y)<.003 and crest.y-toe.y>2.0 and toe.y>=join.y,
		"upwelling, crest, and waterfall feed the real river downhill")
	check(absf(join.y-level.river._levels[0]-.086)<.002,
		"new spring flow meets the original river head at its existing height")
	check(await try_landing(la,spring),"Larry enters the new spring pool")
	st.global_position=Vector3(33.8,1.2,30.0)
	st.velocity=Vector3.ZERO
	var splashed: int=contacts.contact_count
	await frames(60)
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
