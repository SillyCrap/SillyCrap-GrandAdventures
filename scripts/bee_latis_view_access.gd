extends RefCounted
## The player, not the third-person camera, grants access to the private
## Bee-lantis sky. The GLSL camera-position gate is a second safeguard.
const GROUP := &"beelatis_honey_view_origin"
const LAYER := 20
const MASK := 1 << (LAYER-1)

static func player_inside(city: Node3D, feet: Vector3) -> bool:
	if not is_instance_valid(city) or not feet.is_finite():
		return false
	var local := city.to_local(feet)
	var inward:= -local.z
	var side:=absf(local.x)
	var span:=inward>.42 and inward<48.0 and side<8.2
	var square:=inward>38.1 and inward<48.9 and side<30.25
	return (span or square) and local.y>-9.0 and local.y<15.0

static func apply_view(camera: Camera3D, player: Node3D) -> void:
	if not is_instance_valid(camera):
		return
	if not is_instance_valid(player) or not player.is_inside_tree():
		camera.set_cull_mask_value(LAYER,false)
		return
	var city:=player.get_tree().get_first_node_in_group(GROUP) as Node3D
	camera.set_cull_mask_value(LAYER,player_inside(city,player.global_position))
