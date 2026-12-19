extends SceneTree
## Compare collision samples, protected upper terrain, triangle counts and boulder bounds,
## then ride the Cloud Dock ferry and walk back from Summit Camp with both pets.
## Use a disposable XDG_DATA_HOME. Run: godot --headless --fixed-fps 60 --script tests/rock_erosion_runtime.gd
var game:Node
const CAMP := [Vector2(1,-184),Vector2(.14,-190.4),Vector2(1.7,-196)]
func _initialize()->void:
	call_deferred("run")
func walk(p:CharacterBody3D,dest:Vector2,label_:String)->bool:
	var best:=INF
	var when:=0
	for i in 1900:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<.17:
			p.set("forced",{"move":Vector3.ZERO})
			print(label_, " reached ", dest, " y=",p.position.y)
			return true
		var stride:=clampf(d.length()*.52,.22,.92)
		var aim:=d.normalized()*stride
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-.02:
			best=d.length()
			when=i
		if i-when>65:
			var cs:Array[String]=[]
			for j in p.get_slide_collision_count():
				var obj:=p.get_slide_collision(j).get_collider() as Node
				if obj:cs.append(str(obj.get_path()))
			print(label_," STALL target=",dest," at=",p.position," floor=",p.is_on_floor()," contacts=",cs)
			return false
	return false
func place(p:CharacterBody3D,at:Vector3)->void:
	p.position=at
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
func run()->void:
	var packed:=load("res://scenes/main.tscn") as PackedScene
	assert(packed!=null)
	game=packed.instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	for i in 8:await physics_frame
	game.call("start",1)
	for i in 8:await physics_frame
	var goat:CharacterBody3D=game.get("stiffles")
	var llama:CharacterBody3D=game.get("larry")
	var level:Node=game.get("level")
	print("LIVE boot and Play; goat=",goat.position," llama=",llama.position)
	var low = level.terrain
	var high = level.high
	var raw_low: PackedFloat32Array = low.heights
	var raw_high: PackedFloat32Array = high.heights
	var visible: PackedFloat32Array = high.get("face_heights") if "face_heights" in high else raw_high
	var groups := PackedInt32Array([0,0,0,0,0])
	var biggest := 0.0
	var center_moves := 0
	var pad_moves := 0
	for i in raw_high.size():
		var diff := absf(visible[i]-raw_high[i])
		if diff < .025:
			continue
		var x: float = high.X0 + (i % int(high.w)) * high.STEP
		var z: float = high.Z0 + floori(float(i)/float(high.w)) * high.STEP
		if high.clear(x,z):
			center_moves += 1
		var band := clampi(floori((-z-240.0)/152.0),0,4)
		groups[band] += 1
		biggest = maxf(biggest,diff)
	var ribs := []
	for name_ in ["SummitErodedFaces","HiveErodedFaces"]:
		var rib = low.get_node_or_null(name_)
		if rib != null:
			var m := rib.mesh as ArrayMesh
			ribs.append([name_,m.surface_get_array_len(0)/3])
	var loose_rock:=Decor.rock_mesh(0) as ArrayMesh
	var part := loose_rock.get_aabb()
	print("EROSION_QA collision_low=",hash(raw_low)," high=",hash(raw_high)," shape=",low.w,"x",low.d,"/",high.w,"x",high.d)
	print("EROSION_QA upper_groups=",groups," max_offset=",biggest," protected_moved=",center_moves," ribs=",ribs," loose_rock=",part)
	if center_moves > 0:
		quit(10)
		return
	var ferry:Node3D=level.get("ridge").get("ferry")
	var start:Vector3=ferry.get("stops")[0]
	place(goat,start+Vector3(-.66,.38,0))
	place(llama,start+Vector3(.66,.38,0))
	for i in 2200:
		await physics_frame
		if ferry.get("at_stop")==1 and not goat.has_meta("dolphin_ride"):break
	if ferry.get("rides") < 1 or ferry.get("at_stop") != 1 or goat.has_meta("dolphin_ride") or llama.has_meta("dolphin_ride"):
		push_error("Cloud Dock ferry did not deliver both riders")
		quit(1)
		return
	if goat.position.distance_to(llama.position) < 0.6 or llama.position.distance_to(Vector3(4, 13, -171)) > 4.0:
		push_error("Summit Camp riders did not land in distinct positions")
		quit(1)
		return
	print("LIVE actual ferry ride completed; goat=",goat.position," llama=",llama.position)
	var starts:=[goat.position,llama.position]
	var lanes:Array=[goat,llama]
	for k in 2:
		var rider:CharacterBody3D=lanes[k]
		var parked:CharacterBody3D=lanes[1-k]
		place(parked,Vector3(7.5,13.16,-174.5))
		place(rider,starts[k])
		for run in [false,true]:
			var arr:=CAMP.duplicate()
			if run:
				arr.reverse()
				arr.append(Vector2(4,-171))
			for target:Vector2 in arr:
				target.x+=-.53 if k==0 else .53
				if not await walk(rider,target,"Camp %s reverse=%s"%[k,run]):
					quit(2)
					return
		print("PASS live rider ",k," both ways from Cloud Dock ferry")
	game.queue_free()
	await process_frame
	quit()
