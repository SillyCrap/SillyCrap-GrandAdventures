extends SceneTree
## Source-only extraction of the authentic far settlement geometry.
## godot --headless --path . --script res://tools/land/canyon_settlement_vista.gd -- user://canyon_settlement_mobile_vista.res
func _initialize():call_deferred("_run")
func _copy_visual(node:Node, destination:Node3D, place:Node3D, threshold:float)->void:
	if node is GeometryInstance3D and (node is MeshInstance3D or node is MultiMeshInstance3D) and node.visible and node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and (node.visibility_range_end==0.0 or node.visibility_range_end>=threshold):
		var replica:GeometryInstance3D
		if node is MeshInstance3D and node.mesh!=null:
			replica=MeshInstance3D.new();replica.mesh=node.mesh
			for i in node.get_surface_override_material_count():
				replica.set_surface_override_material(i,node.get_surface_override_material(i))
		elif node is MultiMeshInstance3D and node.multimesh!=null:
			replica=MultiMeshInstance3D.new();replica.multimesh=node.multimesh
		if is_instance_valid(replica):
			replica.name="Vista%04d"%destination.get_child_count()
			replica.transform=place.global_transform.affine_inverse()*node.global_transform
			replica.material_override=node.material_override
			replica.material_overlay=node.material_overlay
			replica.layers=node.layers
			replica.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			replica.visibility_range_begin=node.visibility_range_begin
			replica.visibility_range_end=node.visibility_range_end
			replica.visibility_range_begin_margin=node.visibility_range_begin_margin
			replica.visibility_range_end_margin=node.visibility_range_end_margin
			replica.visibility_range_fade_mode=node.visibility_range_fade_mode
			replica.custom_aabb=node.custom_aabb
			destination.add_child(replica);replica.owner=destination
	for child in node.get_children():_copy_visual(child,destination,place,threshold)
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("user://") or not args[0].ends_with(".res") or FileAccess.file_exists(args[0]):quit(1);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var cache=load("res://tools/land/region_bake_cache.gd").new()
	var lower=load("res://scripts/world/lower_slopes.gd")
	if cache.fresh_live_plan("canyon",FileAccess.get_sha256(lower.FILE))==null:quit(1);return
	var place=load("res://scripts/world/canyon_place.gd").new();root.add_child(place);place._settlement(false)
	var view:=Node3D.new();view.name="CanyonSettlementVista"
	var identity:Dictionary=place.vista_identity()
	view.set_meta("identity",identity)
	_copy_visual(place,view,place,place.VISTA_MIN_DRAW)
	var scene:=PackedScene.new()
	print("CANYON VISTA ",view.get_child_count()," ",identity)
	if identity.is_empty() or view.get_child_count()==0 or scene.pack(view)!=OK or ResourceSaver.save(scene,args[0],ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
	print("CANYON VISTA SAVED ",FileAccess.get_sha256(args[0]))
	place.free();view.free();quit(0)
