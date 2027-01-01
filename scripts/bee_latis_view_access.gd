extends RefCounted
## The player, not the third-person camera, grants access to the private
## Bee-lantis sky. The GLSL camera-position gate is a second safeguard.
const GROUP := &"beelatis_honey_view_origin"
const LAYER := 20
const MASK := 1 << (LAYER-1)
const OUTSIDE_LAYER := 16      # and what everybody else sees there instead: cloud, and the tip of something golden (scripts/world/hollow_cloud.gd)
const OUTSIDE := 1 << (OUTSIDE_LAYER-1)
const CLIFFS_LAYER := 10       # the cliffs round the city, as they are from inside: apart from the rest of it, because the light on them's another (scripts/world/bee_bowl.gd)
const CLIFFS := 1 << (CLIFFS_LAYER-1)
## On whoever has come in by the gate. It's a holy place, and nobody sees any of it from outside: not from the mountain, not off a dolphin, not by
## standing on the rim of the bowl it's in. So being near isn't enough: you have to have walked in (or stood on something of theirs).
const CAME_IN := &"bee_lantis_came_in"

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

## Is [player] in the city, having come in by the gate? (Asked every frame: it also notes who has just come in, and who's gone.)
static func came_in(city: Node3D, player: Node3D) -> bool:
	# Actual city test provider keeps all ordinary cameras out until the
	# campaign seal opens, even if a non-visiting pet reaches its bounds.
	var provider:=city
	while is_instance_valid(provider) and not provider.has_meta("bee_lantis_test_lease"):
		provider=provider.get_parent() as Node3D
	if is_instance_valid(provider):
		var id:int=provider.get_meta("bee_lantis_test_lease")
		var lease=instance_from_id(id) if is_instance_id_valid(id) else null
		if not is_instance_valid(lease) or not lease.owns(player):
			if is_instance_valid(player) and player.has_meta(CAME_IN):player.remove_meta(CAME_IN)
			return false
	if not is_instance_valid(player) or not player.is_inside_tree() or not player_inside(city,player.global_position):
		if is_instance_valid(player) and player.has_meta(CAME_IN): player.remove_meta(CAME_IN)
		return false
	if not player.has_meta(CAME_IN):
		var local := city.to_local(player.global_position)
		var side := absf(local.x)
		var on_the_way := local.z>=-3.0 or (local.z>-48.9 and local.y>-9.0 and local.y<9.0 and side<(30.25 if local.z<-38.1 else 8.2))
		if on_the_way: player.set_meta(CAME_IN,true)
	return player.has_meta(CAME_IN)

static func apply_view(camera: Camera3D, player: Node3D) -> void:
	if not is_instance_valid(camera):
		return
	if not is_instance_valid(player) or not player.is_inside_tree():
		camera.set_cull_mask_value(LAYER,false)
		camera.set_cull_mask_value(CLIFFS_LAYER,false)
		camera.set_cull_mask_value(OUTSIDE_LAYER,true)
		return
	var city:=player.get_tree().get_first_node_in_group(GROUP) as Node3D
	var inside:=came_in(city,player)
	camera.set_cull_mask_value(LAYER,inside)
	camera.set_cull_mask_value(CLIFFS_LAYER,inside)
	camera.set_cull_mask_value(OUTSIDE_LAYER,not inside)
