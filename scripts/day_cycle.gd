extends Node
class_name DayCycle
## The day, this far north: the sun never sets. It wheels round the sky, sinking to a long golden
## almost-sunset (pinks and oranges, long shadows), and then, instead of going down, it climbs again.
## Once it's a little way back up: "The Very Next Day", across the top, and the narrator says so.

const DUSK_SPILL := preload("res://scripts/visual/dusk_spill.gd")
const DAYLIGHT := preload("res://scripts/visual/daylight_grade.gd")
const LENGTH := 420.0               # seconds in a day
const HIGH := 38.0                  # the sun's highest (degrees above the horizon)
const LOW := 3.0                    # ...and lowest: just about touching the peaks, then back up
const START := 0.12                 # (a game starts mid-morning)

var main
var t := START                      # 0..1 through the day; 0.5 is the low point
var days := 0                       # how many very-next-days there've been
var light := 1.0                    # how bright the sun is (the weather multiplies this in)
var title: Label
var _dipped := false
var _last_spill := -1.0
var _last_glass := -1.0
var _sky: ProceduralSkyMaterial
# [sky top, horizon, sun colour] at midday and at the low point
const NOON := [Color(0.22, 0.31, 0.47), Color(1.0, 0.8, 0.58), Color(1.0, 0.86, 0.68)]   # (storm-blue over gold)
const DUSK := [Color(0.24, 0.22, 0.5), Color(1.0, 0.55, 0.35), Color(1.0, 0.58, 0.32)]


func setup(main_, hud: CanvasLayer) -> DayCycle:
	main = main_
	name = "DayCycle"
	if main.env and main.env.sky:
		_sky = main.env.sky.sky_material as ProceduralSkyMaterial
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
	return lerpf(LOW, HIGH, (cos(t * TAU) + 1.0) * 0.5)


## How golden it is: 0 most of the day, 1 at the low point.
func dusk() -> float:
	return smoothstep(14.0, LOW, elevation())


func _process(dt: float) -> void:
	if main == null or not main.is_playing():
		return
	advance(dt / LENGTH)


func advance(dt_frac: float) -> void:
	t = fposmod(t + dt_frac, 1.0)
	if t > 0.45 and t < 0.55:
		_dipped = true                                                # it's been right down low...
	if _dipped and t > 0.6:                                           # ...and now it's climbing again
		_dipped = false
		next_day()
	_apply()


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


func _apply() -> void:
	var e := elevation()
	var g := dusk()
	var warm: float = main.weather.sunny if main.weather else 0.0          # round on the sunny side
	var az := -40.0 - t * 360.0                                       # round the whole sky in a day
	var weather_kind: String = main.weather.kind if main.weather else "snow"
	if main.sun:
		main.sun.rotation_degrees = Vector3(-e, az, 0)
		var authored_key: Color=(NOON[2] as Color).lerp(Color(1.0,0.93,0.78),warm*.4).lerp(DUSK[2],g)
		main.sun.light_color=DAYLIGHT.key_color(authored_key,weather_kind,warm)
	light = lerpf(1.0, 0.62, g)
	if main.sun:
		var base: float = main.weather.now()[4] if main.weather else 1.05
		main.sun.light_energy = lerpf(main.sun.light_energy, base * light, 0.05)   # (eases: weather changes roll in)
	if _sky:
		_sky.sky_top_color = (NOON[0] as Color).lerp(Color(0.22, 0.48, 0.9), warm * 0.5).lerp(DUSK[0], g)
		_sky.sky_horizon_color = (NOON[1] as Color).lerp(DUSK[1], g)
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
		DAYLIGHT.apply(main.env,weather_kind,warm,g,.075)
		main.env.fog_light_color = Color(0.68, 0.7, 0.84).lerp(Color(0.9, 0.66, 0.6), g)
