extends RefCounted
## Local, cosmetic-only switch. Do not change Wind, collisions, character physics or game simulation.
static var _enabled := false
static func enabled() -> bool:
	return _enabled

static func apply(tree: SceneTree, value: bool) -> void:
	_enabled = value
	if ProjectSettings.has_setting("shader_globals/asset_physics_enabled"):
		RenderingServer.global_shader_parameter_set("asset_physics_enabled", value)
	if tree != null and not value:
		for node in tree.get_nodes_in_group("trees"):
			if node.has_method("reset_decorative_sway"):
				node.reset_decorative_sway()
