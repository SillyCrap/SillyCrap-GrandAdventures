extends Node
## Seat-local presentation, not chapter authority. Main attaches once after Folk and NarratorDaughter.
## All dialogue is draft text for the owner-approved opening only.
const CAVE_HALL_LOOK := Vector3(-181.0, -55.0, -203.0) # source chamber center (-181,-58.5,-204), aim above its floor
const QUEEN_EXPRESSION := preload("res://scripts/story/opening_queen_expression.gd")
const BEATS := {
	"meet_queen": [
		["pair", 2.5, "", "", ""],
		["presenter", 3.5, "Queen Bee", "That bear stole my honey. My very best honey!", ""],
		["hero", 2.2, "", "", "reaction"],
		["daughter", 3.7, "Narrator's daughter", "That's as good as a yes.", ""],
		["presenter", 3.4, "Queen Bee", "Come to my cave. First, meet the Mayor.", ""],
	],
	"meet_mayor": [
		["group", 2.6, "", "", ""],
		["presenter", 3.9, "Mayor Chuanshan", "Mayor Chuanshan. Yes, we have a honey emergency.", ""],
		["daughter", 3.5, "Narrator's daughter", "We'll walk there. No dramatic shortcuts.", ""],
		["hero", 2.0, "", "", "reaction"],
		["presenter", 3.8, "Mayor Chuanshan", "Follow the Queen to the cave. And don't make a mess.", ""],
	],
	"cave_reveal": [
		["group", 2.1, "", "", ""],
		["cave", 3.8, "", "", ""],
		["hero", 2.4, "", "", "reaction"],
		["daughter", 3.3, "Narrator's daughter", "For once, we arrived in one piece.", ""],
		["presenter", 4.0, "Queen Bee", "This is where I kept my honey.", ""],
		["departure", 3.4, "", "", "departure"],
		["cave", 2.3, "", "To be continued...", ""],
	],
}
var main
var game
var chapter
var seat
var hero
var presenter
var daughter
var beat := ""
var token := 0
var lease := ""
var start_at := Vector3.ZERO
var time := 0.0
var cooldown := 0.0
var shot := -1
var shot_time := 0.0
var camera: Camera3D
var original: Camera3D
var controller
var overlay: Control
var caption: Label
var hint: Label
var old_frozen := false
var old_cam_block := false
var old_listener
var old_listen_until
var own_listen := false
var own_fidget := ""
var neutral_skip := false
var pending := false
var failures := 0
var chosen_yaw := 0.0
var view_side_sign := 1.0
var hero_head: Skeleton3D
var presenter_head: Skeleton3D
var hero_head_index := -1
var presenter_head_index := -1
var queen_expression: SkeletonModifier3D

func setup(world, authority) -> Node:
	main = world
	game = authority
	name = "OpeningCinematics"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100
	return self

## Title/pre-enrollment readiness: actual required cast and rig APIs only.
## No P1, camera, story token, or gameplay state is necessary or changed here.
func can_prepare_story() -> bool:
	if not is_instance_valid(main) or game == null or game.opening_chapter == null or main.folk == null:
		return false
	var cast = main.get_node_or_null("OpeningStoryCast")
	var mouthpiece = main.get_node_or_null("NarratorDaughter")
	if not is_instance_valid(cast) or not cast.has_method("ready_for_scene") or not is_instance_valid(mouthpiece) or not mouthpiece.available:
		return false
	for api in ["story_claim", "story_ready", "story_focal_point", "story_say", "story_play", "story_depart", "story_departed", "story_release"]:
		if not mouthpiece.has_method(api):
			return false
	if mouthpiece.has_method("can_prepare_story") and not mouthpiece.can_prepare_story():
		return false
	for name_ in ["Queen Bee", "Mayor Chuanshan"]:
		var actor = main.folk.by_name.get(name_)
		if not is_instance_valid(actor) or not actor.get_script() or actor.get_script().resource_path != "res://scripts/npc.gd":
			return false
		if not is_instance_valid(actor.model) or not is_instance_valid(actor.anim) or not actor.anim.has_animation("idle"):
			return false
		if name_ == "Queen Bee" and (actor.role != "queenbee" or actor.char_name != name_):
			return false
		if name_ == "Mayor Chuanshan" and (actor.role != "mayor_chuanshan" or actor.char_name != name_ or actor.get_meta("owner_source_id", "") != "mayor_chuanshan"):
			return false
	return true

func _physics_process(dt: float) -> void:
	if not is_instance_valid(main):
		return
	if token == 0:
		cooldown = maxf(0.0, cooldown - dt)
		if cooldown <= 0.0 and not get_tree().paused:
			_try_begin()
		return
	if pending:
		return
	if not _still_valid():
		_end(false)
		return
	time += dt
	if camera == null:
		if hero.global_position.distance_to(start_at) > 1.6 or time > 7.0:
			_end(false)
		elif daughter.story_ready(lease):
			_start_camera()
		return
	var action := "p1_interact"
	if InputMap.has_action(action):
		if not Input.is_action_pressed(action):
			neutral_skip = true
		if neutral_skip and time > 0.9 and Input.is_action_just_pressed(action):
			_end(true)
			return
	shot_time += dt
	var departing: bool = BEATS[beat][shot][4] == "departure"
	var advance := shot_time >= float(BEATS[beat][shot][1])
	if departing:
		# The genuine salute/ink fade must finish on screen, not at a fixed cut.
		if daughter.story_departed(lease):
			advance = shot_time >= 1.1
		elif shot_time > 6.5:
			_end(false)
			return
		else:
			advance = false
	if advance:
		_next_shot()
		if camera == null or pending:
			return
	_draw_camera()
	if is_instance_valid(overlay):
		_layout()

func _process(_dt: float) -> void:
	# Solo menu can pause physics; cleanup immediately without a physics query.
	if token != 0 and not pending and (get_tree().paused or not _still_valid()):
		_end(false)

func _try_begin() -> void:
	if not main.is_playing() or main.in_cutscene or main.guest or (main.net != null and main.net.mode != 0):
		return
	chapter = game.opening_chapter
	if chapter == null:
		return
	var stage: String = chapter.stage()
	if not BEATS.has(stage):
		return
	var cast = main.get_node_or_null("OpeningStoryCast")
	if not is_instance_valid(cast) or not cast.ready_for_scene(stage):
		return
	var p = main.player(1)
	if p == null or not is_instance_valid(p.pet) or not is_instance_valid(p.cam) or p.remote:
		return
	if main.menu_for(1) != null or p.pet.frozen or not p.pet.forced.is_empty():
		return
	var d = main.get_node_or_null("NarratorDaughter")
	if not is_instance_valid(d) or not d.available:
		return # no substitute for the owner's mouthpiece
	var actor_name := "Mayor Chuanshan" if stage == "meet_mayor" else "Queen Bee"
	var actor = main.folk.by_name.get(actor_name)
	if not is_instance_valid(actor):
		return
	var claimed: int = chapter.begin_scene(main, game, actor, stage)
	if claimed == 0:
		return
	token = claimed
	beat = stage
	seat = p
	hero = p.pet
	presenter = actor
	daughter = d
	lease = "%s:%s" % [beat, token]
	start_at = hero.global_position
	time = 0.0
	var path: Vector3 = hero.global_position - presenter.global_position
	path.y = 0.0
	if path.length() < 0.2:
		path = Vector3.FORWARD
	path = path.normalized()
	var side := Vector3(-path.z, 0, path.x)
	for offset in [side*2.5, -side*2.5, side*2.6+path, -side*2.6+path, path*3.0]:
		var at: Vector3 = start_at + offset
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP*2.0, at - Vector3.UP*3.0, 1)
		var hit: Dictionary = hero.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y > 0.7 and daughter.story_claim(lease, hit.position + Vector3.UP*0.03):
			return
	_end(false)

func _still_valid() -> bool:
	if not is_instance_valid(main) or not main.is_playing() or main.guest or main.in_cutscene or (main.net != null and main.net.mode != 0):
		return false
	if not is_instance_valid(hero) or not is_instance_valid(presenter) or not is_instance_valid(daughter) or main.folk == null:
		return false
	if game.opening_chapter != chapter or chapter.stage() != beat or main.menu_for(1) != null:
		return false
	var cast = main.get_node_or_null("OpeningStoryCast")
	if not is_instance_valid(cast) or not cast.ready_for_scene(beat):
		return false
	var now = main.player(1)
	if now != seat or now.pet != hero or now.remote or now.leaving or not is_instance_valid(now.vp) or not is_instance_valid(now.cam):
		return false
	if hero.fainted or not hero.forced.is_empty() or not hero.controlled or hero.puppet or hero.menu_input_blocked:
		return false
	if _transporting(hero) or hero.dozing or hero.roster_dormant:
		return false
	if hero.global_position.distance_to(start_at) > 1.6:
		return false
	if is_instance_valid(camera) and (not hero.frozen or seat.vp.get_camera_3d() not in [original, camera]):
		return false
	var expected := "Mayor Chuanshan" if beat == "meet_mayor" else "Queen Bee"
	return main.folk.by_name.get(expected) == presenter

func _transporting(p) -> bool:
	return p.bubble_visit or p.has_meta("passing") or p.has_meta("dolphin_ride") or p.has_meta("jade_cart_ride") or p.has_meta("jade_incline_ride")

func _start_camera() -> void:
	controller = seat.cam
	original = seat.vp.get_camera_3d()
	if not is_instance_valid(original) or original != seat.cam.cam or not is_instance_valid(daughter.body):
		_end(false)
		return
	old_frozen = hero.frozen
	old_cam_block = seat.cam.menu_input_blocked
	hero.set_meta("opening_cinematic_token", token)
	hero.frozen = true # Pet physics returns before manual input; leave actual menu flag free for daughter lease
	controller.set_meta("opening_cinematic_token", token)
	controller.menu_input_blocked = true
	var h_info := _find_head(hero)
	var a_info := _find_head(presenter)
	hero_head = h_info[0]
	hero_head_index = h_info[1]
	presenter_head = a_info[0]
	presenter_head_index = a_info[1]
	var line_axis: Vector3 = hero.global_position - presenter.global_position
	line_axis.y = 0.0
	line_axis = line_axis.normalized() if line_axis.length() > 0.2 else Vector3.FORWARD
	var line_side := Vector3(-line_axis.z,0,line_axis.x)
	# Keep the daughter's staging position across the eyeline, out of the
	# foreground lens of the two-shot. Hold the same side across reverse cuts.
	view_side_sign = -1.0 if (daughter.body.global_position-hero.global_position).dot(line_side) > 0.0 else 1.0
	if beat != "meet_mayor" and is_instance_valid(presenter_head) and presenter_head.find_bone("QueenJaw") >= 0:
		queen_expression = QUEEN_EXPRESSION.new()
		queen_expression.name = "OpeningQueenSilentExpression"
		presenter_head.add_child(queen_expression)
	old_listener = presenter.listening_to
	old_listen_until = presenter.extra.get("listen_until", null)
	own_listen = beat != "cave_reveal" and not is_instance_valid(old_listener)
	if own_listen:
		presenter.listening_to = hero
		presenter.extra["listen_until"] = presenter.clock + 32.0
	camera = Camera3D.new()
	camera.name = "OpeningSeat1Camera"
	camera.cull_mask = original.cull_mask
	camera.environment = original.environment
	camera.attributes = original.attributes
	camera.near = original.near
	camera.far = original.far
	camera.keep_aspect = original.keep_aspect
	seat.vp.add_child(camera)
	_build_overlay()
	time = 0.0
	neutral_skip = false
	shot = -1
	failures = 0
	_next_shot()
	if camera != null:
		_draw_camera()

func _next_shot() -> void:
	shot += 1
	shot_time = 0.0
	chosen_yaw = 0.0
	if shot >= BEATS[beat].size():
		_end(true)
		return
	var row: Array = BEATS[beat][shot]
	var speaker: String = row[2]
	var line: String = row[3]
	if speaker == "Narrator's daughter":
		line = _daughter_line(line)
	caption.text = line if speaker == "" else "%s\n%s" % [speaker, line]
	if speaker == "Narrator's daughter":
		if beat == "meet_queen":
			daughter.story_play(lease, "salute")
		if not daughter.story_say(line, false):
			_end(false)
			return
	elif not speaker.is_empty():
		if is_instance_valid(queen_expression):
			queen_expression.cue(line, float(row[1]))
		elif presenter.has_method("_face_speaking"):
			presenter._face_speaking(line)
	if row[4] == "departure" and not daughter.story_depart(lease):
		_end(false)
		return
	if row[4] == "reaction" and hero.anim:
		var choices := []
		if hero.who == "stiffles":
			choices = ["yawn", "sniff"] if beat == "meet_queen" else ["shake", "sniff"] if beat == "meet_mayor" else ["sniff", "startled"]
		elif hero.who == "larry":
			choices = ["sniff", "shake"] if beat == "meet_queen" else ["startled", "shake"] if beat == "meet_mayor" else ["yawn", "sniff"]
		for clip in choices:
			if hero.anim.has_animation(clip):
				hero.fidget = clip
				hero.fidget_t = minf(2.0, hero.anim.get_animation(clip).length)
				own_fidget = clip
				break

func _daughter_line(fallback: String) -> String:
	if beat == "meet_queen":
		if hero.who == "stiffles":
			return "That's goat for yes. The yawn means he's listening. Probably."
		if hero.who == "larry":
			return "That nose says he smells honey. That's a yes."
	elif beat == "meet_mayor":
		if hero.who == "stiffles":
			return "Come on, Stiffles. Walking isn't a fatal condition."
		if hero.who == "larry":
			return "Larry can get there. The trouble is slowing him down."
	return fallback

func _find_head(actor: Node3D) -> Array:
	for node in actor.find_children("*", "Skeleton3D", true, false):
		var sk := node as Skeleton3D
		for b in ["head", "QueenHead", "Head"]:
			var i := sk.find_bone(b)
			if i >= 0:
				return [sk, i]
	return [null, -1]

func _head_point(sk: Skeleton3D, i: int, fallback: Vector3) -> Vector3:
	if not is_instance_valid(sk) or i < 0:
		return fallback
	var point := sk.global_transform * sk.get_bone_global_pose(i).origin
	# Head joints often sit at the neck, so retain a small upward composition bias.
	return point + Vector3.UP * 0.10 if point.distance_to(fallback) < 1.2 else fallback

func _draw_camera() -> void:
	if is_instance_valid(controller) and controller.get_meta("opening_cinematic_token", 0) == token:
		controller.menu_input_blocked = true
	var h: Vector3 = hero.global_position + Vector3.UP*clampf(hero.body_h*0.68, 0.35, 1.7)
	var a: Vector3 = presenter.global_position + Vector3.UP*clampf(presenter.height*0.62, 0.22, 2.2)
	var h_face := _head_point(hero_head, hero_head_index, h)
	var a_face := _head_point(presenter_head, presenter_head_index, a)
	var d: Vector3 = daughter.story_focal_point()
	var axis := h-a
	axis.y = 0.0
	axis = axis.normalized() if axis.length() > 0.1 else Vector3.FORWARD
	var side := Vector3(-axis.z, 0, axis.x)*view_side_sign
	var phase := smoothstep(0.0, float(BEATS[beat][shot][1]), shot_time)
	var focus := (h+a)*0.5
	var pivot := focus
	var aspect := float(seat.vp.size.x) / maxf(1.0, float(seat.vp.size.y))
	var fov := 57.0 if aspect > 1.0 else 65.0
	var pair_room := h.distance_to(a)*0.65 / maxf(0.3, tan(deg_to_rad(fov*0.5))*aspect)
	var offset := side*(maxf(4.0, pair_room)-phase*0.28) + axis*0.12 + Vector3.UP*0.5
	var look: Vector3 = presenter.global_position - hero.global_position
	if BEATS[beat][shot][0] in ["daughter", "departure"]:
		look = daughter.body.global_position - hero.global_position
	elif beat == "cave_reveal" and BEATS[beat][shot][0] in ["cave", "hero"]:
		look = CAVE_HALL_LOOK - hero.global_position
	look.y = 0.0
	if look.length() > 0.25:
		hero.facing = look.normalized()
	if own_listen:
		var toward: Vector3 = hero.global_position - presenter.global_position
		if toward.length_squared() > 0.15:
			presenter.facing = lerp_angle(presenter.facing, atan2(toward.x, toward.z), 0.08)
	match BEATS[beat][shot][0]:
		"group":
			var support_name := "Queen Bee" if beat == "meet_mayor" else "Mayor Chuanshan"
			var support = main.folk.by_name.get(support_name)
			if is_instance_valid(support):
				var support_at: Vector3 = support.global_position + Vector3.UP*clampf(support.height*0.62,0.22,2.2)
				focus = (h+a+support_at)/3.0
				pivot = focus
				var span := maxf(h.distance_to(focus),maxf(a.distance_to(focus),support_at.distance_to(focus)))
				var view_room := span*1.15/maxf(0.3,tan(deg_to_rad(fov*0.5))*minf(1.0,aspect))
				offset = side*(maxf(3.3,view_room)-phase*0.20)+axis*0.65+Vector3.UP*0.6
		"presenter":
			focus = a_face.lerp(a, 0.28)
			pivot = focus
			if presenter.height < 0.7:
				offset = axis*1.05 + side*(1.05-phase*0.10) + Vector3.UP*0.12
				fov = 37.0
			else:
				offset = axis*1.8 + side*(1.8-phase*0.18) + Vector3.UP*0.22
				fov = 51.0
		"hero":
			focus = h_face.lerp(h, 0.20)
			pivot = focus
			offset = -axis*1.7 + side*(1.55-phase*0.18) + Vector3.UP*0.32
			fov = 49.0
		"daughter", "departure":
			# Daughter really faces P1, not the presenter. Build this shot from
			# her own eyeline so the camera sees her face rather than backpack.
			var d_axis: Vector3 = hero.global_position - daughter.body.global_position
			d_axis.y = 0.0
			d_axis = d_axis.normalized() if d_axis.length() > 0.2 else axis
			var d_side := Vector3(-d_axis.z,0,d_axis.x)
			if BEATS[beat][shot][0] == "departure":
				# Show the entire silhouette, boots and genuine ink pool before
				# cutting; close portrait would crop the departure effect.
				focus = daughter.body.global_position + Vector3.UP*0.88
				pivot = focus
				offset = d_axis*2.2+d_side*(2.5-phase*0.15)+Vector3.UP*0.75
				fov = 55.0
			else:
				focus = d-Vector3.UP*0.12
				pivot = focus
				offset = d_axis*1.35+d_side*(1.85-phase*0.18)+Vector3.UP*0.15
				fov = 45.0
		"cave":
			focus = CAVE_HALL_LOOK
			pivot = h
			var from_hall := h - focus
			from_hall.y = 0.0
			from_hall = from_hall.normalized()
			var cross := Vector3(-from_hall.z,0,from_hall.x)
			offset = from_hall*(2.0-phase*0.35) + cross*(1.75+phase*0.42) + Vector3.UP*1.2
			fov = 68.0
	if beat == "cave_reveal" and BEATS[beat][shot][0] == "hero":
		var hall_dir := CAVE_HALL_LOOK - h
		hall_dir.y = 0.0
		hall_dir = hall_dir.normalized()
		offset = hall_dir*1.75 + Vector3(-hall_dir.z,0,hall_dir.x)*1.45 + Vector3.UP*0.35
	var eye := _safe_eye(pivot, offset, focus)
	if eye == Vector3.INF:
		failures += 1
		if failures > 22:
			_end(false)
		return
	failures = 0
	camera.environment = original.environment
	camera.global_position = eye
	camera.fov = fov
	if eye.distance_to(focus) > 0.2:
		camera.look_at(focus)
	if seat.vp.get_camera_3d() == original:
		camera.make_current()

func _safe_eye(pivot: Vector3, offset: Vector3, focus: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = hero.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 0.29
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = seat.cam.arm.collision_mask | (1 << 23)
	q.collide_with_areas = false
	var excludes: Array[RID] = []
	for n in [hero, presenter, daughter.body, main.folk.by_name.get("Queen Bee"), main.folk.by_name.get("Mayor Chuanshan")]:
		if n is CollisionObject3D:
			excludes.append(n.get_rid())
	for pl in main.players:
		if is_instance_valid(pl.pet) and pl.pet is CollisionObject3D and not excludes.has(pl.pet.get_rid()):
			excludes.append(pl.pet.get_rid())
	for group in ["pet", "invisible_traversal_wall"]:
		for item in get_tree().get_nodes_in_group(group):
			if item is CollisionObject3D and not excludes.has(item.get_rid()):
				excludes.append(item.get_rid())
	q.exclude = excludes
	for angle in [chosen_yaw, 0.0, 0.50, -0.50, 1.0, -1.0, PI]:
		var candidate := offset.rotated(Vector3.UP, angle)
		q.transform = Transform3D(Basis.IDENTITY, pivot)
		q.motion = Vector3.ZERO
		if not space.intersect_shape(q, 1).is_empty():
			continue
		q.motion = candidate
		var hit: PackedFloat32Array = space.cast_motion(q)
		if hit.size() < 2 or hit[0]*candidate.length() < 1.1:
			continue
		var end: Vector3 = pivot + candidate*hit[0]*0.97
		end = seat.cam._clear_of_the_land(pivot, end)
		q.transform = Transform3D(Basis.IDENTITY, end)
		q.motion = Vector3.ZERO
		if end.distance_to(pivot) <= 1.05 or not space.intersect_shape(q, 1).is_empty():
			continue
		var sight := PhysicsRayQueryParameters3D.create(end, focus, q.collision_mask, excludes)
		if not space.intersect_ray(sight).is_empty():
			continue
		chosen_yaw = angle
		return end
	return Vector3.INF

func _build_overlay() -> void:
	overlay = Control.new()
	overlay.name = "OpeningSeat1Subtitles"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.view.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in [0, 1]:
		var bar := ColorRect.new()
		bar.name = "Top" if edge == 0 else "Bottom"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = Color(0.015,0.012,0.010,0.94)
		overlay.add_child(bar)
	caption = Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_color_override("font_color", Color(1.0,0.94,0.82))
	overlay.add_child(caption)
	hint = Label.new()
	hint.text = "Interact to skip"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(0.82,0.75,0.66))
	overlay.add_child(hint)
	if is_instance_valid(overlay):
		_layout()

func _layout() -> void:
	var w := overlay.size.x
	var h := overlay.size.y
	var bottom := maxf(58.0, h*0.16)
	var top := h*0.07
	overlay.get_node("Top").size = Vector2(w, top)
	overlay.get_node("Bottom").position = Vector2(0, h-bottom)
	overlay.get_node("Bottom").size = Vector2(w, bottom)
	caption.position = Vector2(w*0.06, h-bottom)
	caption.size = Vector2(w*0.88, bottom)
	caption.add_theme_font_size_override("font_size", int(clampf(h*0.040, 13, 24)))
	hint.position = Vector2(w*0.58, 2)
	hint.size = Vector2(w*0.40, top)
	hint.add_theme_font_size_override("font_size", int(clampf(h*0.027, 11, 17)))

func _end(complete: bool) -> void:
	if token == 0 or pending:
		return
	pending = true
	var old_token := token
	var old_beat := beat
	var old_actor = presenter
	_restore()
	# Defer so the originating interact button is consumed while P1 is frozen.
	call_deferred("_finish", complete, old_token, old_beat, old_actor)

func _restore() -> void:
	if is_instance_valid(queen_expression):
		queen_expression.active = false
		queen_expression.queue_free()
		queen_expression = null
	if is_instance_valid(camera):
		if is_instance_valid(seat.vp) and seat.vp.get_camera_3d() == camera:
			if is_instance_valid(seat.cam) and seat.cam != controller and is_instance_valid(seat.cam.cam):
				seat.cam.cam.make_current()
			elif is_instance_valid(original):
				original.make_current()
		camera.queue_free()
		camera = null
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	if is_instance_valid(hero) and hero.get_meta("opening_cinematic_token", 0) == token:
		hero.remove_meta("opening_cinematic_token")
		if not hero.fainted and hero.forced.is_empty() and not _transporting(hero) and not hero.dozing and not hero.roster_dormant:
			hero.frozen = old_frozen
		if own_fidget != "" and hero.fidget == own_fidget:
			hero.fidget = ""
			hero.fidget_t = 0.0
	if is_instance_valid(controller) and controller.get_meta("opening_cinematic_token", 0) == token:
		controller.remove_meta("opening_cinematic_token")
		controller.menu_input_blocked = old_cam_block or (is_instance_valid(main) and main.menu_for(1) != null)
		controller.pending_drag = Vector2.ZERO
	controller = null
	if own_listen and is_instance_valid(presenter) and presenter.listening_to == hero:
		presenter.listening_to = old_listener if is_instance_valid(old_listener) else null
		if old_listen_until == null:
			presenter.extra.erase("listen_until")
		else:
			presenter.extra["listen_until"] = old_listen_until
	if is_instance_valid(daughter) and not lease.is_empty():
		daughter.story_release(lease)
	own_listen = false
	own_fidget = ""

func _finish(complete: bool, old_token: int, old_beat: String, old_actor) -> void:
	if is_instance_valid(main) and chapter != null:
		if not complete or not is_instance_valid(old_actor) or not chapter.complete_scene(main, game, old_actor, old_beat, old_token):
			chapter.abort(main, old_token)
	token = 0
	beat = ""
	lease = ""
	pending = false
	cooldown = 1.5
	seat = null
	hero = null
	presenter = null
	daughter = null

func _exit_tree() -> void:
	if token != 0:
		_restore()
		if is_instance_valid(main) and chapter != null:
			chapter.abort(main, token)
		token = 0
