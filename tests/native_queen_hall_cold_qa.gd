extends SceneTree
class Seat extends Node3D:
	var roster_dormant:=false
	var vp:SubViewport
class Host extends Node3D:
	var players:Array=[]
	func all_pets()->Array:return players
	func is_playing()->bool:return true
var checks:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1;bad+=int(not ok);print("PASS " if ok else "FAIL ",label);return ok
func done():print("QUEEN COLD NATIVE ",checks-bad,"/",checks);quit(int(bad>0))
func material_signature(mat:Material)->Array:
	if mat==null:return []
	if mat is ShaderMaterial:
		var vals:Dictionary={}
		for row in mat.shader.get_shader_uniform_list():
			var v=mat.get_shader_parameter(row.name)
			if v is Resource:v=v.resource_path
			if v!=null:vals[row.name]=v
		return [mat.shader.code.sha256_text(),vals]
	return [mat.get_class()]
func mesh_signature(m:Mesh)->Array:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);var mats:Array=[]
	for i in m.get_surface_count():h.update(var_to_bytes(m.surface_get_arrays(i)));mats.append(material_signature(m.surface_get_material(i)))
	return [m.get_aabb(),m.get_surface_count(),h.finish().hex_encode(),mats]
func snapshot(n:Node3D)->Array:
	var row:Array=[n.name,n.transform,n.get_class()]
	if n is GeometryInstance3D:row.append_array([n.custom_aabb,n.cast_shadow,n.layers,n.visibility_range_begin,n.visibility_range_end,n.visibility_range_begin_margin,n.visibility_range_end_margin,material_signature(n.material_override)])
	if n is MeshInstance3D:row.append(mesh_signature(n.mesh))
	if n is MultiMeshInstance3D:
		var mm:MultiMesh=n.multimesh;var xfs:Array=[]
		for i in mm.instance_count:xfs.append(mm.get_instance_transform(i))
		row.append_array([mesh_signature(mm.mesh),mm.instance_count,xfs])
	for c in n.get_children():row.append(snapshot(c))
	return row
func payload(hall:Node3D)->Array:
	var out:Array=[]
	for n in hall.get_children():
		if String(n.name).begins_with("Rock") or String(n.name).begins_with("HoneyCaps") or String(n.name).begins_with("Grown_"):out.append(snapshot(n))
	return out
func support()->Array:
	var out:Array=[]
	for at:Vector3 in BeeCavePassage.ROUTE:
		var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*1.8,1))
		if not hit.is_empty():out.append([hit.position,hit.normal])
	return out
func rss_kb()->int:
	var f=FileAccess.open("/proc/self/status",FileAccess.READ)
	if f==null:return -1
	while not f.eof_reached():
		var line:=f.get_line()
		if line.begins_with("VmRSS:"):f.close();return line.substr(6).strip_edges().get_slice(" ",0).to_int()
	f.close();return -1
func run():
	await process_frame
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var cave_script=load("res://scripts/world/queen_cave.gd")
	var valley_script=load("res://scripts/valley.gd")
	var interest=load("res://scripts/world/spawn_region_interest.gd").select({},{ "kind":"adventure","data":{"fresh":true,"host":false}},true)
	var eager:bool="reference" in OS.get_cmdline_user_args()
	var host:=Host.new();host.name="Main";root.add_child(host)
	for i in 5:
		var p:=Seat.new();host.add_child(p);p.global_position=interest.points[0]+Vector3(i,0,0);host.players.append(p)
	var before:=OS.get_static_memory_usage();var before_rss:=rss_kb();var stamp:=Time.get_ticks_msec()
	var valley:Node3D=valley_script.new();host.add_child(valley)
	valley._cavern(null,false,{} if eager else interest)
	var cave:Node3D=valley.cave_chamber
	load("res://scripts/world_budget.gd").tidy(cave,true)
	await physics_frame;await physics_frame
	var after:=OS.get_static_memory_usage()
	print("QUEEN BUILD eager=",eager," ms=",Time.get_ticks_msec()-stamp," before=",before," after=",after," delta=",after-before," RSS_before_kb=",before_rss," RSS_after_kb=",rss_kb())
	check(is_instance_valid(valley.cave_chamber) and is_instance_valid(valley.turtle) and is_instance_valid(valley.queen_prompt) and is_instance_valid(cave.get_node_or_null("GrandBeeLatisGate")),"original cave/turtle/prompt/gate identity")
	check(cave.get_node_or_null("CaveFloor") is StaticBody3D and is_instance_valid(cave.hall.get_node_or_null("WaxThrone")),"original floor and opening throne still present")
	var floor:=support()
	var pads=load("res://scripts/upper_route_checkpoints.gd")._seat_pads(root.world_3d.direct_space_state,Vector3(-205,-57.98,-199),{})
	check(floor.size()>=6,"actual original passage floor rays")
	check(pads.size()==5,"actual original all five saved cave pads")
	var original:Dictionary={"floor":floor,"pads":pads}
	if eager:
		original.scene=payload(cave.hall)
		check(original.scene.size()==49,"actual original complete hall payload")
		var f:=FileAccess.open("user://queen_actual_reference.var",FileAccess.WRITE);f.store_var(original);f.close()
		host.free();done();return
	check(cave._hall_cold and not ResourceLoader.has_cached(cave_script.HALL_STATIC_PATH) and payload(cave.hall).is_empty(),"fresh actual home leaves entire 49-node hall visual payload cold")
	check(not cave._hall_attempted,"fresh no native payload request")
	for i in 5:
		var points:=PackedVector3Array()
		for j in 5:points.append(interest.points[0]+Vector3(j,0,0))
		points[i]=pads[i]
		check(not cave_script.may_defer_hall({"ordinary_continue":true,"points":points}),"actual saved cave pad forces eager for seat %d"%(i+1))
	var f:=FileAccess.open("user://queen_actual_reference.var",FileAccess.READ)
	if not check(f!=null,"eager independent actual cave reference present"):done();return
	var reference:Dictionary=f.get_var();f.close()
	check(floor==reference.floor and pads==reference.pads,"cold actual passage support and saved pads exact before any visual load")
	var cold_mem:=OS.get_static_memory_usage();var cold_rss:=rss_kb();var c_t:=Time.get_ticks_msec()
	# A real independent local current root camera enters just the
	# prefetch buffer while every gameplay seat is still at fresh home.
	root.disable_3d=true # Keep native renderer/resource buffers; no expensive repeated test viewport draw.
	var camera:=Camera3D.new();host.add_child(camera);camera.global_position=Vector3(-181.,-30.,-40.);camera.make_current()
	print("QUEEN CAMERA current=",camera.is_current()," process=",cave.is_processing()," pos=",camera.global_position)
	cave._process(0.)
	print("QUEEN PREFETCH attempted=",cave._hall_attempted," request=",cave._hall_request)
	while cave._hall_cold and Time.get_ticks_msec()-c_t<20000:
		await process_frame
	check(cave._hall_attempted and not cave._hall_cold,"actual independent camera triggers standard native prefetch before cave mouth")
	check(not cave._hall_request,"native request consumed")
	var current:=payload(cave.hall)
	check(current==reference.scene,"all exact original 49 hall payload geometry, transforms, layers, LOD, shadow and selected material uniforms")
	check(cave.hall.get_node("Rock").mesh.resource_path.begins_with(cave_script.HALL_STATIC_PATH) or cave.hall.get_node("HoneyCaps0/Near").mesh.resource_path.begins_with(cave_script.HALL_STATIC_PATH),"native actual authored PackedScene used, not fallback")
	print("QUEEN WARM elapsed_ms=",Time.get_ticks_msec()-c_t," resident_delta=",OS.get_static_memory_usage()-cold_mem," RSS_delta_kb=",rss_kb()-cold_rss)
	# Advance the fifth actual seat through the cave; all physical support
	# and original gameplay owner references remain unchanged.
	host.players[4].global_position=BeeCavePassage.MOUTH
	await physics_frame
	check(support()==reference.floor and load("res://scripts/upper_route_checkpoints.gd")._seat_pads(root.world_3d.direct_space_state,Vector3(-205,-57.98,-199),{})==reference.pads,"real route and all five pads unchanged after seat arrival")
	check(is_instance_valid(cave.hall.get_node_or_null("WaxThrone")) and valley.turtle==cave.turtle and is_instance_valid(cave.get_node_or_null("GrandBeeLatisGate")),"original opening references preserved")
	host.free();done()
