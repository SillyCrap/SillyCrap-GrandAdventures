extends SceneTree
const LAND := preload("res://scripts/high_lake_landform.gd")
var game: Node
var checks:=0
var misses:=0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if ok: checks+=1
	else: misses+=1

func floor_at(level: Node3D, p: Vector2, ceiling:float=246.) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,ceiling,p.y),Vector3(p.x,90.0,p.y),1)
	return level.get_world_3d().direct_space_state.intersect_ray(ray)

func walking(level: Node3D, pet, line: Array, drift: float = .72) -> bool:
	for point in line:
		var at: Vector3=point
		# Trace below the lintels when walking through the gate towers.
		var cap:=minf(246.0,at.y+1.65)
		if at.z<LAND.BRIDGE_SOUTH.z+1.5 and at.z>LAND.BRIDGE_NORTH.z-1.5 and absf(at.x-LAND.bridge_center_x(at.z))<3.3:
			cap=LAND.BRIDGE_SOUTH.y+1.65
		var upper_market_portal:Vector3=preload("res://scripts/high_lake_market_plan.gd").PASSAGE[-1]
		if at.slide(Vector3.UP).distance_to(upper_market_portal.slide(Vector3.UP))<1.15:
			cap=minf(cap,upper_market_portal.y+1.35)
		var floor:=floor_at(level,Vector2(at.x,at.z),cap)
		if floor.is_empty():
			print("NO GROUND AT ",at)
			return false
		at.y=floor.position.y
		var reached:=false
		for frame in 365:
			var diff: Vector3=(at-pet.global_position).slide(Vector3.UP)
			if diff.length()<drift and absf(at.y-pet.global_position.y)<1.2:
				reached=true
				break
			pet.forced={"move":diff.normalized()}
			await physics_frame
		if not reached:
			print("ROUTE STALL target ",at," from ",pet.global_position," on floor ",pet.is_on_floor())
			for i in pet.get_slide_collision_count():
				print("BLOCK ",pet.get_slide_collision(i).get_collider().get_path()," normal ",pet.get_slide_collision(i).get_normal())
			pet.forced={"move":Vector3.ZERO}
			return false
	pet.forced={"move":Vector3.ZERO}
	return true

func clear_view(level: Node3D, eye: Vector3, target: Vector3) -> bool:
	var q:=PhysicsRayQueryParameters3D.create(eye,target,1)
	return level.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func canopy_screens(eye: Vector3, target: Vector3, trees: Array) -> bool:
	var a:=Vector2(eye.x,eye.z)
	var delta:=Vector2(target.x,target.z)-a
	for pine: Vector4 in trees:
		var p:=Vector2(pine.x,pine.z)
		var t:=clampf((p-a).dot(delta)/delta.length_squared(),0.,1.)
		if t<.03 or t>.99:continue
		var y:=lerpf(eye.y,target.y,t)-pine.y
		if y>pine.w*.16 and y<pine.w*.79:
			var canopy:=lerpf(pine.w*.30,pine.w*.086,smoothstep(pine.w*.26,pine.w*.79,y))
			if p.distance_to(a+delta*t)<canopy:return true
	return false


func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 10:await physics_frame
	var level:Node3D=game.level
	var zone=level.high.get_node("HighLakeAdventure")
	var house=zone.get_node("StifflesAndLarryHiddenHome")
	var props:=0
	for local:Vector2 in [Vector2(0,1.6),Vector2(5.53,-.1),Vector2(-4.83,1.19),Vector2(-4.51,4.03)]:
		var spot:=Vector2(LAND.HOME.x,LAND.HOME.z)+local
		var y:float=level.high.land_face_y(spot.x,spot.y)
		if absf(y-LAND.HOME.y)<.22:props+=1
		print("PROP TOE ",spot," height ",y)
	check(props==4,"cottage, outhouse, table and sign have dry terrain support")
	check(house.find_children("ParallaxRoomPanes","MeshInstance3D",true,false).size()==2,"both cottage windows have parallax rooms")
	var contact:=get_first_node_in_group("world_water_contact")
	for i in LAND.THAW_POOLS.size():
		var puddle:=zone.get_node_or_null("SnowSwampPuddle%d"%i) as MeshInstance3D
		var pos:Vector2=LAND.THAW_POOLS[i][0]
		var hit:Dictionary=contact._water(Vector3(pos.x,LAND.THAW_Y,pos.y),LAND.THAW_Y-.025,LAND.THAW_Y+.025)
		check(is_instance_valid(puddle) and not hit.is_empty() and hit.mesh==puddle,"thaw pool %d still contacts water"%i)
	var screened:=0
	var pines:Array=zone.get_meta("cottage_screen_pines",[])
	for pos:Vector2 in [Vector2(93.,-808.),Vector2(98.,-824.),Vector2(92.,-834.),Vector2(38.,-853.),Vector2(90.,-768.)]:
		var ground:=floor_at(level,pos)
		if ground.is_empty():continue
		var eye:Vector3=ground.position+Vector3.UP*1.7
		var crown:=LAND.HOME+Vector3(0.,6.5,-1.9)
		var front:=LAND.HOME+Vector3(0.,1.35,1.0)
		if (not clear_view(level,eye,crown) or canopy_screens(eye,crown,pines)) and (not clear_view(level,eye,front) or canopy_screens(eye,front,pines)):screened+=1
	check(screened==5,"hidden from all five lakeshore views")
	if is_instance_valid(game.folk):
		game.folk.set_process(false)
		for n in game.folk.all:n.set_physics_process(false)
	var pet=game.player(1).pet
	var start:Vector3=LAND.PATH.front()
	var hit:=floor_at(level,Vector2(start.x,start.z))
	pet.global_position=(hit.get("position",start) as Vector3)+Vector3.UP*.12
	pet.velocity=Vector3.ZERO
	pet._unassisted_drop_start=INF
	for i in 10:await physics_frame
	var inward:Array=LAND.PATH.duplicate()
	check(await walking(level,pet,inward.slice(1)),"full hidden trail to the front step without jumping")
	inward.reverse()
	check(await walking(level,pet,inward),"full hidden trail back to the public ridge")
	print("HOME QA ",checks,"/",checks+misses)
	quit(0 if misses==0 else 1)
