extends Node
class_name Weather
## The weather on the mountain, which Medusa will change for you (for a price): clear and sunny, ordinary
## snow, a howling blizzard, or diamond dust (still, glittering air). It sets the wind, the falling snow,
## the fog and the sun.

const KINDS := ["snow", "clear", "blizzard", "diamond"]
const TITLE := {"snow": "Snowing", "clear": "Clear skies", "blizzard": "BLIZZARD", "diamond": "Diamond dust"}
# wind power, gustiness, snow (0..1+), fog density, sun energy
const SET := {
	"snow": [1.0, 1.0, 1.0, 0.003, 1.05],
	"clear": [0.4, 0.2, 0.0, 0.0012, 1.5],
	"blizzard": [2.2, 2.0, 1.8, 0.014, 0.44],
	"diamond": [0.45, 0.3, 0.25, 0.002, 1.3],
}
## And by side of the mountain: the town's side is the snowy one; round to the east (the terraces, the
## shrine, Cloud Dock) it clears to sunshine, and down in Jade Valley it's milder too. The summit stays wild.
## That's the ordinary weather: whatever Medusa sold you (a blizzard, say) blows full strength anywhere.
var sunny := 0.0                    # 0 the snowy side .. 1 the sunny side, where the players are (eased)
var main
var kind := "snow"
var changes := 0
var mix := 1.0                     # blending in the new weather
## Now and then (when it's the ordinary snowy weather) a fresh fall comes in for a minute or two: thicker,
## slow flakes, and the paths everyone's trodden fill back in. A blizzard fills them fast; clear skies don't.
var flurry := 0.0                   # seconds of fresh snowfall left
var next_flurry := 150.0
var flurries := 0
const FILL := {"snow": 0.0015, "clear": 0.0, "blizzard": 0.03, "diamond": 0.0}
const FLURRY_FILL := 0.012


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


## How sunny it is at [at]: 0 on the snowy side, up to 1 round on the sunny side.
static func sunniness(at: Vector3) -> float:
	if at.z < -120.0:
		return 0.0                                                   # the summit: wild whatever the side
	var east := smoothstep(28.0, 58.0, at.x)
	var valley := (1.0 - smoothstep(-90.0, -40.0, at.x)) * (1.0 - smoothstep(-12.0, -2.0, at.y))
	return maxf(east, valley * 0.7)


## The weather right now: the ordinary snow is pulled toward clear skies by how sunny this side is.
func now() -> Array:
	var v: Array = SET[kind]
	if sunny <= 0.0 or kind != "snow":
		return v
	var c: Array = SET["clear"]
	var out := []
	for i in v.size():
		out.append(lerpf(v[i], c[i], sunny * 0.9))
	return out


## Keep the old far-below-world rooms independent of the walk-in cave's latitude.
static var caves: Array[Node3D] = []      # lands with caves bored in them (scripts/land/works.gd)
static func underground(at: Vector3) -> bool:
	if at.y < -150.0 or preload("res://scripts/jade_bores.gd").contains(at): return true
	for n in caves: if n.get_meta("land").under(n.to_local(at)): return true
	return false


## How dark it is down there: 1 in the mine, less in a cave that has daylight coming in from somewhere (the land says so: "gloom").
static func gloom(at: Vector3) -> float:
	for n in caves: if n.get_meta("land").under(n.to_local(at)): return n.get_meta("land").order.get("gloom", 1.0)
	return 1.0


func cover_at(at: Vector3) -> float:
	if underground(at):
		return 1.0
	var wind = get_node_or_null("/root/Wind")
	return wind.shelter_at(at) if wind else 0.0


var sheltered := false


func _shelter() -> void:
	if main == null:
		return
	# Same physical speakers in co-op: leave the outside wind audible if any
	# player is still out there. Each view has its own snow and light sample.
	var cover := 0.0 if main.players.is_empty() else 1.0
	for pl in main.players:
		cover = minf(cover, cover_at(pl.pet.global_position))
	sheltered = cover > 0.97
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.sheltered = sheltered
		s.wind_shelter = cover


func _exit_tree() -> void:
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.sheltered = false
		s.wind_shelter = 0.0


func _process(dt: float) -> void:
	_flurries(dt)
	_shelter()
	var was := sunny
	if main and not main.players.is_empty():
		var tgt := 0.0
		var weight := 0.0
		for pl in main.players:
			var at: Vector3 = pl.pet.global_position
			var outside := 1.0 - cover_at(at)
			tgt += sunniness(at) * outside
			weight += outside
		if weight > 0.05:
			sunny = move_toward(sunny, tgt / weight, dt * 0.12) # only outdoor players steer outside conditions
	if mix >= 1.0:
		if absf(sunny - was) > 0.00001:
			apply(1.0)
		return
	mix = minf(1.0, mix + dt / 3.0)                              # it rolls in over a few seconds
	apply(mix)


func _flurries(dt: float) -> void:
	if kind == "snow":
		next_flurry -= dt
		if next_flurry <= 0.0 and flurry <= 0.0:
			start_flurry()
	if flurry > 0.0:
		flurry -= dt
		if flurry <= 0.0 or kind != "snow":
			flurry = 0.0
			next_flurry = randf_range(150.0, 300.0)
			mix = 0.0                                                    # ease back to the usual
	var g = main.level.snow_ground if main and main.level else null
	if g:
		g.fill = (FLURRY_FILL if flurry > 0.0 else FILL.get(kind, 0.0)) * (1.0 - sunny)


## A fresh fall of snow starts (tests can call it).
func start_flurry(secs := 0.0) -> void:
	flurry = secs if secs > 0.0 else randf_range(60.0, 120.0)
	flurries += 1
	mix = 0.0
	if main and main.has_method("folk_note"):
		main.folk_note("Fresh snow's falling...")


func apply(k := 1.0) -> void:
	var v: Array = now()
	var wind = get_node_or_null("/root/Wind")
	if wind:
		wind.power = lerpf(wind.power, v[0], k)
		wind.gustiness = lerpf(wind.gustiness, v[1], k)
	if main == null:
		return
	if main.env:
		main.env.fog_density = lerpf(main.env.fog_density, v[3], k)
		if main.day==null:
			preload("res://scripts/visual/daylight_grade.gd").apply(main.env,kind,sunny,0.,k)
	if main.sun:
		if main.day == null:                                          # (the day cycle eases it, when there is one)
			main.sun.light_energy = lerpf(main.sun.light_energy, preload("res://scripts/visual/daylight_grade.gd").sun(v[4]), k)
	var snow_a: float = v[2] + (0.6 if flurry > 0.0 else 0.0) * (1.0 - sunny)
	for pl in main.players:
		var cam = pl.cam
		var local_snow := snow_a
		if kind == "snow" and is_instance_valid(pl.pet):
			var local_sun := sunniness(pl.pet.global_position)
			local_snow = 1.0 - 0.9 * local_sun + (0.6 if flurry > 0.0 else 0.0) * (1.0 - local_sun)
		cam.weather_snow_alpha = lerpf(cam.weather_snow_alpha, clampf(0.85 * local_snow, 0.0, 1.0), k)
		for pp in [cam.flakes, cam.haze]:
			if pp:
				pp.speed_scale = lerpf(pp.speed_scale, 1.0 + maxf(0.0, local_snow - 1.0), k)
		if cam.glints:                                               # diamond dust: the sparkles fill the air
			cam.weather_glint_color = cam.weather_glint_color.lerp(Color(1.6, 1.6, 1.8, 1.0) if kind == "diamond" else Color(1, 1, 1, clampf(local_snow * 0.43, 0.0, 0.66)), k)
			cam.glints.speed_scale = lerpf(cam.glints.speed_scale, 0.5 if kind == "diamond" else 1.0, k)
	if main.snow:
		var title_snow: bool = main.players.is_empty()
		main.snow.visible = title_snow
		main.snow.emitting = title_snow
