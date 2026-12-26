extends SceneTree
var good:=0
var bad:=0
var q
var owner_script
var at:="res://assets/models/hive/"
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func pause_frames(n:int):
	for i in n:await physics_frame
func rays(cave:Node3D)->Dictionary:
	var body=cave.get_node("CaveFloor")
	var exclude:Array[RID]=[]
	for n in cave.find_children("*","CollisionObject3D",true,false):
		if n!=body:exclude.append(n.get_rid())
	var space=cave.get_world_3d().direct_space_state
	var out={}
	var way=load("res://scripts/bee_cave_passage.gd").ROUTE
	for i in way.size():
		var p:Vector3=way[i]
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.0,p-Vector3.UP*2.0,1,exclude))
		out["route_%d"%i]=hit.get("position",Vector3.INF)
	for pair in [Vector2(-27,-20),Vector2(0,-15),Vector2(22,-18),Vector2(-22,-8),Vector2(18,-8),Vector2(0,15)]:
		var p=cave.position+Vector3(pair.x,12,pair.y)
		var down=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*30,1,exclude))
		var up=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.UP*40,1,exclude))
		out["floor_"+str(pair)]=down.get("position",Vector3.INF)
		out["roof_"+str(pair)]=up.get("position",Vector3.INF)
	for z in [-12.,-22.,12.]:
		var p=cave.position+Vector3(0,10,z)
		for dir in [-1.,1.]:
			var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3(dir*65,0,0),1,exclude))
			out["side_%s_%s"%[z,dir]]=hit.get("position",Vector3.INF)
	return out
func mesh_hash(mesh:Mesh)->String:
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	for i in mesh.get_surface_count():h.update(var_to_bytes([mesh.surface_get_primitive_type(i),mesh.surface_get_format(i),mesh.surface_get_arrays(i)]))
	return h.finish().hex_encode()
func rock_records(cave:Node3D)->Array:
	var out=[]
	for n in cave.hall.get_children()+cave.way.get_children():
		if n is MeshInstance3D and str(n.name).begins_with("Rock") and not str(n.name).begins_with("RockProxy"):
			out.append([mesh_hash(n.mesh),n.transform,n.layers,n.cast_shadow,n.material_override.shader.resource_path,n.visibility_range_end,n.visibility_range_end_margin])
	return out
func run():
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	check(fine.lite and fine.plain_materials(),"actual isolated Android-like lite/plain profile")
	q=load("res://scripts/world/queen_cave.gd")
	owner_script=load("res://scripts/world/queen_cave_stream_owner.gd")
	var artifact=load("user://queen_cave_mobile_stream_exact.res")
	check(artifact!=null,"source-authored exact cave face payload available")
	var data=artifact.get_meta("queen_cave_mobile_stream")
	check(not ResourceLoader.has_cached(at+"rock_hall.res"),"high authored hall not decoded at fresh launch")
	var before_mem=OS.get_static_memory_usage()
	var valley=load("res://scripts/valley.gd").new()
	valley._cavern(artifact,true)
	var c=valley.cave_chamber
	var owner=c.rock_stream
	check(is_instance_valid(owner),"actual owner integrated into original Queen cave constructor")
	if not is_instance_valid(owner):quit(1);return
	var verifier=load("res://scripts/world/verified_world_stream_package.gd")
	check(verifier.live_cave_payload_matches(artifact,owner._proof,true,owner._mobile_profile),"actual exact native owner profile/source/face proof passes compiled-world verifier")
	check(not verifier.live_cave_payload_matches(artifact,owner._proof,false,owner._mobile_profile),"opposite profile fails closed instead of substituting cave payload")
	check(not verifier.live_cave_payload_matches(artifact,{},true,owner._mobile_profile),"empty proof refused")
	var changed:Dictionary=owner._proof.duplicate(true);changed.faces_sha="0".repeat(64)
	check(not verifier.live_cave_payload_matches(artifact,changed,true,owner._mobile_profile),"altered face checksum refused")
	var changed_source:Dictionary=owner._proof.duplicate(true);changed_source.sources={}
	check(not verifier.live_cave_payload_matches(artifact,changed_source,true,owner._mobile_profile),"altered source identity refused")
	check(not artifact.has_meta("queen_cave_stream") and artifact.has_meta("queen_cave_mobile_stream"),"actual Android artifact has only mobile namespace — old desktop-only final check necessarily rejected it")

	root.add_child(valley);await pause_frames(4)
	if "--no-budget" not in OS.get_cmdline_user_args():load("res://scripts/world_budget.gd").new().set_ranges(c,true)
	check(owner.status().state==owner_script.State.COLD and owner.status().near_resource_loads==0 and owner.status().near_blocks==0 and owner.status().proxy_blocks==data.hall_blocks and owner.status().physical_shape_count==1,"actual cold hall proxy and resident entrance only; no deep shape or high hall resource")
	check(not ResourceLoader.has_cached(at+"rock_hall.res"),"source high hall still not decoded after actual live cave construction")
	check(c.way.find_children("Rock*","MeshInstance3D",false,false).size()==load(at+"rock_light_down.res").get_meta("blocks").size() and not ResourceLoader.has_cached(at+"rock_down.res"),"original light entrance corridor meshes resident; desktop down resource never decoded")
	var cold_records=rock_records(c)
	var cold_ids=c.hall.find_children("Rock*","MeshInstance3D",false,false).map(func(n):return n.get_instance_id())
	var resident_faces=c.get_node("CaveFloor").get_child(0).shape.get_faces()
	check(resident_faces.size()/3==19608 and c.get_node("CaveFloor").get_child(0).shape.backface_collision,"native resident crossing/entrance exact triangle count and backfaces")
	var before=rays(c)
	for i in range(2,9):
		check(before["route_%d"%i].is_finite(),"resident original portal/corridor floor ray %d"%i)
	var api_refs=[valley.nest,valley.cave_entry,valley.mouth_area.position,c.get_node("GrandBeeLatisGate").transform]
	var shelter=[]
	for point in load("res://scripts/bee_cave_passage.gd").ROUTE:shelter.append(valley.cave_shelter.amount(point+Vector3.UP*.8))
	check(valley.turtle==c.turtle and valley.queen_prompt==c.prompt and is_instance_valid(valley.mouth_area) and is_instance_valid(c.get_node("GrandBeeLatisGate")),"actual Valley quest/discovery/royal gate references valid before admission")
	var actor=c.turtle.get_instance_id();var prompt=c.prompt.get_instance_id();var bridge=c.hall.get_node("BridgeToTheQueen").get_instance_id()
	check(is_instance_valid(c.hall.get_node("TurtleStandingSurface")) and is_instance_valid(c.hall.get_node("QueenBeeCourtDetail")),"original turtle collider/court remain physically resident")
	c.made.restocked.visible=true;c.made.raided.visible=false
	var pantry=c.made.restocked.get_instance_id()
	var honey=load("res://scripts/liquid/liquid.gd").under(Vector3(-193,-58.6,-204))
	print("CAVE_HONEY ",honey)
	check(not honey.is_empty() and honey[0]=="honey" and is_equal_approx(float(honey[1]),q.HOME.y),"actual original live honey registration")
	var high=AABB(Vector3(-183,100,-205),Vector3(4,3,4))
	check(owner.gate_swept_bounds(1,high,true) and owner.status().state==owner_script.State.COLD,"P1 same XZ wrong altitude does not wake")
	check(owner.gate_swept_bounds(2,high,true) and owner.status().state==owner_script.State.COLD,"P2 wrong altitude does not wake")
	var critical=AABB(Vector3(-182,-48,-178),Vector3(3,3,4))
	check(not owner.gate_swept_bounds(1,critical,false) and owner.status().state==owner_script.State.COLD,"unverified movement provider blocks critical cave and cannot queue")
	var npc=load("res://scripts/npc.gd").new();npc.role="queenbee";npc.char_name="Queen Bee"
	check(not owner.gate_swept_bounds(0,critical,false,npc) and owner.status().state==owner_script.State.COLD,"unverified active NPC cannot bypass cave safety")
	check(not owner.gate_swept_bounds(2,critical,true),"P2 actual critical swept portal blocked before native readiness")
	check(owner.status().state==owner_script.State.QUEUED,"valid provider queues one real hall admission")
	check(not owner.gate_swept_bounds(0,critical,true,npc),"verified active NPC held by same physical gate while hall queued")
	check(not owner.request_point(Vector3(-181,-52,-215),true),"explicit deeper return/checkpoint requires physical readiness")
	for i in 12:
		if owner.status().state==owner_script.State.READY or owner.status().state==owner_script.State.FAILED:break
		await physics_frame
	print("CAVE_STREAM_STATUS ",owner.status()," memory_delta=",OS.get_static_memory_usage()-before_mem)
	check(owner.status().state==owner_script.State.READY and owner.status().proxy_blocks==0 and owner.status().near_blocks==data.hall_blocks and owner.status().physical_shape_count==2,"original light hall persists and exact deep collision physically admitted")
	check(owner.status().near_resource_loads==0 and not ResourceLoader.has_cached(at+"rock_hall.res"),"original mobile hall stays already resident; no desktop resource decode")
	check(rock_records(c)==cold_records and c.hall.find_children("Rock*","MeshInstance3D",false,false).map(func(n):return n.get_instance_id())==cold_ids,"no actual light render node changes at collision wake")
	check(owner.gate_swept_bounds(1,critical,true) and owner.gate_swept_bounds(2,critical,true) and owner.request_point(Vector3(-181,-52,-215),true),"both seats and explicit return admitted only after native readiness")
	check(owner.gate_swept_bounds(0,critical,true,npc),"verified actual NPC uses same ready physical owner");npc.free()
	check(c.turtle.get_instance_id()==actor and c.prompt.get_instance_id()==prompt and c.hall.get_node("BridgeToTheQueen").get_instance_id()==bridge and c.made.restocked.get_instance_id()==pantry and c.made.restocked.visible and not c.made.raided.visible,"same actual gameplay objects and pantry state survive wake")
	var deep=c.get_node("CaveFloor").get_child(1).shape.get_faces()
	check(deep.size()/3==22392 and resident_faces.size()+deep.size()==data.faces.size() and c.get_node("CaveFloor").get_child(1).shape.backface_collision,"all original 42,000 collision triangles represented across physically registered shapes")
	var rc=0;var dc=0;var exact=true
	for i in range(0,data.faces.size(),3):
		var a=data.faces[i];var b=data.faces[i+1];var d=data.faces[i+2]
		var choose_deep=maxf(a.z,maxf(b.z,d.z))<owner_script.CUT_Z
		var arr=deep if choose_deep else resident_faces;var j=dc if choose_deep else rc
		if arr[j]!=a or arr[j+1]!=b or arr[j+2]!=d:exact=false;break
		if choose_deep:dc+=3
		else:rc+=3
	check(exact and rc==resident_faces.size() and dc==deep.size(),"every original ordered source triangle winding retained in its exact partition")
	var after=rays(c);var mesh_records=rock_records(c)
	var state=owner.status()
	owner.gate_swept_bounds(1,high,true);await pause_frames(3)
	check(owner.status()==state,"once admitted, owner monotonic and no eviction/reset on exit")
	valley.queue_free();await pause_frames(4)
	q._stone=null # Independent original analytic and monolithic source reload.
	# Independent actual original constructor and monolithic collision baseline.
	var normal_valley=load("res://scripts/valley.gd").new();normal_valley._cavern()
	var base=normal_valley.cave_chamber
	root.add_child(normal_valley);await pause_frames(4)
	if "--no-budget" not in OS.get_cmdline_user_args():load("res://scripts/world_budget.gd").new().set_ranges(base,true)
	var baseline=rays(base)
	check(not is_instance_valid(base.rock_stream),"ordinary production default is unchanged")
	check(api_refs==[normal_valley.nest,normal_valley.cave_entry,normal_valley.mouth_area.position,base.get_node("GrandBeeLatisGate").transform],"actual Valley nest/discovery/royal gate transforms exact")
	var ordinary_shelter=[]
	for point in load("res://scripts/bee_cave_passage.gd").ROUTE:ordinary_shelter.append(normal_valley.cave_shelter.amount(point+Vector3.UP*.8))
	check(ordinary_shelter==shelter,"actual camera/weather cave shelter centerline metadata exact")
	var actual_solid=base.get_node("CaveFloor").get_child(0).shape.get_faces()
	check(actual_solid==data.faces,"author face array exactly matches original monolithic native collision")
	check(rock_records(base)==mesh_records and mesh_records.size()==data.hall_blocks+load(at+"rock_light_down.res").get_meta("blocks").size(),"all exact original native light meshes, materials, layers, transforms, shadow flags, visibility ranges match")
	var missing_before=0;var deep_source_hits=0
	for key in baseline:
		var a:Vector3=after[key];var b:Vector3=baseline[key]
		check((not a.is_finite() and not b.is_finite()) or (a.is_finite() and b.is_finite() and a.distance_to(b)<0.002),"native floor/roof/side ray parity "+key)
		if not str(key).begins_with("route_") and b.is_finite() and b.z<q.HOME.z+owner_script.CUT_Z:
			deep_source_hits+=1
			if not before[key].is_finite() or before[key].distance_to(b)>.002:missing_before+=1
		if str(key).begins_with("route_"):
			var r:Vector3=before[key]
			check((not r.is_finite() and not b.is_finite()) or (r.is_finite() and b.is_finite() and r.distance_to(b)<0.002),"resident original corridor parity "+key)
	print("CAVE_DEEP_REAL_RAYS_MISSING_BEFORE ",missing_before,"/",deep_source_hits)
	check(missing_before>0 and deep_source_hits>0,"actual deep floor/roof/side native ray contacts absent before admission, exact after")
	normal_valley.queue_free();await pause_frames(4)
	var corrupt=artifact.duplicate()
	var wrong=data.duplicate(true);wrong.faces_sha="corrupt";corrupt.set_meta("queen_cave_mobile_stream",wrong)
	var rejected=owner_script.new()
	var shell=Node3D.new();shell.position=q.HOME
	check(not rejected.prepare(shell,corrupt,true,null) and shell.get_child_count()==0,"corrupt artifact rejected before any publication")
	check(not rejected.prepare(shell,artifact,false,null) and shell.get_child_count()==0,"unverified artifact rejected before any publication")
	fine.lite=false
	check(not rejected.prepare(shell,artifact,true,null) and shell.get_child_count()==0,"unmatched desktop profile rejects mobile artifact without changing authored quality")
	fine.lite=true
	shell.position=Vector3.ZERO
	check(not rejected.prepare(shell,artifact,true,null) and shell.get_child_count()==0,"wrong owner world transform refuses candidate")
	rejected.free();shell.free()
	var fallback=q.build(corrupt,true)
	root.add_child(fallback);await pause_frames(3)
	check(not is_instance_valid(fallback.rock_stream) and fallback.get_node("CaveFloor").get_child_count()==1 and fallback.get_node("CaveFloor").get_child(0).shape.get_faces()==data.faces,"actual constructor corrupt immutable artifact falls back to original full physical owner")
	fallback.queue_free();await pause_frames(3)
	print("QUEEN_CAVE_MOBILE_STREAM_QA ",good,"/",good+bad)
	quit(int(bad>0))
