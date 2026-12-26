extends Node
class_name DayCycle
## The day, this far north: the sun never sets. It wheels round the sky, sinking to a long golden
## almost-sunset (pinks and oranges, long shadows), and then, instead of going down, it climbs again.
## Once it's a little way back up: "The Very Next Day", across the top, and the narrator says so.

const DUSK_SPILL := preload("res://scripts/visual/dusk_spill.gd")
const DAYLIGHT := preload("res://scripts/visual/daylight_grade.gd")
const LENGTH := 2400.0              # 40 active minutes, with 30 in daylight
# The authored dusk grade begins below 14 degrees. This sinusoid maps the
# elapsed-time crossings 0.375 and 0.625 to the existing solar dusk edges.
# It yields 10 minutes of sunset/rise total, with no velocity discontinuity.
const DUSK_ELEVATION := 14.0
const DAYLIGHT_BIAS := 0.7118854176435808
# Keep the adventure clock continuous, but do not dirty the shared light,
# sky shader and global/environment state at display-frame frequency.
# Peak azimuth movement at a nominal 10 Hz tick is about 0.026 degrees.
const VISUAL_INTERVAL := 0.1
const HIGH := 38.0                  # the sun's highest (degrees above the horizon)
const LOW := 0.45                    # ...and lowest: just about touching the peaks, then back up
const START := 0.12                 # (a game starts mid-morning)

var main
var t := START                      # 0..1 through the day; 0.5 is the low point
var days := 0                       # how many very-next-days there've been
var light := 1.0                    # how bright the sun is (the weather multiplies this in)
var title: Label
var _dipped := false
var _last_spill := -1.0
var _last_glass := -1.0
var _cloud_cover := -1.0
var _sky: ShaderMaterial
var _visual_elapsed := 0.0
# Wall-clock phase is separate from the authored solar phase t. Cache the
# inverse only when a tool explicitly changes t; no per-frame inversion.
var _clock_phase := -1.0
var _clock_solar_t := -1.0
const NOON_KEY := Color(1.0, 0.96, 0.90)
const DUSK_KEY := Color(1.0, 0.71, 0.54)


func setup(main_, hud: CanvasLayer) -> DayCycle:
	main = main_
	name = "DayCycle"
	if main.env and main.env.sky:
		_sky = main.env.sky.sky_material as ShaderMaterial
	title = Label.new()
	title.text = "The Very Next Day"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.93, 0.7))
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.08))
	title.add_theme_constant_override("outline_size", 14)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = 96
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.modulate.a = 0.0
	title.visible = false
	hud.add_child(title)
	_apply()
	return self


## How high the sun is (degrees): high at t 0, lowest at t 0.5.
func elevation() -> float:
	return elevation_at(t)


static func elevation_at(solar_t: float) -> float:
	return lerpf(LOW, HIGH, (cos(solar_t * TAU) + 1.0) * 0.5)


## Monotonic, periodic phase warp: slow at the brightest point, faster at
## low sun. The derivative is continuous and remains strictly positive.
static func solar_phase_at(elapsed_t: float) -> float:
	return elapsed_t - DAYLIGHT_BIAS * sin(elapsed_t * TAU) / TAU


static func clock_phase_at(solar_t: float) -> float:
	var target := clampf(solar_t, 0.0, 1.0)
	var lo := 0.0
	var hi := 1.0
	for i in 40:
		var middle := (lo + hi) * 0.5
		if solar_phase_at(middle) < target:
			lo = middle
		else:
			hi = middle
	return (lo + hi) * 0.5


## How golden it is: 0 most of the day, 1 at the low point.
func dusk() -> float:
	return 1.0 - smoothstep(LOW, DUSK_ELEVATION, elevation())


func _process(dt: float) -> void:
	if main == null or not main.is_playing():
		return
	advance_time(dt, false)
	_visual_elapsed += dt
	if _visual_elapsed + 0.000001 >= VISUAL_INTERVAL:
		var elapsed := _visual_elapsed
		_visual_elapsed = 0.0
		_apply(elapsed)


## Normal elapsed time advances the warped solar phase. Immediate visual
## submission is for authored tools and tests, not the real frame loop.
func advance_time(seconds: float, apply_visual := true) -> void:
	if _clock_phase < 0.0 or t != _clock_solar_t:
		_clock_phase = clock_phase_at(t)
	var unwrapped := _clock_phase + seconds / LENGTH
	var wraps := floori(unwrapped)
	_clock_phase = fposmod(unwrapped, 1.0)
	_advance_solar(solar_phase_at(_clock_phase), wraps)
	_clock_solar_t = t
	if apply_visual:
		_visual_elapsed = 0.0
		_apply(seconds)


## Explicit solar-phase advances stay immediate and maintain the original
## phase semantics for tools, authored views and tests that write t.
func advance(dt_frac: float, apply_visual := true) -> void:
	var unwrapped := t + dt_frac
	_advance_solar(fposmod(unwrapped, 1.0), floori(unwrapped))
	_clock_phase = -1.0
	if apply_visual:
		_visual_elapsed = 0.0
		_apply()


func _advance_solar(next_t: float, wraps: int) -> void:
	var before := t
	var end := next_t + float(wraps)
	t = next_t
	if end < before:
		_dipped = t > 0.45 and t < 0.55
		return
	# Check crossed intervals rather than one sampled endpoint. A long frame
	# may cross the low point and dawn together; emit exactly once per orbit.
	for orbit in range(wraps + 1):
		var edge := float(orbit)
		if end > edge + 0.45 and before < edge + 0.55:
			_dipped = true
		if _dipped and end > edge + 0.6 and before <= edge + 0.6:
			_dipped = false
			next_day()


func next_day() -> void:
	days += 1
	title.visible = true
	var tw := title.create_tween()
	title.modulate.a = 0.0
	title.scale = Vector2.ONE * 0.8
	title.pivot_offset = title.size * 0.5
	tw.tween_property(title, "modulate:a", 1.0, 0.8)
	tw.parallel().tween_property(title, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.2)
	tw.tween_property(title, "modulate:a", 0.0, 1.2)
	tw.tween_callback(func(): title.visible = false)
	if main.narrator:
		main.narrator.said.erase("nextday")
		main.narrator.beat("nextday")


## Keep the original weather ease expressed at a 60 Hz reference rate.
## With a 10 Hz visual tick, transitions still take the same real time.
static func _ease_weight(weight_at_60: float, seconds: float) -> float:
	return 1.0 - pow(1.0 - weight_at_60, maxf(seconds, 0.0) * 60.0)


func _apply(elapsed := 1.0 / 60.0) -> void:
	var e := elevation()
	var g := dusk()
	var warm: float = main.weather.sunny if main.weather else 0.0          # round on the sunny side
	var az := -40.0 - t * 360.0                                       # round the whole sky in a day
	var weather_kind: String = main.weather.kind if main.weather else "snow"
	var sun_tilt := Basis.from_euler(Vector3(deg_to_rad(-e), deg_to_rad(az), 0.0))
	if main.sun:
		var rotation := Vector3(-e, az, 0)
		if not main.sun.rotation_degrees.is_equal_approx(rotation):
			main.sun.rotation_degrees = rotation
		var authored_key: Color=NOON_KEY.lerp(Color(1.0,0.93,0.78),warm*.4).lerp(DUSK_KEY,g)
		main.sun.light_color=DAYLIGHT.key_color(authored_key,weather_kind,warm)
	light = lerpf(1.0, 0.47, g)
	if main.sun:
		var base: float = main.weather.now()[4] if main.weather else 1.05
		main.sun.light_energy = lerpf(main.sun.light_energy, DAYLIGHT.sun(base * light), _ease_weight(.05, elapsed))   # (eases: weather changes roll in)
	if _sky:
		_sky.set_shader_parameter(&"sun_dir", sun_tilt.z)
		_sky.set_shader_parameter(&"dusk", g)
		var target_cover := .31 * (1.0-warm)
		match weather_kind:
			"blizzard": target_cover = .99
			"clear": target_cover = .03
			"diamond": target_cover = .13
		_cloud_cover = target_cover if _cloud_cover < 0.0 else lerpf(_cloud_cover, target_cover, _ease_weight(.065, elapsed))
		_sky.set_shader_parameter(&"overcast", _cloud_cover)
		RenderingServer.global_shader_parameter_set(&"alpine_cloud_sun_weather",
			Vector4(sun_tilt.z.x, sun_tilt.z.y, sun_tilt.z.z, _cloud_cover))
	var spill:=DUSK_SPILL.amount(e)
	# Window shaders only need the shared weather/light signal, never a
	# shared camera. Each viewport casts its own view into the pane.
	var cover:=.14 if weather_kind in ["blizzard","snow"] else 0.0
	var glass:=clampf(spill+cover*(1.0-spill),0.0,1.0)
	if absf(glass-_last_glass)>.005 or (glass!=_last_glass and (glass==0.0 or glass==1.0)):
		RenderingServer.global_shader_parameter_set(&"window_dusk",glass)
		_last_glass=glass
	var at_endpoint:=spill<=.0001 or spill>=.9999
	if is_inside_tree() and absf(spill-_last_spill)>(.0001 if at_endpoint else .012):
		DUSK_SPILL.apply(get_tree(),spill)
		_last_spill=spill
	if main.env:
		DAYLIGHT.apply(main.env,weather_kind,warm,g,_ease_weight(.075,elapsed))
		main.env.fog_light_color = Color(0.59, 0.68, 0.80).lerp(Color(0.58, 0.42, 0.51), g)
