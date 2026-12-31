extends SceneTree
## Exact authentic Bog mouth source, original native body and visual growth.
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->void:
	good+=int(ok);bad+=int(not ok);print("BOG_MOUTH ","PASS " if ok else "FAIL ",what)
func hash_data(x:Variant)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(x));return h.finish().hex_encode()
func mesh_stamp(m:Mesh)->Array:
	var rows:Array=[]
	if m is ArrayMesh:
		for i in m.get_surface_count():rows.append(m.surface_get_arrays(i))
	return [m.get_class(),m.get_aabb(),hash_data(rows)]
func visual(n:Node)->Array:
	var out:Array=[]
	if n is GeometryInstance3D and n is Node3D:
		var data:Array=[n.get_class(),n.transform,n.visibility_range_begin,n.visibility_range_end,n.custom_aabb,n.cast_shadow]
		if n is MeshInstance3D and n.mesh!=null:data.append(mesh_stamp(n.mesh))
		elif n is MultiMeshInstance3D:
			var m:MultiMesh=n.multimesh;var xf:Array=[]
			for i in m.instance_count:xf.append(m.get_instance_transform(i))
			data.append([mesh_stamp(m.mesh),xf,m.instance_count])
		if n.material_override is ShaderMaterial:data.append(n.material_override.shader.resource_path)
		out.append(data)
	for child in n.get_children():out.append_array(visual(child))
	return out
func support(n:Node3D)->String:
	var b:StaticBody3D=n.get_node("Rock");var col:CollisionShape3D=b.get_child(0)
	return hash_data([b.transform,col.transform,col.shape.get_faces(),col.shape.backface_collision])
func rays()->Array:
	var out:Array=[]
	for z in range(-142,-125):
		for x in range(-196,-169):
			var at:=Vector3(x,-29,z);var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*25.,at-Vector3.UP*8.,1))
			if not h.is_empty():out.append([h.position,h.normal])
	return out
func run()->void:
	await process_frame
	if OS.get_environment("XDG_DATA_HOME").is_empty() or not OS.get_user_data_dir().begins_with(OS.get_environment("XDG_DATA_HOME")):quit(3);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1;load("res://scripts/mats.gd").set_handheld_materials(true)
	var cold:bool="--bog-mouth-cold" in OS.get_cmdline_user_args()
	var before:=OS.get_static_memory_usage();var n=load("res://scripts/world/bog_cave.gd").build(cold);root.add_child(n)
	await physics_frame;await physics_frame
	var initial:=OS.get_static_memory_usage();var collision:=support(n);var trace:=rays()
	check(trace.size()>100 and is_instance_valid(n.glow) and n.get_node("Rock") is StaticBody3D,"actual native mouth collision and active sneeze glow")
	if cold:
		var f:=FileAccess.open("user://bog_mouth_reference.var",FileAccess.READ);var ref:Dictionary=f.get_var();f.close()
		check(n.picture_pending() and visual(n).is_empty(),"authentic original mouth visual payload absent")
		check(collision==ref.collision and trace==ref.trace,"exact original native cave rock contact before publication")
		var rock_id:int=n.get_node("Rock").get_instance_id();var glow_id:int=n.glow.get_instance_id()
		n.ensure_picture_arrival(Vector3(-275,-28,-11));check(n.picture_pending(),"hidden home remains cold")
		var wood=load("res://scripts/world/stump_wood.gd");var pos:Vector2=wood.TRACK[4]
		var crack:=Vector3(pos.x,wood.ground_y(pos.x,pos.y),pos.y)
		check(not n._near(load("res://scripts/world/stump_home.gd").FIRE,n.LEAD) and n._near(crack,n.LEAD),"actual screened hidden crack source triggers before open Bog view; true home remains cold")
		n.ensure_picture_arrival(BeeCavePassage.MOUTH)
		check(not n.picture_pending() and visual(n)==ref.visual,"exact original native geometry, transforms, LOD, shaders and all growth instances")
		check(rock_id==n.get_node("Rock").get_instance_id() and glow_id==n.glow.get_instance_id(),"same real Rock and sneeze glow objects")
		await physics_frame;await physics_frame
		check(support(n)==ref.collision and rays()==ref.trace,"native physical mouth route unchanged")
	else:
		var f:=FileAccess.open("user://bog_mouth_reference.var",FileAccess.WRITE);f.store_var({"collision":collision,"trace":trace,"visual":visual(n)});f.close()
	print("BOG_MOUTH_METRICS ",JSON.stringify({"cold":cold,"before":before,"initial":initial,"full":OS.get_static_memory_usage(),"visual":visual(n).size(),"rays":trace.size()}))
	print("BOG_MOUTH_RESULT ",good,"/",good+bad);quit(1 if bad else 0)
