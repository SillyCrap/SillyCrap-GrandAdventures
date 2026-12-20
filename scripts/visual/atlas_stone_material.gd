extends RefCounted
## Optional material finish for placeable stones, not a shared terrain override.
## Supply imported mipmapped atlas-profile textures from the offline baker.
const PLACEMENT := {
	&"warm": Vector3(.70, .90, .44),
	&"cloud-dock": Vector3(.74, .92, .52),
	&"jade-valley": Vector3(.64, .83, .39),
}


static func finish(base: ShaderMaterial, color: Texture2D, normal: Texture2D, profile: StringName) -> ShaderMaterial:
	if base == null or color == null or not PLACEMENT.has(profile):
		return base
	var settings: Vector3 = PLACEMENT[profile]
	# Duplicate before changing uniforms: shared road/foundation materials must
	# not silently inherit a palette intended for one scene.
	var local_finish := base.duplicate() as ShaderMaterial
	local_finish.set_shader_parameter("tex", color)
	local_finish.set_shader_parameter("scale", settings.x)
	local_finish.set_shader_parameter("roughness", settings.y)
	local_finish.set_shader_parameter("bump", settings.z)
	local_finish.set_shader_parameter("parallax", 0.0)
	local_finish.set_shader_parameter("has_hmap", false)
	local_finish.set_shader_parameter("has_normal_map", normal != null)
	if normal != null:
		local_finish.set_shader_parameter("detail_normal", normal)
	return local_finish
