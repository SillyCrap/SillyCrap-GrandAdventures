extends Node
## The wind over the mountain (an autoload, "Wind"): a steady breeze from the north-west that swings about a bit,
## with gusts rolling through now and then. Everything that moves in the wind asks it:
## falling snow, powder blowing along the ground, trees, prayer flags, the pets' tails and scarves.
## It's also a global shader parameter, "wind" (vec3, m/s), for anything drawn by a shader.

var base_dir := Vector3(0.75, 0, 0.66).normalized()
var base := 2.2                 # m/s on a calm moment
var power := 1.0                # the weather: 0.4 a still day .. 2.2 a blizzard (Medusa's doing)
var gustiness := 1.0
var current := Vector3.ZERO     # right now, here and everywhere
var gust := 0.0                 # 0 calm .. 1 a big gust
var t := 0.0
var noise := FastNoiseLite.new()
var shader_ready := false


func _ready() -> void:
	noise.frequency = 0.04
	noise.seed = 5
	# Global queries synchronize with the render thread and are editor only.
	if not ProjectSettings.has_setting("shader_globals/wind"):
		RenderingServer.global_shader_parameter_add("wind", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
	shader_ready = true
	_step(0.0)


func _process(dt: float) -> void:
	_step(dt)


func _step(dt: float) -> void:
	t += dt
	# gusts: a slow swell that now and then tips over into a real blast
	var swell := sin(t * 0.21) * 0.5 + sin(t * 0.53 + 1.3) * 0.3 + sin(t * 1.7) * 0.1
	gust = clampf((swell - 0.35) * 2.2, 0.0, 1.0)
	var heading := base_dir.rotated(Vector3.UP, sin(t * 0.07) * 0.35)        # the wind backs and veers
	current = heading * (base * power + gust * 7.0 * gustiness + (swell * 0.5 + 0.5) * 1.2 * power)
	if shader_ready:
		RenderingServer.global_shader_parameter_set("wind", current)


## The wind at a place (a little stronger and weaker from place to place).
func at(pos: Vector3) -> Vector3:
	return current * (1.0 + 0.35 * noise.get_noise_3d(pos.x, pos.z, t * 3.0)) * lerpf(1.0, 0.035, 1.0 if indoors(pos) else shelter_at(pos))


## Houses you can walk into: whatever's in here has indoors(pos) -> bool. No wind or snow in there. (Not the same as shelter_at(), which is
## for caves: that changes the light too.)
var rooms: Array = []

func indoors(pos: Vector3) -> bool:
	for r in rooms: if is_instance_valid(r) and r.indoors(pos): return true
	return false


func shelter_at(pos: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var gym := CaveShelter.bear_gym_amount(pos)
	var owner := get_tree().get_first_node_in_group(CaveShelter.OWNER_GROUP)
	if owner == null:
		return gym
	var shelter := owner.get("cave_shelter") as CaveShelter
	return maxf(gym, shelter.amount(pos)) if shelter != null else gym


func strength() -> float:
	return current.length()
