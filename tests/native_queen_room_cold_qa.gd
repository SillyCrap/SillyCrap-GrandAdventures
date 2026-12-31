extends SceneTree
## Independent authentic native room construction and checkpoint parity.
var checks:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1;bad+=int(not ok);print("QUEEN_ROOM ","PASS " if ok else "FAIL ",label);return ok
func done():print("QUEEN_ROOM_RESULT ",checks-bad,"/",checks);quit(int(bad>0))
func _records(cave:Node3D)->Dictionary:
	var out:Dictionary={}
	for n in cave.hall.find_children("*","MeshInstance3D",true,false)+cave.way.find_children("*","MeshInstance3D",true,false):
		# Native meshes independent of animation progress; names and relative
		# transforms of original main authored named meshes remain exact.
		if n.mesh==null or not n.mesh is ArrayMesh or String(n.name).begins_with("@"):continue
		var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
		for i in n.mesh.get_surface_count():h.update(var_to_bytes(n.mesh.surface_get_arrays(i)))
		out[_stable_path(cave,n)]=[n.transform,n.mesh.get_aabb(),n.layers,n.cast_shadow,n.lod_bias,h.finish().hex_encode()]
	return out
func _stable_path(cave:Node,n:Node)->String:
	var parts:PackedStringArray=[]
	while n!=cave:
		var name:=String(n.name)
		if name.begins_with("@"):name="@%s:%d"%[n.get_class(),n.get_index()]
		parts.insert(0,name);n=n.get_parent()
	return "/".join(parts)
func _pads()->Array:
	return load("res://scripts/upper_route_checkpoints.gd")._seat_pads(root.world_3d.direct_space_state,Vector3(-205,-57.98,-199),{})
func _rays()->Array:
	var out:Array=[]
	for at in BeeCavePassage.ROUTE:
		var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*1.8,1))
		if not h.is_empty():out.append([h.position,h.normal])
	return out
func run()->void:
	await process_frame
	if OS.get_environment("XDG_DATA_HOME").is_empty() or not OS.get_user_data_dir().begins_with(OS.get_environment("XDG_DATA_HOME")):quit(3);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var v=load("res://scripts/valley.gd").new();root.add_child(v)
	var cold:bool="--queen-room-cold" in OS.get_cmdline_user_args()
	var before:=OS.get_static_memory_usage()
	v._cavern(null,false,{},cold)
	var c:Node3D=v.cave_chamber
	await physics_frame;await physics_frame
	var initial:=OS.get_static_memory_usage()
	var pads:=_pads();var rays:=_rays()
	check(pads.size()==5 and rays.size()>=6,"original native five interior pads and passage floor")
	var id:int=c.get_node("CaveFloor").get_instance_id()
	var shell:Node=c.find_child("TurtleStandingSurface",true,false);var sid:int=shell.get_instance_id()
	var gate:Node=c.get_node("GrandBeeLatisGate");var gid:int=gate.get_instance_id()
	if cold:
		check(c.room_pending() and not is_instance_valid(c.turtle) and c.hall.get_child_count()==0 and c.way.get_child_count()==0,"true native hall/yard/turtle/honey owners absent")
		check(is_instance_valid(shell) and shell.is_inside_tree(),"authentic turtle standing support still native")
		c.ensure_room_arrival(Vector3(-275,-28,-11));check(c.room_pending(),"ordinary home arrival remains cold")
		c.ensure_room_arrival(BeeCavePassage.MOUTH)
		check(not c.room_pending() and v.turtle==c.turtle and v.queen_prompt==c.prompt,"actual cave approach publishes canonical owner and original actor target references")
		check(id==c.get_node("CaveFloor").get_instance_id() and sid==c.find_child("TurtleStandingSurface",true,false).get_instance_id() and gid==c.get_node("GrandBeeLatisGate").get_instance_id(),"exact native floor, shell, gate object IDs preserved")
		await physics_frame;await physics_frame
		check(_pads()==pads and _rays()==rays,"original physics support unchanged after arrival")
	else:check(not c.room_pending(),"ordinary eager room exists")
	check(is_instance_valid(c.hall.get_node_or_null("WaxThrone")) and is_instance_valid(c.hall.get_node_or_null("BridgeToTheQueen")) and is_instance_valid(c.hall.get_node_or_null("HoneyLake")) and is_instance_valid(c.hall.get_node_or_null("Air")) and c.made.has_all(["floor","kiln","raided","restocked"]),"actual court, bridge, lake, air, and pantry native owners")
	var records:=_records(c)
	if cold:
		var f:=FileAccess.open("user://queen_room_reference.var",FileAccess.READ)
		var ref:Dictionary=f.get_var();f.close()
		check(ref.pads==pads and ref.rays==rays,"exact independent eager native floor/pads before room attachment")
		var mismatch:Array=[]
		for k in ref.records:
			if not records.has(k) or records[k]!=ref.records[k]:mismatch.append(k)
		print("QUEEN_ROOM_NATIVE_MISMATCH ",mismatch)
		check(mismatch.is_empty() and records.size()==ref.records.size(),"exact independently constructed named native mesh arrays, transforms, layers, LOD and shadows")
	else:
		var f:=FileAccess.open("user://queen_room_reference.var",FileAccess.WRITE);f.store_var({"pads":pads,"rays":rays,"records":records});f.close()
	print("QUEEN_ROOM_METRICS ",JSON.stringify({"cold":cold,"before":before,"initial":initial,"full":OS.get_static_memory_usage(),"records":records.size()}))
	v.queue_free();await process_frame;await process_frame;done()
