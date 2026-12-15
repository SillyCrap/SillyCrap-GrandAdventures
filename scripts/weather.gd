extends Node
class_name Weather
## The weather on the mountain, which Medusa will change for you (for a price): clear and sunny, ordinary
## snow, a howling blizzard, or diamond dust (still, glittering air). It sets the wind, the falling snow,
## the fog and the sun.

const KINDS := ["snow", "clear", "blizzard", "diamond"]
const TITLE := {"snow": "Snowing", "clear": "Clear skies", "blizzard": "BLIZZARD", "diamond": "Diamond dust"}
# wind power, gustiness, snow (0..1+), fog density, sun energy, ambient
const SET := {
	"snow": [1.0, 1.0, 1.0, 0.003, 1.05, 0.45],
	"clear": [0.4, 0.2, 0.0, 0.0012, 1.5, 0.6],
	"blizzard": [2.2, 2.0, 1.8, 0.014, 0.55, 0.35],
	"diamond": [0.45, 0.3, 0.25, 0.002, 1.3, 0.55],
}
var main
var kind := "snow"
var changes := 0
var mix := 1.0                     # blending in the new weather


func setup(main_) -> Weather:
	main = main_
	name = "Weather"
	return self


func set_kind(k: String) -> void:
	kind = k
	changes += 1
	mix = 0.0


## The next one along (Medusa's spell).
func next() -> String:
	var i := KINDS.find(kind)
	set_kind(KINDS[(i + 1) % KINDS.size()])
	return kind


func _process(dt: float) -> void:
	if mix >= 1.0:
		return
	mix = minf(1.0, mix + dt / 3.0)                              # it rolls in over a few seconds
	apply(mix)


func apply(k := 1.0) -> void:
	var v: Array = SET[kind]
	var wind = get_node_or_null("/root/Wind")
	if wind:
		wind.power = lerpf(wind.power, v[0], k)
		wind.gustiness = lerpf(wind.gustiness, v[1], k)
	if main == null:
		return
	if main.env:
		main.env.fog_density = lerpf(main.env.fog_density, v[3], k)
		main.env.ambient_light_energy = lerpf(main.env.ambient_light_energy, v[5], k)
	if main.sun:
		main.sun.light_energy = lerpf(main.sun.light_energy, v[4], k)
	var snow_a: float = v[2]
	for pl in main.players:
		var cam = pl.cam
		for pp in [cam.flakes, cam.haze]:
			if pp:
				var m := pp.mesh.surface_get_material(0) as StandardMaterial3D
				m.albedo_color.a = lerpf(m.albedo_color.a, clampf(0.85 * snow_a, 0.0, 1.0), k)
				pp.speed_scale = lerpf(pp.speed_scale, 1.0 + maxf(0.0, snow_a - 1.0), k)
		if cam.glints:                                               # diamond dust: the sparkles fill the air
			var gm := cam.glints.mesh.surface_get_material(0) as StandardMaterial3D
			gm.albedo_color = gm.albedo_color.lerp(Color(1.6, 1.6, 1.8, 1.0) if kind == "diamond" else Color(1, 1, 1, 1), k)
			cam.glints.speed_scale = lerpf(cam.glints.speed_scale, 0.5 if kind == "diamond" else 1.0, k)
	if main.snow:
		main.snow.visible = snow_a > 0.05
