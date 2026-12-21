extends SceneTree
## Checks actual production meshes, registering/streaming both baked textures.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var level:=Node3D.new()
	root.add_child(level)
	var vista=load("res://scripts/eastern_vale_vista.gd").new().build()
	level.add_child(vista)
	var group: Node3D=vista.add_fold_cards(level)
	var manager:=level.get_node("PhotoVistaResidency")
	manager.set_process(false)
	assert(group.get_child_count()==4 and not group.visible)
	assert(group.find_children("*","CollisionObject3D",true,false).is_empty())
	for i in group.get_child_count():
		var card: MeshInstance3D=group.get_child(i)
		var face:Vector3=(vista.TURTLE_VIEW-card.global_position)*Vector3(1.,0.,1.)
		assert(card.global_basis.z.dot(face.normalized())>.98)
		assert(card.position.x>312.0,"All cards must remain beyond the playable east terrain.")
		var specs: Array=vista.SCENIC_FOLDS+vista.CITY_CARDS
		var fold: Array=specs[i]
		var ground:Vector3=vista._surface_at(fold[0].x,fold[0].y)
		assert(is_equal_approx(card.position.y-card.mesh.size.y*.5,ground.y-1.6))
	# Existing hillside interiors have absolute Y from their shelf. Catch
	# double-addition of the shelf, which manifested as floating lights.
	for label in ["HearthgateSilhouette","FarfoldSilhouette"]:
		var city: MeshInstance3D=vista.get_node(label)
		var arr:=city.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray=arr[Mesh.ARRAY_COLOR]
		var highest_roof:=-INF
		var highest_room:=-INF
		for i in vertices.size():
			if colors[i].a<.2:
				highest_room=maxf(highest_room,vertices[i].y)
			else:
				highest_roof=maxf(highest_roof,vertices[i].y)
		assert(highest_room>-INF and highest_room<highest_roof-1.0)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.global_position=vista.TURTLE_VIEW
	cam.make_current()
	manager.watch(root)
	for frame in 160:
		manager.poll(.15)
		if manager.is_resident(group):
			break
		await process_frame
	assert(manager.is_resident(group) and group.visible)
	assert(vista._city_fallback.get_shader_parameter(&"has_card"))
	manager._process(.42)
	assert(vista._city_fallback.get_shader_parameter(&"photo_residency")>=.52)
	for route in ["HearthgateCauseway","FarfoldCauseway"]:
		var floor: MeshInstance3D=vista.get_node(route)
		assert(floor and not floor.material_override.get_shader_parameter(&"city_card_fallback"))
	for card: MeshInstance3D in group.get_children():
		var texture: Texture2D=card.material_override.get_shader_parameter(&"ridge_image")
		assert(texture!=null and texture.get_width()>=1900)
	cam.global_position=Vector3.ZERO
	for frame in 20:
		manager.poll(.15)
	assert(not manager.is_resident(group) and not group.visible)
	assert(not vista._city_fallback.get_shader_parameter(&"has_card"))
	for card: MeshInstance3D in group.get_children():
		assert(card.material_override.get_shader_parameter(&"ridge_image")==null)
	print("EASTERN FOLDS PASS: no collision, raised foothold matches mesh, 4 high-resolution textures and residency and unloading")
	quit()
