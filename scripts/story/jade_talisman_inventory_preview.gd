extends TextureRect
## Exact equipped-watch resource, no decorative plaque, only local inventory
## presentation. Created lazily when this particular seat owns the device.
const MODEL:="res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf"
var preview:SubViewport
func build()->bool:
	var packed=load(MODEL) as PackedScene
	if packed==null:return false
	var watch=packed.instantiate() as Node3D
	if watch==null:return false
	var bounds=_bounds(watch,Transform3D.IDENTITY)
	if not bounds.has_volume():
		watch.free();return false
	name="AuthenticJadeChronoTalismanPreview";custom_minimum_size=Vector2(100.,100.);expand_mode=TextureRect.EXPAND_IGNORE_SIZE;stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview=SubViewport.new();preview.name="PersonalTalismanPreviewViewport";preview.size=Vector2i(192,192);preview.own_world_3d=true;preview.transparent_bg=true;preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(preview);texture=preview.get_texture()
	var pivot=Node3D.new();preview.add_child(pivot)
	var scale_=1.25/bounds.size.length()
	watch.scale*=scale_;watch.position-=bounds.get_center()*scale_
	pivot.add_child(watch)
	var e=WorldEnvironment.new();e.environment=Environment.new();e.environment.background_mode=Environment.BG_COLOR;e.environment.background_color=Color.BLACK;e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.environment.ambient_light_color=Color("#ccdfe4");e.environment.ambient_light_energy=.45;preview.add_child(e)
	var key=DirectionalLight3D.new();key.rotation_degrees=Vector3(-38.,-33.,0.);key.light_energy=1.45;key.light_color=Color("#ffe6bc");preview.add_child(key)
	var edge=DirectionalLight3D.new();edge.rotation_degrees=Vector3(25.,148.,0.);edge.light_energy=.65;edge.light_color=Color("#93efc5");preview.add_child(edge)
	var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.36;preview.add_child(cam)
	cam.look_at_from_position(Vector3(1.2,.65,3.4),Vector3.ZERO);cam.current=true
	return true

func _bounds(node:Node,parent:Transform3D)->AABB:
	var at=parent*(node as Node3D).transform if node is Node3D else parent
	var box=AABB()
	if node is MeshInstance3D and node.mesh!=null:box=at*node.get_aabb()
	for child in node.get_children():
		var other=_bounds(child,at)
		if not other.has_volume():continue
		box=box.merge(other) if box.has_volume() else other
	return box
