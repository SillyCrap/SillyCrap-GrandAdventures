extends SceneTree
## Native settings and cosmetic runtime policy. SteamDeck=1 selects the
## normal Steam launch path on a Linux host; this is NOT a Deck GPU test.
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)
func run():
	var hw=load("res://scripts/performance/hardware_worker_budget.gd")
	var graphics=load("res://scripts/game_graphics.gd")
	var saves=load("res://scripts/save_game.gd")
	var fine=load("res://scripts/visual/how_fine.gd")
	var deck:=OS.get_environment("SteamDeck")=="1"
	check(hw.is_deck_board("Valve\n","Jupiter\n") and hw.is_deck_board("Valve","Galileo"),"native LCD/OLED board identity")
	check(not hw.is_deck_board("Valve","Fremont") and not hw.is_deck_board("Other","Jupiter") and not hw.is_deck_board("Valve",""),"do not identify every SteamOS host as Deck")
	check(hw.steam_deck()==deck and graphics.steam_deck()==deck and graphics.handheld_graphics()==deck,"consistent launch detection")
	saves.load_settings()
	check(saves.get_setting("render_scale")== (75 if deck else 100),"independent default resolution")
	check(saves.get_setting("shadow_quality")== (1 if deck else 2),"independent default shadows")
	check(saves.get_setting("mesh_detail")== (2 if deck else 1),"independent detail threshold")
	check(saves.get_setting("material_quality")==0 and not fine.lite and not fine.plain_materials(),"keep desktop native world material profile")
	var package=load("res://scripts/world/verified_world_stream_package.gd").new()
	package._profile={"os":"Linux","lite":false,"plain":false,"handheld":0}
	check(package.profile_compatible(fine.lite,fine.plain_materials(),fine.handheld),"Full package profile acceptance")
	check(not package.profile_compatible(false,true,1),"Light does not falsely claim Full package")
	for platform in ["Linux","Windows","Android"]:
		for deck_pack in [false,true]:
			for lite in [false,true]:
				for plain in [false,true]:
					for handheld in [-1,0,1]:
						var expected:bool=(platform=="Linux" and lite and plain and handheld==1) if deck_pack else (platform in ["Linux","Windows"] and not lite and not plain and handheld in [-1,0])
						check(package.native_desktop_profile_allowed(platform,deck_pack,lite,plain,handheld)==expected,"exact native profile admission matrix")
	check(not graphics.deck_native_profile() and not graphics.material_light(0) and graphics.material_light(1),"ordinary Linux profile does not switch just because Deck detected")
	var view:=SubViewport.new()
	root.add_child(view)
	graphics.viewport_settings(view,saves.get_setting("render_scale"),saves.get_setting("shadow_quality"))
	check(is_equal_approx(view.scaling_3d_scale,.75 if deck else 1.0),"actual viewport render scale")
	check(is_equal_approx(view.mesh_lod_threshold,2.0 if deck else 1.0),"actual viewport LOD")
	var sun:=DirectionalLight3D.new()
	graphics.sun_settings(sun,saves.get_setting("shadow_quality"))
	check(sun.shadow_enabled and sun.directional_shadow_mode==(DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if deck else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS),"actual sun split count")
	check(sun.directional_shadow_max_distance==(42.0 if deck else 80.0),"actual sun range")
	sun.free()
	var main=load("res://scenes/main.tscn").instantiate()
	check(not main._mobile_mode(),"Deck does not enable Android gameplay path")
	main._environment()
	main._snow()
	check(main.snow.amount==(240 if deck else 500),"actual title snow budget")
	check((main.env.sky.sky_material.get_shader_parameter("four_ranges")==true)==not deck,"actual sky fallback")
	main.free()
	var camera=load("res://scripts/pet_camera.gd").new()
	var mobile=load("res://scripts/mobile_play_budget.gd")
	var weather=load("res://scripts/visual/weather_particles.gd")
	for gpu in [false,true]:
		var haze:=CPUParticles3D.new()
		haze.name="Haze"
		haze.amount=540
		haze.mesh=QuadMesh.new()
		camera.haze=weather.promote(haze,gpu)
		camera.add_child(camera.haze)
		var mesh=weather.mesh(camera.haze)
		var original:Vector2=mesh.size
		mobile.trim_camera(camera)
		check(camera.haze.amount==365 and is_equal_approx(camera.haze.preprocess,3.5),"native CPU/GPU haze budget")
		check(mesh.size.is_equal_approx(original*1.13),"native CPU/GPU haze quad")
		camera.haze.free()
	camera.free()
	var cfg:=ConfigFile.new()
	cfg.set_value("game","render_scale",100)
	cfg.set_value("game","shadow_quality",2)
	cfg.set_value("game","mesh_detail",1)
	cfg.save(saves.SETTINGS)
	saves.load_settings()
	check(saves.get_setting("render_scale")==100 and saves.get_setting("shadow_quality")==2 and saves.get_setting("mesh_detail")==1,"explicit preferences remain respected")
	view.queue_free()
	print("STEAM DECK PROFILE QA ",checks-failures,"/",checks," Deck=",deck)
	quit(int(failures>0))
