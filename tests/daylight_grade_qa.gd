extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var main=load("res://scripts/main.gd").new()
	main._environment()
	var weather=load("res://scripts/weather.gd").new().setup(main)
	weather.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(weather)
	main.weather=weather
	var hud:=CanvasLayer.new()
	var day=load("res://scripts/day_cycle.gd").new().setup(main,hud)
	main.day=day
	var env: Environment=main.env
	assert(env.ambient_light_source==Environment.AMBIENT_SOURCE_BG)
	assert(env.reflected_light_source==0) # leave the original background reflection source
	var sky:=env.sky
	var exposure:=env.tonemap_exposure
	day.t=.15
	var observed: Dictionary={}
	for kind: String in ["clear","snow","blizzard","diamond"]:
		weather.set_kind(kind)
		for frame in 110:
			day._apply()
		observed[kind]=[env.ambient_light_energy,env.ambient_light_sky_contribution,main.sun.light_energy]
		assert(env.ambient_light_color.b>env.ambient_light_color.r)
		assert(env.sky==sky and env.tonemap_exposure==exposure)
		var energy:=env.ambient_light_energy
		weather.apply(1.0)
		assert(is_equal_approx(env.ambient_light_energy,energy),"Weather should not overwrite the day-owned fill.")
	assert(absf(observed.clear[0]-.30)<.001 and observed.clear[1]<.16)
	assert(absf(observed.snow[0]-.36)<.001 and observed.snow[1]>.18)
	assert(observed.blizzard[2]<observed.clear[2]*.35)
	assert(observed.blizzard[0]>.32,"Blizzard fill must keep routes legible.")
	weather.set_kind("clear")
	day.t=.5
	for frame in 110:
		day._apply()
	assert(env.ambient_light_energy<.26)
	assert(main.sun.light_color.r>main.sun.light_color.b)
	main.day=null
	weather.set_kind("blizzard")
	weather.apply(1.0)
	assert(absf(env.ambient_light_energy-.34)<.001,"Standalone weather needs the same lighting policy.")
	print("DAYLIGHT PASS: clear, snow, diamond, whiteout, dusk, and standalone weather. Sky and exposure preserved.")
	day.free()
	weather.free()
	hud.free()
	main.free()
	quit()
