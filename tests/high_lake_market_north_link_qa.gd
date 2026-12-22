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
	var mouth:Vector3=LAND.MARKET.PASSAGE[-1]
	var start:Vector3=mouth.move_toward(LAND.NORTH_PATH[5],3.15)
	var sf:=floor_at(level,Vector2(start.x,start.z),start.y+2.0)
	c.global_position=(sf.get("position",start) as Vector3)+Vector3.UP*.12
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	for f in 8:await physics_frame
	var ridge:Array=[start]
	var road:Array=LAND.NORTH_PATH.slice(5,8)
	ridge.append_array(road)
	var fine:Array=[]
	for i in range(ridge.size()-1):
		var a:Vector3=ridge[i]
		var b:Vector3=ridge[i+1]
		for k in range(ceili(a.distance_to(b)/1.5)):
			fine.append(a.lerp(b,float(k)/ceili(a.distance_to(b)/1.5)))
	fine.append(ridge.back())
	var ok:=await walking(level,c,fine,.85)
	check(ok,"north market tunnel exit continues up Bear road")
	if ok:
		fine.reverse()
		check(await walking(level,c,fine,.85),"return from Bear road to north market tunnel exit")
	quit(0 if misses==0 else 1)
