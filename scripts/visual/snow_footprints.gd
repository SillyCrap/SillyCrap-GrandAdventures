extends RefCounted
## Local, cosmetic-only switch. Physical packed/cleared snow maps are untouched.
static var _enabled := false
static func enabled() -> bool:
	return _enabled

static func apply(tree: SceneTree, value: bool) -> void:
	_enabled = value
	if ProjectSettings.has_setting("shader_globals/snow_footprints_enabled"):
		RenderingServer.global_shader_parameter_set("snow_footprints_enabled", value)
	if tree != null and not value:
		for node in tree.get_nodes_in_group("snowfx"):
			if node.has_method("clear_decorative_prints"):
				node.clear_decorative_prints()
