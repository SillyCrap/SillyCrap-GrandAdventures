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
	var clouds:=inward>3.0 and inward<112.0 and side<62.0      # (the way over the clouds, and wherever one's fetching you from: scripts/world/fun_clouds.gd)
	var stair:=inward>-46.0 and inward<=3.0 and side<5.2 and local.y>-27.0 and local.y<6.6      # (coming up out of the mountain: so there's never a moment when the sky changes)
	return stair or ((span or square or clouds) and local.y>-34.0 and local.y<24.0)

static func apply_view(camera: Camera3D, player: Node3D) -> void:
	if not is_instance_valid(camera):
		return
	if not is_instance_valid(player) or not player.is_inside_tree():
		camera.set_cull_mask_value(LAYER,false)
		return
	var city:=player.get_tree().get_first_node_in_group(GROUP) as Node3D
	camera.set_cull_mask_value(LAYER,player_inside(city,player.global_position))
