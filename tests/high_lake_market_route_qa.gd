extends SceneTree
## Use Main and the normal pet controller. Enter both markets from the
## stone bridge without jumps, drops, or teleporting between the shops.
const MARKET := preload("res://scripts/high_lake_market_plan.gd")
const LAND := preload("res://scripts/high_lake_landform.gd")
var misses := 0

func _initialize() -> void:
	run.call_deferred()

func _check(ok:bool, label:String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:misses+=1

func _quiet(n:Node)->void:
	n.set_process(false)
	n.set_physics_process(false)
	for c:Node in n.get_children():_quiet(c)

func _floor(world:PhysicsDirectSpaceState3D,p:Vector3)->Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(p.x,MARKET.DECK_Y+1.23,p.z),
		Vector3(p.x,MARKET.DECK_Y-1.15,p.z),1))

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 12:await physics_frame
	var pet=game.player(1).pet
	_quiet(game)
	pet.set_physics_process(true)
	var world:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	for north:bool in [false,true]:
		var label:="north shelves" if north else "south shelves"
		var end:Vector3=LAND.BRIDGE_NORTH if north else LAND.BRIDGE_SOUTH
		var start_z:=end.z+(2.4 if north else -2.4)
		var start:=Vector3(LAND.bridge_center_x(start_z),MARKET.DECK_Y,start_z)
		var support:=_floor(world,start)
		if support.is_empty():
			_check(false,"stone starting floor to "+label)
			continue
		pet.global_position=support.position+Vector3.UP*.10
		pet.velocity=Vector3.ZERO
		pet._unassisted_drop_start=INF
		pet.forced={"move":Vector3.ZERO}
		for i in 7:await physics_frame
		var access:Array=(MARKET.NORTH_JOIN[0] if north else MARKET.SOUTH_JOIN[1]).duplicate()
		var street:Array=MARKET.sidewalk(4 if north else 0)
		if not north:street.reverse()
		for i in range(3,street.size(),3):
			access.append(street[i])
		if access.back()!=street.back():access.append(street.back())
		var ramps_ok:=true
		var previous:=start
		for k:Vector3 in access:
			for j in range(1,ceili(previous.distance_to(k)/.40)+1):
				var point:=previous.move_toward(k,.40*j)
				var hit:=_floor(world,point)
				# The sloping paving lips directly at either tower have
				# overlapping upper stone from the gate, so use the
				# real pet traversal for those first few metres.
				var lip:=point.slide(Vector3.UP).distance_to(end.slide(Vector3.UP))<2.9
				if not lip and (hit.is_empty() or absf(hit.position.y-MARKET.DECK_Y)>.33):
					print("GRADE ",label, " at ",point," actual ",hit.get("position","missing"))
					ramps_ok=false
			previous=k
		_check(ramps_ok,"every sampled point on "+label+" stays at bridge-deck level")
		var ok:=await _walk(pet,access)
		_check(ok,"walked from the stone bridge past all six shops on the "+label)
		if ok and north:
			var line:PackedVector3Array=load("res://scripts/jade_bores.gd").line(MARKET.PASSAGE)
			var through:Array=[]
			var connector:Array=MARKET.NORTH_JOIN[1].duplicate()
			connector.reverse()
			through.append_array(connector)
			for k in range(2,line.size()-1,2):through.append(line[k])
			through.append(line[-1])
			var mouth:Vector3=line[-1]
			var direction:Vector3=(mouth-line[-2]).slide(Vector3.UP).normalized()
			var closest:=0
			for k in LAND.NORTH_PATH.size():
				if LAND.NORTH_PATH[k].distance_to(mouth)<LAND.NORTH_PATH[closest].distance_to(mouth):closest=k
			var end_out:Vector3=LAND.NORTH_PATH[closest]
			var align:float=-INF
			for k in [closest-1,closest+1]:
				if k<0 or k>=LAND.NORTH_PATH.size():continue
				var candidate:Vector3=LAND.NORTH_PATH[k]
				var mark:float=(candidate-mouth).slide(Vector3.UP).normalized().dot(direction)
				if mark>align:
					align=mark
					end_out=candidate
			var outside:Vector3=mouth.move_toward(end_out,3.15)
			var exit_land:=world.intersect_ray(PhysicsRayQueryParameters3D.create(
				outside+Vector3.UP*2.5,outside-Vector3.UP*1.3,1))
			if not exit_land.is_empty():outside.y=exit_land.position.y
			through.append(outside)
			var covered:=0
			for k in range(3,line.size()-4):
				var sample:Vector3=line[k]
				var terrain_y:float=game.level.high.land_face_y(sample.x,sample.z)
				var rt:=PhysicsRayQueryParameters3D.create(
					Vector3(sample.x,maxf(terrain_y+2.0,sample.y+9.0),sample.z),
					sample+Vector3.UP*3.45,1)
				var over:=world.intersect_ray(rt)
				if not over.is_empty() and String(over.collider.name) in ["Ground","RockAroundMine"]:covered+=1
			_check(covered>=line.size()/3,"solid mountain covers the middle of the pedestrian passage")
			var forward:=await _walk(pet,through)
			_check(forward,"walked from the far market through the tunnel to the mountain road")
			if forward:
				through.reverse()
				through.append(MARKET.front(7))
				_check(await _walk(pet,through),"walked back down through the tunnel to the market")
		if ok:
			access.reverse()
			access.append(start)
			_check(await _walk(pet,access),"walked from the "+label+" to the bridge")
	quit(1 if misses else 0)

func _walk(pet, targets:Array) -> bool:
	for at:Vector3 in targets:
		var arrived:=false
		for f in 245:
			var delta:Vector3=(at-pet.global_position).slide(Vector3.UP)
			if delta.length()<.77 and absf(pet.global_position.y-at.y)<.57:
				arrived=true
				break
			pet.forced={"move":delta.normalized()}
			await physics_frame
		if not arrived:
			print("STALLED ",pet.global_position," => ",at)
			for j in pet.get_slide_collision_count():
				var hit:KinematicCollision3D=pet.get_slide_collision(j)
				if is_instance_valid(hit.get_collider()):print("  by ",hit.get_collider().get_path()," normal ",hit.get_normal())
			pet.forced={"move":Vector3.ZERO}
			return false
	pet.forced={"move":Vector3.ZERO}
	return true
