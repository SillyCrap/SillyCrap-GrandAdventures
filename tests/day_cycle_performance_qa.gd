extends SceneTree
## Native regression: use the actual gameplay scene and its shared sky,
## two player cameras and real DayCycle processing. Timings measure the
## script submission of light/sky state, not GPU shadow rendering.
const DAY := preload("res://scripts/day_cycle.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool,label: String) -> void:
	if ok:
		checks += 1
		print("SUN_PASS ",label)
	else:
		failures += 1
		printerr("SUN_FAIL ",label)
func simulate(game,day,frames:int,dt:float,immediate:bool) -> Dictionary:
	day.t=.12
	day.advance(0.0)
	var ray:Vector3=game.sun.global_basis.z
	var updates:=0
	var max_step:=0.0
	var start:=Time.get_ticks_usec()
	for i in frames:
		if immediate: day.advance(dt/DAY.LENGTH)
		else: day._process(dt)
		var next:Vector3 = game.sun.global_basis.z
		var step:=rad_to_deg(2.0*asin(clampf(ray.distance_to(next)*.5,0.,1.)))
		if not ray.is_equal_approx(next):
			updates+=1
			max_step=maxf(max_step,step)
		ray=next
	return {"updates":updates,"phase":day.t,"max_step":max_step,"usec":Time.get_ticks_usec()-start}
func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 1200:
		if game.pause!=null and game.is_processing(): break
		await process_frame
	if game.pause==null or not game.is_processing():
		printerr("SUN_FAIL gameplay scene readiness")
		quit(1)
		return
	game.start(1)
	for i in 4: await physics_frame
	var day=game.day
	day.set_process(false)
	game.weather.set_process(false)
	var sky:=game.env.sky.sky_material as ShaderMaterial
	check(game.is_playing() and game.player(1)!=null and game.player(2)!=null,"real two-seat adventure")
	check(game.player(1).cam.cam.get_world_3d().environment.sky==game.env.sky and game.player(2).cam.cam.get_world_3d().environment.sky==game.env.sky,"one shared sky in both views")
	check(DAY.LENGTH==1200.0 and DAY.VISUAL_INTERVAL==.1,"20-minute orbit, 10 Hz state update")
	var enabled:bool=game.sun.shadow_enabled
	var distance:float=game.sun.directional_shadow_max_distance
	var pancake:float=game.sun.directional_shadow_pancake_size
	var direct:=simulate(game,day,600,1./60.,true)
	var hz60:=simulate(game,day,600,1./60.,false)
	var hz30:=simulate(game,day,300,1./30.,false)
	var hz144:=simulate(game,day,1440,1./144.,false)
	check(direct.updates==600 and hz60.updates==100 and hz30.updates==100 and hz144.updates<=100 and hz144.updates>=95,"state commits bounded independently of refresh rate")
	check(absf(hz60.phase-(.12+10./1200.))<.000001 and absf(hz30.phase-hz60.phase)<.000001 and absf(hz144.phase-hz60.phase)<.000001,"all ten seconds progress exactly, no logical time dropped")
	check(hz60.max_step<.041 and hz30.max_step<.041 and hz144.max_step<.044,"small angular steps without large visible leaps")
	check(game.sun.shadow_enabled==enabled and is_equal_approx(game.sun.directional_shadow_max_distance,distance) and is_equal_approx(game.sun.directional_shadow_pancake_size,pancake),"existing shadow quality and range preserved")
	check((sky.get_shader_parameter(&"sun_dir") as Vector3).is_equal_approx(game.sun.global_basis.z),"sun disk and light direction agree")
	day.t=.99999
	day.advance(0.0)
	var before:Vector3=game.sun.global_basis.z
	day._process(.1)
	var after:Vector3=game.sun.global_basis.z
	check(day.t<.0002 and before.distance_to(after)<.001,"continuous direction across midnight wrap")
	day.t=.5
	day.advance(0.0)
	check(day.elevation()>0.0 and day.elevation()<1.0 and is_equal_approx(sky.get_shader_parameter(&"dusk"),1.0),"original positive midnight sun and dusk retained")
	var count:int=day.days
	day._dipped=false
	day.advance(.001)
	day.advance(.11)
	check(day.days==count+1 and day.title.visible,"original once-per-orbit day announcement")
	day.advance(.001)
	check(day.days==count+1,"no repeated announcement")
	var w60:float=DAY._ease_weight(.05,1.0/60.0)
	var w10:float=DAY._ease_weight(.05,.1)
	check(absf(1.0-pow(1.0-w60,60)-(1.0-pow(1.0-w10,10)))<.00001,"weather easing invariant to visual tick frequency")
	print("SUN_TIMING immediate=",direct," throttled60=",hz60," throttled30=",hz30," throttled144=",hz144)
	print("SUN_QA ",checks," passed ",failures," failed")
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
