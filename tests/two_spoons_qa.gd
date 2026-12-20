extends SceneTree
const MAP := [Vector2(-152.0,-41.5),Vector2(-154.1,-41.85),Vector2(-156.5,-41.54),Vector2(-158.15,-41.30),Vector2(-159.03,-41.03)]
var game: Node
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	while game.pause == null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 5: await physics_frame
	var level:Node3D=game.get("level")
	var stop := level.get_node_or_null("TwoSpoonsIceCream") as Node3D
	if stop == null:
		push_error("Bog-side Two Spoons did not mount in MountainLevel")
		quit(1)
		return
	for node in ["SuppliedHoneyGasStation","PatrolWagon/AuthoredHoneyPatrolWagon","TwoSpoonsPosterBoard/WarmPosterWash","TwoSpoonsPosterBoard/OriginalPosterArt","TornWhereIsKarlson","StationAttendant","PatrolWagon/WagonDraft","WalkableSideSpur"]:
		if not stop.has_node(node):
			push_error("Missing station piece "+node)
			quit(2)
			return
	if stop.find_child("Snowman",true,false) != null or stop.find_child("SnowPatrolLoop",true,false) != null:
		push_error("Snowy-village skit leaked into Honey Bog")
		quit(3)
		return
	var board := stop.get_node("TwoSpoonsPosterBoard") as Node3D
	var sign: Node3D = board.get_node("OriginalPosterArt")
	var art: Texture2D = sign.material_override.albedo_texture
	if art == null or art.get_width() < 800:
		push_error("Original Two Spoons artwork was not imported")
		quit(3)
		return
	if game.player(2) == null: game.join(2,101)
	for _i in 4: await physics_frame
	var wall := PhysicsRayQueryParameters3D.create(stop.to_global(Vector3(-1.7,1.,2.65)),stop.to_global(Vector3(-1.7,1.,-.5)),1)
	var wall_hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(wall)
	if wall_hit.is_empty() or wall_hit.collider.name != "ShopWalls":
		push_error("Player can walk through the solid shop, or unexpected obstruction: "+str(wall_hit))
		quit(4)
		return
	if stop.has_node("Foundation") or not stop.has_node("SuppliedHoneyGasStation/StationInterim"):
		push_error("Visual helper still covers the real shop or the shop mesh disappeared")
		quit(6)
		return
	var cop := stop.get_node("StationAttendant") as Node3D
	var rig: Skeleton3D = cop.find_children("*","Skeleton3D",true,false)[0]
	var fresh := load("res://assets/models/folk/badger.glb").instantiate() as Node3D
	var rest: Skeleton3D = fresh.find_children("*","Skeleton3D",true,false)[0]
	var head := rig.find_bone("head")
	var delta := rig.get_bone_global_pose(head).origin - rest.get_bone_global_pose(head).origin
	if delta.y < .12:
		push_error("Station attendant torso is still at crouching height")
		fresh.free()
		quit(7)
		return
	for paw in ["foot.L","foot.R"]:
		var bone := rig.find_bone(paw)
		var posed := rig.get_bone_global_pose(bone).origin
		var goal := rest.get_bone_global_pose(bone).origin
		if not posed.is_equal_approx(goal):
			push_error("Station stance moved a planted paw")
			fresh.free()
			quit(8)
			return
		var at := rig.to_global(posed)
		var ground_y: float = stop.terrain.ground_y(at.x,at.z)
		if absf(at.y - .04 * cop.scale.y - ground_y) > .08:
			push_error("Station paw doesn't meet the Bog ground")
			fresh.free()
			quit(9)
			return
	fresh.free()
	print("STATION_VISUAL PASS: supplied footing, no blocker mesh, head raised ",delta.y,"; both paws remain grounded")
	var trail := [Vector2(-139,-34),Vector2(-147.7,-35),Vector2(-152,-41.5),Vector2(-154,-47)]
	for i in trail.size()-1:
		for j in 21:
			var p_: Vector2 = trail[i].lerp(trail[i+1],float(j)/20.)
			var at := stop.to_local(Vector3(p_.x,stop.global_position.y,p_.y))
			if Vector2(at.x,at.z).distance_to(Vector2(at.x,at.z).clamp(Vector2(-4.7,-2.25),Vector2(4.8,3.05))) < 2.3:
				push_error("Station encroaches on main Bog trail")
				quit(5)
				return
	var passed:=true
	for i in [1,2]:
		var p:CharacterBody3D=game.player(i).pet
		var q:CharacterBody3D=game.player(3-i).pet
		q.global_position=Vector3(-138,-31,-25)
		q.frozen=true
		p.frozen=false
		var r:=PhysicsRayQueryParameters3D.create(Vector3(MAP[0].x,-22,MAP[0].y),Vector3(MAP[0].x,-40,MAP[0].y),1)
		var hit:=level.get_world_3d().direct_space_state.intersect_ray(r)
		if hit.is_empty():
			quit(3)
			return
		p.global_position=hit.position+Vector3.UP*0.07
		p.velocity=Vector3.ZERO
		p.set("forced",{"move":Vector3.ZERO})
		for j in 8: await physics_frame
		var back:=MAP.duplicate()
		back.reverse()
		for goal in MAP.slice(1)+back.slice(1):
			if not await walk(p,goal):
				print("STATION_SPUR_P",i," FAIL ",goal," at ",p.global_position)
				passed=false
				break
		if passed: print("STATION_SPUR_P",i," PASS no jumps; shop collision, original wagon, light and art mounted")
	quit(0 if passed else 1)
func walk(p:CharacterBody3D, dest:Vector2)->bool:
	var best:=INF
	var when:=0
	for i in 800:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<0.21:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor()
		var aim:=d.normalized()*clampf(d.length()*0.53,0.28,0.72)
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-0.015:
			best=d.length()
			when=i
		if i-when>100:
			for j in p.get_slide_collision_count():
				print("SPUR CONTACT ",p.get_slide_collision(j).get_collider())
			break
	p.set("forced",{"move":Vector3.ZERO})
	return false
