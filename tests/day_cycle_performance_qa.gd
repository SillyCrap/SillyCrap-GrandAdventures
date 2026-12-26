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
func simulate(game,day,frames:int,dt:float,immediate:bool,phase:=.12) -> Dictionary:
	day.t=phase
	day.advance(0.0)
	var ray:Vector3=game.sun.global_basis.z
	var updates:=0
	var max_step:=0.0
	var start:=Time.get_ticks_usec()
	for i in frames:
		if immediate: day.advance_time(dt)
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
	check(DAY.LENGTH==2400.0 and DAY.VISUAL_INTERVAL==.1,"40-minute orbit, 10 Hz state update")
	var enabled:bool=game.sun.shadow_enabled
	var distance:float=game.sun.directional_shadow_max_distance
	var pancake:float=game.sun.directional_shadow_pancake_size
	var direct:=simulate(game,day,600,1./60.,true)
	var hz60:=simulate(game,day,600,1./60.,false)
	var hz30:=simulate(game,day,300,1./30.,false)
	var hz144:=simulate(game,day,1440,1./144.,false)
	check(direct.updates==600 and hz60.updates==100 and hz30.updates==100 and hz144.updates<=100 and hz144.updates>=95,"state commits bounded independently of refresh rate")
	var expected_phase:=DAY.solar_phase_at(DAY.clock_phase_at(.12)+10./DAY.LENGTH)
	check(absf(hz60.phase-expected_phase)<.000001 and absf(hz30.phase-hz60.phase)<.000001 and absf(hz144.phase-hz60.phase)<.000001,"all ten seconds progress exactly, no logical time dropped")
	check(hz60.max_step<.041 and hz30.max_step<.041 and hz144.max_step<.044,"small angular steps without large visible leaps")
	var low:=simulate(game,day,600,1./60.,false,.5)
	var peak:=simulate(game,day,600,1./60.,false,0.)
	check(low.max_step<.03 and low.updates==100 and peak.max_step<.01 and peak.updates==100 and low.max_step>4.*peak.max_step,"slow peak, brisk low-sun, bounded real sun steps")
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
	# Sample the actual elapsed-time progression across an entire orbit.
	day.t=0.
	day.advance(0.)
	day._dipped=false
	var orbit_days:int=day.days
	var bright:=0
	var dusk_seconds:=0
	var deep_dusk:=0
	for i in int(DAY.LENGTH):
		day.advance_time(.5,false)
		if day.elevation()>=DAY.DUSK_ELEVATION:
			bright+=1
		else:
			dusk_seconds+=1
		if day.dusk()>.5:
			deep_dusk+=1
		day.advance_time(.5,false)
	check(bright==1800 and dusk_seconds==600,"actual bright daylight 30m; sunset and rise total 10m")
	check(deep_dusk>=397 and deep_dusk<=401,"stronger golden dusk lasts about 6m39s")
	check(minf(day.t,1.-day.t)<.000001 and day.days==orbit_days+1,"exact full elapsed orbit and one day announcement")
	check(absf(DAY.elevation_at(DAY.solar_phase_at(.375))-14.)<.000001 and absf(DAY.elevation_at(DAY.solar_phase_at(.625))-14.)<.000001,"exact crossings of production dusk threshold")
	var monotone:=true
	var inverse_ok:=true
	var previous:=0.
	for i in range(1,1001):
		var u:=i/1000.
		var solar:=DAY.solar_phase_at(u)
		monotone=monotone and solar>previous
		inverse_ok=inverse_ok and absf(DAY.clock_phase_at(solar)-u)<.00000001
		previous=solar
	check(monotone and inverse_ok,"continuous strictly increasing warp, inverse stable")
	var speed_peak:=DAY.solar_phase_at(.00001)/.00001
	var speed_end:=(1.-DAY.solar_phase_at(.99999))/.00001
	check(absf(speed_peak-speed_end)<.000001 and speed_peak>0.,"matched nonzero speed across peak wrap")
	day.t=.30
	day.advance(0.)
	day._dipped=false
	var skip_days:int=day.days
	day.advance_time(DAY.LENGTH*.4,false)
	check(day.days==skip_days+1,"long time step spanning low sun and dawn still announces once")
	var saved_state:int=game.state
	game.state=0
	var paused_t:float=day.t
	day._process(10.)
	check(day.t==paused_t,"title does not advance solar time")
	game.state=saved_state
	print("SUN_CYCLE bright=",bright," dusk=",dusk_seconds," stronger_dusk=",deep_dusk," peak=",peak," low=",low)
	var w60:float=DAY._ease_weight(.05,1.0/60.0)
	var w10:float=DAY._ease_weight(.05,.1)
	check(absf(1.0-pow(1.0-w60,60)-(1.0-pow(1.0-w10,10)))<.00001,"weather easing invariant to visual tick frequency")
	print("SUN_TIMING immediate=",direct," throttled60=",hz60," throttled30=",hz30," throttled144=",hz144)
	print("SUN_QA ",checks," passed ",failures," failed")
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
