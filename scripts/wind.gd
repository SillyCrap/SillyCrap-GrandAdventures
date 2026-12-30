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


## Ordinary paths and towns are sheltered; the named open dock aprons and
## the summit shoulder can still have full weather gusts. World coordinates
## are used (not the active seat), so split-screen sees consistent wind.
const SHELTERED_EXPOSURE := 0.28

static func _dock_exposure(at: Vector3, center: Vector3, inner: float, outer: float) -> float:
	return 1.0 - smoothstep(inner, outer, at.distance_to(center))

static func exposure(at: Vector3) -> float:
	var sheltered := SHELTERED_EXPOSURE
	if at.z > -220.0:
		sheltered = lerpf(sheltered,0.20,_dock_exposure(at,Vector3(0,1,3),16.0,43.0))
		sheltered = lerpf(sheltered,0.14,_dock_exposure(at,Vector3(-124,-32,-69),20.0,54.0))
		sheltered = lerpf(sheltered,0.10,_dock_exposure(at,Vector3(-175,-30,-120),28.0,57.0))
	var open := smoothstep(145.0,190.0,at.y) * (1.0 - smoothstep(-920.0,-790.0,at.z))
	if at.z > -220.0:
		open = maxf(open, _dock_exposure(at,Vector3(52,32,-98),20.0,48.0))
		open = maxf(open, _dock_exposure(at,Vector3(297,37.31,-108.4),25.0,58.0))
		open = maxf(open, _dock_exposure(at,Vector3(311,41,-45),20.0,52.0))
	elif at.z > -710.0:
		open = maxf(open, _dock_exposure(at,Vector3(-204,84,-500),16.0,46.0))
		open = maxf(open, _dock_exposure(at,Vector3(-100,116,-522),14.0,30.0))      # Wind-Bell Fortress, on its crag
	else:
		open = maxf(open, _dock_exposure(at,Vector3(-217,172.43,-882),19.0,47.0))
		open = maxf(open, _dock_exposure(at,Vector3(-203,225,-861.75),20.0,50.0))
		open = maxf(open, _dock_exposure(at,Vector3(-157,225,-911.45),20.0,50.0))
		open = maxf(open, _dock_exposure(at,Vector3(65,205,-972),25.0,55.0))
	return lerpf(sheltered,1.0,open)


## Continuous field of local lulls and gusts. Adjacent locations share
## the breeze naturally, while distant zones reach peaks at different times.
static func local_exposure(at:Vector3,seconds:float)->float:
	var ceiling:=exposure(at)
	var phase:=at.x*0.021+at.z*0.017+at.y*0.009
	var pulse:=0.64*sin(seconds*0.23+phase)+0.36*sin(seconds*0.49-phase*0.83)
	var activity:=smoothstep(-0.58,0.65,pulse)
	var floor_:=0.18*smoothstep(SHELTERED_EXPOSURE,1.0,ceiling)
	return lerpf(floor_,ceiling,activity)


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
		RenderingServer.global_shader_parameter_set("wind", current * SHELTERED_EXPOSURE)


## The wind at a place (a little stronger and weaker from place to place).
func at(pos: Vector3) -> Vector3:
	var w := current * local_exposure(pos,t) * (1.0 + 0.35 * noise.get_noise_3d(pos.x, pos.z, t * 3.0)) * lerpf(1.0, 0.035, 1.0 if indoors(pos) else shelter_at(pos))
	for d in draughts: if is_instance_valid(d): w += d.draught(pos)
	return w


## What sucks or blows by itself: whatever's in here has draught(pos) -> Vector3 (a hidden gate: scripts/dungeons/portal_pull.gd).
var draughts: Array = []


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
