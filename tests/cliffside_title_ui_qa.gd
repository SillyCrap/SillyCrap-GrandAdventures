extends SceneTree
const MENU := preload("res://scripts/cliffside_title.gd")
var called: Array[String] = []
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var screen := MENU.new()
	screen.configure(func(): called.append("new"), func(): called.append("load"), func(): called.append("settings"), func(): called.append("online"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size = Vector2i.ZERO
	root.add_child(screen)
	root.size = Vector2i(1280,720)
	await process_frame
	var original_camera := screen._camera.position
	if screen._menu.visible or screen._intro_done:
		fail("The cinematic must hide the menu");return
	screen.activate_focused()
	if not called.is_empty():
		fail("Intro input reached the main options");return
	for i in 109: await process_frame
	var letters := screen.find_child("SummitTitleLetters",true,false) as Node3D
	var grass := screen.find_child("WindCombedGrass",true,false) as MultiMeshInstance3D
	if screen._menu.visible or screen._camera.position.distance_to(original_camera)<.9 or letters==null or grass==null or grass.multimesh.instance_count!=544:
		fail("Missing 3D letters, grass, or camera sweep");return
	if screen._powder_puffs.size()!=2 or screen._ground_flurry.amount!=28 or not screen._ground_flurry.emitting:
		fail("Both launch puffs and the bounded ground-drift emitter must exist");return
	if screen._peak_ground.get_shader_parameter("hoof_disturbance_0")<.90 or screen._peak_ground.get_shader_parameter("hoof_disturbance_1")<.90:
		fail("Both launch pads must show hoof scuffs after the hops");return
	var hill := screen.find_child("ContinuousTitleHill",true,false) as MeshInstance3D
	if hill==null or hill.mesh.get_aabb().size.x<70.0 or hill.mesh.get_aabb().size.z<65.0:
		fail("Title ground must extend across the frame as one connected hillside");return
	if screen._hoof_stamps[0].size()!=4 or screen._hoof_stamps[1].size()!=4:
		fail("All eight distinct launch bones must register ground contacts");return
	for stamps in screen._hoof_stamps:
		if stamps[0].distance_to(stamps[3])<.25:
			fail("Stamp centers must follow separated live hoof positions");return
	var cloth := screen.find_child("PinnedWovenSummitPennant",true,false) as MeshInstance3D
	if cloth==null or cloth.mesh.surface_get_array_len(0)!=(32+1)*(12+1):
		fail("The title flag must be a subdivided woven cloth, not a rigid billboard");return
	if screen.find_child("LeewardBedrock",true,false)==null or screen.find_child("EmbeddedSummitScree",true,false)==null:
		fail("Both original terrain art batches must be integrated into the hill");return
	if letters.get_child_count()!=14 or screen._letter_perches.size()!=2:
		fail("Each rock glyph needs its own carve and the actors need distinct perches");return
	var subtitle := screen.find_child("SummitLowerLetters",true,false) as Node3D
	if subtitle==null or subtitle.get_child_count()!=15:
		fail("GRAND ADVENTURES must be a lower row of fifteen sculpted stones");return
	var lowest := INF
	var highest := -INF
	for glyph: MeshInstance3D in letters.get_children():
		var bounds: AABB = glyph.transform*glyph.mesh.get_aabb()
		var ground: float = screen._hill_height(glyph.position.x,glyph.position.z)
		if bounds.position.y >= ground or bounds.end.y < ground+.31:
			fail("Every rock glyph must emerge directly from the summit: "+str(glyph.name)+" "+str(bounds)+" ground="+str(ground));return
		lowest=minf(lowest,glyph.position.y)
		highest=maxf(highest,glyph.position.y)
	if highest-lowest < .12 or letters.get_child(12).rotation.z>-.24:
		fail("Burial depths and the tipped R must be visibly different");return
	for glyph: MeshInstance3D in subtitle.get_children():
		var bounds: AABB = glyph.transform*glyph.mesh.get_aabb()
		var ground: float = screen._hill_height(glyph.position.x,glyph.position.z)
		if bounds.position.y >= ground or bounds.end.y < ground+.26:
			fail("Lower glyph not properly bedded: "+str(glyph.name));return
	if letters.get_child(5).position.y-subtitle.get_child(5).position.y<.27:
		fail("The names must sit on the raised shelf above the subtitle");return
	var goat_top: float = screen._perch_y(0,screen._stiffles.position.x,screen._stiffles.position.z)
	var llama_top: float = screen._perch_y(1,screen._larry.position.x,screen._larry.position.z)
	if absf(screen._stiffles.position.y-goat_top)>.015 or absf(screen._larry.position.y-llama_top)>.015:
		fail("Both characters must finish the intro standing atop the text");return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-intro-top.png")
	for i in 46: await process_frame
	if not screen._intro_done or not screen._menu.visible or not screen.play_button.has_focus():
		fail("The completed intro must reveal options with New focused");return
	if not screen.load_button.disabled:
		fail("Load should need a save");return
	screen.navigate(1)
	screen.activate_focused()
	if called != ["online"]:
		fail("Disabled load was not skipped");return
	screen.refresh_menu(true, PackedInt32Array([1,2,3,4,5]))
	screen.navigate(-1)
	screen.activate_focused()
	if called != ["online","load"] or not screen.seats.text.contains("P5 ✓"):
		fail("Save/party did not refresh");return
	screen.navigate(-1)
	screen.activate_focused()
	if called != ["online","load","new"]:
		fail("New should use the real callback");return
	var menu_start_camera := screen._camera.position
	screen._shot_clock=9.0 # isolate the hop loop from Larry’s creek distraction
	screen._larry_watch=0.0
	screen._clock = 2.26
	screen._process(.24)
	if screen._stiffles.position.y <= goat_top+.15 or absf(screen._larry.position.y-llama_top)>.015:
		fail("Stiffles must hop while Larry stays on his letter");return
	screen._clock = 4.23
	screen._process(.27)
	if screen._larry.position.y <= llama_top+.15 or absf(screen._stiffles.position.y-goat_top)>.015:
		fail("Larry must get the next hop, with Stiffles on his letter");return
	screen._clock = 6.1
	screen._process(.17)
	if absf(screen._larry.position.y-llama_top)>.015 or absf(screen._stiffles.position.y-goat_top)>.015:
		fail("Both characters should land back on the supporting crown");return
	if screen._camera.position.distance_to(menu_start_camera)<.12 or not screen.play_button.has_focus():
		fail("Camera stopped or took focus after the options appeared");return
	if screen._anim(screen._larry) == null or screen._anim(screen._stiffles) == null:
		fail("Both imported character performers must be present");return
	var hat := screen._camera.unproject_position(screen._larry.global_position+Vector3.UP*1.12)
	var click := hat/Vector2(screen._stage.size)*screen.size+screen.global_position
	if not screen.poke_performer(click) or screen._playful_seat!=1:
		fail("In-world performer gag not reachable after reveal");return
	if screen.poke_performer(screen.online_button.get_global_rect().get_center()):
		fail("Gag overlaps actual menu controls");return
	screen._playful_left=0.0
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-intro-menu.png")
	root.size = Vector2i(560,900)
	await process_frame
	await process_frame
	var ext := screen._menu.get_combined_minimum_size()*screen._menu.scale
	if screen._menu.position.x < 0.0 or screen._menu.position.y < 0.0 or screen._menu.position.x+ext.x > 560.0 or screen._menu.position.y+ext.y > 901.0:
		fail("Portrait: menu clips at "+str(screen._menu.position)+" "+str(ext));return
	var word_bounds := AABB()
	for glyph: MeshInstance3D in (letters.get_children()+subtitle.get_children()):
		var bounds: AABB = glyph.global_transform * glyph.mesh.get_aabb()
		word_bounds = bounds if not word_bounds.has_volume() else word_bounds.merge(bounds)
	for x in [word_bounds.position.x,word_bounds.end.x]:
		var placed := screen._camera.unproject_position(Vector3(x,word_bounds.get_center().y,word_bounds.end.z))
		if placed.x < 4.0 or placed.x > screen._stage.size.x-4.0:
			fail("Portrait: the 3D wordmark clips at "+str(placed));return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("title-intro-portrait.png")
	var mark = screen._focus_mascot
	screen.play_button.grab_focus()
	mark._process(.20)
	var notes: int = mark._notes
	screen.settings_button.grab_focus()
	mark._process(.015)
	mark._process(.045)
	if mark._notes!=notes+1 or absf(mark._doll.rotation)<.025 or mark._voice.bus!=&"Voice":
		fail("Stiffles must follow changed focus, wiggle, and play one quiet voice cue");return
	var mini_menu := VBoxContainer.new()
	root.add_child(mini_menu)
	var one := Button.new()
	var two := Button.new()
	one.text="Host"
	two.text="Join"
	mini_menu.add_child(one)
	mini_menu.add_child(two)
	var mini := load("res://scripts/title_menu_mascot.gd").new().setup(mini_menu,true) as Control
	root.add_child(mini)
	one.grab_focus()
	mini._process(.2)
	two.grab_focus()
	mini._process(.03)
	if mini._notes!=1 or mini._voice.stream.resource_path.find("larry_")<0 or (mini._joints["head"] as Node2D).get_child(0).texture.resource_path.find("larry_head")<0:
		fail("Larry must use the authored 2D art and his own voice on submenu focus");return
	mini.queue_free()
	mini_menu.queue_free()
	var front: MeshInstance3D=screen._letter_perches[0]
	var base: Vector3=front.rotation
	screen._tap_stone(front,.9,1.0)
	for i in 8: screen._step_stones(1./60.)
	if front.rotation.distance_to(base)<.010:
		fail("Stone should rock visibly after landing");return
	for i in 180: screen._step_stones(1./60.)
	if front.rotation.distance_to(base)>.002:
		fail("Stone should settle on its carved base");return
	if screen.find_child("SkyAndSnowWindWhips",true,false)==null:
		fail("The wind should use in-world strokes, not paint over the menu");return
	var creek := screen.find_child("OneForegroundCreek",true,false) as MeshInstance3D
	if creek==null or screen._hill_height(2.,screen._creek_z(2.))>=screen._creek_y(2.)-.09:
		fail("Creek should sit in a carved channel rather than float over ground");return
	screen._shot_clock=4.1
	screen._creek_step(.20)
	var ice_before: Vector3=screen._drift_ice.position
	if not screen._drift_ice.visible or screen._larry_watch<.5:
		fail("Larry should pause to watch the visible ice in the foreground");return
	screen._shot_clock=5.2
	screen._creek_step(.20)
	if screen._drift_ice.position.x<=ice_before.x+1.0 or screen._drift_ice.position.y>=ice_before.y:
		fail("Ice did not travel downhill in the creek");return
	screen._shot_clock=9.5
	for k in 6:screen._creek_step(.15)
	if screen._drift_ice.visible or screen._larry_watch>.03:
		fail("Larry must finish watching as the floater leaves");return
	var before := float(screen._pennant_fabric.get_shader_parameter("gust_clock"))
	screen._process(12.0)
	if screen._peak_ground.get_shader_parameter("hoof_disturbance_0")>.02 or screen._peak_ground.get_shader_parameter("hoof_disturbance_1")>.02:
		fail("Wind renewal should gradually fill the impressions");return
	if float(screen._pennant_fabric.get_shader_parameter("gust_clock"))<=before:
		fail("Cloth gusts should keep moving past the menu reveal");return
	screen.hide()
	if screen._stage.render_target_update_mode != SubViewport.UPDATE_DISABLED or screen.is_processing() or screen._stage.process_mode != Node.PROCESS_MODE_DISABLED:
		fail("Title render keeps ticking after gameplay starts");return
	screen.show()
	if screen.skip_intro():
		fail("Returning focus must not replay the intro");return
	screen.queue_free()
	await process_frame
	var second := MENU.new()
	root.add_child(second)
	await process_frame
	if not second.skip_intro() or second.skip_intro() or not second._menu.visible:
		fail("Skip must consume exactly the first intro input");return
	second.queue_free()
	await process_frame
	print("TITLE QA PASS: twenty-nine rock glyphs across both grounded title rows, independent perches, pinned cloth, 8 hoof contacts and refill, menu orbit, living player cursor, dawn gusts, settled stone impacts, desktop and portrait")
	quit()
func fail(message: String) -> void:
	printerr(message)
	quit(1)
