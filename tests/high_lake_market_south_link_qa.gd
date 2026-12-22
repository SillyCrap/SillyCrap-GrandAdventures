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
			# A ray exactly on a shared triangle edge can miss both meshes.
			# Check 4 cm each side, never a different walking lane. Actual
			# CharacterBody still has to cross the exact requested point.
			var nearby:Array[Dictionary]=[]
			for offset:Vector2 in [Vector2(.04,0),Vector2(-.04,0),Vector2(0,.04),Vector2(0,-.04)]:
				var beside:=floor_at(level,Vector2(at.x,at.z)+offset,cap)
				if not beside.is_empty():nearby.append(beside)
			if nearby.size()<2:
				print("NO GROUND AT ",at)
				return false
			floor=nearby[0]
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
			print("ROUTE STALL target ",at," from ",pet.global_position," on floor ",pet.is_on_floor()," velocity ",pet.velocity," floor ",pet.get_floor_normal())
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

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(1)
	for i in 8: await physics_frame
	var level: Node3D=game.level
	var zone:=level.get_node_or_null("HighMountain/HighLakeAdventure")
	if is_instance_valid(game.folk):
		game.folk.set_process(false)
		for n in game.folk.all:n.set_physics_process(false)
	var c=game.player(1).pet
	var M=load("res://scripts/high_lake_market_plan.gd")
	var start:Vector3=LAND.SOUTH_PATH[0]
	var sf:=floor_at(level,Vector2(start.x,start.z),start.y+2.0)
	c.global_position=(sf.get("position",start) as Vector3)+Vector3.UP*.12
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	for f in 8:await physics_frame
	# The real sidewalk now uses the tangent-filleted centerline.
	# Follow that exact course rather than forcing sharp old control corners.
	var south:Array=[LAND.SOUTH_PATH[0]]
	south.append_array(M.SOUTH_JOIN[0].slice(0,3))
	south.append_array(M.rounded_join(M.SOUTH_JOIN[0].slice(3)))
	var street:Array=M.sidewalk(0)
	for i in range(0,street.size(),2):south.append(street[i])
	if south.back()!=street.back():south.append(street.back())
	var conn:Array=M.SOUTH_JOIN[1].duplicate()
	conn.reverse()
	south.append_array(conn)
	var fine:Array=[]
	for i in range(south.size()-1):
		var a:Vector3=south[i]
		var b:Vector3=south[i+1]
		for k in range(ceili(a.distance_to(b)/2.05)):
			fine.append(a.lerp(b,float(k)/ceili(a.distance_to(b)/2.05)))
	fine.append(south.back())
	var ok:=await walking(level,c,fine,.96)
	check(ok,"main southern road to bridge via winding market")
	if ok:
		fine.reverse()
		check(await walking(level,c,fine,.96),"bridge back to southern main road via winding market")
	quit(0 if misses==0 else 1)
