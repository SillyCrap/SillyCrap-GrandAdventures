extends Node
## Seat-local presentation, not chapter authority. Main attaches once after Folk and NarratorDaughter.
## All dialogue is draft text for the owner-approved opening only.
const CAVE_LENS_ANCHOR := Vector3(-181.0,-49.52917,-180.6) # exact baked source overlook floor
const CAVE_HALL_LOOK := Vector3(-182.5, -49.0, -208.5) # source turtle-court reveal above the belly; native baked overlook sightline certified
const DAUGHTER_LOOK := preload("res://scripts/story/opening_daughter_look.gd")
const DAUGHTER_GESTURE := preload("res://scripts/story/opening_daughter_gesture.gd")
const QUEEN_EXPRESSION := preload("res://scripts/story/opening_queen_expression.gd")
const MAYOR_GESTURE := preload("res://scripts/story/opening_mayor_gesture.gd")
const CAPTION_LAYOUT := preload("res://scripts/story/opening_caption_layout.gd")
const VOICE_LINES := preload("res://scripts/story/opening_voice_lines.gd").LINES
const SCENE_VOICE := preload("res://scripts/story/opening_scene_voice.gd")
const QUEEN_ILLUSTRATION := preload("res://scripts/story/opening_queen_anime.gd")
const EARLY_CAVE := preload("res://scripts/story/early_cave_theft.gd")
const BEAR_MONTAGE := preload("res://scripts/story/opening_bear_montage.gd")
const BEATS := {
	"precombat": [
		["ridge", 1.2, "", "", ""],
		["ridge", 6.5, "Narrator", VOICE_LINES["father_snow_discovery"][1], ""],
		["mounds", 1.65, "", "", ""],
		["hero", 2.4, "", "", "reaction"],
	],
	"meet_queen": [
		["canopy", 3.2, "Narrator", VOICE_LINES["father_gate"][1], ""],
		["presenter", 1.8, "Queen Bee", "[worried buzzing]", "plea"],
		["daughter", 2.7, "Narrator", VOICE_LINES["father_daughter"][1], ""],
		["greeting", 1.75, "Narrator's daughter", VOICE_LINES["daughter_hi_dad"][1], "dad_wave"],
		["greeting", 4.3, "Narrator's daughter", VOICE_LINES["daughter_intro_conversation"][1], "intro"],
		["presenter", 4.5, "Narrator's daughter", VOICE_LINES["daughter_queen_pots"][1], "concern"],
		["daughter", 2.9, "Narrator", VOICE_LINES["father_bear_story"][1], "story_light"],
		["greeting", 2.2, "Narrator's daughter", VOICE_LINES["daughter_short_version"][1], "dad_deadpan"],
		["bear_montage", 4.0, "Narrator", VOICE_LINES["father_bear_champion"][1], "champion"],
		["bear_montage", 4.7, "Narrator", VOICE_LINES["father_bear_ring"][1], "boxing"],
		["bear_montage", 5.3, "Narrator", VOICE_LINES["father_bear_change"][1], "change"],
		["presenter", 2.1, "Queen Bee", "[soft, worried buzz]", "resolve"],
		["greeting", 3.6, "Narrator's daughter", VOICE_LINES["daughter_help_queen"][1], "question"],
		["hero", 2.4, "", "", "reaction"],
		["hero", 4.5, "Narrator", VOICE_LINES["father_hero_volunteer"][1], "hero_aside"],
		["greeting", 2.2, "Narrator's daughter", VOICE_LINES["daughter_find_mayor"][1], "question"],
	],
	"meet_mayor": [
		["group", 3.0, "Narrator", VOICE_LINES["father_mayor"][1], ""],
		["presenter", 1.75, "Mayor Chuanshan", "[stern nod]", "mayor_nod"],
		["greeting", 4.4, "Narrator's daughter", VOICE_LINES["daughter_mayor_conversation"][1], "question"],
		["presenter", 1.8, "Mayor Chuanshan", "[gestures toward the cave]", "mayor_direction"],
		["greeting", 2.1, "Narrator's daughter", VOICE_LINES["daughter_up_there"][1], "up_look"],
		["route", 3.3, "Narrator", VOICE_LINES["father_reasonable_walk"][1], ""],
		["greeting", 3.8, "Narrator's daughter", VOICE_LINES["daughter_not_walking"][1], "dad_deadpan"],
		["hero", 2.0, "", "", "reaction"],
		["greeting", 4.9, "Narrator's daughter", VOICE_LINES["daughter_mayor_cave"][1], "question"],
	],
	"cave_reveal": [
		["group", 3.0, "Narrator", VOICE_LINES["father_cave"][1], ""],
		["cave", 3.8, "", "", ""],
		["presenter", 2.3, "Queen Bee", "[soft, dismayed buzzing]", "reveal"],
		["daughter", 3.4, "Narrator's daughter", VOICE_LINES["daughter_cave_pots"][1], "question"],
		["hero", 1.9, "", "", "reaction"],
		["departure", 2.7, "Narrator's daughter", VOICE_LINES["daughter_catch_up"][1], "farewell"],
		["departure", 3.4, "", "", "departure"],
		["empty_spot", 1.5, "", "", ""],
		["hero", 3.5, "Narrator", VOICE_LINES["father_ending"][1], "ending_slump"],
		["cave", 1.8, "", "To be continued...", ""],
	],
}
var main
var precombat_pack:Array=[]
var precombat_played:=false
var precombat_preview_fx:Array=[]
var street_visual_boxes:Array[AABB]=[]
var private_env:Environment
var cave_drip:AudioStreamPlayer
var pot_traces:Node3D
var empty_departure_at:=Vector3.INF
var game
var chapter
var seat
var hero
# Genuine canonical Stiffles/Larry already present in the party. A second
# local controlled seat stays live; only an autonomous nearby buddy can
# borrow a reversible presentation hold.
var scene_companions: Array[Node3D] = []
var companion_leases := {}
var companion_shot_mode := -1
var party_framed_beats := {}
var party_shot_count := 0
var bear_montage:Control
var queen_illustration
var queen_illustration_unobscured:=true
var montage_cut_count:=0
var _montage_viewport_mode:=-1
var _montage_warming:=false
var companion_reaction_pending := false
var companion_reaction_count := 0
var presenter
var daughter
var beat := ""
var token := 0
var lease := ""
var start_at := Vector3.ZERO
var time := 0.0
var ready_elapsed := 0.0
var restage_mode := ""
var restage_count := 0
var daughter_stage_points: Array[Vector3] = []
var cooldown := 0.0
var shot := -1
var shot_time := 0.0
var shot_duration := 0.0
var scene_voice: Node
var camera: Camera3D
var camera_committed := false
var cave_lens_choice := -1
var cave_lens_height := 0
var cave_blocked_hero: WeakRef
var cave_blocked_at := Vector3.INF
var cave_move_cue: Label
var camera_retry_frames := 0
var original: Camera3D
var controller
var overlay: Control
var caption: Label
var hint: Label
var caption_speaker := ""
var caption_line := ""
var caption_layout_key: Array = []
var old_frozen := false
var old_cam_block := false
var old_listener
var old_listen_until
var own_listen := false
var own_fidget := ""
var neutral_skip := false
var queen_skip_hold := 0.0
var early_cave:Node3D
var early_cave_blocked_at:=Vector3.INF
var queen_cover:ColorRect
var queen_other_covers:Array[ColorRect]=[]
var queen_covered:=false
var pending := false
var failures := 0
var chosen_yaw := 0.0
var chosen_scale := 1.0
var alternate_reframes := 0
var view_side_sign := 1.0
var hero_head: Skeleton3D
var presenter_head: Skeleton3D
var hero_head_index := -1
var presenter_head_index := -1
var queen_expression: SkeletonModifier3D
var queen_portrait_fallback := false
var mayor_gesture:SkeletonModifier3D
var daughter_look: SkeletonModifier3D
var daughter_gesture: SkeletonModifier3D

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
	# Verify both identities before acquiring any story rig. Missing authentic
	# Mayor must not make the Queen resident at the title.
	for name_ in ["Queen Bee","Mayor Chuanshan"]:
		var candidate=main.folk.by_name.get(name_)
		if not is_instance_valid(candidate) or not candidate.has_method("authentic_visual_available") or not candidate.authentic_visual_available():return false
	for name_ in ["Queen Bee", "Mayor Chuanshan"]:
		var actor = main.folk.by_name.get(name_)
		if not is_instance_valid(actor) or not actor.get_script() or actor.get_script().resource_path != "res://scripts/npc.gd":
			return false
		if name_ == "Queen Bee" and (actor.role != "queenbee" or actor.char_name != name_):
			return false
		if name_ == "Mayor Chuanshan" and (actor.role != "mayor_chuanshan" or actor.char_name != name_ or actor.get_meta("owner_source_id", "") != "mayor_chuanshan"):
			return false
		actor.ensure_visual()
		if not is_instance_valid(actor.model) or not is_instance_valid(actor.anim) or not actor.anim.has_animation("idle"):return false
	return true

func _physics_process(dt: float) -> void:
	if not is_instance_valid(main):
		return
	if beat==EARLY_CAVE.BEAT and token>0:
		_tick_early_cave(dt)
		return
	if beat=="precombat" and token>0:
		_tick_precombat(dt)
		return
	if token == 0:
		if _montage_warming:_montage_warming=not BEAR_MONTAGE.retire()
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
		if hero.global_position.distance_to(start_at) > 1.6:
			_end(false)
		elif time > (18.0 if restage_count > 0 else 7.0):
			if beat == "cave_reveal":
				_mark_cave_geometry_blocked()
			_end(false)
		elif daughter.story_ready(lease) and (restage_mode != "walk" or daughter.story_arrived(lease)):
			ready_elapsed += dt
			if ready_elapsed >= (0.22 if beat in ["cave_reveal","meet_queen"] else 0.0):
				restage_mode = ""
				_start_camera()
		else:
			ready_elapsed = 0.0
		return
	var action := "p1_interact"
	if InputMap.has_action(action):
		if not Input.is_action_pressed(action):
			neutral_skip = true
		# The Queen arrives immediately after combat. A stray attack tap
		# must not silently skip the story. P1 can still deliberately skip
		# by holding the same mapped control, after its first release.
		if beat=="meet_queen":
			if _queen_skip_requested(Input.is_action_pressed(action),dt):
				_skip_current_scene();return
		elif neutral_skip and time > 0.9 and Input.is_action_just_pressed(action):
			_skip_current_scene();return
	shot_time += dt
	_tick_companion_reaction()
	var departing: bool = BEATS[beat][shot][4] == "departure"
	var advance := shot_time >= shot_duration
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
	var valid_lens:=false
	if is_instance_valid(bear_montage):
		bear_montage.present(montage_phase(),shot_time,shot_duration)
		if _montage_viewport_mode>=0:seat.vp.render_target_update_mode=_montage_viewport_mode if bear_montage.needs_world() else SubViewport.UPDATE_DISABLED
	else:
		valid_lens=_draw_camera()
	if is_instance_valid(overlay):
		_layout()
		if is_instance_valid(queen_illustration):
			queen_illustration.present(beat,BEATS[beat],shot,shot_time,shot_duration,valid_lens and camera_committed and overlay.visible,queen_illustration_unobscured)

func _queen_skip_requested(pressed:bool,dt:float)->bool:
	if not pressed or not neutral_skip or time<=.9:
		queen_skip_hold=0.;return false
	queen_skip_hold+=dt
	return queen_skip_hold>=1.0

func _process(_dt: float) -> void:
	if is_instance_valid(cave_move_cue) and (not is_instance_valid(main) or not main.is_playing() or main.menu_for(1) != null or main.player(1) == null):
		_clear_cave_move_cue()
	# Solo menu can pause physics; cleanup immediately without a physics query.
	if beat==EARLY_CAVE.BEAT and token>0:
		if get_tree().paused or not _early_cave_valid():_end_early_cave(false)
		return
	if beat=="precombat" and token>0:
		if get_tree().paused or not _precombat_valid():_end_precombat()
		return
	if token != 0 and not pending and (get_tree().paused or not _still_valid()):
		_end(false)

## This is presentation of an already-authenticated real opening pack.
## Enemy physics has not ticked; each actor remains buried, hitbox disabled.
## No new chapter claim is made and completion never awards/advances combat.
func begin_precombat(ambush, pack:Array, claim:int)->bool:
	if token!=0 or precombat_played or claim<=0 or pack.size()!=3 or not is_instance_valid(ambush):return false
	var p=main.player(1)
	if p==null or p.remote or not is_instance_valid(p.pet) or not is_instance_valid(p.cam) or p.pet.frozen or p.pet.puppet or main.menu_for(1)!=null:return false
	if p.vp.get_camera_3d()!=p.cam.cam:return false
	for enemy in pack:
		if not is_instance_valid(enemy) or enemy.controller!=ambush or enemy.emerge_left<=0. or enemy.collision_layer!=0:return false
	seat=p;hero=p.pet;controller=p.cam;original=p.cam.cam
	beat="precombat";token=claim;precombat_pack=pack.duplicate()
	start_at=hero.global_position;shot=0;shot_time=0.;shot_duration=1.2;time=0.
	_collect_companions()
	var h_info:=_find_head(hero)
	hero_head=h_info[0];hero_head_index=h_info[1]
	# Validate both real lens families before blocking host or guest.
	if not _precombat_lens(true,"ridge") or not _precombat_lens(true,"mounds") or not _precombat_lens(true,"hero"):
		precombat_pack.clear();scene_companions.clear();beat="";token=0;seat=null;hero=null;controller=null;original=null
		precombat_played=true
		return false
	precombat_played=true
	old_frozen=hero.frozen;old_cam_block=controller.menu_input_blocked
	hero.set_meta("opening_cinematic_token",token);hero.frozen=true
	controller.set_meta("opening_cinematic_token",token);controller.menu_input_blocked=true
	_hold_companions()
	for enemy in precombat_pack:
		enemy.set_physics_process(false)
		if is_instance_valid(enemy.puff):enemy.puff.emitting=false
		var fissure=enemy.get_node_or_null("OpeningStoneFissure")
		if is_instance_valid(fissure):fissure.set_process(false);fissure.hide()
	camera=Camera3D.new();camera.name="OpeningPrecombatCamera";camera.cull_mask=original.cull_mask
	camera.environment=original.environment;camera.attributes=original.attributes;camera.near=original.near;camera.far=original.far;camera.keep_aspect=original.keep_aspect
	seat.vp.add_child(camera)
	_build_overlay();scene_voice=SCENE_VOICE.new();add_child(scene_voice);scene_voice.setup(main)
	neutral_skip=false
	if not _precombat_lens(false,"ridge"):
		_end_precombat();return false
	camera.make_current();camera_committed=true
	return true

func _precombat_valid()->bool:
	if not is_instance_valid(main) or not main.is_playing() or main.guest or main.in_cutscene or main.menu_for(1)!=null:return false
	if main.player(1)!=seat or not is_instance_valid(hero) or not is_instance_valid(camera) or hero.fainted or hero.death_active or hero.global_position.distance_to(start_at)>1.6:return false
	for enemy in precombat_pack:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy.life<=0:return false
	return precombat_pack.size()==3 and hero.frozen and seat.vp.get_camera_3d()==camera

func _precombat_lens(probe:bool,kind:String)->bool:
	var h:Vector3=hero.global_position+Vector3.UP*clampf(hero.body_h*.68,.35,1.7)
	var head:=_head_point(hero_head,hero_head_index,h)
	var group:=Vector3.ZERO
	for enemy in precombat_pack:group+=enemy.global_position
	group/=float(precombat_pack.size())
	var axis:Vector3=(group-h).slide(Vector3.UP).normalized()
	if axis.length_squared()<.1:axis=Vector3.FORWARD
	var side:=Vector3(-axis.z,0,axis.x)
	var progress:=0. if probe else smoothstep(0.,shot_duration,shot_time)
	var targets:Array=[{"actor":hero,"point":head}]
	var points:Array[Vector3]=[head,hero.global_position+Vector3.UP*.14]
	var focus:=h;var offset:=axis*1.95+side*1.65+Vector3.UP*.16;var fov:=52.
	if kind!="hero":
		focus=h.lerp(group+Vector3.UP*.5,.47)
		offset=-axis*(6.5-.6*progress)+side*1.15+Vector3.UP*2.2
		for enemy in precombat_pack:points.append(enemy.global_position+Vector3.UP*.20)
		fov=65.
		if kind=="mounds":
			focus=group+Vector3.UP*.65
			targets=[];points=[]
			for enemy in precombat_pack:targets.append({"actor":null,"point":enemy.global_position+Vector3.UP*.20});points.append(enemy.global_position+Vector3.UP*.20)
			offset=-axis*4.5+side*1.0+Vector3.UP*1.8
	else:
		for row in _companion_points():
			targets.append({"actor":row.actor,"point":row.point});points.append(row.point);points.append(row.feet)
			focus+=row.point
		focus/=float(targets.size())
		if targets.size()>1:
			offset=axis*2.4+side*3.5+Vector3.UP*.30;fov=65.
	if probe or shot_time<=.05:chosen_yaw=0.;chosen_scale=1.
	var eye:=_safe_eye(focus,offset,focus,fov,targets,points,Vector3.ZERO)
	if not eye.is_finite() and targets.size()>1 and kind=="hero":
		focus=h;eye=_safe_eye(h,axis*1.95+side*1.65+Vector3.UP*.20,h,52.,[{"actor":hero,"point":head}],[head],Vector3.ZERO);fov=52.
	if not eye.is_finite():
		# The West Gate entrance may not permit the wide intended shot.
		# Seek a shorter longitudinal open-road shot without placing a
		# camera into eaves or changing either hero's actual position.
		var fallback_offset:=Vector3(3.8,1.5,0.)
		var fallback_points:Array[Vector3]=[head,hero.global_position+Vector3.UP*.14]
		var fallback_targets:Array=[{"actor":hero,"point":head}]
		focus=h
		fov=68.
		if kind=="mounds":
			focus=group+Vector3.UP*.42;fallback_points=points;fallback_targets=targets
			fallback_offset=Vector3(4.5,2.0,0.);fov=75.
		elif kind=="ridge":
			focus=h.lerp(group+Vector3.UP*.5,.35);fallback_points=points;fallback_targets=targets
			fallback_offset=Vector3(5.,2.6,0.);fov=79.
		eye=_safe_eye(focus,fallback_offset,focus,fov,fallback_targets,fallback_points,Vector3.ZERO)
	if not eye.is_finite():return false
	if not probe:
		camera.global_position=eye;camera.fov=fov;camera.look_at(focus)
	return true

func _tick_precombat(dt:float)->void:
	if not _precombat_valid():_end_precombat();return
	time+=dt
	if InputMap.has_action("p1_interact"):
		if not Input.is_action_pressed("p1_interact"):neutral_skip=true
		if neutral_skip and time>.9 and Input.is_action_just_pressed("p1_interact"):_end_precombat();return
	shot_time+=dt
	_tick_companion_reaction()
	if shot_time>=shot_duration:
		shot+=1;shot_time=0.
		if shot>=BEATS.precombat.size():_end_precombat();return
		var row:Array=BEATS.precombat[shot]
		caption_speaker=row[2];caption_line=row[3]
		shot_duration=maxf(float(row[1]),scene_voice.cue(row[2],row[3])+.25)
		if row[0]=="mounds":
			for enemy in precombat_pack:
				# Existing source powder burst, at genuine pack locations.
				if is_instance_valid(enemy.puff):enemy.puff.restart();enemy.puff.emitting=true
				var fissure=enemy.get_node_or_null("OpeningStoneFissure")
				if is_instance_valid(fissure):fissure.show();fissure.set_process(true)
		if row[4]=="reaction":
			_precombat_reaction(hero)
			companion_reaction_pending=not companion_leases.is_empty()
	if not _precombat_lens(false,BEATS.precombat[shot][0]):
		_end_precombat();return
	_layout()

func _precombat_reaction(p)->void:
	if not is_instance_valid(p.anim):return
	var choices:Array=["startled","sniff"] if p.who=="larry" else ["yawn","sniff"]
	for clip in choices:
		if p.anim.has_animation(clip):
			p.fidget=clip;p.fidget_t=minf(1.8,p.anim.get_animation(clip).length)
			if p==hero:own_fidget=clip
			break
	if p.has_method("play_sound"):p.play_sound("hey" if p.who=="larry" else "tap",.95)

func _end_precombat()->void:
	if beat!="precombat":return
	for enemy in precombat_pack:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.set_physics_process(true)
			if is_instance_valid(enemy.puff):enemy.puff.restart();enemy.puff.emitting=true
			var fissure=enemy.get_node_or_null("OpeningStoneFissure")
			if not is_instance_valid(fissure):load("res://scripts/opening_ambush_fissure.gd").install(enemy,enemy.emerge_duration)
			else:fissure.show();fissure.set_process(true)
	precombat_pack.clear()
	_restore()
	token=0;beat="";pending=false;camera_committed=false;seat=null;hero=null;presenter=null;daughter=null;cooldown=.6

func _begin_early_cave()->bool:
	var pl=main.player(1)
	if pl==null or not is_instance_valid(pl.pet) or not is_instance_valid(pl.cam) or not is_instance_valid(pl.vp) or pl.vp.get_camera_3d()!=pl.cam.cam or main.menu_for(1)!=null or not pl.pet.forced.is_empty():return false
	if early_cave_blocked_at.is_finite() and pl.pet.global_position.distance_to(early_cave_blocked_at)<.8:return false
	var visual=EARLY_CAVE.new()
	add_child(visual)
	var cave=main.level.valley.cave_chamber
	if not visual.survey(cave,pl.pet,cave.hall.get_node("WaxThrone")) or not visual.mount():
		visual.queue_free();early_cave_blocked_at=pl.pet.global_position;return false
	var claimed:int=chapter.begin_early_cave(main,game,self)
	if claimed<=0:visual.queue_free();return false
	early_cave=visual;token=claimed;beat=EARLY_CAVE.BEAT
	seat=pl;hero=pl.pet;controller=pl.cam;original=pl.vp.get_camera_3d()
	start_at=hero.global_position;old_frozen=hero.frozen;old_cam_block=controller.menu_input_blocked
	hero.frozen=true;hero.set_meta("opening_cinematic_token",token)
	controller.menu_input_blocked=true;controller.set_meta("opening_cinematic_token",token)
	_collect_companions();_hold_companions()
	camera=Camera3D.new();camera.name="OpeningEarlyCaveCamera";camera.cull_mask=original.cull_mask|EARLY_CAVE.MASK
	camera.environment=original.environment;camera.attributes=original.attributes;camera.near=original.near;camera.far=original.far;camera.keep_aspect=original.keep_aspect
	seat.vp.add_child(camera);camera.global_transform=visual.pose_at(0.);camera.fov=visual.fov_at(0.);camera.make_current();camera_committed=true
	_build_overlay();hint.text=""
	time=0.;shot=0;shot_time=0.;shot_duration=visual.finish;neutral_skip=false
	# No human animal dialogue or ambient narrator. Existing real chamber
	# ambience plays; a species call is scoped to the private cinematic lane.
	scene_voice=SCENE_VOICE.new();add_child(scene_voice);scene_voice.setup(main)
	var q=main.folk.by_name.get("Queen Bee")
	if is_instance_valid(q) and q.voice:scene_voice.cue_nonverbal(q.voice,1.)
	caption_speaker="Queen Bee";caption_line="[alarm buzz]";_layout()
	return true

func _early_cave_valid()->bool:
	return is_instance_valid(early_cave) and is_instance_valid(hero) and is_instance_valid(seat) and main.is_playing() and not main.guest and not main.in_cutscene and main.menu_for(1)==null and main.player(1)==seat and seat.pet==hero and not hero.fainted and not hero.death_active and not _transporting(hero) and hero.frozen and hero.global_position.distance_to(start_at)<1.6 and chapter==game.opening_chapter and chapter.scene_claimed(EARLY_CAVE.BEAT) and is_instance_valid(camera) and seat.vp.get_camera_3d()==camera

func _tick_early_cave(dt:float)->void:
	if pending:return
	if not _early_cave_valid():_end_early_cave(false);return
	time+=dt;shot_time=time
	early_cave.sample(time)
	camera.global_transform=early_cave.pose_at(time);camera.fov=early_cave.fov_at(time)
	if time>1.2 and not caption_line.is_empty():
		caption_speaker="";caption_line="";shot=1;_layout()
	if time>=early_cave.finish:_end_early_cave(true)

func _end_early_cave(completed:bool)->void:
	if token==0 or pending:return
	pending=true
	var old_token:=token
	if is_instance_valid(early_cave):early_cave.hide();early_cave.queue_free()
	early_cave=null
	_restore()
	if completed and chapter.complete_early_cave(main,game,self,old_token):early_cave_blocked_at=Vector3.INF
	else:
		chapter.abort(main,old_token);early_cave_blocked_at=start_at
	token=0;beat="";pending=false;camera_committed=false;seat=null;hero=null;presenter=null;daughter=null;cooldown=1.5

func _try_begin() -> void:
	if not main.is_playing() or main.in_cutscene or main.guest or (main.net != null and main.net.mode not in [0,1]):
		return
	chapter = game.opening_chapter
	if chapter == null:
		return
	var stage: String = chapter.stage()
	if chapter.has_method("early_cave_eligible") and chapter.early_cave_eligible(main,game):
		if _begin_early_cave():return
	if not BEATS.has(stage):
		return
	var cast = main.get_node_or_null("OpeningStoryCast")
	if not is_instance_valid(cast):
		return
	var p = main.player(1)
	if p == null or not is_instance_valid(p.pet) or not is_instance_valid(p.cam) or p.remote:
		return
	if main.menu_for(1) != null or p.pet.frozen or not p.pet.forced.is_empty():
		return
	if stage=="meet_queen":
		if not cast.stage_queen_handoff(p.pet,p.cam.cam):return
	if not cast.ready_for_scene(stage):return
	# If a geometry preflight failed, leave control available. A genuine
	# step to another position, or another hero, enables a fresh attempt.
	if stage == "cave_reveal" and cave_blocked_hero != null and cave_blocked_hero.get_ref() == p.pet and p.pet.global_position.distance_to(cave_blocked_at) < 0.55:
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
	_clear_cave_move_cue()
	token = claimed
	beat = stage
	if beat=="meet_queen":
		BEAR_MONTAGE.warm()
		_montage_warming=true
	seat = p
	hero = p.pet
	presenter = actor
	daughter = d
	lease = "%s:%s" % [beat, token]
	start_at = hero.global_position
	if beat=="meet_queen":
		# Cut on victory, not after another trip through the district.
		# No gameplay-visible relocation: Queen was hidden throughout the fight.
		queen_cover=ColorRect.new();queen_cover.color=Color(0.04,0.035,0.03,1.0)
		queen_cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;queen_cover.z_index=100
		seat.view.add_child(queen_cover);queen_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		queen_covered=true
		for nearby in main.players:
			if nearby==seat or nearby.remote or nearby.leaving or not is_instance_valid(nearby.pet) or not is_instance_valid(nearby.view) or nearby.pet.global_position.distance_to(hero.global_position)>7.5:continue
			var cover:=ColorRect.new();cover.color=queen_cover.color;cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;cover.z_index=100
			nearby.view.add_child(cover);cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);queen_other_covers.append(cover)
		old_frozen=hero.frozen;old_cam_block=seat.cam.menu_input_blocked
		controller=seat.cam;hero.set_meta("opening_cinematic_token",token);hero.frozen=true
		controller.set_meta("opening_cinematic_token",token);controller.menu_input_blocked=true
		cast.reveal_queen_handoff()
	time = 0.0
	ready_elapsed = 0.0
	restage_mode = ""
	restage_count = 0
	daughter_stage_points.clear()
	var path: Vector3 = hero.global_position - presenter.global_position
	path.y = 0.0
	if path.length() < 0.2:
		path = Vector3.FORWARD
	path = path.normalized()
	var side := Vector3(-path.z, 0, path.x)
	var offsets := [side*2.5, -side*2.5, side*2.6+path, -side*2.6+path, path*3.0, -path*2.7, (path+side).normalized()*2.3, (path-side).normalized()*2.3, (-path+side).normalized()*2.6, (-path-side).normalized()*2.6]
	if beat == "cave_reveal":
		# Keep the mouthpiece off the hall sightline where actual terrain
		# and resident spacing permit. Existing true story lease still
		# validates floor/actors and controls all appearance/movement.
		var hall := CAVE_HALL_LOOK-start_at
		hall.y = 0.0
		hall = hall.normalized()
		var flank := Vector3(-hall.z,0,hall.x)
		offsets = [flank*3.0-hall*0.4,-flank*3.0-hall*0.4,flank*3.0+hall*0.65,-flank*3.0+hall*0.65]+offsets
	for offset in offsets:
		var at: Vector3 = start_at + offset
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP*2.0, at - Vector3.UP*3.0, 1)
		var hit: Dictionary = hero.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y > 0.7 and absf(hit.position.y-start_at.y)<1.2:
			daughter_stage_points.append(hit.position+Vector3.UP*0.03)
	for point in daughter_stage_points:
		if (daughter.story_claim(lease,point,true) if beat=="meet_queen" else daughter.story_claim(lease,point)):
			return
	_end(false)

func _still_valid() -> bool:
	if not is_instance_valid(main) or not main.is_playing() or main.guest or main.in_cutscene or (main.net != null and main.net.mode not in [0,1]):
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
	if is_instance_valid(camera):
		if not hero.frozen or seat.vp.get_camera_3d() not in [original,camera]:
			return false
		if camera_committed and seat.vp.get_camera_3d() != camera:
			return false
	var expected := "Mayor Chuanshan" if beat == "meet_mayor" else "Queen Bee"
	return main.folk.by_name.get(expected) == presenter

func _transporting(p) -> bool:
	return p.bubble_visit or p.has_meta("passing") or p.has_meta("dolphin_ride") or p.has_meta("jade_cart_ride") or p.has_meta("jade_incline_ride")

func _available_companion(p:Node3D,owned:=false)->bool:
	if not is_instance_valid(p) or p==hero or not p.get_script() or p.get_script().resource_path!="res://scripts/pet.gd" or not p.is_visible_in_tree():return false
	if not p.who in ["stiffles","larry"] or p.roster_dormant or p.puppet or p.fainted or p.death_active or p.dozing or _transporting(p):return false
	if p.global_position.distance_to(hero.global_position)>5.4 or absf(p.global_position.y-hero.global_position.y)>1.45:return false
	return p.is_on_floor() and (not p.frozen or (owned and p.get_meta("opening_companion_token",0)==token))

func _collect_companions()->void:
	scene_companions.clear()
	for property in ["stiffles","larry"]:
		if not property in main:continue
		var p=main.get(property)
		if is_instance_valid(p) and _available_companion(p):
			scene_companions.append(p)

func _hold_companions()->void:
	for p in scene_companions:
		if not _available_companion(p) or p.controlled or not p.forced.is_empty():continue
		companion_leases[p]={"frozen":p.frozen,"fidget":""}
		p.set_meta("opening_companion_token",token)
		p.frozen=true

func _release_companions()->void:
	for p in companion_leases:
		if not is_instance_valid(p) or p.get_meta("opening_companion_token",0)!=token:continue
		p.remove_meta("opening_companion_token")
		if not p.fainted and not p.death_active and not _transporting(p) and not p.dozing and not p.roster_dormant:
			p.frozen=bool(companion_leases[p].frozen)
		var clip:String=companion_leases[p].fidget
		if not clip.is_empty() and p.fidget==clip:
			p.fidget="";p.fidget_t=0.
	companion_leases.clear()
	scene_companions.clear()

func _companion_points()->Array:
	var result:Array=[]
	for p in scene_companions:
		if not _available_companion(p,true):continue
		var fallback:Vector3=p.global_position+Vector3.UP*clampf(p.body_h*.68,.35,1.7)
		var head:=_find_head(p)
		result.append({"actor":p,"point":_head_point(head[0],head[1],fallback),"feet":p.global_position+Vector3.UP*.12})
	return result

func _start_camera() -> void:
	_collect_companions()
	controller = seat.cam
	original = seat.vp.get_camera_3d()
	if not is_instance_valid(original) or original != seat.cam.cam or not is_instance_valid(daughter.body):
		_end(false)
		return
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
	# Preflight every distinct actual lens before seizing P1. Source bodies
	# are settled, daughter is fully visible and no camera/pose is changed.
	# Dynamic obstruction during acting still goes through the same guard.
	if beat in ["cave_reveal","meet_queen"]:
		cave_lens_choice = -1
		cave_lens_height = 0
		var required_lenses:=["group","cave","hero","daughter","presenter","departure"] if beat=="cave_reveal" else ["canopy","presenter","daughter","greeting","hero"]
		for kind in required_lenses:
			chosen_yaw = 0.0
			chosen_scale = 1.0
			if not _draw_camera(kind):
				if _restage_cave_daughter():
					return
				if beat=="cave_reveal":_mark_cave_geometry_blocked()
				_end(false)
				return
	if not queen_covered:
		old_frozen = hero.frozen
		old_cam_block = seat.cam.menu_input_blocked
	hero.set_meta("opening_cinematic_token", token)
	hero.frozen = true
	_hold_companions()
	controller.set_meta("opening_cinematic_token", token)
	controller.menu_input_blocked = true
	var d_info := _find_head(daughter.body)
	if is_instance_valid(d_info[0]) and "model" in daughter and is_instance_valid(daughter.model):
		daughter_look = DAUGHTER_LOOK.new()
		daughter_look.actor_model = daughter.model
		daughter_look.name = "OpeningDaughterCameraGlance"
		d_info[0].add_child(daughter_look)
		daughter_gesture=DAUGHTER_GESTURE.new()
		daughter_gesture.model=daughter.model
		daughter_gesture.name="OpeningDaughterGesture"
		d_info[0].add_child(daughter_gesture)
	if beat=="meet_mayor" and is_instance_valid(presenter_head) and presenter_head.find_bone("head")>=0:
		mayor_gesture=MAYOR_GESTURE.new()
		mayor_gesture.name="OpeningMayorNonverbalGesture"
		presenter_head.add_child(mayor_gesture)
	if beat != "meet_mayor" and is_instance_valid(presenter_head) and presenter_head.find_bone("QueenJaw") >= 0:
		queen_expression = QUEEN_EXPRESSION.new()
		queen_expression.name = "OpeningQueenSilentExpression"
		presenter_head.add_child(queen_expression)
	old_listener = presenter.listening_to
	old_listen_until = presenter.extra.get("listen_until", null)
	own_listen = beat != "cave_reveal" and not is_instance_valid(old_listener)
	if own_listen:
		presenter.listening_to = hero
		presenter.extra["listen_until"] = presenter.clock + 60.0
	camera = Camera3D.new()
	camera_committed = false
	camera.name = "OpeningSeat1Camera"
	camera.cull_mask = original.cull_mask
	camera.environment = original.environment
	camera.attributes = original.attributes
	camera.near = original.near
	camera.far = original.far
	camera.keep_aspect = original.keep_aspect
	seat.vp.add_child(camera)
	_build_overlay()
	scene_voice = SCENE_VOICE.new()
	scene_voice.name = "OpeningSceneVoice"
	add_child(scene_voice)
	scene_voice.setup(main)
	time = 0.0
	neutral_skip = false
	queen_skip_hold=0.
	shot = -1
	failures = 0
	_next_shot()
	if camera != null:
		_draw_camera()
	if camera_committed:_clear_queen_covers()

## Two harmless traces of missing pots in actual safe floor beside Queen.
## Not loot, physics, objective markers or active gameplay. No trace if
## footing or native actor clearance cannot be verified.
func _make_pot_traces()->void:
	if beat!="meet_queen" or not is_instance_valid(presenter) or is_instance_valid(pot_traces):return
	var path:Vector3=(hero.global_position-presenter.global_position).slide(Vector3.UP).normalized()
	var side:=Vector3(-path.z,0,path.x)
	var layer:int=load("res://scripts/props/lantern_air.gd").private_layer("p1_")
	pot_traces=Node3D.new();pot_traces.name="OpeningMissingPotTraces";main.add_child(pot_traces)
	var space:PhysicsDirectSpaceState3D=hero.get_world_3d().direct_space_state
	var points:Array[Vector3]=[]
	for v in [side*.95-path*.65,side*1.45-path*.65,-side*.95-path*.55,-side*1.45-path*.55]:
		var at:Vector3=presenter.global_position+v
		var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*2.0,1))
		if hit.is_empty() or hit.normal.y<.91:continue
		if hit.position.distance_to(hero.global_position)<1.1:continue
		if points.any(func(point):return point.distance_to(hit.position)<.55):continue
		var occupied:=false
		for actor in _visible_actor_bounds(hit.position):
			if _actor_box(actor).grow(.15).has_point(hit.position+Vector3.UP*.12):occupied=true;break
		if occupied:continue
		points.append(hit.position)
		var ring:=MeshInstance3D.new();var mesh:=TorusMesh.new();mesh.inner_radius=.19;mesh.outer_radius=.205;mesh.rings=24;mesh.ring_segments=8
		ring.mesh=mesh;ring.layers=layer;ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.40,.27,.08,.62);mat.roughness=.86;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override=mat;ring.scale.y=.22;pot_traces.add_child(ring);ring.global_position=hit.position+Vector3.UP*.035
		if points.size()>=2:break

func _next_shot() -> void:
	companion_reaction_pending=false
	shot += 1
	shot_time = 0.0
	camera_retry_frames = 0
	queen_portrait_fallback = false
	if shot >= BEATS[beat].size():
		_end(true)
		return
	var row: Array = BEATS[beat][shot]
	# These two dialogue handoffs stay in the same composition. Preserve
	# the validated angle and the two-hero framing across the line break.
	if beat != "meet_queen" or row[4] not in ["intro", "hero_aside"]:
		chosen_yaw = 0.0
		chosen_scale = 1.0
		companion_shot_mode = -1
	if beat=="meet_queen" and row[4]=="plea":_make_pot_traces()
	var speaker: String = row[2]
	var line: String = row[3]
	if row[4]=="hero_aside":
		var present_who:Array=[hero.who]
		for p in scene_companions:present_who.append(p.who)
		if not ("stiffles" in present_who and "larry" in present_who):line=VOICE_LINES["father_hero_fallback"][1]
	if speaker == "Narrator's daughter" and row[4] == "reply":
		line = _daughter_line(line)
	# Actual clip length determines minimum readable shot duration.
	# Missing/muted recordings still preserve subtitles and authored pacing.
	shot_duration = float(row[1])
	var voice_seconds := 0.0
	if is_instance_valid(scene_voice):
		voice_seconds = scene_voice.cue_nonverbal(presenter.voice,1.0) if speaker=="Queen Bee" and is_instance_valid(presenter) and "voice" in presenter else scene_voice.cue(speaker, line)
		if voice_seconds > 0.0:
			shot_duration = maxf(shot_duration, voice_seconds + 0.25)
		elif not scene_voice.last_key.is_empty():
			# Retain readable pacing even if an exported build is missing a
			# recording; never force an unrecorded substitute voice.
			shot_duration = maxf(shot_duration, 0.8 + float(line.length())/18.0)
	if row[0]=="bear_montage":
		_show_bear_montage(String(row[4]))
	else:
		_hide_bear_montage()
	if beat=="cave_reveal" and row[0]=="cave" and speaker=="" and line=="":
		# Original genuine game drip, one subdued cue in the silent reveal.
		if not is_instance_valid(cave_drip):
			cave_drip=AudioStreamPlayer.new();cave_drip.bus="SFX";cave_drip.volume_db=-18.;add_child(cave_drip)
		cave_drip.stream=load("res://assets/sfx/drip_2.ogg");cave_drip.play()
	if is_instance_valid(daughter_gesture):daughter_gesture.clear()
	caption_speaker = speaker
	caption_line = line
	_layout()
	if speaker == "Narrator's daughter":
		if is_instance_valid(queen_expression):
			queen_expression.cue("", shot_duration, "concern" if row[4] == "concern" else "listen")
			if row[4] == "concern":
				queen_expression.listener_target = daughter.body
		if daughter.has_method("story_expression"):
			var expression := "smile" if row[4] == "intro" or beat == "cave_reveal" else "quip"
			daughter.story_expression(lease, expression, 0.75, minf(2.4, float(row[1])))
		# Give her a distinct greeting, then keep the later translation
		# reaction separate rather than saluting on every daughter line.
		if row[4] == "dad_wave":
			daughter.story_play(lease, "salute")
		elif is_instance_valid(daughter_gesture) and row[4] not in ["dad_deadpan","concern"]:
			var gesture := "cave" if beat == "cave_reveal" else "encourage"
			if beat == "meet_queen" and row[4] == "intro":gesture = "translate"
			daughter_gesture.cue(gesture,shot_duration)
		daughter.story_say(line, false)
	elif speaker == "Narrator":
		# Recorded father aside; do not move the Queen's mouth on his line.
		if daughter.has_method("story_expression"):
			daughter.story_expression(lease,"smile",0.42,2.1)
	elif not speaker.is_empty():
		# The original bee recordings are insect calls, not human dialogue.
		# Normal Mayor has no verified armadillo call yet: subtitles only,
		# never substitute a ram/human voice.
		if is_instance_valid(queen_expression):
			queen_expression.cue(line, shot_duration, String(row[4]), voice_seconds)
		elif is_instance_valid(mayor_gesture):
			mayor_gesture.cue(String(row[4]),shot_duration)
		elif speaker=="Queen Bee" and presenter.has_method("_face_speaking"):
			presenter._face_speaking(line)
	if row[4] == "giggle" and daughter.has_method("story_giggle"):
		daughter.story_giggle(lease)
	if row[4]=="departure":empty_departure_at=daughter.body.global_position
	if row[4] == "departure" and not daughter.story_depart(lease):
		_end(false)
		return
	if row[4] in ["reaction","ending_slump","hero_aside"] and hero.anim:
		if is_instance_valid(queen_expression):queen_expression.cue("",shot_duration,"listen")
		var choices := []
		if hero.who == "stiffles":
			choices = ["yawn", "sniff"] if beat == "meet_queen" or row[4]=="ending_slump" else ["shake", "sniff"] if beat == "meet_mayor" else ["sniff", "startled"]
		elif hero.who == "larry":
			choices = ["startled", "sniff", "shake"] if beat == "meet_queen" else ["startled", "shake"] if beat == "meet_mayor" else ["yawn", "sniff"]
		if beat == "meet_queen" and row[4] == "hero_aside":
			# Give the volunteer a beat to take it in, without replaying
			# the same yawn or startle on the first word of narration.
			choices = []
		for clip in choices:
			if hero.anim.has_animation(clip):
				hero.fidget = clip
				hero.fidget_t = minf(2.0, hero.anim.get_animation(clip).length)
				own_fidget = clip
				break
		# Silent heroes answer with their authentic animal sounds/reactions.
		if hero.has_method("play_sound") and row[4]=="reaction":hero.play_sound("hey" if hero.who=="larry" else "tap",.95)
		# Give the spoken/nonverbal reaction its own beat: Larry answers
		# the goat rather than competing with him in the same audio frame.
		companion_reaction_pending=not companion_leases.is_empty() and row[4]=="reaction"
		if row[4] == "ending_slump":
			for p in companion_leases:
				if p.who=="stiffles" and is_instance_valid(p.anim) and p.anim.has_animation("yawn"):
					p.fidget="yawn";p.fidget_t=minf(2.,p.anim.get_animation("yawn").length);companion_leases[p].fidget="yawn"

func _tick_companion_reaction()->void:
	if not companion_reaction_pending or shot_time<.40:return
	companion_reaction_pending=false
	for p in companion_leases:
		if not _available_companion(p,true) or p.controlled:continue
		var options:Array=["sniff","shake"] if p.who=="larry" else ["yawn","sniff"]
		if beat=="meet_mayor":options=["startled","shake"] if p.who=="larry" else ["shake","sniff"]
		if is_instance_valid(p.anim):
			for clip in options:
				if p.anim.has_animation(clip):
					p.fidget=clip;p.fidget_t=minf(1.35,p.anim.get_animation(clip).length)
					companion_leases[p].fidget=clip
					break
		# The genuine llama has a spit/snort burst in its surprise bank,
		# not a 'happy' recording. Never substitute another species.
		p.play_sound("hey" if p.who=="larry" else "happy",.94)
		companion_reaction_count+=1

func _daughter_line(fallback: String) -> String:
	if beat == "meet_queen":
		if hero.who == "stiffles":
			return VOICE_LINES["daughter_queen_reply_stiffles"][1]
		if hero.who == "larry":
			return VOICE_LINES["daughter_queen_reply_larry"][1]
	elif beat == "meet_mayor":
		if hero.who == "stiffles":
			return VOICE_LINES["daughter_mayor_stiffles"][1]
		if hero.who == "larry":
			return VOICE_LINES["daughter_mayor_larry"][1]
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

func _draw_camera(probe_kind: String = "") -> bool:
	var probing := not probe_kind.is_empty()
	var kind: String = probe_kind if probing else BEATS[beat][shot][0]
	if kind=="bear_montage":
		if is_instance_valid(bear_montage):return true
		kind="pair"
	# A failed exhaustive lens search is expensive. Recheck at most every
	# six physics frames while retaining the prior valid camera, then
	# restore control within the same ~.4s failure window.
	if not probing and camera_retry_frames > 0:
		camera_retry_frames -= 1
		return false
	if not probing and is_instance_valid(controller) and controller.get_meta("opening_cinematic_token", 0) == token:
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
	var phase := 0.0 if probing else smoothstep(0.0, shot_duration, shot_time)
	if not probing and beat == "meet_queen":
		match BEATS[beat][shot][4]:
			"dad_wave": phase *= .30
			"intro": phase = .30 + .70 * phase
			"reaction": phase *= .65
			"hero_aside": phase = .65 + .35 * phase
	var focus := (h+a)*0.5
	var pivot := focus
	var aspect := float(seat.vp.size.x) / maxf(1.0, float(seat.vp.size.y))
	var fov := 57.0 if aspect > 1.0 else 65.0
	var pair_room := h.distance_to(a)*0.65 / maxf(0.3, tan(deg_to_rad(fov*0.5))*aspect)
	var offset := side*(maxf(4.0, pair_room)-phase*0.28) + axis*0.12 + Vector3.UP*0.5
	var look: Vector3 = presenter.global_position - hero.global_position
	if kind in ["daughter", "greeting", "departure"]:
		look = daughter.body.global_position - hero.global_position
	elif beat == "cave_reveal" and kind in ["cave", "hero", "presenter"]:
		look = CAVE_HALL_LOOK - hero.global_position
	look.y = 0.0
	if not probing and look.length() > 0.25:
		hero.facing = (CAVE_HALL_LOOK-hero.global_position).slide(Vector3.UP).normalized() if hero.who=="stiffles" and BEATS[beat][shot][4]=="hero_aside" and phase<.65 else look.normalized()
		for p in companion_leases:
			if not _available_companion(p,true) or p.controlled:continue
			var to:Vector3=(hero.global_position+look)-p.global_position
			to.y=0.
			if to.length()>.25:p.facing=to.normalized()
	if not probing and (own_listen or beat == "cave_reveal"):
		var toward: Vector3 = (CAVE_HALL_LOOK if beat == "cave_reveal" and kind == "cave" else hero.global_position) - presenter.global_position
		if Vector2(toward.x,toward.z).length_squared() > 0.15:
			presenter.facing = lerp_angle(presenter.facing, atan2(toward.x, toward.z), 0.08)
	var target_checks := [{"actor":hero,"point":h_face},{"actor":presenter,"point":a_face}]
	var frame_points: Array[Vector3] = [h_face,a_face,hero.global_position+Vector3.UP*0.15]
	var front := Vector3.ZERO
	match kind:
		"canopy":
			# Real canopy / buildings, no invented terrain. High initial
			# composition tilts down toward the actual group.
			focus=(h+a)*.5+Vector3.UP*(1.3*(1.-phase))
			pivot=(h+a)*.5
			offset=side*(maxf(4.7,pair_room)-phase*.5)+axis*.18+Vector3.UP*(2.5-.8*phase)
			fov=63.
		"route":
			var uphill:Vector3=CAVE_HALL_LOOK-h
			uphill.y=0.
			uphill=uphill.normalized()
			focus=h+uphill*7.+Vector3.UP*(.8+phase*2.1)
			pivot=h
			offset=-uphill*3.+side*2.25+Vector3.UP*1.3
			target_checks=[];frame_points=[focus];fov=64.
		"empty_spot":
			focus=empty_departure_at+Vector3.UP*.75 if empty_departure_at.is_finite() else h
			pivot=h
			offset=side*(3.8+phase*.5)+axis*.3+Vector3.UP*.65
			target_checks=[];frame_points=[focus,h_face];fov=60.
		"group":
			var support_name := "Queen Bee" if beat == "meet_mayor" else "Mayor Chuanshan"
			var support = main.folk.by_name.get(support_name)
			if is_instance_valid(support):
				var support_at: Vector3 = support.global_position + Vector3.UP*clampf(support.height*0.62,0.22,2.2)
				target_checks.append({"actor":support,"point":support_at})
				target_checks.append({"actor":daughter.body,"point":d})
				frame_points.append(support_at)
				frame_points.append(d)
				var daughter_center: Vector3 = daughter.body.global_position+Vector3.UP*0.95
				focus = (h+a+support_at+daughter_center)/4.0
				pivot = focus
				var span := maxf(maxf(h.distance_to(focus),a.distance_to(focus)),maxf(support_at.distance_to(focus),daughter_center.distance_to(focus)))
				var view_room := span*1.15/maxf(0.3,tan(deg_to_rad(fov*0.5))*minf(1.0,aspect))
				offset = side*(maxf(3.8,view_room)-phase*0.20)+axis*0.38+Vector3.UP*0.65
		"presenter":
			target_checks = [{"actor":presenter,"point":a_face}]
			frame_points = [a_face]
			front = axis
			focus = a_face.lerp(a, 0.28)
			pivot = focus
			if presenter.height < 0.7:
				offset = axis*1.05 + side*(1.05-phase*0.10) + Vector3.UP*0.12
				fov = 37.0
			else:
				offset = axis*1.8 + side*(1.8-phase*0.18) + Vector3.UP*0.22
				fov = 51.0
		"hero":
			target_checks = [{"actor":hero,"point":h_face}]
			frame_points = [h_face]
			front = -axis
			focus = h_face.lerp(h, 0.20)
			pivot = focus
			offset = -axis*1.7 + side*(1.55-phase*0.18) + Vector3.UP*0.32
			fov = 49.0
		"daughter", "greeting", "departure":
			# Daughter really faces P1, not the presenter. Build this shot from
			# her own eyeline so the camera sees her face rather than backpack.
			var d_axis: Vector3 = hero.global_position - daughter.body.global_position
			d_axis.y = 0.0
			d_axis = d_axis.normalized() if d_axis.length() > 0.2 else axis
			var d_side := Vector3(-d_axis.z,0,d_axis.x)
			target_checks = [{"actor":daughter.body,"point":d}]
			frame_points = [d]
			front = d_axis
			if kind == "departure":
				# Show the entire silhouette, boots and genuine ink pool before
				# cutting; close portrait would crop the departure effect.
				frame_points.append(daughter.body.global_position+Vector3.UP*0.12)
				focus = daughter.body.global_position + Vector3.UP*0.88
				pivot = focus
				offset = d_axis*2.2+d_side*(2.5-phase*0.15)+Vector3.UP*0.75
				fov = 55.0
			elif kind == "greeting":
				# A medium greeting shot includes the real raised saluting arm,
				# unlike the father's tighter portrait. Keep her own eyeline.
				frame_points.append(daughter.body.global_position+Vector3.UP*0.65)
				focus = d-Vector3.UP*0.34
				pivot = focus
				offset = d_axis*2.25+d_side*(1.85-phase*0.18)+Vector3.UP*0.22
				fov = 51.0
			else:
				focus = d-Vector3.UP*0.12
				pivot = focus
				offset = d_axis*1.72+d_side*(1.48-phase*0.14)+Vector3.UP*0.15
				fov = 45.0
		"cave":
			target_checks = [{"actor":null,"point":CAVE_HALL_LOOK}]
			frame_points = [CAVE_HALL_LOOK]
			focus = CAVE_HALL_LOOK
			pivot = h
			var from_hall := h - focus
			from_hall.y = 0.0
			from_hall = from_hall.normalized()
			var cross := Vector3(-from_hall.z,0,from_hall.x)
			offset = from_hall*(2.0-phase*0.35) + cross*(1.75+phase*0.42) + Vector3.UP*1.2
			fov = 68.0
	if beat == "cave_reveal" and kind == "hero":
		var hall_dir := CAVE_HALL_LOOK - h
		hall_dir.y = 0.0
		hall_dir = hall_dir.normalized()
		offset = hall_dir*1.75 + Vector3(-hall_dir.z,0,hall_dir.x)*1.45 + Vector3.UP*0.35
		front = hall_dir
	# Prefer a genuine two-hero composition when both canonical bodies
	# are physically near. Neither a player nor the camera is moved to
	# fake their presence; preserve the original safe shot as fallback.
	var eye:=Vector3.INF
	if kind == "presenter" and beat == "meet_queen" and presenter.height < .7 and not queen_portrait_fallback:
		# Hold the lens on the hover line while her head acts independently.
		# Preserve space above the crown and below the eyes for the captions.
		var cue: String = "" if probing else BEATS[beat][shot][4]
		var centre := a + (axis * .13 - Vector3.UP * .086) * float(presenter.height)
		var dolly := axis * 1.12 + side * (.96 - .12 * phase) + Vector3.UP * .09
		var portrait_fov := 29.0
		if cue == "concern":
			# Push in on her answer, leaving looking room towards the daughter.
			centre -= side * float(presenter.height) * .15
			dolly = axis * (1.40 - .10 * phase) + side * .44 + Vector3.UP * .13
			portrait_fov = 20.5
		elif cue == "resolve":
			dolly = axis * 1.22 + side * (.77 + .14 * phase) - Vector3.UP * .02
			portrait_fov = 25.0
		if original.keep_aspect == Camera3D.KEEP_WIDTH and aspect > 1.0:
			portrait_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(portrait_fov * .5)) * aspect))
		var extent: Array[Vector3] = [a_face, presenter.global_position + Vector3.UP * presenter.height, a - Vector3.UP * .13]
		eye = _safe_eye(centre, dolly, centre, portrait_fov, target_checks, extent, front)
		if eye.is_finite():
			focus = centre
			fov = portrait_fov
		elif not probing:
			# Keep the original safe portrait for the remainder of the shot.
			queen_portrait_fallback = true
	var companions:=_companion_points() if kind in ["pair","group","hero"] else []
	if not companions.is_empty() and (probing or companion_shot_mode!=0):
		var party_checks:=target_checks.duplicate()
		var party_points:Array[Vector3]=frame_points.duplicate()
		var party_focus:=focus
		for row in companions:
			party_checks.append({"actor":row.actor,"point":row.point})
			party_points.append(row.point);party_points.append(row.feet)
			party_focus+=row.point.lerp(row.feet,.32)
		party_focus/=float(companions.size()+1)
		var party_fov:=maxf(fov,60. if aspect>1. else 68.)
		var span:=0.0
		for point in party_points:span=maxf(span,point.distance_to(party_focus))
		var room:=span*1.25/maxf(.25,tan(deg_to_rad(party_fov*.5))*minf(1.,aspect))
		var party_offset:=side*maxf(3.6,room)+axis*(.20 if kind!="hero" else -.55)+Vector3.UP*.60
		eye=_safe_eye(party_focus,party_offset,party_focus,party_fov,party_checks,party_points,Vector3.ZERO)
		if eye.is_finite():
			focus=party_focus;pivot=party_focus;fov=party_fov
			target_checks=party_checks;frame_points=party_points
			if not probing and companion_shot_mode!=1:
				party_shot_count+=1
				party_framed_beats[beat]=true
				companion_shot_mode=1
		elif not probing:companion_shot_mode=0
	if not eye.is_finite():
		eye=_cave_eye(h,phase,fov) if kind=="cave" else _safe_eye(pivot,offset,focus,fov,target_checks,frame_points,front)
	if eye == Vector3.INF and kind == "presenter" and beat == "cave_reveal":
		# Real small Queen can stand beside the lip/hero. Use a clear
		# source-fitted alternate medium portrait rather than forcing the lens
		# through their silhouette. Keep the camera on the speaking side.
		for candidate in [axis*1.2+side*1.8+Vector3.UP*0.75,axis*1.2-side*1.8+Vector3.UP*0.9,axis*0.8+side*2.2+Vector3.UP*1.25,axis*0.8-side*2.2+Vector3.UP*1.25,side*1.9+Vector3.UP*1.5,-side*1.9+Vector3.UP*1.5]:
			eye = _safe_eye(pivot,candidate,focus,fov,target_checks,frame_points,front)
			if eye.is_finite():
				break
	if eye == Vector3.INF and kind == "presenter" and beat == "cave_reveal":
		# If actual actors surround a tiny speaker, a side/reverse portrait
		# remains honest: the Queen turns toward the clear lens below.
		for candidate in [side*1.8+Vector3.UP*0.7,-side*1.8+Vector3.UP*0.7,-axis*1.7+side*0.6+Vector3.UP*1.15]:
			eye = _safe_eye(pivot,candidate,focus,fov,target_checks,frame_points,Vector3.ZERO)
			if eye.is_finite():
				break
	if eye == Vector3.INF and kind in ["group","canopy","route","empty_spot"]:
		# A narrow mountain ledge may physically prevent a full cast shot.
		# Find a deliberate two-shot, then individual portraits still follow.
		# No one is hidden and no actor is moved to force the composition.
		focus = (h+a)*0.5
		pivot = focus
		target_checks = [{"actor":hero,"point":h_face},{"actor":presenter,"point":a_face}]
		frame_points = [h_face,a_face,hero.global_position+Vector3.UP*0.15]
		offset = side*(maxf(3.8,pair_room)-phase*0.18)+axis*0.12+Vector3.UP*0.55
		eye = _safe_eye(pivot,offset,focus,fov,target_checks,frame_points,Vector3.ZERO)
		if not eye.is_finite() and beat == "cave_reveal":
			# Close overlapping actors cannot all be framed from a narrow
			# arrival ledge. Cut to a genuine full-body daughter arrival
			# before the source court reveal, not a forced or hidden group.
			var d_axis: Vector3 = hero.global_position - daughter.body.global_position
			d_axis.y = 0.0
			d_axis = d_axis.normalized()
			var d_side := Vector3(-d_axis.z,0,d_axis.x)
			focus = daughter.body.global_position+Vector3.UP*0.90
			pivot = focus
			target_checks = [{"actor":daughter.body,"point":d}]
			frame_points = [d,daughter.body.global_position+Vector3.UP*0.15]
			fov = 55.0
			eye = _safe_eye(pivot,d_axis*2.2+d_side*2.5+Vector3.UP*0.7,focus,fov,target_checks,frame_points,d_axis)
	if eye == Vector3.INF:
		if probing:
			return false
		failures += 6
		camera_retry_frames = 5
		if failures > 22:
			if beat == "cave_reveal":
				_mark_cave_geometry_blocked()
			_end(false)
		return false
	if probing:
		return true
	failures = 0
	if kind == "presenter" and beat == "cave_reveal" and presenter.height < 0.7:
		var toward_lens: Vector3 = eye-presenter.global_position
		if Vector2(toward_lens.x,toward_lens.z).length_squared() > 0.15:
			presenter.facing = lerp_angle(presenter.facing,atan2(toward_lens.x,toward_lens.z),0.18)
	camera.environment = original.environment
	if BEATS[beat][shot][4] in ["story_light","dad_deadpan"] and beat=="meet_queen":
		if private_env==null:
			var live_env:Environment=original.environment if original.environment else original.get_world_3d().environment
			private_env=live_env.duplicate() if live_env else Environment.new()
			private_env.adjustment_enabled=true;private_env.adjustment_brightness=.78;private_env.adjustment_contrast=1.12;private_env.adjustment_saturation=.78
		camera.environment=private_env
	camera.global_position = eye
	camera.fov = fov
	if is_instance_valid(daughter_look):
		var dad_glance:bool=BEATS[beat][shot][4] in ["dad_wave","dad_deadpan"]
		var route_glance:bool=BEATS[beat][shot][4]=="up_look"
		daughter_look.target = CAVE_HALL_LOOK+Vector3.UP*32. if route_glance else eye
		daughter_look.look_enabled = dad_glance or route_glance
		if is_instance_valid(daughter) and "facing" in daughter and is_instance_valid(daughter.body):
			var toward:Vector3=(daughter_look.target if dad_glance or route_glance else presenter.global_position)-daughter.body.global_position
			if Vector2(toward.x,toward.z).length()>.2:
				daughter.facing=lerp_angle(daughter.facing,atan2(toward.x,toward.z),.09)
				if is_instance_valid(daughter.model):daughter.model.rotation.y=daughter.facing
	if eye.distance_to(focus) > 0.2:
		camera.look_at(focus)
	if not camera_committed and seat.vp.get_camera_3d() == original:
		camera.make_current()
		camera_committed = seat.vp.get_camera_3d() == camera
		if camera_committed:_clear_queen_covers()
	return true

## Native actor collision layers may be zero during story staging. Use
## visible source mesh bounds too: a real staff, horn, hair or nearby player
## cannot silently fill the lens simply because its body is non-solid.
func _actor_box(actor: Node3D) -> AABB:
	var source = actor
	if is_instance_valid(daughter) and actor == daughter.body and "model" in daughter and is_instance_valid(daughter.model):
		source = daughter.model
	elif "model" in actor and is_instance_valid(actor.model):
		source = actor.model
	var found := false
	var box := AABB()
	for item in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		# Exclude unrelated large view/FX proxy geometry, not actual props.
		if b.size.length() < 0.01 or b.size.length() > 12.0:
			continue
		box = box.merge(b) if found else b
		found = true
	if found:
		return box.grow(0.11)
	var height := 1.8 if is_instance_valid(daughter) and actor == daughter.body else float(actor.get("height") if "height" in actor else actor.get("body_h") if "body_h" in actor else 1.0)
	var half := clampf(height*0.28,0.12,0.7)
	return AABB(actor.global_position-Vector3(half,0.06,half),Vector3(half*2,height+0.12,half*2))

func _visible_actor_bounds(at: Vector3) -> Dictionary:
	var result := {}
	var actors: Array = [hero,presenter,daughter.body if is_instance_valid(daughter) else null,main.folk.by_name.get("Queen Bee") if main.folk else null,main.folk.by_name.get("Mayor Chuanshan") if main.folk else null]
	for pl in main.players:
		actors.append(pl.pet)
	# The original autonomous Stiffles/Larry companions are not reflected
	# in Main.players. Include them in actual occlusion geometry as well.
	for property in ["stiffles","larry"]:
		if property in main:actors.append(main.get(property))
	for actor in main.folk.by_name.values():
		if is_instance_valid(actor) and actor is Node3D and actor.global_position.distance_to(at) < 9.0:
			actors.append(actor)
	for actor in actors:
		if not is_instance_valid(actor) or not actor is Node3D or result.has(actor) or not actor.is_visible_in_tree():
			continue
		if actor.global_position.distance_to(at) > 22.0:
			continue
		result[actor] = _actor_box(actor)
	return result

func _screen_point(point: Vector3, eye: Vector3, focus: Vector3, fov: float) -> Vector3:
	var forward := (focus-eye).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		return Vector3.INF
	var up := right.cross(forward)
	var delta := point-eye
	var depth := delta.dot(forward)
	if depth <= 0.10:
		return Vector3.INF
	var aspect := float(seat.vp.size.x) / maxf(1.0, float(seat.vp.size.y))
	var t := tan(deg_to_rad(fov*0.5))
	var horizontal := t*aspect
	var vertical := t
	if original.keep_aspect == Camera3D.KEEP_WIDTH:
		horizontal = t
		vertical = t/maxf(aspect,0.2)
	return Vector3(delta.dot(right)/(depth*horizontal),delta.dot(up)/(depth*vertical),depth)

func _actor_clear(eye: Vector3, focus: Vector3, fov: float, actors: Dictionary, checks: Array, frame_points: Array[Vector3]) -> bool:
	for point in frame_points:
		var projection := _screen_point(point,eye,focus,fov)
		if not projection.is_finite() or absf(projection.x) > 0.92 or projection.y < -0.74 or projection.y > 0.87:
			return false
	for actor in actors:
		var box: AABB = actors[actor]
		if box.grow(0.18).has_point(eye):
			return false
		var intentional := false
		for target in checks:
			if target.actor == actor:
				intentional = true
				continue
			if box.intersects_segment(eye,target.point) != null:
				return false
		# Even a peripheral actor can dominate a shot if its backpack, hair,
		# horns or staff is right beside the lens. Keep non-target foreground
		# geometry clear without hiding the actor from any seat.
		if not intentional and box.grow(0.70).has_point(eye):
			var projected := _screen_point(box.get_center(),eye,focus,fov)
			if projected.is_finite() and absf(projected.x) < 1.85 and absf(projected.y) < 1.6:
				return false
	return true

func _clear_cave_move_cue() -> void:
	if is_instance_valid(cave_move_cue):
		cave_move_cue.queue_free()
	cave_move_cue = null

func _restage_cave_daughter() -> bool:
	if beat not in ["cave_reveal","meet_queen"] or restage_count >= 2 or not is_instance_valid(daughter.body):
		return false
	# This occurs before camera/freeze. Prefer a short native grounded walk;
	# an alternative authentic lease location uses her real shadow transition.
	# No hidden actor, direct teleport or artificial progression.
	for point in daughter_stage_points:
		if daughter.body.global_position.distance_to(point) < 1.0:
			continue
		if daughter.has_method("story_walk_to") and daughter.has_method("story_arrived") and daughter.story_walk_to(lease,point):
			restage_count += 1
			restage_mode = "walk"
			ready_elapsed = 0.0
			return true
	for point in daughter_stage_points:
		if daughter.body.global_position.distance_to(point) < 1.25:
			continue
		if (daughter.story_claim(lease,point,true) if beat=="meet_queen" else daughter.story_claim(lease,point)):
			restage_count += 1
			restage_mode = "claim"
			ready_elapsed = 0.0
			return true
	return false

func _mark_cave_geometry_blocked() -> void:
	if is_instance_valid(hero):
		cave_blocked_hero = weakref(hero)
		cave_blocked_at = hero.global_position
		# A single short, seat-local line only when real geometry prevents
		# the scene. No permanent HUD and no objective/progress advancement.
		if seat != null and is_instance_valid(seat.view):
			_clear_cave_move_cue()
			var cue := Label.new()
			cave_move_cue = cue
			cue.name = "OpeningCaveSpaceCue"
			cue.text = "Step back toward the overlook to see the whole cave."
			cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cue.add_theme_color_override("font_color",Color(1.0,0.94,0.82))
			cue.add_theme_constant_override("outline_size",6)
			cue.add_theme_color_override("font_outline_color",Color(0.06,0.03,0.03,0.9))
			seat.view.add_child(cue)
			cue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			cue.offset_left = 12
			cue.offset_right = -12
			cue.offset_top = -76
			cue.offset_bottom = -16
			var cue_ticket: WeakRef = weakref(cue)
			get_tree().create_timer(4.0).timeout.connect(func():
				var old_cue = cue_ticket.get_ref()
				if is_instance_valid(old_cue):
					old_cue.queue_free())

## Establishing shots may cut to a nearby physically verified source anchor
## instead of dragging the lens from a hero standing against the cave lip.
## Each candidate retains complete static/drawn-land and cast silhouette checks.
## Neither the player nor the actors move. Once clean, hold the same source
## anchor across the dolly until a real obstruction requires a new candidate.
func _cave_eye(h: Vector3, phase: float, fov: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = hero.get_world_3d().direct_space_state
	var pivots: Array[Vector3] = [h]
	for dxz in [Vector2.ZERO,Vector2(-1.4,0.5),Vector2(1.4,0.5),Vector2(0.0,1.4),Vector2(-1.7,1.5),Vector2(1.7,1.5),Vector2(0.0,2.6),Vector2(-3.0,1.1),Vector2(3.0,1.1),Vector2(-3.0,2.8),Vector2(3.0,2.8)]:
		var feet := CAVE_LENS_ANCHOR + Vector3(dxz.x,0,dxz.y)
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet+Vector3.UP*1.2,feet-Vector3.UP*1.1,1))
		if not floor_hit.is_empty() and floor_hit.normal.y > 0.65 and absf(floor_hit.position.y-CAVE_LENS_ANCHOR.y) < 0.65:
			pivots.append(floor_hit.position + Vector3.UP*0.78)
	var order: Array[int] = []
	if cave_lens_choice >= 0 and cave_lens_choice < pivots.size():
		order.append(cave_lens_choice)
	for i in range(pivots.size()):
		if not order.has(i):
			order.append(i)
	for i in order:
		var pivot := pivots[i]
		var from_hall := pivot-CAVE_HALL_LOOK
		from_hall.y = 0.0
		from_hall = from_hall.normalized()
		var cross := Vector3(-from_hall.z,0,from_hall.x)
		var options := [from_hall*(2.0-phase*0.35)+cross*(1.75+phase*0.42)+Vector3.UP*1.2,
			from_hall*1.6+cross*(2.1+phase*0.25)+Vector3.UP*2.2,
			from_hall*1.8-cross*(2.1+phase*0.25)+Vector3.UP*2.8,
			from_hall*0.7+cross*(2.7+phase*0.2)+Vector3.UP*3.5]
		var heights := [cave_lens_height]
		for j in range(options.size()):
			if not heights.has(j):
				heights.append(j)
		for j in heights:
			var eye := _safe_eye(pivot,options[j],CAVE_HALL_LOOK,fov,[{"actor":null,"point":CAVE_HALL_LOOK}],[CAVE_HALL_LOOK],Vector3.ZERO)
			if eye.is_finite():
				cave_lens_choice = i
				cave_lens_height = j
				return eye
	return Vector3.INF

## Gate Street's timber roofs/eaves are rendered even when they are not
## part of the reduced gameplay colliders. Conservative per-mesh bounds
## prevent an eye or sightline intersecting actual visible architecture.
## The list is collected only around this authored opening district.
func _refresh_street_visual_boxes(at:Vector3)->void:
	street_visual_boxes.clear()
	if beat not in ["precombat","meet_queen"] or not "level" in main or not is_instance_valid(main.level) or not is_instance_valid(main.level.valley):return
	var jade=main.level.valley.jade
	if not is_instance_valid(jade):return
	var made:Dictionary=jade.get("made")
	for key in ["GateHouse","Bakery","FixAHoof","Bookstall","BootShop","NoodleShop"]:
		var structure=made.get(key)
		if not is_instance_valid(structure):continue
		for mesh in structure.find_children("*","MeshInstance3D",true,false):
			if not mesh.is_visible_in_tree() or mesh.mesh==null:continue
			var box:AABB=mesh.global_transform*mesh.get_aabb()
			if box.grow(18.).has_point(at):street_visual_boxes.append(box.grow(.10))

func _street_visual_clear(eye:Vector3,focus:Vector3,points:Array[Vector3])->bool:
	for box in street_visual_boxes:
		if box.grow(.20).has_point(eye):return false
		# A combined render mesh contains empty arcade space beneath its
		# overhang. A target already under that overhang still has a valid
		# physical ray; do not treat the entire merged-building AABB as solid.
		if not box.has_point(focus) and box.intersects_segment(eye,focus)!=null:return false
		for point in points:
			if not box.has_point(point) and box.intersects_segment(eye,point)!=null:return false
	return true

func _safe_eye(pivot: Vector3, offset: Vector3, focus: Vector3, fov: float, targets: Array, frame_points: Array[Vector3], front: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = hero.get_world_3d().direct_space_state
	if shot_time<=.05 or street_visual_boxes.is_empty():_refresh_street_visual_boxes(pivot)
	var shape := SphereShape3D.new()
	shape.radius = 0.29
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = seat.cam.arm.collision_mask | (1 << 23)
	q.collide_with_areas = false
	var actors := _visible_actor_bounds(pivot)
	var excludes: Array[RID] = []
	for actor in actors:
		if actor is CollisionObject3D:
			excludes.append(actor.get_rid())
	for group in ["pet", "invisible_traversal_wall"]:
		for item in get_tree().get_nodes_in_group(group):
			if item is CollisionObject3D and not excludes.has(item.get_rid()):
				excludes.append(item.get_rid())
	q.exclude = excludes
	# Prefer the already-selected clean shot. A moved actor can invalidate it;
	# only then choose a genuinely clear angle/size, never hide the actor.
	var options := [Vector2(chosen_yaw,chosen_scale)]
	for scale_ in ([1.0,.78,1.20,.58,1.45,1.7] if beat in ["precombat","meet_queen"] else [1.0,1.20,1.45]):
		for angle in [0.0,0.50,-0.50,1.0,-1.0,1.75,-1.75,PI]:
			var option := Vector2(angle,scale_)
			if not options.has(option):
				options.append(option)
	for option in options:
		var candidate: Vector3 = offset.rotated(Vector3.UP,option.x)*option.y
		if beat in ["precombat","meet_queen"] and not street_visual_boxes.is_empty():
			# Keep a long-axis road composition rather than swinging sideways
			# into the two rows of deep roof eaves.
			var goal:=pivot+candidate
			if goal.z>-60. and goal.z<-54. and goal.x>-137. and goal.x<-115.:
				goal.z=clampf(goal.z,-58.0,-57.3);candidate=goal-pivot
		var flat := Vector3(candidate.x,0,candidate.z).normalized()
		if front.length_squared() > 0.2 and flat.dot(front.normalized()) < 0.24:
			continue
		q.transform = Transform3D(Basis.IDENTITY,pivot)
		q.motion = Vector3.ZERO
		if not space.intersect_shape(q,1).is_empty():
			continue
		q.motion = candidate
		var hit: PackedFloat32Array = space.cast_motion(q)
		if hit.size() < 2 or hit[0]*candidate.length() < 1.1:
			continue
		var end: Vector3 = pivot+candidate*hit[0]*0.97
		end = seat.cam._clear_of_the_land(pivot,end)
		q.transform = Transform3D(Basis.IDENTITY,end)
		q.motion = Vector3.ZERO
		if end.distance_to(pivot) <= 1.05 or not space.intersect_shape(q,1).is_empty():
			continue
		if not _street_visual_clear(end,focus,frame_points):continue
		if not _actor_clear(end,focus,fov,actors,targets,frame_points):
			continue
		var sight := PhysicsRayQueryParameters3D.create(end,focus,q.collision_mask,excludes)
		sight.hit_from_inside=true
		if not space.intersect_ray(sight).is_empty():
			continue
		var clear := true
		for target in targets:
			sight.to = target.point
			if not space.intersect_ray(sight).is_empty():
				clear = false
				break
		if not clear:
			continue
		if option.x != chosen_yaw or option.y != chosen_scale:
			alternate_reframes += 1
		chosen_yaw = option.x
		chosen_scale = option.y
		return end
	return Vector3.INF

## Read-only contract for future host-authenticated guest projection. The
## local visual insert is never chapter authority.
func montage_phase()->String:
	if is_instance_valid(bear_montage) and not beat.is_empty() and shot>=0 and shot<BEATS[beat].size() and BEATS[beat][shot][0]=="bear_montage":
		return String(BEATS[beat][shot][4])
	return ""

func _show_bear_montage(phase_:String)->void:
	if not is_instance_valid(overlay):return
	if not is_instance_valid(bear_montage):
		if not BEAR_MONTAGE.ready():return # recorded caption over actual safe camera if resource unavailable
		var visual=BEAR_MONTAGE.new()
		overlay.add_child(visual)
		overlay.move_child(visual,0) # subtitles, letterbox and P1 skip stay above
		visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not visual.setup():visual.queue_free();return
		bear_montage=visual
		# The full archive image fills only this seat. Suspend its hidden
		# world render target but leave current camera and all gameplay intact.
		if is_instance_valid(seat.vp):
			_montage_viewport_mode=seat.vp.render_target_update_mode
			seat.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	bear_montage.present(phase_,0.,shot_duration)
	montage_cut_count+=1

func _hide_bear_montage()->void:
	if is_instance_valid(bear_montage):
		bear_montage.hide()
		bear_montage.queue_free()
	bear_montage=null
	if _montage_viewport_mode>=0 and seat!=null and is_instance_valid(seat.vp):
		seat.vp.render_target_update_mode=_montage_viewport_mode
	_montage_viewport_mode=-1

func _build_overlay() -> void:
	caption_speaker = ""
	caption_line = ""
	caption_layout_key.clear()
	overlay = Control.new()
	overlay.name = "OpeningSeat1Subtitles"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.view.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A live illustrated cutaway sits below all captions/skip controls.
	queen_illustration_unobscured=true
	if beat=="meet_queen":
		var illustration=QUEEN_ILLUSTRATION.new()
		illustration.name="QueenIllustratedBeat"
		overlay.add_child(illustration)
		illustration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if illustration.setup(seat.vp):queen_illustration=illustration
		else:illustration.queue_free()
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
	hint.text = "P1: Hold B / G to skip" if beat=="meet_queen" else "P1: B / G to skip"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(0.82,0.75,0.66))
	overlay.add_child(hint)
	if is_instance_valid(overlay):
		_layout()

func _layout() -> void:
	if not is_instance_valid(overlay) or not is_instance_valid(caption) or not is_instance_valid(hint):
		return
	var blockers: Array[Rect2] = []
	# P5 is a circular view layered across the center of the four-seat
	# grid. Conservatively exclude its rectangular bounds without moving,
	# obscuring or changing the fifth player's camera in any way.
	var area := overlay.get_global_rect()
	if area.size.x > 0.0 and area.size.y > 0.0 and is_instance_valid(main):
		var local_scale := overlay.size / area.size
		for pl in main.players:
			if pl == seat or not ("slot" in pl) or pl.slot != 5:
				continue
			var other: Control = pl.view
			if not is_instance_valid(other) or not other.is_visible_in_tree() or other.get_parent() != seat.view.get_parent():
				continue
			var r := other.get_global_rect()
			blockers.append(Rect2((r.position-area.position)*local_scale,r.size*local_scale))
	queen_illustration_unobscured=true
	for blocker in blockers:
		if Rect2(Vector2.ZERO,overlay.size).intersects(blocker):
			queen_illustration_unobscured=false
			break
	var key: Array = [overlay.size,caption_speaker,caption_line,blockers]
	if key == caption_layout_key:
		return
	caption_layout_key = key
	CAPTION_LAYOUT.apply(overlay,caption,hint,caption_speaker,caption_line,blockers)
	# CAPTION_LAYOUT also serves the other (tap-skip) scenes.
	if beat=="meet_queen":hint.text="P1: Hold B / G to skip" if overlay.size.x>=480. else "Hold B / G"

## A P1 skip advances exactly this cinematic token, not physical travel
## or combat. If skipping the cave farewell, start its genuine shadow
## departure before releasing the story lease so it can finish in gameplay.
func _skip_current_scene() -> void:
	if beat=="precombat":_end_precombat();return
	if token == 0 or pending or not is_instance_valid(camera):
		return
	if beat == "cave_reveal" and not daughter.story_departed(lease):
		# Find the real farewell beat (not a brittle index that shifts as
		# story captions evolve). A skip during it does not restart salute.
		var farewell := -1
		for i in BEATS[beat].size():
			if BEATS[beat][i][4]=="departure":
				farewell=i;break
		if farewell>=0 and shot<farewell and not daughter.story_depart(lease):
			return
	_end(true)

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

func _clear_queen_covers()->void:
	if is_instance_valid(queen_cover):queen_cover.queue_free()
	queen_cover=null
	for cover in queen_other_covers:
		if is_instance_valid(cover):cover.queue_free()
	queen_other_covers.clear()

func _restore() -> void:
	_clear_queen_covers();queen_covered=false
	street_visual_boxes.clear()
	if is_instance_valid(mayor_gesture):
		mayor_gesture.active=false;mayor_gesture.queue_free()
	mayor_gesture=null
	_hide_bear_montage()
	private_env=null
	if is_instance_valid(cave_drip):cave_drip.stop();cave_drip.queue_free()
	cave_drip=null
	if is_instance_valid(pot_traces):pot_traces.queue_free()
	pot_traces=null
	if _montage_warming:_montage_warming=not BEAR_MONTAGE.retire()
	companion_reaction_pending=false
	if is_instance_valid(scene_voice):
		scene_voice.stop_and_release()
		scene_voice.queue_free()
	scene_voice = null
	if is_instance_valid(daughter_gesture):
		daughter_gesture.clear()
		daughter_gesture.active=false
		daughter_gesture.queue_free()
	daughter_gesture=null
	if is_instance_valid(daughter_look):
		daughter_look.active = false
		daughter_look.queue_free()
		daughter_look = null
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
		camera_committed = false
	if is_instance_valid(queen_illustration):
		queen_illustration.clear()
	queen_illustration=null # overlay owns and destroys the cue and material
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay = null
	_release_companions()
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
	if is_instance_valid(daughter) and daughter.is_inside_tree() and not lease.is_empty():
		daughter.story_release(lease)
	own_listen = false
	own_fidget = ""

func _finish(complete: bool, old_token: int, old_beat: String, old_actor) -> void:
	if is_instance_valid(main) and chapter != null:
		if not complete or not is_instance_valid(old_actor) or not chapter.complete_scene(main, game, old_actor, old_beat, old_token):
			chapter.abort(main, old_token)
		elif old_beat == "cave_reveal":
			cave_blocked_hero = null
			cave_blocked_at = Vector3.INF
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
	if beat==EARLY_CAVE.BEAT:_end_early_cave(false);return
	if beat=="precombat":_end_precombat();return
	_clear_cave_move_cue()
	if token != 0:
		_restore()
		if is_instance_valid(main) and chapter != null:
			chapter.abort(main, token)
		token = 0
