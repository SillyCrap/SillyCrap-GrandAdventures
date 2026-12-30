extends RefCounted
## How cold it is, everywhere in the lower world: what decides where there's snow, brown winter grass, thawing mud or green. One answer for all the
## pieces of land, so that nothing changes at a border: it changes with the height, the sun and the valley you're in. Lantern Town, the Ice Canyon and
## Cloud Dock are in the snow, Jade Valley and the Honey Bog are green, and the road between them goes from the one to the other in about fifty metres.
##
## A land asks for it with "climate": true in its order (works.gd, settle; skin.gd). The lower slopes' bake reads the numbers here out of this file
## (tools/land/sculpt_lower.py), and the ground's shader gets them from skin.gd: change them here and nowhere else, then run tools/land/lower.sh.

## Below the first height it never snows, above the second it always does.
const BAND := [-26.0, -7.0]
## [how many metres lower it feels, from x, to x (that's where it's all there), from z, to z]: over Jade Valley and the bog; on the sunny side, at the farm; south, over the valley city
const VALLEY := [26.0, -58.0, -100.0, -260.0, -200.0]
const SUN := [38.0, 28.0, 56.0, -170.0, -110.0]
const SOUTH := [12.0, 70.0, 130.0]
## Where hot water comes up and runs off through the snow (the monks' forest): x, z, and how far beside it there's never any. Over the next THAWS metres it's thawing, and then it's winter again.
const HOT := [Vector3(-99.6, -475.0, 4.2), Vector3(-97.6, -463.0, 6.5), Vector3(-96.2, -453.0, 7.5), Vector3(-98.6, -443.0, 8.5), Vector3(-101.6, -431.0, 9.5), Vector3(-107.0, -421.0, 10.0), Vector3(-116.0, -410.0, 9.0), Vector3(-123.0, -402.6, 7.0)]
const THAWS := 9.0
const PATCHY := 3.4                       # metres: how much higher or lower the snow starts from one spot to the next


## 0 where it's always green, 1 where there's always snow; between them it's thawing. [y] is how high it is there.
static func cold(x: float, z: float, y: float) -> float: return smoothstep(BAND[0], BAND[1], y - warmth(x, z)) * (1.0 - hot(x, z))


## 1 right by the hot water, 0 where you don't notice it any more.
static func hot(x: float, z: float) -> float:
	if x < -150.0 or x > -70.0 or z < -496.0 or z > -374.0: return 0.0
	var best := 1e9; var p := Vector2(x, z)
	for i in HOT.size() - 1:
		var a := Vector2(HOT[i].x, HOT[i].y); var b := Vector2(HOT[i + 1].x, HOT[i + 1].y); var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0); best = minf(best, p.distance_to(a.lerp(b, t)) - lerpf(HOT[i].z, HOT[i + 1].z, t))
	return 1.0 - smoothstep(0.0, THAWS, best + 1.6 * sin(x * 0.31 + z * 0.17) + 1.1 * sin(z * 0.43 - x * 0.23))


## How many metres lower it feels than it is.
static func warmth(x: float, z: float) -> float:
	var out: float = VALLEY[0] * smoothstep(VALLEY[1], VALLEY[2], x) * smoothstep(VALLEY[3], VALLEY[4], z)
	out = maxf(out, SUN[0] * smoothstep(SUN[1], SUN[2], x) * smoothstep(SUN[3], SUN[4], z)); return maxf(out, SOUTH[0] * smoothstep(SOUTH[1], SOUTH[2], z))


## For the ground's shader.
static func tell(m: ShaderMaterial) -> void:
	m.set_shader_parameter("climate", 1.0); m.set_shader_parameter("hot_water", PackedVector3Array(HOT)); m.set_shader_parameter("hot_thaws", THAWS); m.set_shader_parameter("cold_band", Vector2(BAND[0], BAND[1]))
	m.set_shader_parameter("warm_valley", Vector4(VALLEY[0], VALLEY[1], VALLEY[2], 0)); m.set_shader_parameter("warm_valley_z", Vector2(VALLEY[3], VALLEY[4]))
	m.set_shader_parameter("warm_sun", Vector4(SUN[0], SUN[1], SUN[2], 0)); m.set_shader_parameter("warm_sun_z", Vector2(SUN[3], SUN[4])); m.set_shader_parameter("warm_south", Vector3(SOUTH[0], SOUTH[1], SOUTH[2]))
