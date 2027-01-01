extends RefCounted
## Native Godot particle conversion for per-camera cosmetic weather only.
## The six original descriptions remain authoritative; gameplay rays and
## clumps continue to run normally. Handhelds retain their tested CPU path.

static func supported()->bool:
	return not OS.has_feature("android") and not OS.has_feature("ios") and not OS.has_feature("web") and DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method() in ["forward_plus","mobile","gl_compatibility"]

static func promote(original:CPUParticles3D,enabled:bool)->GeometryInstance3D:
	if not enabled:return original
	var gpu:=GPUParticles3D.new()
	gpu.convert_from_particles(original)
	gpu.transform=original.transform
	gpu.name=original.name
	gpu.layers=original.layers
	gpu.cast_shadow=original.cast_shadow
	gpu.visible=original.visible
	# World-coordinate weather follows a moving camera; allow the entire
	# emission volume, lifetime drift and fast character/camera movement.
	# Only six seat-private emitters per camera use this bounds.
	gpu.visibility_aabb=AABB(Vector3(-180,-130,-180),Vector3(360,260,360))
	for key in original.get_meta_list():gpu.set_meta(key,original.get_meta(key))
	for group in original.get_groups():gpu.add_to_group(group)
	var parent:=original.get_parent()
	if parent!=null:
		parent.remove_child(original);parent.add_child(gpu)
	original.free()
	return gpu

static func mesh(p)->Mesh:
	return p.get_draw_pass_mesh(0) if p is GPUParticles3D else p.mesh

static func gravity(p,value:Vector3)->void:
	if p is GPUParticles3D:
		var mat:=p.process_material as ParticleProcessMaterial
		if mat.gravity!=value:mat.gravity=value
	else:p.gravity=value

static func velocity(p,direction:Vector3,minimum:float,maximum:float)->void:
	if p is GPUParticles3D:
		var mat:=p.process_material as ParticleProcessMaterial
		if mat.direction!=direction:mat.direction=direction
		if mat.initial_velocity_min!=minimum:mat.initial_velocity_min=minimum
		if mat.initial_velocity_max!=maximum:mat.initial_velocity_max=maximum
	else:
		p.direction=direction;p.initial_velocity_min=minimum;p.initial_velocity_max=maximum
