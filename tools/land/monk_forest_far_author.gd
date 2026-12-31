extends SceneTree
## Exact native far-view extraction from original authored Monk geometry.
const OUT="res://assets/land/monk_forest_mobile_vista.scn"
func _initialize():run.call_deferred()
func copy_visible(node:Node,dst:Node3D,place:Node3D):
	if node is GeometryInstance3D and (node is MeshInstance3D or node is MultiMeshInstance3D) and node.is_visible_in_tree() and node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and (node.visibility_range_end==0.0 or node.visibility_range_end>=145.0):
		var replica:GeometryInstance3D
		if node is MeshInstance3D and node.mesh!=null and node.skin==null:
			replica=MeshInstance3D.new();replica.mesh=node.mesh
			for i in node.get_surface_override_material_count():replica.set_surface_override_material(i,node.get_surface_override_material(i))
		elif node is MultiMeshInstance3D and node.multimesh!=null:
			replica=MultiMeshInstance3D.new();replica.multimesh=node.multimesh
		if replica!=null:
			replica.name="Vista%04d"%dst.get_child_count()
			replica.transform=place.global_transform.affine_inverse()*node.global_transform
			replica.material_override=node.material_override;replica.material_overlay=node.material_overlay
			replica.layers=node.layers;replica.cast_shadow=node.cast_shadow
			replica.visibility_range_begin=node.visibility_range_begin;replica.visibility_range_end=node.visibility_range_end
			replica.visibility_range_begin_margin=node.visibility_range_begin_margin;replica.visibility_range_end_margin=node.visibility_range_end_margin
			replica.visibility_range_fade_mode=node.visibility_range_fade_mode;replica.custom_aabb=node.custom_aabb
			dst.add_child(replica);replica.owner=dst
	for child in node.get_children():copy_visible(child,dst,place)
func run():
	await process_frame
	var path=OS.get_user_data_dir()
	print("MONK QA user data: ",path)
	if not path.ends_with("GA-Dot-20261231-QA"):quit(3);return
	root.mode=Window.MODE_MINIMIZED
	root.disable_3d=true
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	var land=load("res://scripts/world/monk_land.gd")
	var script=load("res://scripts/world/monk_place.gd")
	var place:Node3D=script.new()
	root.add_child(place);place.build(null,false)
	load("res://scripts/world_budget.gd").tidy(place,true)
	var vista:=Node3D.new();vista.name="MonkForestVista"
	var keep:Array=place.made.trees.duplicate();keep.append(place.meditation_guru)
	for child in place.get_children():
		if child not in keep:copy_visible(child,vista,place)
	var g=land.land().g
	vista.set_meta("schema",1);vista.set_meta("land_file",FileAccess.get_sha256(land.FILE))
	vista.set_meta("land",var_to_bytes([g.w,g.d,g.from,g.step,g.h]).hex_encode().sha256_text())
	vista.set_meta("old",var_to_bytes(land.OLD).hex_encode().sha256_text())
	vista.set_meta("lite",true);vista.set_meta("plain",true)
	var plan:Array=[]
	for owner_path in script.PARTS:
		var constants=load(owner_path).get_script_constant_map()
		var keys=constants.keys().map(func(k):return String(k));keys.sort()
		for key in keys:
			if typeof(constants[key])!=TYPE_OBJECT:plan.append([key,constants[key]])
	print("MONK PLAN SHA=",JSON.stringify(plan,"",true,true).sha256_text())
	print("MONK VISTA native nodes=",vista.get_child_count())
	var pack:=PackedScene.new()
	if vista.get_child_count()==0 or pack.pack(vista)!=OK or ResourceSaver.save(pack,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
	print("MONK VISTA SHA=",FileAccess.get_sha256(OUT)," bytes=",FileAccess.get_file_as_bytes(OUT).size())
	place.free();vista.free();quit()
