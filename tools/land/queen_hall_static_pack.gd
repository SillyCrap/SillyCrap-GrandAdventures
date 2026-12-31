extends SceneTree
## Author native scene from current actual source. Source-only, no world edits.
## Write a separate new user:// artifact, never overwrite source.
func _initialize():run.call_deferred()
func take_owner(n:Node,p:Node):
	n.owner=p
	for c in n.get_children():take_owner(c,p)
func mesh_signature(m:Mesh)->Array:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	for i in m.get_surface_count():h.update(var_to_bytes(m.surface_get_arrays(i)))
	return [m.get_aabb(),m.get_surface_count(),h.finish().hex_encode()]
func snapshot(n:Node3D)->Array:
	var row:Array=[n.name,n.transform,n.get_class()]
	if n is GeometryInstance3D:row.append_array([n.custom_aabb,n.cast_shadow,n.layers,n.visibility_range_begin,n.visibility_range_end])
	if n is MeshInstance3D:row.append(mesh_signature(n.mesh))
	if n is MultiMeshInstance3D:
		var mm:MultiMesh=n.multimesh;var xfs:Array=[]
		for i in mm.instance_count:xfs.append(mm.get_instance_transform(i))
		row.append_array([mesh_signature(mm.mesh),mm.instance_count,xfs])
	for c in n.get_children():row.append(snapshot(c))
	return row
func run():
	await process_frame
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("user://") or not args[0].ends_with(".scn") or FileAccess.file_exists(args[0]):quit(1);return
	var output:String=args[0]
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var hall:=Node3D.new();hall.name="QueenHallStatic";root.add_child(hall)
	var yard=load("res://scripts/world/queen_yard.gd");var cave=load("res://scripts/world/queen_cave.gd")
	var spots=load(cave.AT+"spots.res")
	var skin:Material=load("res://scripts/land/skin.gd").material(cave.PLACE,"",true,{"stone":cave.STONE})
	for block in load(cave.AT+"rock_light_hall.res").get_meta("blocks"):
		var mesh:=MeshInstance3D.new();mesh.name="Rock";mesh.mesh=block;mesh.material_override=skin;hall.add_child(mesh,true)
	yard._mushrooms(hall,spots);yard._grow(hall,spots)
	cave.layers(hall,true)
	for g in hall.find_children("*","GeometryInstance3D",true,false):
		if not String(g.name).begins_with("Rock"):g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var distinct:=0
	for child in hall.get_children():
		if child.get_script()!=null:quit(1);return
		if child is MultiMeshInstance3D and child.multimesh.instance_count>1 and child.multimesh.get_instance_transform(0)!=child.multimesh.get_instance_transform(1):distinct+=1
		take_owner(child,hall)
	if distinct==0 or hall.get_child_count()!=49:print("FAIL distinct=",distinct," count=",hall.get_child_count());quit(2);return
	hall.set_meta("schema",1);hall.set_meta("spots",FileAccess.get_sha256(cave.AT+"spots.res"));hall.set_meta("rock",FileAccess.get_sha256(cave.AT+"rock_light_hall.res"))
	var gate=load("res://scripts/bee_latis_path.gd");hall.set_meta("gate",var_to_bytes([gate.ORIGIN,gate.YAW]).hex_encode().sha256_text())
	var pack:=PackedScene.new()
	if pack.pack(hall)!=OK or ResourceSaver.save(pack,output,ResourceSaver.FLAG_COMPRESS)!=OK:quit(3);return
	print("QUEEN NATIVE AUTHOR 49 children, varied MultiMeshes=",distinct," SHA=",FileAccess.get_sha256(output)," bytes=",FileAccess.get_file_as_bytes(output).size())
	hall.free();quit()
