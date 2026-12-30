extends SceneTree
const DIRECTOR := preload("res://scripts/story/opening_cinematics.gd")
class FakePet extends CharacterBody3D:
	var frozen := false
	var controlled := true
	var puppet := false
	var dozing := false
	var roster_dormant := false
	var bubble_visit: Node
	var menu_input_blocked := false
	var fainted := false
	var forced := {}
	var body_h := 1.1
	var facing := Vector3.FORWARD
	var who := "stiffles"
	var prefix := "p1_"
	var anim: AnimationPlayer
	var model: Node3D
	var fidget := ""
	var fidget_t := 0.0
	func _physics_process(dt: float) -> void:
		if is_instance_valid(model):
			model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x,facing.z), minf(1.0,dt*12.0))
		if anim and fidget != "" and anim.has_animation(fidget):
			if anim.current_animation != fidget:
				anim.play(fidget,0.1)
			fidget_t -= dt
			if fidget_t <= 0.0:
				fidget = ""
				anim.play("idle",0.1)
class FakeActor extends CharacterBody3D:
	var role := "queenbee"
	var height := 0.38
	var facing := 0.0
	var listening_to: Node3D
	var extra := {}
	var clock := 0.0
	var speech_count := 0
	var voice:AudioStream=load("res://scripts/folk.gd").voice("queenbee")
	func _face_speaking(_line: String):
		speech_count += 1
class FakeController extends Node3D:
	var target
	var cam: Camera3D
	var arm: SpringArm3D
	var menu_input_blocked := false
	var pending_drag := Vector2.ZERO
	func _clear_of_the_land(_from: Vector3, eye: Vector3) -> Vector3:
		return eye
class FakeSeat extends RefCounted:
	var pet
	var cam
	var vp: SubViewport
	var view: Control
	var remote := false
	var leaving := false
class FakeDaughter extends Node:
	var salutes := 0
	var available := true
	var body: CharacterBody3D
	var holder := ""
	var lines := 0
	var released := 0
	var departed := false
	var departing := false
	func story_claim(id: String, at: Vector3, _fast:=false) -> bool:
		holder = id
		departed = false
		departing = false
		body.global_position = at
		return true
	func story_ready(id: String) -> bool:
		return holder == id
	func story_focal_point() -> Vector3:
		return body.global_position+Vector3.UP*1.6
	func story_play(_id: String, _clip: String) -> bool:
		if _clip == "salute":salutes += 1
		return true
	func story_say(_line: String, _show_world_bubble := true) -> bool:
		lines += 1
		return true
	func story_depart(id: String) -> bool:
		departing = holder == id
		return departing
	func story_departed(id: String) -> bool:
		return holder == id and departed
	func story_release(id: String) -> bool:
		if holder != id:
			return false
		holder = ""
		released += 1
		return true
class FakeCast extends Node:
	var staged := true
	func ready_for_scene(_beat: String) -> bool:
		return staged
	func stage_queen_handoff(_p,_camera)->bool:return staged
	func reveal_queen_handoff()->void:pass
class FakeChapter extends RefCounted:
	var stage_value := "meet_queen"
	var serial := 0
	var complete := 0
	var aborts := 0
	var held := 0
	func stage() -> String:
		return stage_value
	func begin_scene(_main, _game, _actor, beat: String) -> int:
		if held != 0 or stage_value != beat:
			return 0
		serial += 1
		held = serial
		return held
	func complete_scene(_main, _game, _actor, beat: String, token: int) -> bool:
		if token != held or beat != stage_value:
			return false
		complete += 1
		held = 0
		stage_value = "opening_complete" if beat == "cave_reveal" else "walk_to_cave"
		return true
	func abort(_main, token: int) -> bool:
		if token != held:
			return false
		held = 0
		aborts += 1
		return true
class FakeGame extends RefCounted:
	var opening_chapter := FakeChapter.new()
class FakeFolk extends RefCounted:
	var by_name := {}
class FakeMain extends Node3D:
	var players := []
	var guest := false
	var net
	var in_cutscene := false
	var menu := false
	var folk := FakeFolk.new()
	func is_playing() -> bool:
		return true
	func player(slot: int):
		return players[slot-1]
	func menu_for(slot: int):
		return self if slot == 1 and menu else null
var native_jaw_max := 0.0
var native_jaw_frames := 0
var n := 0
var fails := 0
func _check(ok: bool, desc: String):
	n += 1
	if not ok:
		fails += 1
		push_error("FAIL "+desc)
	else:
		print("PASS "+desc)
func _initialize() -> void:
	call_deferred("_run")
func _seat(m: Node3D, at: Vector3, who: String) -> FakeSeat:
	var p := FakeSeat.new()
	p.pet = FakePet.new()
	p.pet.who = who
	m.add_child(p.pet)
	p.pet.position = at
	var model_path := "res://assets/models/%s.glb" % who
	if ResourceLoader.exists(model_path):
		var model: Node = load(model_path).instantiate()
		p.pet.add_child(model)
		p.pet.model = model
		p.pet.anim = model.find_child("AnimationPlayer",true,false)
		if p.pet.anim and p.pet.anim.has_animation("idle"):
			p.pet.anim.play("idle")
	p.view = Control.new()
	p.view.size = Vector2(1000,600)
	m.add_child(p.view)
	p.vp = SubViewport.new()
	p.vp.size = Vector2i(1000,600)
	p.vp.world_3d = m.get_world_3d()
	p.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	p.view.add_child(p.vp)
	p.cam = FakeController.new()
	p.cam.target = p.pet
	p.vp.add_child(p.cam)
	p.cam.arm = SpringArm3D.new()
	p.cam.arm.collision_mask = 1
	p.cam.add_child(p.cam.arm)
	p.cam.cam = Camera3D.new()
	p.cam.add_child(p.cam.cam)
	p.cam.cam.position = Vector3(0,3,6)
	p.cam.cam.make_current()
	return p
func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func _run() -> void:
	var main := FakeMain.new()
	root.add_child(main)
	var floor := StaticBody3D.new()
	main.add_child(floor)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80,1,80)
	col.shape = box
	col.position.y = -0.5
	floor.add_child(col)
	var p1 := _seat(main,Vector3(0,0,0),"stiffles")
	var p2 := _seat(main,Vector3(8,0,4),"larry")
	main.players = [p1,p2]
	var actor := FakeActor.new()
	main.add_child(actor)
	actor.position = Vector3(0,1.05,-3)
	if ResourceLoader.exists("res://assets/models/folk/queenbee.glb"):
		var model: Node = load("res://assets/models/folk/queenbee.glb").instantiate()
		actor.add_child(model)
		model.scale = Vector3.ONE*0.38
		var anim := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if anim and anim.has_animation("idle"):
			anim.play("idle")
	main.folk.by_name["Queen Bee"] = actor
	var d := FakeDaughter.new()
	d.name = "NarratorDaughter"
	d.body = CharacterBody3D.new()
	d.add_child(d.body)
	main.add_child(d)
	var cast := FakeCast.new()
	cast.name = "OpeningStoryCast"
	main.add_child(cast)
	var game := FakeGame.new()
	var director := DIRECTOR.new().setup(main,game)
	main.add_child(director)
	_check(not director.can_prepare_story(), "test doubles and missing authentic Mayor cannot enroll a fresh story")
	d.available = false
	await _ticks(3)
	_check(game.opening_chapter.held == 0 and not p1.pet.frozen, "missing authentic daughter never claims or freezes")
	d.available = true
	cast.staged = false
	await _ticks(3)
	_check(game.opening_chapter.held == 0, "unstaged cast never claims")
	cast.staged = true
	await _ticks(20)
	_check(director.token > 0 and p1.pet.frozen, "scene claims and freezes only after scheduled cast readiness")
	_check(p1.vp.get_camera_3d() == director.camera, "only P1 camera made current")
	_check(p2.vp.get_camera_3d() == p2.cam.cam and not p2.pet.frozen and not p2.cam.menu_input_blocked, "P2 untouched")
	_check(p1.view.get_node_or_null("OpeningSeat1Subtitles") != null and p2.view.get_node_or_null("OpeningSeat1Subtitles") == null, "seat-local subtitle")
	var start: Vector3 = director.camera.global_position
	director.shot_time = director.shot_duration * 0.55
	await _ticks(2)
	_check(start.distance_to(director.camera.global_position) > 0.02, "slow live camera movement within shot")
	# Actual dynamic second-seat source silhouette: the body is not a solid
	# camera obstacle in this fixture. Move it beside the lens and require
	# a real reframe rather than hiding or displacing the external player.
	var eye_before: Vector3 = director.camera.global_position
	var old_p2: Vector3 = p2.pet.position
	var p2_center: Vector3 = director._actor_box(p2.pet).get_center()
	p2.pet.position += eye_before-p2_center
	await _ticks(20)
	_check(director.camera.global_position.distance_to(eye_before)>0.3 and not director._actor_box(p2.pet).grow(0.18).has_point(director.camera.global_position), "actual moving actor silhouette near lens triggers safe reframe")
	_check(p2.pet.visible and not p2.pet.frozen, "dynamic camera does not hide or freeze independent player")
	p2.pet.position = old_p2
	await _ticks(2)
	_check(director.scene_voice.last_key=="father_gate" and director.shot_duration>=director.scene_voice.player.stream.get_length()+0.24,"real recorded father line extends opener without clipping")
	director.shot_time = director.shot_duration + 0.05
	await _ticks(2)
	_check(director.shot == 1 and director.caption_speaker=="Queen Bee" and director.scene_voice.last_key=="queen_native_buzz","genuine Queen plea comes before conversation")
	_check(is_instance_valid(director.pot_traces) and director.pot_traces.get_child_count()<=2 and director.pot_traces.find_children("*","PhysicsBody3D",true,false).is_empty(),"missing pot traces safe visual-only")
	_check(director.caption_line=="[worried buzzing]" and director.scene_voice.player.stream!=null,"Queen plays native buzz with no spoken human words")
	_check(director.camera.fov < 37.0 and not director.queen_portrait_fallback, "opening plea has a validated close portrait")
	var first_portrait: Vector3 = director.camera.global_position
	if is_instance_valid(director.queen_expression):
		var sk: Skeleton3D = director.presenter_head
		var jaw := sk.find_bone("QueenJaw")
		var neutral := sk.get_bone_pose_rotation(jaw)
		director.queen_expression.modification_processed.connect(func():
			native_jaw_frames += 1
			native_jaw_max = maxf(native_jaw_max,neutral.angle_to(sk.get_bone_pose_rotation(jaw))))
		await _ticks(26)
		_check(native_jaw_frames > 5 and native_jaw_max > 0.010 and native_jaw_max < 0.18, "actual native Queen jaw moves within restrained envelope")
		_check(is_equal_approx(director.queen_expression.call_length,actor.voice.get_length()), "jaw follows actual Queen recording length")
	else:
		_check(false, "authentic Queen acting rig available")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.shot==2 and director.caption_speaker=="Narrator","recorded father introduces Daughter")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.shot==3 and d.lines==1 and director.caption.text.contains("Hi, Dad!"),"daughter greets father in her own medium shot")
	director.shot_time = director.shot_duration - .1
	await _ticks(2)
	var greeting_lens: Vector3 = director.camera.global_position
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.scene_voice.last_key=="daughter_intro_conversation" and director.scene_voice.player.stream.get_length()>3.0,"real separate female greeting stream selected")
	_check(d.salutes == 1 and greeting_lens.distance_to(director.camera.global_position) < .01, "single salute with continuous framing into the introduction")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.shot==5 and director.caption_speaker=="Narrator's daughter" and director.scene_voice.last_key=="daughter_queen_pots" and director.scene_voice.player.stream!=null and d.lines==3,"daughter asks conversationally about missing Pots before father montage")
	_check(director.queen_expression.acting_style == "concern" and director.queen_expression.listener_target == d.body and director.queen_expression.call_length == 0.0, "silent Queen listens to the daughter")
	_check(director.camera.global_position.distance_to(actor.global_position) < 2.0 and director.camera.fov < 23.0, "camera pushes in on the listener during the question")
	# Actual source archive assets warm in the lead-in. This fixture
	# fast-forwards the dialogue, so let background imports finish first.
	var montage_script=load("res://scripts/story/opening_bear_montage.gd")
	montage_script.warm()
	for i in 240:
		if montage_script.ready():break
		await create_timer(.015).timeout
	_check(montage_script.ready(),"authentic Bear, ring and belt resources available")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.scene_voice.last_key=="father_bear_story","father teases Bear story")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.scene_voice.last_key=="daughter_short_version","daughter answers Dad directly")
	var previous_mode:=p1.vp.render_target_update_mode
	var other_mode:=p2.vp.render_target_update_mode
	for phase in ["champion","boxing","change"]:
		director.shot_time = director.shot_duration + .05
		await _ticks(2)
		_check(director.montage_phase()==phase and is_instance_valid(director.bear_montage),"authentic private archive phase "+phase)
		if is_instance_valid(director.bear_montage):
			_check(director.bear_montage.source_paths.has("res://assets/models/folk/bear.glb") and director.bear_montage.stage_vp.world_3d!=p1.vp.world_3d,"normal Bear, private montage world")
			_check(director.scene_voice.last_key=="father_bear_"+("ring" if phase=="boxing" else phase) and director.scene_voice.player.stream!=null and director.shot_duration>=director.scene_voice.player.stream.get_length()+.24,"exact recorded father cue "+phase)
		_check(p1.vp.get_camera_3d()==director.camera and p2.vp.get_camera_3d()==p2.cam.cam and p2.vp.render_target_update_mode==other_mode,"P1 ownership and P2 independence through archive")
	director.shot_time = director.shot_duration + .05
	await _ticks(2)
	_check(director.shot == 11 and director.montage_phase()=="" and director.bear_montage==null and p1.vp.render_target_update_mode==previous_mode, "reaction cut returns to actual conversation/world render")
	_check(director.queen_expression.acting_style == "resolve" and first_portrait.distance_to(director.camera.global_position) > .12, "distinct post-archive pose and lower lens")
	director.shot_time=director.shot_duration+.05
	await _ticks(2)
	_check(director.scene_voice.last_key=="daughter_help_queen","daughter requests actual help after archive")
	director.shot_time=director.shot_duration+.05
	await _ticks(10)
	_check(p1.pet.anim.current_animation == "yawn", "native Stiffles yawn reaction plays")
	_check(director.hero_head_index >= 0 and director.presenter_head_index >= 0,"actual model head anchors resolved")
	director.shot_time = 3.0
	await _ticks(2)
	_check(director.shot == 14 and d.lines == 5, "daughter introduction, request and natural hero reaction called once each")
	main.menu = true
	await _ticks(3)
	_check(game.opening_chapter.aborts == 1 and game.opening_chapter.complete == 0, "local pause cancels without progression")
	_check(p1.vp.get_camera_3d() == p1.cam.cam and not p1.pet.frozen and d.holder == "", "camera and body restored and daughter released")
	main.menu = false
	p1.pet.menu_input_blocked = false
	p1.cam.menu_input_blocked = false
	director.cooldown = 0
	await _ticks(20)
	_check(director.token > 0, "cancelled scene retries")
	# Cancel on an external cinematic rather than overwrite its camera.
	main.in_cutscene = true
	await _ticks(3)
	_check(game.opening_chapter.aborts == 2 and game.opening_chapter.complete == 0, "external cutscene interrupts without advancing")
	main.in_cutscene = false
	director.cooldown = 0
	await _ticks(20)
	# Keep a competing camera current on cancellation.
	var other := Camera3D.new()
	p1.vp.add_child(other)
	other.make_current()
	await _ticks(3)
	_check(game.opening_chapter.aborts == 3 and p1.vp.get_camera_3d() == other, "external camera owner preserved")
	p1.cam.cam.make_current()
	other.queue_free()
	director.cooldown = 0
	await _ticks(20)
	# Another system explicitly restores the original gameplay camera.
	# This is ownership transfer too, not permission to seize it back.
	p1.cam.cam.make_current()
	await _ticks(3)
	_check(game.opening_chapter.aborts == 4 and p1.vp.get_camera_3d() == p1.cam.cam,"explicit original camera reactivation cancels instead of seizing it back")
	director.cooldown = 0
	await _ticks(20)
	director._end(true)
	await _ticks(3)
	_check(game.opening_chapter.complete == 1 and game.opening_chapter.held == 0, "explicit completion advances exactly once")
	_check(p1.vp.get_camera_3d() == p1.cam.cam and not p1.pet.frozen, "completion restores playable camera and body")
	_check(p1.pet.position == Vector3.ZERO and p2.pet.position == Vector3(8,0,4), "no hero teleportation")
	_check(director.token == 0 and director.camera == null, "no retained temporary camera")
	# A clipped view must never show a camera embedded inside a solid.
	game.opening_chapter.stage_value = "meet_queen"
	director.cooldown = 0
	await _ticks(20)
	var wall := StaticBody3D.new()
	var wall_shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(12,12,12)
	wall_shape.shape = solid
	wall.add_child(wall_shape)
	main.add_child(wall)
	await _ticks(28)
	_check(game.opening_chapter.aborts == 5 and not p1.pet.frozen and p1.vp.get_camera_3d() == p1.cam.cam,"fully blocked camera fails closed and restores")
	wall.queue_free()
	await _ticks(3)
	# A true action press after the release latch may skip; a held entry may not.
	if not InputMap.has_action("p1_interact"):
		InputMap.add_action("p1_interact")
	Input.action_press("p1_interact")
	director.cooldown = 0
	await _ticks(20)
	director.time = 1.3
	await _ticks(3)
	_check(director.token > 0 and not director.neutral_skip, "held entry interact does not skip")
	Input.action_release("p1_interact")
	await _ticks(2)
	_check(director.neutral_skip, "release arms skip latch")
	# Skip specifically while the private archive is active, with the
	# original seat still authoritative and world render temporarily paused.
	montage_script.warm()
	for i in 240:
		if montage_script.ready():break
		await create_timer(.015).timeout
	for i in range(8):
		director.shot_time=director.shot_duration+.05
		await _ticks(2)
	_check(director.montage_phase()=="champion","actual archive active before P1 skip")
	var skip_archive=director.bear_montage
	var skip_voice = director.scene_voice
	var action := InputEventAction.new()
	action.action = "p1_interact"
	action.pressed = true
	Input.parse_input_event(action)
	await _ticks(68)
	Input.action_release("p1_interact")
	_check(game.opening_chapter.complete == 2 and director.token == 0,"real action skip advances once after release")
	_check(not is_instance_valid(skip_voice) and director.scene_voice==null,"skip frees the actual recorded voice lane")
	_check(not is_instance_valid(skip_archive) and director.bear_montage==null and p1.vp.render_target_update_mode==previous_mode,"skip frees archive and restores original seat render target")
	# Faithful source coordinates in a minimal stepped fixture, not an assembled cave.
	game.opening_chapter.stage_value = "cave_reveal"
	var ledge := Vector3(-181,-49.45,-182)
	p1.pet.position = ledge
	actor.position = ledge + Vector3(-1.4,0.9,-0.2)
	floor.position = ledge+Vector3(0,0,3)
	box.size = Vector3(16,1,11.5)
	var mayor_stub := FakeActor.new()
	main.add_child(mayor_stub)
	mayor_stub.position = ledge+Vector3(1.5,0,0.3)
	mayor_stub.height = 1.8
	main.folk.by_name["Mayor Chuanshan"] = mayor_stub
	director.cooldown = 0
	await _ticks(20) # actual source cast settle and complete dry lens preflight
	_check(director.token > 0 and director.shot == 0, "cave group shot waits for same exclusive claim")
	director.shot_time = director.shot_duration + 0.05
	await _ticks(3)
	_check(is_instance_valid(director.cave_drip) and director.cave_drip.stream.resource_path=="res://assets/sfx/drip_2.ogg" and director.scene_voice.last_key=="","actual cave reveal original drip only, narration silent")
	_check(director.shot == 1 and -director.camera.global_basis.z.dot((director.CAVE_HALL_LOOK-director.camera.global_position).normalized()) > 0.99,"actual cave coordinate reveal aims at source hall")
	# Run through actual sequence state and verify the departure, not an instant cut.
	for i in 5:
		director.shot_time = director.shot_duration + .05
		await _ticks(3)
	_check(director.shot == 6 and d.departing, "cave closure starts genuine departure API")
	director.shot_time = 4.0
	await _ticks(3)
	_check(director.shot == 6, "departure stays on screen until controller confirms")
	d.departed = true
	await _ticks(3)
	_check(director.shot == 7, "departure confirmation permits empty spot hold")
	director.shot_time=director.shot_duration+.05
	await _ticks(3)
	_check(director.scene_voice.last_key=="father_ending","new recorded closing narration follows actual daughter departure")
	director.shot_time = director.shot_duration + .05
	await _ticks(3)
	_check(director.shot==9 and director.caption.text.contains("To be continued"),"real closing title follows the narrator's final line")
	director.shot_time = director.shot_duration + .05
	await _ticks(3)
	_check(game.opening_chapter.stage_value == "opening_complete" and game.opening_chapter.complete == 3, "cave completes only after final reveal and departure")
	_check(p1.pet.position == ledge and p1.vp.get_camera_3d() == p1.cam.cam and not p1.pet.frozen, "cave returns to same place and playable camera")
	# A barrier beyond the cast blocks every actual court sightline. Source
	# pose preflight must refuse before any new camera or player freeze.
	game.opening_chapter.stage_value = "cave_reveal"
	p1.pet.position = ledge+Vector3(0.0,0.0,0.8)
	var barrier := StaticBody3D.new()
	var blocker := CollisionShape3D.new()
	var sheet := BoxShape3D.new()
	sheet.size = Vector3(100.0,60.0,1.0)
	blocker.shape = sheet
	barrier.add_child(blocker)
	main.add_child(barrier)
	barrier.position = Vector3(-181.0,-49.0,-195.0)
	director.cooldown = 0.0
	await _ticks(130)
	_check(director.token == 0 and not p1.pet.frozen and p1.vp.get_camera_3d() == p1.cam.cam and game.opening_chapter.complete == 3,"all blocked source court lenses refuse before freeze and do not grant completion")
	_check(is_instance_valid(director.cave_move_cue) and director.cave_blocked_hero != null,"blocked cave gives one transient seat-local movement cue")
	var serial_before: int = game.opening_chapter.serial
	await _ticks(120)
	_check(game.opening_chapter.serial == serial_before and not p1.pet.frozen,"unchanged blocked point does not auto-reclaim and refreeze")
	main.menu = true
	await _ticks(3)
	_check(not is_instance_valid(director.cave_move_cue),"opening move cue clears when actual local menu opens")
	main.menu = false
	barrier.queue_free()
	p1.pet.position = ledge
	director.cooldown = 0.0
	await _ticks(120)
	print("Blocked retry serial ",serial_before," -> ",game.opening_chapter.serial," token ",director.token," camera ",is_instance_valid(director.camera))
	_check(game.opening_chapter.serial > serial_before,"physical move out of blocked point permits a new legitimate claim")
	main.menu = true
	await _ticks(20)
	_check(director.token == 0 and p1.vp.get_camera_3d() == p1.cam.cam and not p1.pet.frozen,"retry still restores P1 safely on normal menu abort")
	main.menu = false
	main.guest = true
	var guest := preload("res://scripts/story/opening_lan_view.gd").new()
	guest.setup(main)
	main.add_child(guest)
	# Replay real projection rows locally, including late entry. No live transport.
	for index in [1,5,11]:
		var row: Array = DIRECTOR.BEATS["meet_queen"][index]
		var calls := [] if index == 5 else [["Queen Bee", "insect"]]
		var packet := [901,"meet_queen",index,p1.cam.cam.global_transform,29.0,row[2],row[3],.91,row[1],"",calls]
		guest.apply(packet)
		var previous = guest.acting
		guest.apply(packet)
		_check(is_instance_valid(previous) and guest.acting == previous and previous.acting_style == row[4] and previous.elapsed >= .90, "guest seeks without restarting pose %d" % index)
		_check(guest.acting.call_length < guest.acting.elapsed and (index != 5 or guest.acting.listener_target == d.body), "guest skips expired jaw or listens %d" % index)
		await _ticks(2)
	guest.clear()
	_check(guest.acting == null and p1.vp.get_camera_3d() == p1.cam.cam and game.opening_chapter.complete == 3, "guest releases camera and pose without progression")
	# Threaded asset loads use wall time, even when --fixed-fps runs
	# hundreds of scene frames in a fraction of a second.
	var deadline := Time.get_ticks_msec() + 8000
	while guest.montage_warming and Time.get_ticks_msec() < deadline:
		OS.delay_msec(4)
		await process_frame
	_check(not guest.montage_warming, "guest archive imports retired")
	guest.queue_free()
	await _ticks(3)
	_test_performance(actor, d.body)
	main.queue_free()
	await _ticks(4)
	print("Queen native jaw angular delta: %.5f rad, %d frames" % [native_jaw_max,native_jaw_frames])
	print("OPENING CINEMATICS SCOPE: %d/%d" % [n-fails,n])
	quit(0 if fails == 0 else 1)

func _test_performance(actor: Node3D, target: Node3D) -> void:
	var sk: Skeleton3D = actor.find_children("*", "Skeleton3D", true, false)[0]
	var body = preload("res://scripts/queen_body_motion.gd").new().setup(sk)
	var pose := preload("res://scripts/story/opening_queen_expression.gd").new()
	pose.name = "OpeningQueenSilentExpression"
	sk.add_child(pose)
	var jaw := sk.find_bone("QueenJaw")
	var head := sk.find_bone("QueenHead")
	var guarded := {}
	for bone in ["QueenGrip.L","QueenGrip.R","QueenStaff","QueenSpoon","CapeCloth.4","WingOuter.L"]:
		var id := sk.find_bone(bone)
		guarded[id] = sk.get_bone_global_pose(id)
	for hz: int in [30,60,120]:
		for index in [1,5,11]:
			var row: Array = DIRECTOR.BEATS.meet_queen[index]
			var seconds := 0.0 if index == 5 else float(actor.voice.get_length())
			pose.cue("" if index == 5 else row[3],row[1],row[4],seconds)
			pose.listener_target = target
			var dt := 1.0 / hz
			var peak := 0.0
			var closed := true
			var protected := true
			var blink := 0.0
			var bow := 0.0
			var lift := 0.0
			for i in ceili(pose.length * hz):
				body.tick(dt,false)
				var base := sk.get_bone_pose_rotation(head)
				pose._process_modification_with_delta(dt)
				var delta := (base.inverse() * sk.get_bone_pose_rotation(head)).get_euler().x
				bow = maxf(bow, delta)
				lift = maxf(lift, -delta)
				var opening := sk.get_bone_pose_rotation(jaw).angle_to(Quaternion.IDENTITY)
				peak = maxf(peak, opening)
				if pose.elapsed >= seconds and opening > .001:closed = false
				if body.blink_mesh:blink = maxf(blink, body.blink_mesh.get_blend_shape_value(body.blink_index))
				for id in guarded:
					if not sk.get_bone_global_pose(id).is_equal_approx(guarded[id]):protected = false
			var label := "%s %d Hz " % [row[4],hz]
			_check(closed and (peak < .001 if index == 5 else peak > .022 and peak < .061), label + "jaw stops with the call")
			_check(blink > .80 and protected, label + "authored blink, grips, wing and cape")
			_check((lift > bow if index == 11 else bow > lift) and bow < .09 and lift < .08, label + "distinct restrained head motion")
	pose.free()
