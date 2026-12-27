extends Control
## Isolated interactive proof of geometry-conditioned rendering, not an
## image filter. No gameplay scene, save, camera, lights or material modified.
signal close_requested
const ORIGINALS = [
	preload("res://assets/models/props/honey_jar.glb"),
	preload("res://assets/models/kit/boulders.glb"),
	preload("res://assets/models/kit/lantern_post.glb"),
]
const OFFSETS = [Vector3(-.4,0,-.1),Vector3(1.05,0,-.48),Vector3(-1.15,0,-.75)]
const EXTENTS = [1.05,1.7,2.1]
const SHADER = preload("res://shaders/neural_shading.gdshader")
const LIGHTING = preload("res://scripts/visual/neural_shading_lighting.gd")
const WEIGHT_IMAGE = preload("res://assets/neural_shading/weights.res")
const LATENT_A = preload("res://assets/neural_shading/latent_a.res")
const LATENT_B = preload("res://assets/neural_shading/latent_b.res")
const PROXY_IMAGES = [preload("res://assets/neural_shading/proxy0.res"),preload("res://assets/neural_shading/proxy1.res"),preload("res://assets/neural_shading/proxy2.res"),preload("res://assets/neural_shading/proxy3.res"),preload("res://assets/neural_shading/proxy4.res"),preload("res://assets/neural_shading/proxy5.res"),preload("res://assets/neural_shading/proxy6.res"),preload("res://assets/neural_shading/proxy7.res")]
var viewport: SubViewport
var camera: Camera3D
var sun: DirectionalLight3D
var materials: Array = []
var neural := true
var status: Label
var switch: Button
var preset := 0
var orbit := 0.0
var atlases: Array[Texture2D] = []

func _ready() -> void:
	custom_minimum_size = Vector2(650,450)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var backing := ColorRect.new()
	backing.color=Color("#111923")
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backing)
	var column:=VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation",6)
	add_child(column)
	status=Label.new()
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	var holder:=SubViewportContainer.new()
	holder.stretch=true
	holder.size_flags_vertical=Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size=Vector2(320,200)
	column.add_child(holder)
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.size=Vector2i(640,400)
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	holder.add_child(viewport)
	var world:=Node3D.new();viewport.add_child(world)
	var environment:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#203043")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(0.40,0.55,0.8)
	e.ambient_light_energy=0.32
	environment.environment=e
	world.add_child(environment)
	var fixture:=_build_fixture(world)
	camera=Camera3D.new()
	camera.fov=30.0
	camera.current=true
	world.add_child(camera)
	sun=DirectionalLight3D.new()
	sun.light_energy=2.4
	sun.light_color=Color(1,.9,.76)
	sun.shadow_enabled=true
	world.add_child(sun)
	var weights:=ImageTexture.create_from_image(WEIGHT_IMAGE)
	var a:=ImageTexture.create_from_image(LATENT_A)
	var b:=ImageTexture.create_from_image(LATENT_B)
	for image in PROXY_IMAGES: atlases.append(ImageTexture.create_from_image(image))
	_collect(fixture,weights,a,b)
	var buttons:=HBoxContainer.new();buttons.alignment=BoxContainer.ALIGNMENT_CENTER;column.add_child(buttons)
	switch=_button(buttons,"Neural: ON",_toggle)
	_button(buttons,"Rotate ←",func(): _orbit(-0.35))
	_button(buttons,"Rotate →",func(): _orbit(0.35))
	_button(buttons,"Next lighting",_next_light)
	_button(buttons,"Close",_close)
	_update()
	switch.grab_focus()

func _button(parent:Control, label:String, callback:Callable) -> Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(100,40);parent.add_child(b);b.pressed.connect(callback);return b

# Normalise the exact source assets with the same bounding-box rule as
# the offline capture. No duplicate GLBs or authored original texture edits.
func _build_fixture(parent:Node3D) -> Node3D:
	var fixture:=Node3D.new()
	parent.add_child(fixture)
	for i in range(ORIGINALS.size()):
		var holder:=Node3D.new()
		fixture.add_child(holder)
		var asset:=ORIGINALS[i].instantiate() as Node3D
		holder.add_child(asset)
		var meshes:Array[MeshInstance3D]=[]
		_meshes(asset,meshes)
		var bounds:=AABB()
		var first:=true
		for mesh in meshes:
			var rel:=holder.global_transform.affine_inverse()*mesh.global_transform
			var box:=rel*mesh.get_aabb()
			bounds=box if first else bounds.merge(box)
			first=false
			mesh.name="Neural%d_%s"%[i+1,mesh.name]
		assert(not first)
		var factor:float=EXTENTS[i]/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
		var center:=bounds.get_center()
		center.y=bounds.position.y
		holder.scale=Vector3.ONE*factor
		holder.position=OFFSETS[i]-center*factor
	var floor:=MeshInstance3D.new()
	floor.name="Neural4_Snow"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(8,8)
	floor.mesh=plane
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(.8,.88,.98)
	material.roughness=.8
	floor.material_override=material
	fixture.add_child(floor)
	return fixture

func _meshes(node:Node,found:Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh!=null: found.append(node)
	for child in node.get_children(): _meshes(child,found)

func _collect(node:Node, weights:Texture2D,a:Texture2D,b:Texture2D) -> void:
	if node is MeshInstance3D and str(node.name).begins_with("Neural"):
		var mesh:=node as MeshInstance3D
		var id:=int(str(mesh.name).substr(6,1))
		if id>=1 and id<=4:
			var m:=ShaderMaterial.new();m.shader=SHADER
			m.set_shader_parameter("weights",weights)
			m.set_shader_parameter("latent_a",a)
			m.set_shader_parameter("latent_b",b)
			m.set_shader_parameter("material_id",id)
			materials.append({"mesh":mesh,"original":mesh.material_override,"neural":m,"cast":mesh.cast_shadow,"id":id})
	for child in node.get_children(): _collect(child,weights,a,b)

func _toggle() -> void:
	neural=not neural
	_update()
func _orbit(amount:float) -> void:
	orbit+=amount
	_update()
func _next_light() -> void:
	preset=(preset+1)%LIGHTING.PRESETS.size()
	orbit=0
	_update()

static func _godot_axis(v:Vector3) -> Vector3:
	return Vector3(v.x,v.z,-v.y)

func _update() -> void:
	var state:Dictionary=LIGHTING.PRESETS[preset]
	var cp:=_godot_axis(state.camera).rotated(Vector3.UP,orbit)
	camera.position=cp
	camera.look_at(_godot_axis(Vector3(0,.15,.72)),Vector3.UP)
	var light_dir:=_godot_axis(state.light).normalized()
	sun.look_at_from_position(light_dir*5,Vector3.ZERO,Vector3.UP)
	sun.visible=not neural
	for entry:Dictionary in materials:
		var m:ShaderMaterial=entry.neural
		m.set_shader_parameter("proxy_depth",atlases[preset])
		m.set_shader_parameter("light_blender",state.light)
		var mesh:MeshInstance3D=entry.mesh
		mesh.material_override=m if neural else entry.original
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if neural else entry.cast
	switch.text="Neural: ON" if neural else "Neural: OFF"
	status.text=("Learned material + lighting from geometry; isolated trained asset sample" if neural else "Original game asset materials + conventional Godot lighting")+" | Light %d / %d"%[preset+1,LIGHTING.PRESETS.size()]

func _close() -> void:
	close_requested.emit()
	# Settings page owns and removes this viewport on exit.
