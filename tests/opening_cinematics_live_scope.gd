extends SceneTree
## Native authentic Queen, heroes, daughter controller/rig + real camera director
## on a minimal floor fixture at the source plaza and overlook coordinates.
## Stage authority and cast are isolated doubles; no real Mayor model or map.
const DIRECTOR := preload("res://scripts/story/opening_cinematics.gd")
var DAUGHTER
const SCOPE := preload("res://tests/opening_cinematics_qa.gd")
var QBODY
var SOURCE_JADE
var SOURCE_CAVE
var QWING
class StageSeat extends SCOPE.FakeSeat:
	var slot:=1
class StagePet extends SCOPE.FakePet:
	var char_name:=""
	func _physics_process(dt: float) -> void:
		super._physics_process(dt)
		if not frozen:
			velocity.y -= 18.0*dt
			move_and_slide()
class StageQueen extends SCOPE.FakeActor:
	var model: Node3D
	var motion
	var wing
	var anim: AnimationPlayer
	func _physics_process(dt: float) -> void:
		clock += dt
		model.rotation.y = lerp_angle(model.rotation.y,facing, minf(1.0,dt*8.0))
		if motion:
			motion.tick(dt,false)
		if wing:
			wing.tick(anim,false,dt)
class ScopeMap extends RefCounted:
	var _built := {}
	var _lower_bridge := Vector3.ZERO
	func _sites()->Array:return []
	func snow_travel_town(_at: Vector3, _only := "", _margin := 0.0) -> String:
		return ""
class StageMain extends SCOPE.FakeMain:
	var exploration_map := ScopeMap.new()
var stage: StageMain
var p1
var p2
var queen
var actual_daughter
var director
var game
var captured := 0
var recording := false
var preview_dir := ""
var actual_cave := false
var actual_jade := false
var checks := 0
var errors := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS "+label)
	else:
		errors += 1
		push_error("FAIL "+label)
func fit(n: Node, xf: Transform3D, acc: Array, top := false) -> void:
	var t := xf
	if n is Node3D and not top:
		t = xf*(n as Node3D).transform
	if n is MeshInstance3D:
		var a: AABB = t*(n as MeshInstance3D).get_aabb()
		acc[0] = a if acc[0] == null else (acc[0] as AABB).merge(a)
	for c in n.get_children():
		fit(c,t,acc)
func seat(who: String, at: Vector3, show: bool) -> SCOPE.FakeSeat:
	var pl := StageSeat.new()
	pl.slot=1 if who=="stiffles" else 2
	var pet := StagePet.new()
	pet.who = who
	pet.char_name=who.capitalize()
	stage.add_child(pet)
	pet.position = at
	var model: Node3D = load("res://assets/models/%s.glb"%who).instantiate()
	pet.add_child(model)
	pet.model = model
	var acc: Array = [null]
	fit(model,Transform3D.IDENTITY,acc,true)
	var a: AABB = acc[0]
	pet.body_h = a.size.y
	model.position = Vector3(-a.get_center().x,-a.position.y,-a.get_center().z)
	pet.anim = model.find_child("AnimationPlayer",true,false)
	pet.anim.play("idle")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.75,a.size.y*0.90,0.75)
	col.shape = box
	col.position.y = a.size.y*0.45
	pet.add_child(col)
	pet.collision_layer = 2
	pet.collision_mask = 1
	pet.floor_snap_length = 0.6
	pl.pet = pet
	pl.view = Control.new()
	pl.view.size = Vector2(960,576)
	stage.add_child(pl.view)
	pl.vp = SubViewport.new()
	pl.vp.size = Vector2i(960,576)
	pl.vp.world_3d = stage.get_world_3d()
	pl.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show and recording else SubViewport.UPDATE_DISABLED
	pl.view.add_child(pl.vp)
	if show:
		var panel := TextureRect.new()
		panel.texture = pl.vp.get_texture()
		panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		panel.stretch_mode = TextureRect.STRETCH_SCALE
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pl.view.add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		pl.view.hide()
	var cam := SCOPE.FakeController.new()
	pl.cam = cam
	cam.target = pet
	pl.vp.add_child(cam)
	cam.arm = SpringArm3D.new()
	cam.arm.collision_mask = 1
	cam.add_child(cam.arm)
	cam.cam = Camera3D.new()
	cam.add_child(cam.cam)
	cam.cam.global_position = at + Vector3(4.0,2.3,3.1)
	cam.cam.look_at(at + Vector3(0,0.9,-1.0))
	cam.cam.fov = 57.0
	cam.cam.make_current()
	return pl
func floor_patch(center: Vector3, size: Vector2, stone: bool) -> void:
	var b := StaticBody3D.new()
	b.position = center+Vector3.DOWN*0.18
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x,0.36,size.y)
	col.shape = shape
	b.add_child(col)
	stage.add_child(b)
	if recording:
		var mesh := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = size
		mesh.mesh = flat
		mesh.position.y = 0.18
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/shared/world_detail/stony_dirt_path_color.webp" if actual_jade else "res://assets/textures/painted/cobbles.png")
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/shared/world_detail/stony_dirt_path_normal.webp" if actual_jade else "res://assets/textures/painted/cobbles_n.png")
		mat.uv1_scale = Vector3(size.x/2.2,size.y/2.2,1.0)
		mat.albedo_color = Color(0.92,0.91,0.86) if stone else Color(0.53,0.50,0.42)
		mat.roughness = 0.88
		mesh.material_override = mat
		b.add_child(mesh)
func lights(cave: bool) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.08,0.10,0.13) if cave else Color(0.22,0.31,0.36)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_exposure = 0.85
	env.environment.tonemap_white = 6.0
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.69,0.79,0.95)
	env.environment.ambient_light_energy = 0.48 if cave else 0.65
	stage.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-43,-32,0)
	key.light_energy = 0.92 if cave else 1.16
	key.light_color = Color(1.0,0.83,0.59)
	key.shadow_enabled = true
	stage.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-22,130,0)
	fill.light_energy = 0.40
	fill.light_color = Color(0.65,0.82,1.0)
	stage.add_child(fill)
func _capture() -> void:
	while recording:
		await process_frame
		await RenderingServer.frame_post_draw
		if recording:
			root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [preview_dir,captured],0.87)
			captured += 1
func _run() -> void:
	# Load runtime scripts after actual autoloads are initialized. Old
	# compile-time fixture loads incorrectly resolved Game/Sfx/Wind.
	DAUGHTER=load("res://scripts/narrator_daughter.gd")
	QBODY=load("res://scripts/queen_body_motion.gd")
	SOURCE_JADE=load("res://tests/opening_cinematics_source_jade.gd")
	SOURCE_CAVE=load("res://tests/opening_cinematics_source_cave.gd")
	QWING=load("res://scripts/queen_wing_cadence.gd")
	var args := OS.get_cmdline_user_args()
	recording = "--render" in args
	var cave := "--cave" in args
	actual_cave = "--source-cave" in args
	actual_jade = "--source-jade" in args
	cave = cave or actual_cave
	preview_dir = "res://preview_source_cave" if actual_cave else "res://preview_source_jade" if actual_jade else "res://preview_cave_final" if cave else "res://preview_queen_final"
	if recording:
		DirAccess.make_dir_recursive_absolute(preview_dir)
		var ignore := FileAccess.open(preview_dir+"/.gdignore",FileAccess.WRITE)
		if ignore:
			ignore.close()
		root.size = Vector2i(960,576)
	stage = StageMain.new()
	root.add_child(stage)
	var anchor := Vector3(-181,-49.45,-182) if cave else Vector3(-119.4,-31.55,-90.0)
	if actual_cave:
		if not SOURCE_CAVE.available():
			push_error("Exact source cave resources missing")
			quit(3)
			return
		SOURCE_CAVE.install(stage,recording)
		await physics_frame
	elif cave:
		floor_patch(anchor+Vector3(0,0,2.0),Vector2(17,13),false)
		floor_patch(Vector3(-181,-58.5,-204),Vector2(34,36),false)
	else:
		floor_patch(anchor,Vector2(53,56) if actual_jade else Vector2(32,31),not actual_jade)
		if actual_jade:
			SOURCE_JADE.install(stage)
			await process_frame
			var stir := root.get_node_or_null("Stir")
			if stir:
				stir.set_process(false) # no ambient chime/audio generation in preview
			await physics_frame
	lights(cave)
	if actual_cave:
		var world_env := stage.find_child("WorldEnvironment",true,false) as WorldEnvironment
		if world_env:
			world_env.environment.ambient_light_energy = 0.29
		for light in stage.get_children():
			if light is DirectionalLight3D:
				light.light_energy *= 0.34
	var start := Vector3(-181.0831,-49.44906,-181.2099) if actual_cave and "--actual-arrival" in args else anchor+Vector3(0,0.04,1.4)
	if actual_cave and "--actual-arrival" in args:
		for arg in args:
			if arg.begins_with("--arrival-shift="):
				var parts := arg.trim_prefix("--arrival-shift=").split(",")
				if parts.size() == 2:
					start += Vector3(float(parts[0]),0.0,float(parts[1]))
					var floor_hit := stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start+Vector3.UP*0.8,start-Vector3.UP*0.8,1))
					if not floor_hit.is_empty():
						start.y = floor_hit.position.y + 0.08
		print("OBSERVED ARRIVAL FIXTURE START ",start)
	p1 = seat("stiffles",start,true)
	if actual_cave and "--actual-arrival" in args:
		p1.pet.body_h = 1.72
	p2 = seat("larry",Vector3(-119.4,-31.55,-90.0) if actual_cave and "--actual-arrival" in args else Vector3(-181.6,-49.39,-176.5) if actual_cave else Vector3(-119.6,-31.5,-80) if actual_jade else anchor+Vector3(12,0.04,11),false)
	stage.players = [p1,p2]
	queen = StageQueen.new()
	stage.add_child(queen)
	queen.position = Vector3(-182.3192,-48.9,-181.725) if actual_cave and "--actual-arrival" in args else anchor + Vector3(-1.4,1.10,-0.3)
	var model: Node3D = load("res://assets/models/folk/queenbee.glb").instantiate()
	queen.model = model
	model.scale = Vector3.ONE*0.38
	queen.add_child(model)
	queen.anim = model.find_child("AnimationPlayer",true,false)
	queen.anim.play("idle")
	var sk := model.find_child("Skeleton3D",true,false) as Skeleton3D
	if not sk:
		sk = model.find_children("*","Skeleton3D",true,false)[0]
	queen.motion = QBODY.new().setup(sk)
	queen.wing = QWING.new()
	stage.folk.by_name["Queen Bee"] = queen
	# Mayor is absent from this real-rig preview. For cave contract only,
	# a marker without mesh allows group framing; no fake Mayor appears.
	if cave:
		var marker := SCOPE.FakeActor.new()
		marker.position = Vector3(-179.719,-49.449,-181.243) if actual_cave and "--actual-arrival" in args else anchor+Vector3(1.5,0,0.3)
		marker.height = 1.8
		stage.add_child(marker)
		stage.folk.by_name["Mayor Chuanshan"] = marker
	var cast := SCOPE.FakeCast.new()
	cast.name = "OpeningStoryCast"
	stage.add_child(cast)
	game = SCOPE.FakeGame.new()
	game.opening_chapter.stage_value = "cave_reveal" if cave else "meet_queen"
	actual_daughter = DAUGHTER.install(stage)
	check(actual_daughter.available, "actual imported native daughter controller/rig available")
	if not actual_daughter.available:
		quit(2)
		return
	actual_daughter.rng.seed = 512
	director = DIRECTOR.new().setup(stage,game)
	stage.add_child(director)
	var lines := []
	actual_daughter.story_line.connect(func(line):lines.append(line))
	var native_gestures := []
	actual_daughter.anim.animation_started.connect(func(clip):native_gestures.append(String(clip)))
	var saw_camera := false
	var saw_giggle := false
	var gesture_peak:=0.0
	var saw_fade := false
	var saw_departed := false
	var real_expression_peak := 0.0
	var gaze_peak := 0.0
	var source_face_available := false
	if recording:
		var overlay_label := Label.new()
		overlay_label.text = "NATIVE ACTING / CAMERA TEST • actual baked cave; scoped source stage, no live Mayor" if actual_cave else ("NATIVE ACTING / CAMERA TEST • actual Jade court buildings, paving + props; scoped town" if actual_jade else "NATIVE ACTING / CAMERA TEST • source actors, scoped floor (not assembled terrain)")
		overlay_label.add_theme_font_size_override("font_size",13)
		overlay_label.add_theme_color_override("font_color",Color(0.87,0.91,0.98))
		overlay_label.position = Vector2(12,8)
		overlay_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(overlay_label)
		_capture()
	for i in 5200:
		await physics_frame
		if actual_cave and recording:
			RenderingServer.global_shader_parameter_set(&"liquid_now", float(i)/60.0)
		if director.camera != null and p1.vp.get_camera_3d() == director.camera:
			saw_camera = true
		if is_instance_valid(director.daughter_look):
			gaze_peak = maxf(gaze_peak,director.daughter_look.last_head_angle)
		if is_instance_valid(director.daughter_gesture):
			gesture_peak=maxf(gesture_peak,director.daughter_gesture.last_gesture)
		if actual_daughter.shadow_active:
			saw_fade = true
		if is_instance_valid(actual_daughter.giggle) and actual_daughter.giggle.running:
			saw_giggle=true
		if "face_overlay" in actual_daughter:
			var overlay = actual_daughter.face_overlay
			var slot: Dictionary = overlay.shape_slot("smile" if cave else "quip")
			if not slot.is_empty():
				source_face_available = true
				real_expression_peak = maxf(real_expression_peak, float(slot.mesh.get_blend_shape_value(slot.index)))
		if actual_daughter.story_departed(director.lease) and not director.lease.is_empty():
			saw_departed = true
		if game.opening_chapter.complete == 1:
			break
		if game.opening_chapter.aborts > 0:
			push_error("Actual director/controller integration aborted; stage="+game.opening_chapter.stage_value+" phase="+str(actual_daughter.travel.phase)+" shot="+str(director.shot))
			break
	check(saw_camera,"actual native daughter-ready scene went live")
	check(saw_fade,"actual ink shadow material active")
	check(lines.size() == (2 if cave else 6),"actual conversational lines emitted exactly once per authored daughter cue")
	if not cave:
		check(lines.size()==6 and lines[0].contains("Hi, Dad") and lines[1].contains("Stiffles is my favorite") and lines[2].contains("Honey Pots") and lines[3].contains("short version") and lines[4].contains("leave her") and lines[5].contains("Mayor"),"real daughter introduces herself, asks questions and responds as a character")
		check(not saw_giggle,"quiet comedic holds do not insert an unrequested ambient giggle")
	check("salute" in native_gestures,"actual authored salute clip plays")
	check((gaze_peak < .015 if cave else gaze_peak > .015 and gaze_peak < .29),"native head camera glance is reserved for Dad-addressed beats, not cave group dialogue")
	check(gesture_peak>.7,"actual independent right-hand conversation gesture plays through the cinematic")
	print("SOURCE GAZE PEAK ",gaze_peak)
	if source_face_available:
		check(real_expression_peak > 0.45 and real_expression_peak <= 1.0,"actual source optional facial expression reaches bounded visible weight")
		print("SOURCE EXPRESSION PEAK ",real_expression_peak)
	if cave:
		check(saw_departed,"actual authored departure finishes before cut")
	check(game.opening_chapter.complete == 1 and game.opening_chapter.aborts == 0,"whole scene token completes once, no abort")
	check(p1.vp.get_camera_3d() == p1.cam.cam and not p1.pet.frozen and not p1.cam.menu_input_blocked,"real camera restored and P1 playable")
	check(p2.vp.get_camera_3d() == p2.cam.cam and not p2.pet.frozen,"P2 stays independent")
	if actual_cave and "--actual-arrival" in args:
		check(p1.pet.global_position.distance_to(start) < 0.12,"actual arrival position preserved; no teleport")
	check(actual_daughter.story_owner.is_empty(),"actual daughter lease released")
	recording = false
	print("LIVE SOURCE ACTOR SCOPE %d/%d; frames %d"%[checks-errors,checks,captured])
	stage.queue_free()
	await process_frame
	await process_frame
	p1=null;p2=null;queen=null;actual_daughter=null;director=null;game=null;stage=null
	quit(0 if errors == 0 else 1)
