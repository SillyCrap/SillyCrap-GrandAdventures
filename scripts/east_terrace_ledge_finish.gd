extends RefCounted
## The render-only rim around a terrace's snow slab. Leave the top stamp
## mesh, water gap and the collision shape to their original builders.
static var _finish: ShaderMaterial

static func apply(cap: StaticBody3D) -> void:
	if not is_instance_valid(cap):
		return
	for part in cap.get_children():
		var rim := part as MeshInstance3D
		if not rim or not rim.mesh is BoxMesh:
			continue
		if _finish==null:
			_finish=ShaderMaterial.new()
			_finish.shader=preload("res://shaders/east_terrace_ledge.gdshader")
			_finish.set_shader_parameter("stone_color",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
			_finish.set_shader_parameter("stone_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
			_finish.set_shader_parameter("snow_color",preload("res://assets/shared/world_detail/snow_02_color.webp"))
			_finish.set_shader_parameter("snow_normal",preload("res://assets/shared/world_detail/snow_02_normal.webp"))
		rim.material_override=_finish
