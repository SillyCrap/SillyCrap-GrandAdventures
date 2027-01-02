extends CharacterBody3D
class_name Npc
## Somebody who lives on the mountain: walks about, talks, and gets on with their own business.
## Authored clips drive rigged folk. Sculpted stand-ins use body motion:
## a bob in the step, a waddle, a lean into the walk, and a sway when listening.
## What they do is down to [role] (see _think): Carl swoons after Stiffles and Larry, Belton punches
## chicks, Alf whistles (and now and then plays his guitar, which stops everyone nearby to listen),
## Casey staggers, Cheeks sends his chicks to peck you, the rats work and play, the old ram listens to her
## wind chime, Gomez warms his paws, Walter waddles, the bear snores and the little queen bee frets.

const FARM_CAPER := preload("res://scripts/farm_cat_caper.gd")
const TOWN_WALK := preload("res://scripts/town_walk_style.gd")
const TOWN_REACTION := preload("res://scripts/visual/town_reaction.gd")
const ALF_GUITAR := preload("res://scripts/props/alf_performance.gd")
const TOWN_COMBAT := preload("res://scripts/townfolk_combat.gd")
const HOME_PRIVACY := preload("res://scripts/world/stump_privacy.gd")
var _home_privacy_last_safe := Vector3.INF
const QUEEN_ULTRA_COLOR := "res://assets/models/folk/queenbee_ultra_albedo.png"
const QUEEN_ULTRA_FINISH := "res://assets/models/folk/queenbee_ultra_roughness.png"

signal said(line: String)

var role := ""
var char_name := ""
# Immutable authored identity, independent of runtime region construction order.
var lan_identity:=""
var lan_snapshot_seen:=false
var lan_snapshot_visible:=false
var height := 1.0
var speed := 1.4
var home := Vector3.ZERO
var roam := 5.0
var folk                            # the Folk that made us (for the pets, Alf, the squad...)
var model_root: Node3D
var model: Node3D
var queen_wing_lines: ShaderMaterial
const QUEEN_WING_CADENCE := preload("res://scripts/queen_wing_cadence.gd")
var _queen_wing_clock = null
var _queen_body_motion = null
var queen_honey_fx: Node3D
var _queen_rest_y := INF
var face_pose: SkeletonModifier3D
var _town_reaction: TOWN_REACTION
var _alt_reaction: TOWN_REACTION
var alt_face_pose: SkeletonModifier3D
var speech: Speech
var voice: AudioStream
var voice_pitch := 1.0
const SPECIES_VOICE := preload("res://scripts/species_voices.gd")
var species_bank := ""
var voice_name := ""
var target := Vector3.ZERO
var wait_until := 0.0
var clock := 0.0
var phase := 0.0
var facing := 0.0
var state := "idle"                 # idle, walk, listen, flung, harass, follow, play, sit, sleep, hover
var state_until := 0.0
var listening_to: Node3D = null     # Alf, while he plays
var next_line := 0.0
var gait := "walk"                  # walk, waddle, stagger, hover, hop
var squash := 0.0
var spin := 0.0
var squad_formation: Callable
var leader: Npc = null              # a chick's Cheeks
var victim: Node3D = null           # who the squad's after
var hidden_for_player := false      # Carl, Belton and Alf step aside while a player is them
var path: Array = []                # a loop of spots they walk round (with their group)
var path_i := 0
var ahead: Npc = null               # walking single file behind this one
var extra := {}
var _brock_patrol := false
var _ralph_hop := false
var riding: Node3D = null           # sat on something that carries them (Officer Brock on his wagon)
var puppet := false                 # (network guest) moved by the host's game
var net_pos := Vector3.INF
var net_anim := ""
var routine: Array = []             # their day: [[spot, what, secs, facing?], ...] round the town (see Folk.ROUTINES)
var routine_i := 0
var hits := 0                      # times they've been hit (tests)
var fall := 0.0                     # 0 standing .. 1 flat on their back
var flinch := 0.0                   # a quick jerk back when hit
var power := ""
var power_until := 0.0
var power_t := 0.0
# A Jinx contact receipt exists only during the native move's synchronous callback.
var _jinx_motion_receipt: Dictionary = {}
var col: CollisionShape3D
const STEP_UP := preload("res://scripts/step_up.gd")
var _step_rise := 0.0
var anim: AnimationPlayer           # the rig's cycles: idle, walk, run, act
var _water_shake_motion: SkeletonModifier3D
const STRIDE_MATCH := preload("res://scripts/visual/stride_match.gd")
var _bear_stride: STRIDE_MATCH
var cur_anim := ""
var act_until := 0.0                     # role odds and ends
var guitar_visual: ALF_GUITAR
var walk_style := Vector4(1.0, 0.0, 0.0, 0.0)
var has_walk_style := false


## Preserve the existing seeded height for repeated actors; wardrobe art does
## not feed into their hitboxes, movement, quest IDs or animation choices.
const WARDROBE := preload("res://scripts/npc_wardrobe.gd")


func _variety(def: Dictionary) -> void:
	if def.has("vary") and not def.vary:
		return
	if not def.has("vary") and Folk.CAST.any(func(c): return c.name == def.name):
		return
	var rng := RandomNumberGenerator.new(); rng.seed = hash(def.name)
	height *= rng.randf_range(0.9, 1.1)


func _purchase_showcase(def:Dictionary,path:String)->void:
	var protected:=Folk.CAST.any(func(c):return c.name==def.name) or Characters.STARTERS.any(func(c):return c.name==def.name)
	# Authored regional uniform/monk/job visuals are not ordinary wardrobe.
	# Public civilian producers can explicitly opt in while keeping vary=false.
	if not def.get("wardrobe_showcase",false) and not _visual_ready_callbacks.is_empty():return
	WARDROBE.apply(model,def,path,lan_identity,protected)


## Keep the imported Standard and High paths, including the existing lighting,
## coated pieces, and UVs. Ultra loads only the two optional authored maps.
func _queen_finish() -> void:
	var quality: int = SaveGame.get_setting("texture_detail")
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null:
			continue
		for surface in node.mesh.get_surface_count():
			var base := node.get_active_material(surface) as BaseMaterial3D
			if base == null or base.albedo_texture == null or base.roughness_texture == null:
				continue
			var finish := base.duplicate() as BaseMaterial3D
			GameGraphics.register_texture_detail(finish, &"albedo_texture", base.albedo_texture, PackedStringArray(["", QUEEN_ULTRA_COLOR]), quality)
			GameGraphics.register_texture_detail(finish, &"roughness_texture", base.roughness_texture, PackedStringArray(["", QUEEN_ULTRA_FINISH]), quality)
			node.set_surface_override_material(surface, finish)


func setup(def: Dictionary, folk_) -> Npc:
	folk = folk_
	role = def.role
	char_name = def.name
	var at:Vector3=def.at
	var q:=Vector3i((at*10.).round())
	lan_identity=JSON.stringify([role,char_name,q.x,q.y,q.z])
	height = def.height
	speed = def.get("speed", 1.4)
	roam = def.get("roam", 5.0)
	gait = def.get("gait", "walk")

	home = def.at
	position = def.at + Vector3(0, 0.3, 0)
	target = def.at
	name = "%s_%s" % [role, char_name]
	add_to_group("folk")
	model_root = Node3D.new()
	add_child(model_root)
	# Named authentic owner-sourced rigs may have an equivalent external glTF resource.
	var ext := "gltf" if role in ["dimension_guide","mayor_chuanshan"] and def.get("model_ext","") == "gltf" else "glb"
	var path := "res://assets/models/folk/%s.%s" % [def.model, ext]
	if role == "cop" and def.model == "badger" and char_name == "Officer Brock":
		var patrol_path := "res://assets/models/folk/badger_patrol.glb"
		if ResourceLoader.exists(patrol_path):
			path = patrol_path
			_brock_patrol = true
	elif def.model == "goat":
		path = "res://assets/models/stiffles.glb"                     # (goats: Stiffles' kin, each a little different)
	elif def.model == "llama":
		path = "res://assets/models/larry.glb"                         # Anonymous Larry kin, not player avatars
	_visual_path=path
	_visual_def=def.duplicate()
	_variety(def)
	# Production worlds opt in automatically. Standalone rig/actor QA retains
	# eager behavior, without introducing platform-dependent gameplay.
	var owner_main=folk.get("main") if folk!=null else null
	stream_visual=owner_main!=null and owner_main.get_script()!=null and owner_main.get_script().resource_path=="res://scripts/main.gd"
	stream_visual=bool(def.get("stream_visual",stream_visual))
	if def.get("resident_visual",false):stream_visual=false
	if stream_visual:
		add_to_group(&"streaming_npc_visual")
		model_root.visible=false
	else:
		mount_visual(load(path) as PackedScene if ResourceLoader.exists(path) else null)
	col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = clampf(height * 0.28, 0.12, 1.0)
	cap.height = maxf(height, cap.radius * 2.0)
	col.shape = cap
	col.position.y = cap.height * 0.5
	add_child(col)
	if stream_visual and not has_visual():col.disabled=true
	floor_snap_length = 0.4
	voice_name = Characters.species_voice(str(def.model), str(def.get("voice", "")))
	species_bank = SPECIES_VOICE.bank_for(str(def.model),role)
	voice = SPECIES_VOICE.choose(species_bank,"talk",true) if not species_bank.is_empty() else Folk.voice(voice_name)
	voice_pitch = def.get("pitch", 1.0)
	speech = Speech.new().setup(height, voice, voice_pitch)
	speech.species_bank = species_bank
	speech.whole = true                                        # one real call per line, not typewriter babble
	add_child(speech)
	speech.line_started.connect(_face_speaking)
	speech.voice_beat.connect(_face_voice)
	facing = randf() * TAU
	phase = randf() * TAU
	next_line = randf_range(5.0, 16.0)
	next_fidget = randf_range(4.0, 22.0)                              # (not all at once)
	state = def.get("state", "idle")
	if def.has("face"):
		facing = def.face
		extra["face"] = def.face
	if def.has("calls"):
		extra["calls"] = def.calls
	return self


## Persistent simulation actor; only its imported presentation has a lease.
var stream_visual := false
var _visual_path := ""
var _visual_def: Dictionary = {}
var _visual_ready_callbacks: Array[Callable] = []
var _alt_key := ""
var _use_alt := false
var _visual_resume_clip := ""
var _visual_resume_phase := 0.0
var _visual_resume_clock := 0.0

func visual_path() -> String:return _visual_path
func has_visual() -> bool:return is_instance_valid(model)
func authentic_visual_available() -> bool:return not _visual_path.is_empty() and ResourceLoader.exists(_visual_path)

## Regional clothing/finish authors register recipes, not retained meshes.
## Immediately applies on eager QA; re-applies once for every new visual lease.
func on_visual_ready(callback: Callable) -> void:
	_visual_ready_callbacks.append(callback)
	if has_visual():callback.call(model)

func mount_visual(bundle: PackedScene) -> void:
	if has_visual():return
	# Canonical Mayor must never masquerade as the placeholder ram or a
	# generic stand-in when the owner-source rig is missing/unavailable.
	if role=="mayor_chuanshan" and bundle==null:return
	model_root.visible=true
	var def:Dictionary=_visual_def
	var path:String=_visual_path
	if bundle != null:
		model = bundle.instantiate()
	else:
		model = _stand_in(def.get("color", Color(0.7, 0.6, 0.5)))
	model.scale = Vector3.ONE * height                 # the models are made 1 m tall; this is their size
	if def.model == "goat":                            # (Stiffles' model: 1.05 m tall, sitting on its middle)
		model.scale = Vector3.ONE * height / 1.05
		model.position.y = 0.5 * height                  # (stand it on its hooves)
	elif def.model == "llama":
		var bounds:Array=[null]
		_kin_bounds(model,Transform3D.IDENTITY,bounds,true)
		if bounds[0]!=null:
			var a:AABB=bounds[0]
			var scale_:float=height/maxf(a.size.y,.01)
			model.scale=Vector3.ONE*scale_
			model.position=Vector3(-(a.position.x+a.size.x*.5)*scale_,-a.position.y*scale_,-(a.position.z+a.size.z*.5)*scale_)
	var kitchen_cat: bool = def.model=="cat_frantic" and role=="cat"
	var ordinary_alf: bool = def.model=="alf" and role in ["alf","farm_alf"]
	if ordinary_alf or kitchen_cat or def.model in ["ralph","bear"] or (def.model in ["gomez","belton","ram"] and role==def.model):
		preload("res://scripts/visual/cast_material_motion.gd").install(model,self,def.model)
	Anime.toonify(model)
	if def.model == "queenbee":
		_queen_finish()
	model.rotation.y = def.get("turn", 0.0)
	model_root.add_child(model)
	if def.model == "belton":
		preload("res://scripts/visual/belton_secondary_spring.gd").attach(model,self)
	anim = _find_anim(model)
	if def.model == "queenbee" and anim != null and anim.has_animation("idle"):
		queen_wing_lines = preload("res://scripts/queen_wing_lines.gd").add_to(model)
		_queen_wing_clock = QUEEN_WING_CADENCE.new()
		queen_honey_fx = preload("res://scripts/queen_honey_drip.gd").add_to(model)
		_queen_body_motion = preload("res://scripts/queen_body_motion.gd").new().setup(_find_skeleton(model))
	var model_key := path.get_file().get_basename()
	face_pose = preload("res://scripts/face_pose.gd").on_model(model, float(String(char_name).hash() % 157) * 0.04, model_key, self)
	if anim and face_pose:
		_town_reaction = TOWN_REACTION.attach(face_pose.get_parent(), model_key, role)
		preload("res://scripts/visual/resident_details.gd").attach(model, face_pose, model_key, self)
	if model_key == "jui_herder":
		preload("res://scripts/visual/jawu_pipe_contact.gd").attach(model, anim)
		if role=="herder":_stick() # same stick on the real guest replica, no new hermit
	if model_key=="gomez" and role=="gomez":
		preload("res://scripts/visual/frog_dog_gait.gd").apply(anim,_find_skeleton(model),model_key)
	has_walk_style = TOWN_WALK.STYLES.has(model_key)
	if has_walk_style:
		walk_style = TOWN_WALK.STYLES[model_key]
	preload("res://scripts/character_walk.gd").apply(anim, model_key)
	preload("res://scripts/basic_motion.gd").apply(anim, _find_skeleton(model), model_key, "npc")
	if model_key == "bear":
		if preload("res://scripts/visual/bear_boxing_motion.gd").apply(anim, _find_skeleton(model), model_key):
			_bear_stride = STRIDE_MATCH.new()
		preload("res://scripts/visual/combat_performance.gd").attach(model,self,anim,model_key)
	if model_key == "ralph" and role in ["ralph", "frog"]:
		_ralph_hop = preload("res://scripts/visual/frog_dog_gait.gd").ground_ralph(anim, _find_skeleton(model), true)
	preload("res://scripts/visual/gait_continuity.gd").apply(anim, model_key)
	_water_shake_motion=preload("res://scripts/visual/water_shake_motion.gd").attach(_find_skeleton(model),self,model_key,anim)
	if anim:
		for a in ["idle", "walk", "run", "sit"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		if anim.has_animation("idle"):
			anim.play("idle")
			cur_anim = "idle"
			anim.seek(randf() * anim.get_animation("idle").length, true)                                 # (not everyone breathing in step)
	if _brock_patrol:
		# Preserve the genuine seated sculpt. Give its idle a distinct name
		# for the existing animation snapshot so guests use the same seat.
		_mount_alt("badger")
		if is_instance_valid(alt_anim) and alt_anim.has_animation("idle"):
			var seated := alt_anim.get_animation_library(&"").duplicate() as AnimationLibrary
			seated.add_animation(&"sit", alt_anim.get_animation(&"idle"))
			alt_anim.remove_animation_library(&"")
			alt_anim.add_animation_library(&"", seated)
	elif not _alt_key.is_empty() and not _deferred_chef_alt():
		_mount_alt(_alt_key)
	if _use_alt:
		_swap(true)
	# Keep exact source variants and the actor's recorded logical appearance.
	for cb:Callable in _visual_ready_callbacks:
		if cb.is_valid():cb.call(model)
	# Fit only after all authentic rig, pose and regional art mounting.
	if bundle!=null:_purchase_showcase(def,path)
	if is_instance_valid(anim):
		var clip:=net_anim if puppet and not net_anim.is_empty() else _visual_resume_clip
		if not clip.is_empty() and anim.has_animation(clip):
			anim.play(clip)
			cur_anim=clip
			var length_:float=anim.get_animation(clip).length
			if length_>0.0:anim.seek(fposmod(_visual_resume_phase+maxf(0.0,clock-_visual_resume_clock),length_),true)
	if stream_visual:
		set_meta("npc_visual_range_refresh",true)
		model_root.rotation.y=facing
		# The draw envelope matches the conservative distance policy used
		# by FarRest; near rig/skin/texture fidelity is not modified.
		for g:GeometryInstance3D in model_root.find_children("*","GeometryInstance3D",true,false):
			if g.visibility_range_end<=0.0:
				g.visibility_range_end=maxf(135.0,height*75.0)
				g.visibility_range_end_margin=5.0
		if is_instance_valid(col):col.set_deferred("disabled",hidden_for_player)

## Scripting that absolutely requires a visual (e.g. a cinematic's cast)
## may synchronously acquire it, never a remote/ordinary background scan.
func ensure_visual() -> void:
	if not has_visual():mount_visual(load(_visual_path) as PackedScene if authentic_visual_available() else null)

func can_release_visual() -> bool:
	if not stream_visual or not has_visual():return false
	if hidden_for_player:return true
	return power=="" and listening_to==null and victim==null and not state in ["flung","down","play","listen","harass","follow"] and not extra.has("opening_story_target") and not extra.has("grudge") and not extra.has("seek") and not extra.get("carrying",false) and not speech.speaking() and clock>=act_until

func release_visual() -> void:
	if not can_release_visual():return
	if is_instance_valid(anim):
		_visual_resume_clip=String(anim.current_animation)
		_visual_resume_phase=anim.current_animation_position
		_visual_resume_clock=clock
	# Remove visual-only props that are parented to the imported rig; root
	# props (e.g. parcels) remain with identity for LAN snapshots.
	if is_instance_valid(guitar_visual):
		guitar_visual.free()
		guitar_visual=null
	face_pose=null;alt_face_pose=null
	_town_reaction = null
	_alt_reaction = null
	_ambient_until = -1.0
	_water_shake_motion=null
	anim=null;main_anim=null;alt_anim=null
	queen_wing_lines=null;queen_honey_fx=null;_queen_wing_clock=null;_queen_body_motion=null
	if is_instance_valid(alt):alt.free()
	alt=null
	if role=="herder":
		var stick=extra.get("stick_node")
		if is_instance_valid(stick):
			if stick.get_parent() is BoneAttachment3D:stick.get_parent().free()
			else:stick.free()
		extra.erase("stick_node");extra.erase("stick")
	model.free();model=null
	model_root.visible=false
	cur_anim=_visual_resume_clip
	if is_instance_valid(col):col.set_deferred("disabled",true)
	# Keep wake decisions independent of model resources. No global PackedScene
	# cache holds the imported character after the last resident lease ends.


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


## Play the rig's "act" (a punch, a flip, a peck, a strum...) once, then back to walking about.
func play_act() -> void:
	if anim and anim.has_animation("act"):
		_ambient_until = -1.0
		anim.play("act", 0.08)
		anim.speed_scale = 1.0
		cur_anim = "act"
		act_until = clock + anim.get_animation("act").length


## Play one of the rig's one-off moves for [secs] (it holds on its last frame), then back to the cycles.
func hold(move: String, secs: float) -> void:
	if anim and anim.has_animation(move):
		_ambient_until = -1.0
		anim.play(move, 0.1)
		anim.speed_scale = 1.0
		cur_anim = move
		act_until = clock + secs


var next_fidget := 0.0
var fidgets := 0                    # (tests)
var _ambient_until := -1.0


func _current_reaction() -> TOWN_REACTION:
	return _alt_reaction if is_instance_valid(alt) and alt.visible else _town_reaction


func _play_cycle(want: String) -> void:
	# The checkpoint Bear changes between two and four points of support.
	# Never seek a jab, hook, stagger, landing, or escape.
	if _bear_stride and want in STRIDE_MATCH.BEAR_GAITS and state != "flung":
		var phase := _bear_stride.entry(_find_skeleton(model), "bear", anim, want)
		anim.play(want, .2)
		anim.seek(phase * anim.current_animation_length, false)
		return
	var reaction := _current_reaction()
	if reaction and state != "flung" and not is_instance_valid(riding) and power.is_empty() \
			and reaction.match_stride(anim, want):
		return
	anim.play(want, 0.2)

func _brock_seat(seated: bool) -> void:
	if not is_instance_valid(alt) or not is_instance_valid(anim):return
	if alt.visible == seated:
		return
	anim.stop()
	_swap(seated)
	act_until = 0.0
	anim.speed_scale = 1.0


## The rig's cycle for how they're moving (the walk speeds up and slows with them).
func _drive_anim(flat: float, dt: float) -> void:
	if anim == null:
		return
	if _brock_patrol and is_instance_valid(alt):
		_brock_seat(is_instance_valid(riding))
		if alt.visible:
			if cur_anim != "sit" or not anim.is_playing():
				anim.play("sit")
				cur_anim = "sit"
			return
	# Only interrupt the automatically scheduled idle. A story cue can
	# explicitly hold the very same clip, including its final frame.
	var talking := false
	if _ambient_until >= 0.0 or (state == "idle" and flat <= .15 and clock > next_fidget):
		var face := _current_face()
		talking = (speech and speech.speaking()) or (face and face.speech_age < face.speech_length)
	if _ambient_until >= 0.0:
		if act_until != _ambient_until or cur_anim != "fidget" or clock >= _ambient_until:
			_ambient_until = -1.0
		elif flat > .15 or state != "idle" or talking:
			act_until = 0.0
			_ambient_until = -1.0
	if clock < act_until and state != "flung":                       # a one-off move playing out
		return
	var want := "idle"
	var stride := 1.1 * height                                         # metres per walk cycle
	# Brock’s imported clip has a much shorter planted-foot sweep than the generic stride.
	# Calibrate its playback against the rig’s two stance phases at the authored NPC scale.
	var brock_patrol := role == "cop"
	if state == "flung":
		want = "run"
	elif state == "down":
		want = "idle"
	elif state == "sit" and anim.has_animation("sit"):
		want = "sit"
	elif flat > 0.15:
		want = "run" if flat > speed * (1.35 if cur_anim == "run" else 1.6) else "walk"   # (no flicker at the edge)
	# The ordinary checkpoint Bear's director alone requests these
	# looping gaits. Existing telegraph/attack act_until still wins.
	if role=="bear" and extra.has("checkpoint_bear_controller") and state=="walk" and flat>.15:
		var boxing_gait:=str(extra.get("checkpoint_bear_locomotion",""))
		if boxing_gait in ["bear_boxing_shuffle","bear_gorilla_run"] and anim.has_animation(boxing_gait):want=boxing_gait
	if state == "play" and anim.has_animation("act"):                   # Alf strumming away
		want = "idle" if guitar_visual else "act"
	if not anim.has_animation(want):
		# Some imported animals only have a walk. Never repeatedly request
		# a missing clip or fall back to a rigid T pose mid-chase.
		want = "walk" if want == "run" and anim.has_animation("walk") else "idle"
		if not anim.has_animation(want):
			return
	var wet_idle:bool=is_instance_valid(_water_shake_motion) and _water_shake_motion.is_full()
	if want=="idle" and wet_idle and _water_shake_motion.wants_authored():want="shake"
	if want == "idle" and state == "idle" and anim.has_animation("fidget") and clock > next_fidget and not wet_idle and not talking:
		next_fidget = clock + randf_range(9.0, 20.0)
		if next_fidget > 0.0 and clock > 3.0:
			anim.play("fidget", 0.25)
			cur_anim = "fidget"
			anim.speed_scale = 1.0
			act_until = clock + anim.get_animation("fidget").length
			_ambient_until = act_until
			fidgets += 1
			return
	if want != cur_anim or not anim.is_playing():
		_play_cycle(want)
		cur_anim = want
	if want in ["bear_boxing_shuffle","bear_gorilla_run"]:
		# Match the actual escalating chase speed and smooth changes,
		# rather than resetting the looping clip at each movement step.
		anim.speed_scale=lerpf(anim.speed_scale,clampf(flat/2.6,.50,1.75),1.-exp(-9.*dt))
	elif want in ["walk", "run"]:
		var rate := clampf(flat / stride * walk_style.x, 0.4, 2.2) if want == "walk" else clampf(flat / (stride * 1.6), 0.6, 2.5)
		if _ralph_hop and state != "flung":
			var distances := preload("res://scripts/visual/frog_dog_gait.gd").HOP_DISTANCE
			var sweep := distances.x if want == "walk" else distances.y
			rate = clampf(flat * anim.get_animation(want).length / (sweep * height), .15, 2.5)
		elif _brock_patrol and state != "flung":
			var sweep := 0.66 if want == "walk" else 1.03
			rate = clampf(flat * anim.get_animation(want).length / (sweep * height), 0.12, 2.5)
		elif brock_patrol and want == "walk":
			var clip_time := anim.get_animation("walk").length
			rate = clampf(flat * clip_time / (0.66 * height), 0.12, 2.2)
		# Ease in and out of steps when roaming speeds fluctuate. Leave
		# one-off gestures at their original playback timing.
		anim.speed_scale = lerpf(anim.speed_scale, rate, 1.0 - exp(-9.0 * dt))
	else:
		anim.speed_scale = 1.0 if want != "act" else 0.8


## A plain capsule body for anyone whose model isn't in the game yet.
func _stand_in(c: Color) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.25; cm.height = 1.0
	var mat := StandardMaterial3D.new(); mat.albedo_color = c; cm.material = mat
	m.mesh = cm; m.position.y = 0.5
	n.add_child(m)
	return n


func say(line: String, ambient := false) -> void:
	if line == "" or hidden_for_player or (stream_visual and not has_visual()):
		return
	if species_bank.is_empty():speech.stream = Folk.voice(voice_name) # legacy/non-animal banks remain separate
	speech.say(line, ambient)
	said.emit(line)
	next_line = clock + randf_range(12.0, 26.0)                # (quieter town: they don't chatter non-stop)


func _ambient_say(line: String) -> void:
	if line != "" and not hidden_for_player and speech.reserve_ambient():
		say(line, true)
		next_line = clock + randf_range(22.0, 40.0)
	else:
		next_line = maxf(next_line, clock + randf_range(5.0, 9.0))


func _current_face() -> SkeletonModifier3D:
	return alt_face_pose if is_instance_valid(alt_face_pose) and alt.visible else face_pose


func _face_speaking(line: String) -> void:
	var pose := _current_face()
	if pose:
		pose.speaking(line)
		var lower := line.to_lower()
		if lower.begins_with("*chews"):
			pose.chew()


func _face_voice(seconds: float, one_line: bool) -> void:
	var pose := _current_face()
	if pose:
		pose.voice_beat(seconds, one_line)


func chew(fruit := false) -> void:
	var pose := _current_face()
	if pose:
		pose.chew(fruit)
		if fruit:preload("res://scripts/jui_foley.gd").eating(self,pose)


## Footprints: everyone walking about presses the snow down (and the big ones press harder).
var _last_print := Vector3.INF
func _tracks() -> void:
	if gait == "hover" or not is_on_floor() or folk == null or folk.main == null or folk.main.level == null:
		return
	var step := clampf(height * 0.3, 0.2, 0.5)
	if _last_print != Vector3.INF and global_position.distance_to(_last_print) < step:
		return
	_last_print = global_position
	var g = folk.main.level.snow_ground
	if g:                                                              # they wade through it, not under it
		g.stamp(global_position, clampf(height * 0.3, 0.16, 0.6), clampf(0.45 + height * 0.2, 0.5, 0.95), 0.3)


const STREAM_HOST=preload("res://scripts/world/world_stream_host_candidate.gd")

func _home_privacy_margin() -> float:
	return maxf(.35, height * .35)


func _home_privacy_can_move(at: Vector3) -> bool:
	return HOME_PRIVACY.foot_segment_allowed(role, global_position, at, _home_privacy_margin())


func _home_privacy_can_snapshot(at: Vector3) -> bool:
	# The host can legitimately relocate an actor between two public places.
	# Only the short interpolated snapshots imply an actual traversed segment.
	return HOME_PRIVACY.foot_allowed(role,at,_home_privacy_margin()) and (global_position.distance_to(at)>=6. or _home_privacy_can_move(at))


## Do not let knockback, a stale guest pose, or a step-up bypass the private
## wood. Return only to this actor's own known valid point, never a player.
func _home_privacy_recover() -> bool:
	if HOME_PRIVACY.foot_allowed(role, global_position, _home_privacy_margin()):
		_home_privacy_last_safe = global_position
		return false
	var safe := _home_privacy_last_safe
	if not safe.is_finite() or not HOME_PRIVACY.foot_allowed(role, safe, _home_privacy_margin()):
		safe = home + Vector3.UP * .05
	if safe.is_finite() and HOME_PRIVACY.foot_allowed(role, safe, _home_privacy_margin()):
		global_position = safe
		reset_physics_interpolation()
	velocity = Vector3.ZERO
	return true


func _physics_process(dt: float) -> void:
	if _home_privacy_recover():
		return
	if stream_visual and not has_visual():
		clock+=dt
		if puppet:
			if net_pos!=Vector3.INF and HOME_PRIVACY.foot_allowed(role,net_pos,_home_privacy_margin()):global_position=net_pos
			return
		if role=="ratkid" and extra.get("hide_seek_mode","")=="return":
			# No rig/body is resident or visible; let this child's logical
			# schedule finish its return rather than freeze behind a stall.
			global_position=home+Vector3.UP*.05
			velocity=Vector3.ZERO
			hide_seek_clear()
			state="idle"
		if is_instance_valid(riding) and _home_privacy_can_move(riding.global_position):
			global_position=riding.global_position
			facing=riding.global_rotation.y+extra.get("ride_yaw",0.0)
		return
	if is_instance_valid(STREAM_HOST.active) and not puppet and not hidden_for_player and not STREAM_HOST.motion(self,velocity*dt,maxf(.46,height*.35),height):return
	clock += dt
	if puppet:
		if net_pos != Vector3.INF and _home_privacy_can_snapshot(net_pos):
			global_position = global_position.lerp(net_pos, minf(1.0, dt * 12.0)) if global_position.distance_to(net_pos) < 6.0 else net_pos
			model_root.rotation.y = lerp_angle(model_root.rotation.y, facing, minf(1.0, dt * 10.0))
			if _brock_patrol and is_instance_valid(alt) and not net_anim.is_empty():
				_brock_seat(net_anim == "sit")
			if anim and net_anim != "" and net_anim != cur_anim and anim.has_animation(net_anim):
				_play_cycle(net_anim)
				cur_anim = net_anim
			if role=="bear" and is_instance_valid(anim) and extra.has("checkpoint_bear_net_rate"):
				anim.speed_scale=float(extra["checkpoint_bear_net_rate"])
			if _queen_wing_clock != null:
				var query:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.056,global_position+Vector3.DOWN*.032,collision_mask,[get_rid()])
				var ground:=get_world_3d().direct_space_state.intersect_ray(query)
				var seated_net: bool=not ground.is_empty() and ground.collider is StaticBody3D and ground.normal.y>.93 and absf(global_position.y-ground.position.y-.009)<.026
				_queen_wing_state(seated_net,dt)
			_tracks()
		return
	if hidden_for_player:
		return
	if role=="farm_cat" and FARM_CAPER.exclusive(self,dt):
		return
	if riding != null:
		if is_instance_valid(riding) and _home_privacy_can_move(riding.global_position):
			global_position = riding.global_position
			facing = riding.global_rotation.y + extra.get("ride_yaw", 0.0)
			velocity = Vector3.ZERO
			state = "idle"
			_animate(dt)
			return
		riding = null
	var want := Vector3.ZERO
	var jinx_powered_move := false
	if role=="ratkid" and extra.has("hide_seek_mode"):
		want = _hide_seek_want()
	elif role in ["queenbee","mayor_chuanshan"] and extra.has("opening_story_target"):
		want = _opening_story_want()
	elif state == "flung":
		spin += dt * 14.0
		if clock > state_until and is_on_floor():
			spin = 0.0
			if extra.get("knock_down", false):               # landed hard: down they go for a moment
				extra.erase("knock_down")
				state = "down"; state_until = clock + randf_range(1.3, 2.0)
				Sfx.play_near("thud", global_position, 16.0, -12.0, 1.1 - height * 0.15)
				Anime.emote(self, "dizzy", 1.6)
			else:
				state = "idle"
	elif state == "down":
		if clock > state_until:
			state = "idle"                                     # picks themselves up
			_after_hit()
	elif listening_to != null and is_instance_valid(listening_to) and clock > extra.get("listen_until", INF):
		listening_to = null                                            # had a listen; back to it
		state = "idle"
	elif listening_to != null and is_instance_valid(listening_to):
		state = "listen"
		var d := listening_to.global_position - global_position
		facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 4.0))
	elif state == "down":
		pass                                                           # lying there seeing stars
	elif power != "" or extra.has("grudge"):
		want = _powered(dt)
		jinx_powered_move = power in ["honey","giant"]
	else:
		if state == "listen":
			state = "idle"
		want = _seek_power() if extra.has("seek") else _think(dt)
	var fx := Specials.effect(self)                                   # chilled by Casey; Ralph's honey weed
	want *= fx[0] * (-1.0 if fx[1] else 1.0)
	if queen_honey_fx != null and _queen_find_seat():
		want = Vector3.ZERO
	# move
	var g := 0.0 if gait == "hover" else 18.0
	if state != "flung":
		var flat := Vector3(want.x, 0, want.z)
		velocity.x = move_toward(velocity.x, flat.x, dt * 10.0)
		velocity.z = move_toward(velocity.z, flat.z, dt * 10.0)
		if flat.length() > 0.05:
			facing = lerp_angle(facing, atan2(flat.x, flat.z), minf(1.0, dt * 6.0))
	if gait == "hover":
		var hover_y: float = float(extra.get("opening_story_floor",home.y)) + extra.get("hover", 1.2) + sin(clock * 2.3) * 0.15
		if is_finite(_queen_rest_y):
			hover_y = _queen_rest_y + .009
		velocity.y = (hover_y - global_position.y) * 3.0
	else:
		velocity.y -= g * dt
	var was_air := not is_on_floor()
	if not _home_privacy_can_move(global_position + velocity * dt):
		# Stop horizontal travel at the boundary; keep ordinary gravity.
		velocity.x = 0.
		velocity.z = 0.
	if is_instance_valid(STREAM_HOST.active) and not STREAM_HOST.motion(self,velocity*dt,maxf(.46,height*.35),height):return
	var powered_approach := Vector3(velocity.x, 0.0, velocity.z) if jinx_powered_move else Vector3.ZERO
	move_and_slide()
	if jinx_powered_move:
		_jinx_powered_collision(powered_approach)
	if not was_air and state != "flung" and gait != "hover" and is_on_wall():            # (as fast as they mean to go: stopped dead against a step, they'd never be quick enough to be let up it)
		_step_rise += STEP_UP.over(self, Vector2(want.x, want.z), clampf(height * 0.28, 0.12, 1.0), dt)
	_step_rise = maxf(0.0, _step_rise - dt * 1.8)
	_unstuck()
	if _home_privacy_recover():
		return
	_tracks()
	if was_air and is_on_floor() and velocity.y <= 0.0:
		squash = 0.25
	if global_position.y < home.y - 25.0:                         # fell off the world: back home
		global_position = home + Vector3(0, 0.5, 0); velocity = Vector3.ZERO
	_animate(dt)


## Only the actual moving, actively powered townsperson can claim this collision.
## Jinx never enters the ordinary combat target pool.
func _jinx_powered_collision(approach:Vector3)->void:
	_jinx_motion_receipt.clear()
	if not approach.is_finite() or not _jinx_town_contact_allowed(approach):return
	for i in get_slide_collision_count():
		var hit:=get_slide_collision(i)
		var mark=hit.get_collider()
		if not is_instance_valid(mark) or not mark is CharacterBody3D:continue
		if mark.get_script()==null or mark.get_script().resource_path!="res://scripts/world/jinx_encounter.gd":continue
		if not mark.has_method("accept_powered_town_contact"):continue
		# Ignore floor/vertical brushing; the townsperson must be moving into Jinx.
		if absf(hit.get_normal().y)>.65 or approach.normalized().dot(hit.get_normal())>=-.4:continue
		_jinx_motion_receipt={"mark":mark,"index":i,"motion":approach,"frame":Engine.get_physics_frames()}
		var accepted:bool=mark.accept_powered_town_contact(self,i,approach)
		_jinx_motion_receipt.clear()
		if accepted:return

func _jinx_town_contact_allowed(approach:Vector3)->bool:
	if power not in ["honey","giant"] or power_t>power_until:return false
	if approach.length()<= (1.2 if power=="honey" else .5):return false
	if puppet or hidden_for_player or not visible or (stream_visual and not has_visual()):return false
	if state in ["flung","down","listen"] or is_instance_valid(riding) or is_instance_valid(listening_to):return false
	if role in TOWN_COMBAT.PROTECTED or role.is_empty() or extra.has("checkpoint_bear_controller") or extra.has("opening_story_target") or is_in_group("pit_sparrer"):return false
	if not is_inside_tree() or not is_in_group("folk") or not is_instance_valid(folk):return false
	var main=get_tree().root.get_node_or_null("Main")
	return is_instance_valid(main) and main.get("folk")==folk and self in folk.all and main.get("in_cutscene")!=true

## Revalidate the exact synchronous native receipt, not an arbitrary source claim.
func jinx_has_motion_receipt(mark:CharacterBody3D,slide_index:int,approach:Vector3)->bool:
	if not approach.is_finite() or not _jinx_town_contact_allowed(approach):return false
	if _jinx_motion_receipt.is_empty() or int(_jinx_motion_receipt.get("frame",-1))!=Engine.get_physics_frames():return false
	if _jinx_motion_receipt.get("mark")!=mark or int(_jinx_motion_receipt.get("index",-1))!=slide_index or _jinx_motion_receipt.get("motion")!=approach:return false
	if slide_index<0 or slide_index>=get_slide_collision_count():return false
	var hit:=get_slide_collision(slide_index)
	return hit.get_collider()==mark and absf(hit.get_normal().y)<=.65 and approach.normalized().dot(hit.get_normal())<-.4


## Short natural rests on level ground. Never descend through an edge or
## interrupt the Queen's relocation/thank-you animation.
func _queen_find_seat() -> bool:
	_queen_rest_y = INF
	if extra.has("opening_story_target") or gait != "hover" or state not in ["idle","walk"] or speech.speaking() or _nearest_pet(7.0) == null:
		return false
	if fposmod(clock, 13.0) < 8.0:
		return false
	var space := get_world_3d().direct_space_state
	var center := Vector3(global_position.x,home.y,global_position.z)
	var floor_y := INF
	for offset: Vector3 in [Vector3.ZERO,Vector3(.20,0,0),Vector3(-.20,0,0),Vector3(0,0,.20),Vector3(0,0,-.20)]:
		var ray := PhysicsRayQueryParameters3D.create(center+offset+Vector3.UP*.60,center+offset+Vector3.DOWN*.85,collision_mask,[get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y < .93:
			return false
		var hit_y: float = hit.position.y
		if offset == Vector3.ZERO:
			floor_y = hit_y
		elif absf(hit_y-floor_y)>.035:
			return false
	_queen_rest_y = floor_y
	return true


## Optional opening chapter target. Uses the same native collision, step-up,
## gravity/hover, rig animation and wing cadence as the ordinary NPC logic.
## Only the canonical Queen and authenticated future Mayor can use this hook.
func _opening_story_want() -> Vector3:
	var at: Vector3 = extra.get("opening_story_target",global_position)
	var d := (at-global_position).slide(Vector3.UP)
	var pace := clampf(float(extra.get("opening_story_speed",speed)),0.0,3.5)
	if d.length()<.32 or pace<=.01:
		state="idle"
		return Vector3.ZERO
	state="walk"
	return d.normalized()*minf(pace,d.length()*3.0)


## Where they want to go this moment (a velocity), by role.
func _think(dt: float) -> Vector3:
	if role=="farm_alf":
		var chase: Variant=FARM_CAPER.guard(self)
		if chase is Vector3:
			return chase
	if extra.has("replace"):
		return _replace_pot()
	if extra.has("tend"):
		return _tend_patch()
	match role:
		"carl": return _carl()
		"belton": return _belton()
		"alf": return _alf(dt)
		"farm_alf": return _farm_guard()
		"farm_cat": return _farm_cat()
		"casey": return _casey()
		"cheeks": return _cheeks()
		"chick", "camp_chick": return _chick(dt)
		"rat": return _rat()
		"ratkid": return _ratkid()
		"ram": return _ram(dt)
		"gomez":
			# The same B press is a job interaction OR a chestnut purchase, never both.
			if is_instance_valid(folk) and is_instance_valid(folk.main) and is_instance_valid(folk.main.get("quests")):
				for p in _pets():
					folk.main.quests.gomez_stall_press(p,self)
			_serve(extra.get("sells", ""), 3.0)
			return _sit_by("Gomez")
		"bear":
			if extra.get("fight", false):
				return _bear_fight()
			return _sit_by("Bear")
		"queenbee": return _wander(0.6)
		"dockhand": return _dock_work()
		"local", "mayor_chuanshan": return _walk_authored_route(0.78) if extra.has("walking_route") else _wander(0.45)
		"cowfolk": return _routine(0.86)
		"frog": return _bog_frog()
		"goat":
			# The six worshippers return to their places after an interruption.
			if extra.has("faces"):
				var to_altar: Vector3 = extra.faces - global_position
				facing = atan2(to_altar.x,to_altar.z)
				return _sit_by("Shrine")
			return _wander(0.4)
		"pass": return _routine(0.6) if not routine.is_empty() else _wander(0.45)
		"monk": return _routine(0.65) if not routine.is_empty() else _wander(0.25)
		"cop": return _cop()
		"camper", "referee": return _wander(0.4)
		"yak": return _yak()                                 # (mountain folk: pottering about home)
		"ralph": return _ralph()
		"walter": return _walter()
		"cat": return _cat()
		"herder": return _herder()
		"sweeper": return _sweeper()
		"medusa": return _medusa()
		"keeper": return _keeper()
		_:
			if ahead:
				return _single_file()
			if not path.is_empty():
				return _on_path(1.0)
			return _wander(1.0)


func _dock_work() -> Vector3:
	var had_reached_stop: bool = extra.get("at_stop", false)
	var old_stop := routine_i
	var want := _routine(0.92)
	var parcel: Node3D = extra.get("dock_parcel")
	if parcel:
		var reached_stop: bool = extra.get("at_stop", false)
		var job: String = routine[routine_i][1]
		if reached_stop and (not had_reached_stop or old_stop != routine_i) and job in ["dock_pickup", "dock_drop"]:
			play_act()
		if extra.has("yard_case_tick"):
			(extra["yard_case_tick"] as Callable).call(job, reached_stop)
			return want
		parcel.visible = job == "dock_carry" or (job == "dock_drop" and (not reached_stop or clock < float(extra.get("stop_until", 0.0)) - 0.6))
	return want


func _bog_frog() -> Vector3:
	if path.is_empty():
		return _wander(0.5)
	if clock < float(extra.get("laugh_until", 0.0)):
		state = "idle"
		if extra.get("bog_second_hop", false) and clock >= float(extra.get("bog_hop_at", INF)) and is_on_floor():
			extra["bog_second_hop"] = false
			velocity.y = 3.05
		return Vector3.ZERO
	if clock >= float(extra.get("next_bog_reaction", 0.0)):
		extra["next_bog_reaction"] = clock + randf_range(2.0, 4.0)
		# Sample each visible bank's mist envelope rather than make the entire valley a trigger.
		if is_on_floor() and not speech.speaking() and _in_bog_haze() and _nearest_pet(15.0):
			extra["next_bog_reaction"] = clock + randf_range(19.0, 32.0)
			extra["laugh_until"] = clock + 1.65
			extra["bog_second_hop"] = true
			extra["bog_hop_at"] = clock + 0.54
			state = "idle"
			velocity.y = 3.65
			hold("laugh", 1.6)
			say(Folk.pick(["Ribbit... hee hee!", "Hoo hoo hoo! ...Ribbit.", "Pffft. Don't make me croak!"]))
			return Vector3.ZERO
	if clock < wait_until:
		state = "idle"
		if clock >= next_line and _nearest_pet(12.0):
			_chatter()
		return Vector3.ZERO
	var target_: Vector3 = path[path_i]
	var to := target_ - global_position
	to.y = 0.0
	var last: Vector3 = extra.get("bog_progress", Vector3.INF)
	if last.distance_to(global_position) > 0.48:
		extra["bog_progress"] = global_position
		extra["bog_stalled_since"] = clock
	if to.length_squared() <= 0.31 or clock - float(extra.get("bog_stalled_since", clock)) > 3.2:
		# Rejoin the known route by retracing the last clear segment if pushed against scenery.
		if to.length_squared() > 0.31:
			extra["bog_direction"] = -int(extra.get("bog_direction", 1))
		path_i = posmod(path_i + int(extra.get("bog_direction", 1)), path.size())
		extra["bog_stalled_since"] = clock
		wait_until = clock + randf_range(0.55, 1.6)
		state = "idle"
		return Vector3.ZERO
	state = "walk"
	return to.normalized() * speed * 0.82


func _in_bog_haze() -> bool: return HoneyBog.vapor_zone(global_position) > 0.24


## Walk to a turnaround, pause, and retrace the same lane instead of
## cutting diagonally across a gate or a stream at the end of a route.
func _walk_authored_route(pace: float) -> Vector3:
	if clock < float(extra.get("route_wait", 0.0)):
		state = "idle"
		_chatter()
		return Vector3.ZERO
	var to: Vector3 = path[path_i] - global_position
	to.y = 0.0
	var last: Vector3 = extra.get("route_progress", Vector3.INF)
	if last.distance_squared_to(global_position) > 0.12:
		extra["route_progress"] = global_position
		extra["route_progress_at"] = clock
	var arrived := to.length_squared() < 0.17
	var stalled := clock - float(extra.get("route_progress_at", clock)) > 4.0
	if arrived or stalled:
		var direction: int = extra.get("route_direction", 1)
		var next := path_i + direction
		if stalled or next < 0 or next >= path.size():
			direction = -direction
			extra["route_direction"] = direction
			extra["route_wait"] = clock + (randf_range(1.5, 3.5) if arrived else 0.9)
			extra["route_turns"] = int(extra.get("route_turns", 0)) + 1
		path_i = clampi(path_i + direction, 0, path.size() - 1)
		extra["route_progress_at"] = clock
		state = "idle"
		return Vector3.ZERO
	state = "walk"
	_chatter()
	return to.normalized() * speed * pace


## Round their path, spot to spot, pausing now and then to look about (or chat).
func _on_path(pace: float) -> Vector3:
	var to: Vector3 = path[path_i] - global_position; to.y = 0
	if to.length() < 0.7:
		path_i = (path_i + 1) % path.size()
		if randf() < 0.3:
			wait_until = clock + randf_range(1.5, 4.0)
	if clock < wait_until:
		state = "idle"
		_chatter()
		return Vector3.ZERO
	state = "walk"
	_chatter()
	return to.normalized() * speed * pace


## In a line behind whoever's in front (the penguins, waddling after Walter).
func _single_file() -> Vector3:
	var spot := ahead.global_position - Vector3(sin(ahead.facing), 0, cos(ahead.facing)) * (ahead.height * 0.5 + 0.55)
	var to := spot - global_position; to.y = 0
	_chatter()
	if to.length() < 0.15:
		state = "idle"
		facing = lerp_angle(facing, ahead.facing, 0.1)
		return Vector3.ZERO
	state = "walk"
	return to.normalized() * speed * clampf(to.length() * 1.5, 0.3, 1.6)


## Amble between random spots round home, stopping to look about now and then.
## [o] if it's still there (a player who left is freed; we may still have hold of them), else null.
func _alive(o) -> Node3D:
	return o if o != null and is_instance_valid(o) else null


func _wander(pace := 1.0) -> Vector3:
	var to := target - global_position; to.y = 0
	if to.length() < 0.4 or clock > state_until + 12.0:
		if clock < wait_until:
			state = "idle"
			_chatter()
			return Vector3.ZERO
		var a := randf() * TAU; var r := randf() * roam
		target = home + Vector3(cos(a) * r, 0, sin(a) * r)
		wait_until = clock + randf_range(1.5, 5.0)
		state_until = clock
		return Vector3.ZERO
	state = "walk"
	_chatter()
	return to.normalized() * speed * pace


## Going about their day: walk to the next place on their round, do what they do there for a while, move
## on. Stuck (a wall, a crowd)? After a few seconds they give up on that one and head for the next.
func _routine(pace := 0.8) -> Vector3:
	if routine.is_empty():
		return _wander(pace)
	var stop: Array = routine[routine_i % routine.size()]
	var spot: Vector3 = stop[0]
	var what: String = stop[1]
	if not extra.get("at_stop", false):
		var to := spot - global_position; to.y = 0
		var moved := global_position.distance_to(extra.get("last_pos", Vector3.INF))
		if moved > 0.5:
			extra["last_pos"] = global_position
			extra["stuck_since"] = clock
		if to.length() > float(extra.get("routine_reach",0.7)) and clock - extra.get("stuck_since", clock) < 6.0:
			state = "walk"
			_on_the_way(what)
			return to.normalized() * speed * pace
		extra["at_stop"] = true
		extra["stop_until"] = clock + float(stop[2])
		_begin(what)
	if stop.size() > 3:
		facing = lerp_angle(facing, float(stop[3]), 0.08)
	if clock > extra.get("stop_until", 0.0):
		_finish(what)
		extra["at_stop"] = false
		extra["stuck_since"] = clock
		routine_i = (routine_i + 1) % routine.size()
		return Vector3.ZERO
	_doing(what)
	return Vector3.ZERO


## Is a little mischief allowed right now? (Folk hands it out: one troublemaker at a time, now and then.)
func mischief() -> bool:
	return clock < extra.get("mischief_until", -1.0)


func _begin(what: String) -> void:
	match what:
		"sit":
			if anim and anim.has_animation("sit"):
				state = "sit"
		"busk":
			if role == "alf":
				start_guitar(float(routine[routine_i % routine.size()][2]) - 1.0,false,false)
		"graze", "train", "work", "drill":
			play_act()
		"smoke":
			_blunt(true)
	if what in ["view", "shop", "drink", "chat"] and randf() < 0.5 and not speech.speaking():
		_ambient_say(Folk.pick(Folk.DOING.get(what, Folk.DOING["chat"])))


func _doing(what: String) -> void:
	match what:
		"sit":
			if anim and anim.has_animation("sit"):
				state = "sit"
			else:
				state = "idle"
		"busk":
			if role == "alf":
				state = "play"
				_play_tune()
		"sell":                                                        # minding their own shop
			state = "idle"
			var stop: Array = routine[routine_i % routine.size()]
			_serve(stop[4] if stop.size() > 4 else "")
			if clock > next_line and not speech.speaking() and randf() < 0.01:
				_ambient_say(Folk.SHOP.get(stop[4], {}).get("pitch", "Shop's open!"))
		"smoke":
			state = "idle"
			_smoking()
		"cow_feed", "cow_mill":
			state = "idle"
			if clock > extra.get("next_act",0.0):
				extra["next_act"] = clock + randf_range(3.0,5.0)
				if what == "cow_feed":
					chew()
				# The ordinary Carl action is a big comic attack, not work.
				# Bend to inspect the feed sack or millstone, then stand idle.
				hold("crouch",1.25)
		"graze", "train", "work", "drill":
			state = "idle"
			if clock > extra.get("next_act", 0.0):
				extra["next_act"] = clock + randf_range(1.8, 3.5)
				play_act()
				if what == "graze":
					chew()
				if what == "train":
					Sfx.play("punch", global_position + Vector3.UP, -10.0, 0.8, 0.2)
		_:
			state = "idle"
			_chatter()


func _finish(what: String) -> void:
	if what == "smoke":
		_blunt(false)
	if what == "busk" and role == "alf" and state == "play":
		state = "idle"
		if folk:
			folk.guitar_stopped(self)
	if state == "sit":
		state = "idle"


## A honey blunt: in hand by the mouth, a puff of smoke every few seconds.
func _blunt(on: bool) -> void:
	var b: Node3D = _alive(extra.get("blunt"))
	if on and b == null and ResourceLoader.exists("res://assets/models/props/honey_blunt.glb"):
		# Alf already has the green prop in his mouth mesh. Use a marker
		# for the exhale instead of stacking a second joint on top of it.
		b = Node3D.new() if role == "alf" or role == "farm_alf" else (load("res://assets/models/props/honey_blunt.glb") as PackedScene).instantiate()
		b.scale = Vector3.ONE * 0.16 * maxf(height, 0.8)
		b.position = Vector3(height * 0.12, height * 0.74, height * 0.2)
		b.rotation = Vector3(0.3, 0.4, 1.2)
		var lip: Node3D = face_pose.smoke_socket() if face_pose else null
		if lip:
			b.scale = Vector3.ONE * 0.16
			b.position = Vector3(0.01, -0.01, 0.025)
			lip.add_child(b)
		else:
			model_root.add_child(b)
		extra["blunt"] = b
	elif not on and b:
		b.queue_free()
		extra.erase("blunt")


func _smoking() -> void:
	if clock < extra.get("next_puff", 0.0) or (speech and speech.voice.playing):
		return
	extra["next_puff"] = clock + randf_range(2.5, 4.5)
	var pose := _current_face()
	if pose:
		pose.puff()
	get_tree().create_timer(0.78, false).timeout.connect(_exhale_smoke)


func _exhale_smoke() -> void:
	if hidden_for_player or state == "down" or not is_instance_valid(_alive(extra.get("blunt"))):
		return
	var jug: Node = extra.get("booze")
	if is_instance_valid(jug) and jug.get("trick") != "":
		return
	extra["puffs"] = extra.get("puffs", 0) + 1
	var lip: Node3D = face_pose.smoke_socket() if face_pose else null
	var at := lip.global_position if lip else model_root.to_global(Vector3(0, height * 0.82, height * 0.28))
	var direction := (Vector3(sin(facing), 0, cos(facing)) * .44 + Vector3.UP * .80).normalized()
	var plume := Smoke.new().build(Vector3.ZERO,"exhale")
	plume.top_level = true
	model_root.add_child(plume)
	plume.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,direction)),at)

	if randf() < 0.35 and not speech.speaking():
		_ambient_say(Folk.pick(["*puff*... far out.", "Mmm. Honey kush.", "*cough cough*", "Whoa.", "This is the good stuff, man."]))


func _on_the_way(_what: String) -> void:
	if role == "alf" and clock > extra.get("next_whistle", 3.0):            # a few whistled notes as he goes
		var k: int = extra.get("w", 0)
		Sfx.play_stream(Synth.whistle(Synth.note(880.0, [0, 2, 4, 2, 3, 1][k % 6])), global_position + Vector3.UP, -18.0)
		extra["w"] = k + 1
		extra["next_whistle"] = clock + (0.32 if k % 6 != 5 else randf_range(8.0, 14.0))
	elif clock > next_line + 8.0 and not speech.speaking() and randf() < 0.002:
		_ambient_say(Folk.line(role))


func _chatter() -> void:
	if role == "cowfolk":
		# The fortress rotates their individually authored local lines.
		# Never substitute a generic species "..." after a trade greeting.
		return
	if clock > next_line and not speech.speaking():
		_ambient_say(Folk.line(role))


func _pets() -> Array:
	if not folk:
		return []
	# Do not pursue or react to players inside the private wood. The kids
	# retain their own existing pursuit/hide-and-seek behavior.
	return folk.pets().filter(func(p): return HOME_PRIVACY.foot_allowed(role,p.global_position))


func _nearest_pet(radius: float, only := []) -> Node3D:
	var best: Node3D = null; var bd := radius
	for p in _pets():
		if not only.is_empty() and not only.has(p.char_name):
			continue
		var d: float = p.global_position.distance_to(global_position)
		if d < bd:
			bd = d; best = p
	return best


# ---------------------------------------------------------------- Carl: only has eyes for Stiffles and Larry

func _carl() -> Vector3:
	var crush := _nearest_pet(9.0, ["Stiffles", "Larry"])           # (he hangs about his own corner otherwise)
	# someone else coming over to chat: a pointed turn of the back
	var pest := _nearest_pet(2.4)
	if pest and not ["Stiffles", "Larry"].has(pest.char_name):
		var away := global_position - pest.global_position; away.y = 0
		facing = atan2(away.x, away.z)
		if clock > next_line - 5.0 and not speech.speaking():
			say(Folk.pick(Folk.CARL_SHUN))
		return away.normalized() * speed * 0.6
	if crush == null or not mischief():
		return _routine(0.7)
	state = "follow"
	var to := crush.global_position - global_position; to.y = 0
	if not speech.speaking() and clock > next_line:
		say(Folk.pick(Folk.CARL_FLIRT).replace("{who}", crush.char_name))
		_hearts()
		Anime.emote(self, "hearts")
	if to.length() < 1.9:
		facing = atan2(to.x, to.z)
		return Vector3.ZERO
	return to.normalized() * speed * clampf(to.length() / 3.0, 0.5, 1.6)


func _hearts() -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true; p.amount = 8; p.lifetime = 1.4; p.explosiveness = 0.7
	p.direction = Vector3.UP; p.spread = 35; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, 0.3, 0)
	var q := QuadMesh.new(); q.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new(); m.albedo_texture = Folk.heart_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m; p.mesh = q
	p.position.y = height * 0.9
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- Belton: the only one who helps

func _belton() -> Vector3:
	var bully: Npc = folk.chick_bothering(global_position, 24.0) if folk else null
	if bully:
		state = "rescue"
		var to := bully.global_position - global_position; to.y = 0
		if to.length() < 1.3:
			if clock > extra.get("next_punch", 0.0):
				extra["next_punch"] = clock + 0.7
				bully.fling(to.normalized() * 9.0 + Vector3.UP * 6.0)
				Anime.emote(self, "anger", 1.0)
				play_act()
				squash = -0.2
				Sfx.play("punch", bully.global_position, 0.0, 0.9, 0.35)
				if not speech.speaking() or randf() < 0.4:
					say(Folk.pick(Folk.BELTON_PUNCH))
			facing = atan2(to.x, to.z)
			return Vector3.ZERO
		return to.normalized() * speed * 2.2
	return _routine(0.8)


# ---------------------------------------------------------------- Alf: whistles; sometimes plays his guitar

func _alf(_dt: float) -> Vector3:
	if extra.get("guitar_override",false):
		if clock > state_until:
			state = "idle"
			folk.guitar_stopped(self)
			extra.erase("guitar_override")
			if not extra.get("guitar_ambient",false):
				say(Folk.pick(Folk.ALF_AFTER))
			extra.erase("guitar_ambient")
			return Vector3.ZERO
		state = "play"
		_play_tune()
		return Vector3.ZERO
	return _routine(0.7)


func _play_tune() -> void:
	if not ALF_GUITAR.Tune.cue(global_position,extra,clock):
		return
	if guitar_visual:
		guitar_visual.tap_note()
	elif randf() < 0.08:
		play_act()
	if role=="alf" and is_instance_valid(folk) and is_instance_valid(folk.main) and is_instance_valid(folk.main.get("quests")):
		folk.main.quests.alf_rehearsal_note(self)


func start_guitar(secs := 10.0, ambient := false, manual := true) -> void:
	if role == "alf" and not guitar_visual and has_visual():
		guitar_visual = ALF_GUITAR.make_for(self,model)
	state = "play"
	state_until = clock + secs
	extra["note_i"] = 0
	extra["guitar_override"] = manual
	extra["guitar_ambient"] = ambient
	if ambient:
		_ambient_say(Folk.pick(Folk.ALF_PLAY))
	else:
		say(Folk.pick(Folk.ALF_PLAY))
	if folk:
		folk.guitar_started(self)


func settle_for_guitar(alf: Npc) -> void:
	listening_to = alf
	extra["listen_until"] = clock + randf_range(6.5,9.5)
	for key in ["grudge","grudge_until","foe","foe_until","hit_by","seek",
			"seek_until","mischief_until","mark"]:
		extra.erase(key)
	if role == "cheeks":
		victim = null
	# An NPC, not the player, loses its timed aggression. End also removes
	# boxing glove visuals and lets the walk return cleanly.
	if power != "":
		var was_giant := power == "giant"
		Powers.end(self)
		if was_giant and model:
			model.scale = Vector3.ONE * height



# ---------------------------------------------------------------- Ralph: flips everybody off and laughs about it

func _ralph() -> Vector3:
	var mark: Node3D = _alive(extra.get("mark"))
	if mark and is_instance_valid(mark):                             # running up to someone for a close one
		var to := mark.global_position - global_position; to.y = 0
		if to.length() < 1.4 or clock > state_until:
			extra.erase("mark")
			facing = atan2(to.x, to.z)
			if to.length() < 2.5:
				flip(mark)
			return Vector3.ZERO
		state = "walk"
		return to.normalized() * speed * 2.4
	if mischief() and clock > extra.get("next_run", 0.0):              # now and then he goes looking for you
		extra["next_run"] = clock + randf_range(22.0, 40.0)
		var p := _nearest_pet(15.0)
		if p:
			extra["mark"] = p
			if p.global_position.distance_to(global_position)>2.9:
				var giggle := load("res://assets/audio/bog/ralph_giggle_02.ogg") as AudioStream
				if giggle:Sfx.play_stream(giggle,global_position+Vector3.UP*height*.8,-7.,voice_pitch,"Voice",18.,3.)
			state_until = clock + 7.0
			return Vector3.ZERO
	if clock > extra.get("next_flip", 6.0):                          # whoever's about, from where he stands
		extra["next_flip"] = clock + randf_range(18.0, 35.0)
		if randf() < 0.15 and folk and Specials.use(self, folk.main, "weed"):   # (now and then: the honey weed instead)
			return Vector3.ZERO
		var who: Node3D = _nearest_pet(4.5)
		if who == null:
			for n in folk.all if folk else []:
				if n != self and n.visible and n.global_position.distance_to(global_position) < 6.0:
					who = n
					break
		if who:
			var d := who.global_position - global_position
			facing = atan2(d.x, d.z)
			flip(who)
			return Vector3.ZERO
	return _routine(0.9)


## The bird: his sign pops up, he chuckles, he's very pleased with himself.
func flip(who: Node3D) -> void:
	extra["flips"] = extra.get("flips", 0) + 1
	var nm: String = who.get("char_name") if who.get("char_name") else "pal"
	say(Folk.pick(Folk.RALPH_FLIP).replace("{who}", nm))
	play_act()
	Sfx.play_stream(Folk.voice("chuckle"), global_position + Vector3.UP * height, -4.0, randf_range(0.95, 1.1), "Voice")
	squash = 0.25
	_bird()
	extra["laugh_until"] = clock + 2.6
	get_tree().create_timer(0.55, false).timeout.connect(func():             # the finger, then the LAUGH
		if is_instance_valid(self) and anim and anim.has_animation("laugh"):
			hold("laugh", 2.0))
	if folk:
		folk.flipped(who)
		if who is Pet and folk.main:
			folk.main.react(who, "...REALLY?!", Color(0.35, 0.75, 0.3))


## The sign that goes with it.
func _bird() -> void:
	var sign := Sprite3D.new()
	sign.texture = Folk.bird_texture()
	sign.pixel_size = 0.006
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = true
	sign.render_priority = 9
	sign.position = Vector3(0.45, height + 0.15, 0)
	add_child(sign)
	sign.scale = Vector3.ONE * 0.2
	var tw := sign.create_tween()
	tw.tween_property(sign, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 3:                                                         # jabbed, jabbed, jabbed
		tw.tween_property(sign, "position:y", height + 0.3, 0.12)
		tw.tween_property(sign, "position:y", height + 0.15, 0.12)
	tw.tween_interval(0.6)
	tw.tween_property(sign, "scale", Vector3.ZERO, 0.15)
	tw.tween_callback(sign.queue_free)


# ---------------------------------------------------------------- stall keepers: behind the counter, calling out

const CALLS := {"honey": ["Honey! Fresh honey!", "Honey, sweet as anything!", "Get your honey here! Cat-free!"],
	"gloves": ["Gloves! Get your gloves!", "Feeling punchy? Gloves here!", "Boxing gloves, slightly used!"],
	"noodles": ["Hot noodles! Hot!", "Noodles! Slurp-worthy!", "Noodles for the climb!"]}

func _keeper() -> Vector3:
	state = "idle"
	facing = lerp_angle(facing, extra.get("face", 0.0), 0.05)
	_serve(extra.get("calls", ""))
	if clock > next_line and not speech.speaking() and not get_meta("retail_scenic",false):
		if has_meta("high_lake_merchant"):
			_ambient_say(Folk.SHOP.get(extra.get("calls",""),{}).get("pitch","Shops open!"))
		else:
			_ambient_say(Folk.pick(CALLS.get(extra.get("calls", ""), Folk.LINES["keeper"])))
	var to := home - global_position; to.y = 0
	if has_meta("high_lake_merchant") and to.length()<=.2 and _nearest_pet(30.)!=null and clock>=act_until and clock>=float(extra.get("market_next_work",0.)):
		var sequence:Array=extra.get("market_gestures",["fidget"])
		var index:int=extra.get("market_work_count",0)
		var clip:String=sequence[index%sequence.size()]
		if anim!=null and anim.has_animation(clip):
			var duration:float=anim.get_animation(clip).length
			hold(clip,duration+(.22 if clip=="crouch" else .02))
			extra["market_work_count"]=index+1
			extra["market_next_work"]=clock+duration+2.0+fposmod(float(extra.get("market_index",0))*1.13,2.1)
	return to * 2.0 if to.length() > 0.2 else Vector3.ZERO


## Off to put out a new pot where one got smashed: walk over, reach behind, and there it is.
func _replace_pot() -> Vector3:
	var pot = _alive(extra.get("replace"))
	if pot == null or not pot.broken:
		extra.erase("replace")
		return Vector3.ZERO
	var to: Vector3 = pot.global_position - global_position; to.y = 0
	if to.length() > 1.0:
		state = "walk"
		if clock - extra.get("replace_since", clock) > 25.0:               # can't get there: give up
			extra.erase("replace"); extra.erase("replace_since")
			pot.replacer = null
			return Vector3.ZERO
		if not extra.has("replace_since"):
			extra["replace_since"] = clock
		return to.normalized() * speed
	state = "idle"
	facing = atan2(to.x, to.z)
	play_act()
	pot.put_back(self)
	say(Folk.pick(["There we go.", "Good as new.", "Who keeps BREAKING these?", "*sigh* Again.", "Ta-da!"]))
	extra.erase("replace"); extra.erase("replace_since")
	return Vector3.ZERO


## Alf's patch got trampled: he wanders over, stands in the middle, whistles, and up it all springs.
func _tend_patch() -> Vector3:
	var weed = extra.get("tend")
	if not is_instance_valid(weed) or not weed.needs_tending():
		extra.erase("tend"); extra.erase("tend_since")
		return Vector3.ZERO
	if not extra.has("tend_since"):
		extra["tend_since"] = clock
		if state == "play":
			state = "idle"
			extra.erase("guitar_override")
			extra.erase("guitar_ambient")
			if folk:
				folk.guitar_stopped(self)
		say(Folk.pick(["Aw, man. Who trampled my babies?", "Not cool, dudes. NOT cool.", "Hang on, little buddies, I'm coming."]))
	var to: Vector3 = weed.centre - global_position; to.y = 0
	if to.length() > 1.5 and clock - extra["tend_since"] < 30.0:
		state = "walk"
		return to.normalized() * speed
	state = "idle"
	facing = atan2(to.x, to.z) if to.length() > 0.1 else facing
	weed.whistle_up(global_position)
	Anime.emote(self, "sparkle", 1.6)
	say(Folk.pick(["*fweet fweeeet* ...up you get.", "*whistles* There we go. Nobody saw nothing.", "*fweeeet* Good as new, man."]))
	extra.erase("tend"); extra.erase("tend_since")
	extra["next_tend"] = clock + 20.0
	return Vector3.ZERO


# ---------------------------------------------------------------- Ja-Wu, who guards the jui jui (say "Jaw-Woo")

var whacks := 0                     # (tests)

## He potters from bush to bush, puffing his pipe. Anyone who comes in among the jui jui (a player, a
## cat after a berry) gets chased off with his stick: up it goes, WHACK, over they go.
func _herder() -> Vector3:
	var grove=extra.get("grove")
	if not is_instance_valid(grove):return Vector3.ZERO
	var region:String=grove.guard_region(self)
	if not grove.guard_ready(region):return Vector3.ZERO
	_stick()
	var foe=_alive(extra.get("foe"))
	var still_guarded:bool=is_instance_valid(foe) and grove.guarded(foe.global_position,region)
	if is_instance_valid(foe) and (not grove.local_chase(self,foe,region,true) or not still_guarded and clock>extra.get("chase_until",0.0)):
		say(Folk.pick(["And STAY out!","Hrmph. Thieves.","Go on! Git!"]))
		extra.erase("foe");foe=null
	if foe==null:
		foe=_herder_foe(grove,region)
		if is_instance_valid(foe):
			extra["foe"]=foe
			say(Folk.pick(["HEY! Get away from my jui jui!","OI! Those are MINE!","Thief! THIEF!"]))
			Anime.emote(self,"anger",1.4)
	if is_instance_valid(foe):
		if grove.guarded(foe.global_position,region):extra["chase_until"]=clock+2.5
		var to:Vector3=foe.global_position-global_position;to.y=0
		facing=atan2(to.x,to.z)
		if to.length()<1.5:
			if clock>extra.get("next_whack",0.0):
				extra["next_whack"]=clock+1.6
				play_act();whacks+=1
				preload("res://scripts/jui_foley.gd").stick_swing(self)
				var dir:=to.normalized()
				get_tree().create_timer(.42,false).timeout.connect(func():_whack(foe,dir))
			state="idle";return Vector3.ZERO
		if not grove.safe_step(self,to):
			extra.erase("foe");state="idle";return Vector3.ZERO
		state="walk";return to.normalized()*speed*1.7
	# Actual local tending stroll. Region changes belong to the grove's
	# visibility scheduler; this role never teleports or hops across ledges.
	var points:Array=grove.guard_points(region)
	if points.is_empty():return Vector3.ZERO
	var i:int=extra.get("bush_i",0)%points.size()
	var to2:Vector3=points[i]-global_position;to2.y=0
	if to2.length()>1.0 and grove.safe_step(self,to2):
		state="walk";return to2.normalized()*speed*.6
	state="idle"
	if not extra.has("tend_until"):extra["tend_until"]=clock+randf_range(8.,16.)
	if clock>extra["tend_until"]:
		extra.erase("tend_until");extra["bush_i"]=(i+1)%points.size()
	return Vector3.ZERO


## Trying to get somewhere and not getting anywhere (a ledge, a bank): a little hop up and over.
func _hop_if_stuck() -> void:
	if clock < extra.get("stuck_check", 0.0):
		return
	var was: Vector3 = extra.get("stuck_at", global_position + Vector3(9, 0, 9))
	extra["stuck_at"] = global_position
	extra["stuck_check"] = clock + 0.5
	if global_position.distance_to(was) < 0.25 and is_on_floor():
		velocity.y = 5.0
		squash = -0.2


## Whoever's in among the bushes: a player, or a cat after the berries.
func _herder_foe(grove,region:String) -> Node3D:
	var best: Node3D = null; var bd := INF
	var who: Array = folk.pets() if folk else []
	if folk:
		for n in folk.all:
			if n.role == "cat" and not n.hidden_for_player:
				who.append(n)
	for p in who:
		if not is_instance_valid(p) or not p.visible or not grove.local_chase(self,p,region):
			continue
		var d: float = p.global_position.distance_to(global_position)
		if d < bd:
			bd = d; best = p
	return best


func _whack(foe, dir: Vector3) -> void:
	# A committed stick swing may miss a Pet if the target sidesteps, is
	# replaced, or steps behind cover. Do not turn rejected health
	# contact into a fallback knockdown, impact sound or LAN whack.
	if puppet:return
	if not is_instance_valid(foe) or foe.global_position.distance_to(global_position) > 2.3:return
	if foe is Pet and (role!="herder" or extra.get("foe")!=foe or not townfolk_contact(foe,dir,2.3)):return
	var grove=extra.get("grove")
	if is_instance_valid(grove) and not grove.local_chase(self,foe,grove.guard_region(self),true):return
	if foe is Pet and not townfolk_damage(foe,dir,1.1,"herder"):return
	if not preload("res://scripts/jui_foley.gd").stick_impact(foe.global_position+Vector3.UP):
		Sfx.play("punch", foe.global_position + Vector3.UP, -2.0, 0.8, 0.2)
	if foe is Pet:
		if is_instance_valid(grove) and grove.has_method("record_lan_whack"):grove.record_lan_whack(foe)
		if folk and folk.main:
			folk.main.react(foe, "OUCH!!", Color(0.9, 0.3, 0.2))
			if folk.main.narrator:
				folk.main.narrator.beat("herder", foe)
	elif foe is Npc:
		foe.get_hit(dir, 0.9, self)


## His stick, in his right hand (it comes up with the arm on a whack).
func _stick() -> void:
	if is_instance_valid(extra.get("stick_node")):
		return
	extra["stick"] = true
	var skel := _find_skeleton(model)
	var stick := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.018; cm.bottom_radius = 0.025; cm.height = 0.75
	cm.material = Mats.wood(); stick.mesh = cm
	extra["stick_node"]=stick
	if skel and skel.find_bone("forearm.R") >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = "forearm.R"
		skel.add_child(ba)
		stick.position = Vector3(0, 0.3, 0)                                 # (from the hand on along the arm)
		ba.add_child(stick)
	else:
		stick.position = Vector3(0.3, 0.55, 0.1) * height
		stick.scale = Vector3.ONE * height
		model_root.add_child(stick)


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null


# ---------------------------------------------------------------- the cats and the jui jui

var swaps := 0                      # (tests: how many times the berry's changed paws)

## A cat sneaks into the nearest jui jui bush for a berry; the other cat sees, and the chase is on.
func berry_run() -> bool:
	var grove = folk.main.level.jui if folk and folk.main and folk.main.level else null
	if grove == null:
		return false
	var nb: Array = grove.nearest(global_position,"legacy")
	if nb[0] == null or nb[1] > 70.0:
		return false
	extra["berry_run"] = "go"
	extra["bush"] = nb[0]
	extra["run_until"] = clock + 40.0
	say(Folk.pick(["Ooh, jui jui...", "*sniff* Berries.", "Just one. Nobody'll miss one."]))
	return true


func _berry_games() -> Vector3:
	var other: Npc = null
	for n in folk.all:
		if n.role == "cat" and n != self and not n.hidden_for_player and not n.extra.has("rare_grove_visit"):
			other = n
	if extra.get("berry_run", "") == "go":                               # creeping in for one
		var to: Vector3 = extra["bush"] - global_position; to.y = 0
		if clock > extra["run_until"]:
			_end_berry_games(other)
			return Vector3.ZERO
		if to.length() > 1.2:
			state = "walk"
			return to.normalized() * speed * 0.8
		_swap(false)                                                     # (the empty-pawed chef: he's the thief)
		play_act()
		_hold_berry(true)
		say(Folk.pick(["Got one!", "Jui jui! Mine!", "Hee hee!"]))
		extra["berry_run"] = "run"
		extra["run_until"] = clock + randf_range(12.0, 18.0)
		if other and not other.extra.has("berry_run"):
			other.extra["chase"] = self
			other.extra["run_until"] = extra["run_until"]
			other.say(Folk.pick(["HEY! Share!", "Is that a jui jui?!", "Give me THAT!"]))
		return Vector3.ZERO
	if clock > extra.get("run_until", 0.0):                              # the chase is over: whoever has it eats it
		if extra.has("berry"):
			say(Folk.pick(["*munch munch*", "Mmm. Worth it.", "*smug chewing*"]))
			chew(true)
		_end_berry_games(other)
		return Vector3.ZERO
	if extra.has("chase"):                                               # after the one with the berry
		var them = _alive(extra["chase"])
		if them == null:
			_end_berry_games(other)
			return Vector3.ZERO
		var to2: Vector3 = them.global_position - global_position; to2.y = 0
		if to2.length() < 1.0 and clock > extra.get("swap_t", 0.0):      # snatched!
			them._hold_berry(false)
			_swap(false)
			play_act()                                                   # the thief's grab
			_hold_berry(true)
			swaps += 1
			extra.erase("chase"); extra["berry_run"] = "run"
			them.extra.erase("berry_run"); them.extra["chase"] = self
			them.extra["swap_t"] = clock + 1.5
			them.extra["run_until"] = extra["run_until"]
			say(Folk.pick(["MINE now!", "Ha! Got it!", "Gimme!"]))
			them.say(Folk.pick(["Hey!", "GIVE IT BACK!", "No fair!"]))
			return Vector3.ZERO
		state = "walk"
		return to2.normalized() * speed * 1.55
	# running off with it: away from the other one, round in loops
	var away := Vector3(1, 0, 0)
	if other:
		away = global_position - other.global_position; away.y = 0
		away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	var loop := Vector3(-away.z, 0, away.x) * 0.8
	var back: Vector3 = extra.get("den", home) - global_position; back.y = 0
	var steer := away + loop + (back * 0.04 if back.length() > 18.0 else Vector3.ZERO)
	state = "walk"
	return steer.normalized() * speed * 1.45


func _end_berry_games(other: Npc) -> void:
	_hold_berry(false)
	extra.erase("berry_run"); extra.erase("chase"); extra.erase("bush")
	extra["next_steal"] = clock + randf_range(30.0, 60.0)
	if other and (other.extra.has("chase") or other.extra.has("berry_run")):
		other._hold_berry(false)
		other.extra.erase("berry_run"); other.extra.erase("chase")
		other.extra["next_steal"] = other.clock + randf_range(30.0, 60.0)


# ---------------------------------------------------------------- the Honey Patrol

## Officer Brock: wandering his beat with an ice cream, confiscating stray jui jui (and eating them), and
## climbing back on the wagon when it's time to patrol. He never stops a fight.
func _cop() -> Vector3:
	if extra.has("board"):
		var pt = extra.get("patrol")
		if pt:
			var to: Vector3 = pt.seat.global_position - global_position; to.y = 0
			# First walk back up the same street instead of trying to board
			# through the gate jamb or from the other side of the wagon.
			if extra.has("walking_route") and global_position.z < path[0].z - 0.6:
				var via: Vector3 = path[0] - global_position
				via.y = 0.0
				state = "walk"
				return via.normalized() * speed * 1.28
			if to.length() < 1.6:
				pt.board()
				return Vector3.ZERO
			state = "walk"
			return to.normalized() * speed * 1.2
	var pu = _alive(extra.get("confiscate"))
	if pu != null and (not pu.visible or pu.falling >= 0.0 or clock > extra.get("confiscate_until", 0.0)):
		pu = null
	if pu == null:
		extra.erase("confiscate")
		return _walk_authored_route(0.88) if extra.has("walking_route") else _wander(0.5)
	var to2: Vector3 = pu.global_position - global_position; to2.y = 0
	if to2.length() < 0.8:
		pu.confiscate(self)
		extra.erase("confiscate")
		return Vector3.ZERO
	state = "walk"
	return to2.normalized() * speed * 1.3

var confiscated := 0                # (tests)


## Moo Shu: stands in the wagon's shafts, and walks on ahead of it when it's pulled round town.
func _yak() -> Vector3:
	var to: Vector3 = extra.get("pull_to", home) - global_position; to.y = 0
	if to.length() < 0.2:
		state = "idle"
		facing = lerp_angle(facing, extra.get("face", facing), 0.1)
		_chatter()
		return Vector3.ZERO
	state = "walk"
	return to.normalized() * minf(speed, to.length() * 2.5)


## Officer Brock's ice cream cone, held up in front (a scoop of honey on top).
func ice_cream(on: bool) -> void:
	var c = _alive(extra.get("cone"))
	if on and c == null:
		c = Node3D.new(); c.name = "IceCream"
		var cone := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.05; cm.bottom_radius = 0.0; cm.height = 0.16
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.85, 0.62, 0.32); cm.material = wm
		cone.mesh = cm
		c.add_child(cone)
		var scoop := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.06; sm.height = 0.11
		var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1.0, 0.82, 0.35); sm.material = hm
		scoop.mesh = sm; scoop.position.y = 0.09
		c.add_child(scoop)
		if _brock_patrol and has_visual():
			var sk := _find_skeleton(model)
			var grip := BoneAttachment3D.new()
			grip.name = "ConeGrip"
			grip.bone_name = "paw_digits.R"
			sk.add_child(grip)
			# Cancel the authored joint roll, retain the wrist's actual swing.
			var joint := sk.get_bone_global_rest(sk.find_bone(grip.bone_name))
			c.transform = Transform3D(joint.basis.inverse(), joint.basis.inverse() * Vector3(.006, .046, .008))
			c.scale /= height
			grip.add_child(c)
		else:
			c.position = Vector3(height * 0.2, height * 0.42, height * 0.3)
			model_root.add_child(c)
		extra["cone"] = c
	elif not on and c != null:
		if c.get_parent() is BoneAttachment3D:
			c.get_parent().queue_free()
		else:
			c.queue_free()
		extra.erase("cone")


## A jui jui held up over the head (or not).
func _hold_berry(on: bool) -> void:
	var b = _alive(extra.get("berry"))
	if on and b == null:
		b = JuiGrove.berry_model(0.28)
		b.position = Vector3(0, height * 0.95, height * 0.12)
		model_root.add_child(b)
		extra["berry"] = b
	elif not on and b != null:
		b.queue_free()
		extra.erase("berry")


# ---------------------------------------------------------------- the honey-thief cats

var alt: Node3D                     # a second body (the cats: one empty-pawed, one hugging a honey jar)
var alt_anim: AnimationPlayer
var main_anim: AnimationPlayer

func alt_model(model_name: String) -> void:
	_alt_key=model_name
	if has_visual() and not _deferred_chef_alt():_mount_alt(model_name)

# Only these two ordinary thieves have a hidden second carry body. The
# visible idle rig is independent; Brock's seated body and other variants
# retain their existing eager semantics.
func _deferred_chef_alt()->bool:
	return stream_visual and role=="cat" and _alt_key=="cat_honey" and _visual_def.get("model")=="cat_frantic"

func chef_alt_wanted()->bool:
	if not _deferred_chef_alt() or not has_visual() or is_instance_valid(alt) or hidden_for_player:return false
	if _use_alt or extra.get("carrying",false):return true
	if puppet:return false
	# A live target or imminent authored theft interval predicts the carry
	# animation, rather than loading a hidden jar whenever a town is visited.
	if is_instance_valid(extra.get("mark")):return true
	return not extra.has("rare_grove_visit") and not extra.has("berry_run") and not extra.has("chase") and clock>=float(extra.get("next_steal",30.0))-4.0

func mount_chef_alt(bundle:PackedScene=null)->void:
	if not _deferred_chef_alt() or not has_visual() or is_instance_valid(alt):return
	_mount_alt(_alt_key,bundle)
	if is_instance_valid(alt):
		for g:GeometryInstance3D in alt.find_children("*","GeometryInstance3D",true,false):
			if g.visibility_range_end<=0.0:
				g.visibility_range_end=maxf(135.0,height*75.0)
				g.visibility_range_end_margin=5.0

func _mount_alt(model_name: String,bundle:PackedScene=null) -> void:
	var path := "res://assets/models/folk/%s.glb" % model_name
	if not ResourceLoader.exists(path):
		return
	if bundle==null:bundle=load(path) as PackedScene
	if bundle==null:return
	alt = bundle.instantiate()
	alt.scale = Vector3.ONE * height
	Anime.toonify(alt)
	alt.visible = false
	model_root.add_child(alt)
	alt_anim = _find_anim(alt)
	alt_face_pose = preload("res://scripts/face_pose.gd").on_model(alt, phase, model_name, self)
	if alt_anim and alt_face_pose and model_name == "cat_honey":
		_alt_reaction = TOWN_REACTION.attach(alt_face_pose.get_parent(), model_name, role)
	preload("res://scripts/character_walk.gd").apply(alt_anim, model_name)
	preload("res://scripts/visual/gait_continuity.gd").apply(alt_anim, model_name)
	main_anim = anim
	if alt_anim:
		for a in ["idle", "walk", "run", "sit"]:
			if alt_anim.has_animation(a):
				alt_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR


func _swap(to_alt: bool) -> void:
	_use_alt=to_alt
	# Actual immediate theft (or restored carrying) must show its real jar
	# model before animation/state changes. A missed prefetch may still
	# synchronously load here, never on ordinary appearance.
	if to_alt and not is_instance_valid(alt):mount_chef_alt()
	if alt == null:
		return
	if alt.visible != to_alt:
		var previous := _current_reaction()
		if previous:
			previous.reset()
		if _ambient_until >= 0.0 and act_until == _ambient_until:
			act_until = 0.0
		_ambient_until = -1.0
	alt.visible = to_alt
	model.visible = not to_alt
	anim = alt_anim if to_alt else main_anim
	cur_anim = ""


func _farm_guard() -> Vector3:
	return _wander(.67)


func _farm_cat() -> Vector3:
	return FARM_CAPER.walk(self)


## Sneak up on a honey pot (or a player with honey), snatch it, and leg it back to the den with the jar.
## Catch them and bonk them (a head-butt, a charge, a scoot, a punch) and they drop it.
func _cat() -> Vector3:
	var den: Vector3 = extra.get("den", home)
	if extra.has("anti_escape"):
		var flight:Dictionary=extra.anti_escape
		var grove=flight.get("grove")
		var toward:Vector3=(flight.get("target",global_position)-global_position).slide(Vector3.UP)
		if clock>=flight.get("until",0.) or toward.length()<.35 or not is_instance_valid(grove) or not grove.safe_step(self,toward):
			extra.erase("anti_escape")
		else:
			state="walk"
			return toward.normalized()*speed*2.2
	if extra.has("berry_run") or extra.has("chase"):
		return _berry_games()
	if extra.get("carrying", false):                               # off home with it, fast
		var to := den - global_position; to.y = 0
		if to.length() < 1.0:
			var returned := _return_authored_honey()
			extra.erase("stolen_authored_honey")
			extra.erase("stolen_honey_anchor")
			extra.erase("stolen_from_pouch")
			extra["carrying"] = false
			_swap(false)
			extra["next_steal"] = clock + randf_range(35.0, 60.0)
			say("Oops. Must have dropped it!" if returned else Folk.pick(["Mmm. Stolen honey tastes best.", "*lick lick*", "All mine."]))
			if not returned:chew()
			return Vector3.ZERO
		state = "walk"
		return to.normalized() * speed * 1.6
	# Purrcy's optional grove outing never interrupts existing honey
	# theft/carrying or the original town berry chase. It stays on its
	# native local lane until the independent director can return him unseen.
	if extra.has("rare_grove_visit") and not extra.has("mark"):
		var visit:Dictionary=extra.rare_grove_visit
		var grove=visit.grove
		state="idle"
		if not is_instance_valid(grove) or not grove.guard_ready(visit.id):return Vector3.ZERO
		if clock<float(visit.pause_until):return Vector3.ZERO
		var toward:Vector3=(visit.points[int(visit.leg)]-global_position).slide(Vector3.UP)
		if toward.length()<.40:
			visit.leg=1-int(visit.leg);visit.pause_until=clock+1.25
			play_act()
			return Vector3.ZERO
		if grove.safe_step(self,toward):
			state="walk"
			return toward.normalized()*speed*.75
		return Vector3.ZERO
	var mark = _alive(extra.get("mark"))
	if mark == null:
		if clock < extra.get("next_steal", 30.0):
			state = "idle"
			var back := den - global_position; back.y = 0
			return back.normalized() * speed * 0.5 if back.length() > 1.5 else Vector3.ZERO
		extra["outings"] = extra.get("outings", 0) + 1
		if extra["outings"] % 2 == 0 and berry_run():                 # (every other time: a jui jui instead)
			return Vector3.ZERO
		mark = _steal_target()
		if mark == null:
			extra["next_steal"] = clock + 10.0
			return Vector3.ZERO
		extra["mark"] = mark
		extra["mark_until"] = clock + 30.0
		extra.erase("mark_gap")
		say(Folk.pick(["Ooh, honey...", "*sniff sniff*", "Nobody's looking..."]))
	if clock > extra.get("mark_until", 0.0):
		if not mark is Pet: extra["out_of_reach"] = extra.get("out_of_reach", []) + [mark.get_instance_id()]      # (something's in the way: another one, next time)
		extra.erase("mark")
		extra["next_steal"] = clock + (6.0 if extra.get("mark_blocked", false) else 20.0)
		extra.erase("mark_blocked")
		return Vector3.ZERO
	var to2: Vector3 = mark.global_position - global_position; to2.y = 0
	if to2.length() < extra.get("mark_gap", INF) - 0.4:
		extra["mark_gap"] = to2.length()
		extra["mark_gap_at"] = clock
	elif clock - extra.get("mark_gap_at", clock) > (15.0 if mark is Pet else 8.0):      # (no nearer for this long: there's a wall in the way, and nobody robs a wall)
		extra["mark_until"] = 0.0
		extra["mark_blocked"] = true
	if to2.length() < 1.2:
		extra.erase("mark")
		extra.erase("stolen_authored_honey")
		extra.erase("stolen_honey_anchor")
		extra.erase("stolen_from_pouch")
		if mark is Pet:
			var g = get_node_or_null("/root/Game")
			if g == null or not g.spend_honey(1,g.wallet_owner(mark)):
				extra["next_steal"] = clock + 15.0
				return Vector3.ZERO
			extra["stolen_from_pouch"] = true
			extra["stolen_pouch_seat"] = g.wallet_owner(mark)
			Anime.emote(mark, "shock", 1.4)
			if folk and folk.main:
				folk.main.react(mark, "MY HONEY?!", Color(0.6, 0.3, 0.9), true)
				if folk.main.narrator:
					folk.main.narrator.beat("cat", mark)
		else:
			if mark is HoneyPot:
				if mark.broken or mark.is_queued_for_deletion():
					return Vector3.ZERO
				extra["stolen_authored_honey"] = mark.collectible_id
				extra["stolen_honey_anchor"] = mark.global_position + Vector3.UP * 0.4
				mark.broken = true
			mark.queue_free()                                           # the pot itself
		_grabbed()
		return Vector3.ZERO
	state = "walk"
	return to2.normalized() * speed * (0.7 if to2.length() > 6.0 else 1.3)   # sneaking, then the pounce


## The thief can consume pouch honey, never make a required authored ID
## permanently inaccessible. Recover that same already-stolen item at
## its exact recorded native origin if the chase reached the den first.
func _return_authored_honey() -> bool:
	var id:=str(extra.get("stolen_authored_honey",""))
	var safe:Variant=extra.get("stolen_honey_anchor")
	if id.is_empty() or not safe is Vector3 or not safe.is_finite():return false
	for existing in get_tree().get_nodes_in_group("authored_honey_drop"):
		if existing is HoneyDrop and existing.collectible_id==id and not existing.collected and not existing.is_queued_for_deletion():return true
	var parent:=get_parent() as Node3D
	if not is_instance_valid(parent):return false
	var recovered:=HoneyDrop.new().build(parent.to_local(safe),id)
	recovered.persistence_fallback_world=safe
	parent.add_child(recovered)
	return true


func _steal_target() -> Node3D:
	var g = get_node_or_null("/root/Game")
	var near := _nearest_pet(30.0)
	if near == null:
		return null                                                        # (only when someone's about to see it)
	if g and g.honey_for(g.wallet_owner(near)) > 0 and randf() < 0.5:
		return near
	var best: Node3D = null; var bd := 35.0
	for pot in get_tree().get_nodes_in_group("honeypot"):
		var d: float = pot.global_position.distance_to(global_position)
		if d < bd and absf(pot.global_position.y - global_position.y) < 2.0 and not extra.get("out_of_reach", []).has(pot.get_instance_id()):
			bd = d; best = pot
	return best if best else (near if g and g.honey_for(g.wallet_owner(near)) > 0 else null)


func _grabbed() -> void:
	extra["carrying"] = true
	_swap(true)
	squash = 0.3
	if folk:
		folk.stolen += 1
	say(Folk.pick(["MINE!", "Thanks for the honey!", "Hehehe!", "Catch me if you can!"]))
	Sfx.play("pop", global_position, -4.0, 1.4)


func _drop_honey() -> void:
	extra["carrying"] = false
	_swap(false)
	extra["next_steal"] = clock + randf_range(25.0, 40.0)
	if folk:
		folk.recovered += 1
	say(Folk.pick(["MY HONEY!", "Noooo!", "Fine! FINE!"]))
	if folk and folk.main:
		folk.main.react(self, "NOOO!", Color(0.3, 0.6, 1.0))
	var parent := get_parent() as Node3D
	var at := parent.to_local(global_position + Vector3(0, 0.5, 0))
	var id := str(extra.get("stolen_authored_honey", ""))
	var safe_anchor: Variant = extra.get("stolen_honey_anchor")
	var drop := HoneyDrop.new().build(at, id)
	if extra.get("stolen_from_pouch",false):
		drop.add_to_group("recoverable_pouch_honey")
		drop.set_meta("stolen_pouch_seat",int(extra.get("stolen_pouch_seat",1)))
	parent.add_child(drop)
	drop.pop(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	if safe_anchor is Vector3:
		drop.persistence_fallback_world = safe_anchor
	extra.erase("stolen_authored_honey")
	extra.erase("stolen_honey_anchor")
	extra.erase("stolen_from_pouch")


# Presentation-only sample budget. A nearby seat's actual stock offer is
# refreshed at 10Hz rather than scanning all shop aliases every physics tick.
var _interaction_hint_frame:Dictionary={}
## Minding the shop: someone at the counter gets the pitch; B (interact) buys, if they've the gold.
func _serve(what: String, reach := 3.4) -> void:
	var customer := _nearest_pet(reach)
	var item:Dictionary=Folk.SHOP.get(what,{})
	if item.is_empty() or not is_instance_valid(folk.main) or folk.main.guest:return
	if not folk.is_active_counter(self,what):return
	# Pair each actual fresh B edge with the nearest pressed eligible seat.
	# An idle closer seat must not intercept any merchandise purchase.
	var buyer:Node3D=null
	var distance:=reach
	for pet in _pets():
		var slot:=Game.wallet_owner(pet)
		if what in ["insult","gloves"] and is_instance_valid(folk.main.get("quests")) and is_instance_valid(folk.main.quests.get("terrace_jobs")) and folk.main.quests.terrace_jobs.market.reserves_press(pet,what):continue
		if what=="flying" and is_instance_valid(folk.main.get("quests")) and is_instance_valid(folk.main.quests.get("terrace_jobs")) and folk.main.quests.terrace_jobs.reserves_walter_press(pet):continue
		var row=folk.main.player(slot)
		if row==null or row.pet!=pet or row.leaving or pet.roster_dormant or pet.bubble_visit!=null:continue
		if what=="market_map" and (not is_instance_valid(folk.main.quest_compass) or not folk.main.quest_compass.can_buy_fragment(slot,pet)):continue
		if pet.global_position.distance_to(global_position)<reach and not (item.has("power") and pet.has_node("SpicyJui")) and (not stream_visual or has_visual()) and Engine.get_physics_frames()-int(_interaction_hint_frame.get(slot,-1000))>=maxi(1,roundi(float(Engine.physics_ticks_per_second)*.1)):
			_interaction_hint_frame[slot]=Engine.get_physics_frames()
			var vendor:String=Folk.BOG_RETAIL.stock_vendor(what) if char_name==Folk.BOG_RETAIL.EXCHANGE else char_name
			var stock:Dictionary=folk.shop_stock.status(Folk.SHOP_STOCK.item_key(vendor,what))
			var service:bool={"Alf":"song","Ralph":"insult","Walter":"flying"}.get(char_name,"")==what
			if (service or (not stock.is_empty() and int(stock.quantity)>0)) and Folk.RETAIL_SITES.closed_seconds(folk.shop_stock,vendor)<=0:
				var verb:="Buy %s (%dg)"%[item.item,item.price]
				# These existing sellers can consume B through their own side job
				# before a sale. Until a single contextual selector exists, never
				# promise a purchase when their quest is available or owned by P.
				var q=folk.main.get("quests")
				if is_instance_valid(q) and q.has_method("_can_offer") and q.has_method("_offer_ready") and q.has_method("_job_pet"):
					for id in {"Alf":["alf_band_practice","alf_honey_weed"],"Ralph":["ralph_missing_creel"],"Belton":["belton_footwork"],"Walter":["walter_ground_school"],"Granny Ram":["granny_chimes"],"Gomez":["gomez_barrel"]}.get(char_name,[]):
						if (q._can_offer(id) and q._offer_ready(id,pet,self)) or (q.state.get(id)=="on" and q._job_pet(id)==pet):
							verb="Interact with "+char_name;break
				preload("res://scripts/ui/context_interaction_offers.gd").publish(pet,self,verb,"interact",reach)
		var press:float=pet.last_interact_t
		if press<=float(pet.get_meta("last_shop_press",-1.0)) or press<=extra.get("paid_at_"+str(slot),-1.0) or pet.power_t-press<0.0 or pet.power_t-press>=.25:continue
		var d:float=pet.global_position.distance_to(global_position)
		if d<distance:buyer=pet;distance=d
	if customer:
		# A purchase takes precedence over a closer bystander in split screen.
		if _town_reaction and (buyer or not extra.get("greeted", false)):
			_town_reaction.greet(buyer if buyer else customer)
		if not extra.get("greeted",false):
			extra["greeted"]=true
			say(folk.shop_pitch(self,what))
		if buyer:
			# One B edge can attempt one purchase even if adjoining counters overlap.
			buyer.set_meta("last_shop_press",buyer.last_interact_t)
			extra["paid_at_"+str(Game.wallet_owner(buyer))]=buyer.last_interact_t
			extra["sold_to"]=buyer
			folk.sell_as(self,what,buyer)
	else:
		extra["greeted"]=false


# ---------------------------------------------------------------- Medusa: gold for weather

const WEATHER_PRICE := 3
const TAROT_ACTIVATION := preload("res://scripts/tarot_medusa_activation.gd")

func _medusa() -> Vector3:
	var g = get_node_or_null("/root/Game")
	var main_ = folk.main if folk else null
	var customer := _nearest_pet(3.4)                                     # (at her table, or bounced back off it)
	# A newly found real Tarot key gets its own explicit interaction. Scan the
	# actual local seats instead of stealing a nearby second player's press.
	for pet in _pets():
		var pending:int=TAROT_ACTIVATION.pending_card(main_,self,pet)
		if pending>0 and pending!=2:
			preload("res://scripts/ui/context_interaction_offers.gd").publish(pet,self,"Activate Tarot #%d"%pending,"interact",TAROT_ACTIVATION.REACH)
		var card:int=TAROT_ACTIVATION.consume_interact(main_,self,pet)
		if card<=0:continue
		play_act()
		say("Your Tarot #%d is awake, darling. Mind what wakes with it."%card)
		if main_.has_method("_show_local_notice"):main_._show_local_notice(main_.player(Game.wallet_owner(pet)),"Tarot #%d activated"%card)
		return Vector3.ZERO
	if customer:
		var d := customer.global_position - global_position; d.y = 0
		facing = lerp_angle(facing, atan2(d.x, d.z), 0.1)
		var waiting_card:int=TAROT_ACTIVATION.pending_card(main_,self,customer)
		var greeting_key:String="greeted_tarot_"+str(Game.wallet_owner(customer))
		if waiting_card>0:
			if extra.get(greeting_key,0)!=waiting_card:
				extra[greeting_key]=waiting_card
				say("You brought me Moldfang’s card. Keep it safe, darling. We have more work ahead." if waiting_card==2 else "I know that card. Interact to activate Tarot #%d, darling."%waiting_card)
			return Vector3.ZERO
		preload("res://scripts/ui/context_interaction_offers.gd").publish(customer,self,"Change weather (3g)","interact",3.4)
		if not extra.get("greeted", false):
			extra["greeted"] = true
			say("Three gold and I'll change the sky, darling. (B to pay.)")
		var paid_at: float = customer.last_interact_t
		if paid_at > extra.get("paid_at_" + str(Game.wallet_owner(customer)), -1.0) and customer.power_t - paid_at < 0.25:
			extra["paid_at_" + str(Game.wallet_owner(customer))] = paid_at
			if g and g.spend_gold(WEATHER_PRICE,g.wallet_owner(customer)):
				cast()
			else:
				say(Folk.pick(["No gold, no weather, sweetie.", "Come back with three gold, darling.", "*hiss* Gold first."]))
	else:
		extra["greeted"] = false
		var passer := _nearest_pet(14.0)
		if passer and clock > extra.get("next_call", 0.0) and not speech.speaking():
			extra["next_call"] = clock + randf_range(18.0, 30.0)
			_ambient_say(Folk.pick(["Weather for sale! Three gold, darling!", "Bored of snow? Come see Medusa.", "Sunshine, blizzards... I do it all. *hiss*"]))
	return _wander(0.5)


## The spell: arms up, a rumble, a flash of purple light, and the sky turns.
func cast() -> void:
	play_act()
	extra["casts"] = extra.get("casts", 0) + 1
	var main_ = folk.main if folk else null
	var k := "snow"
	if main_ and main_.weather:
		k = main_.weather.next()
		if main_.has_method("folk_note"):
			main_.folk_note("Medusa changes the weather: %s!" % Weather.TITLE[k], global_position)
	say(Folk.pick(["Sky, CHANGE!", "Hsssss... there.", "Enjoy, darling.", "Weather, as ordered."]))
	Sfx.play("boom", global_position, -6.0, 0.6, 0.5)
	Sfx.play("bell", global_position, -4.0, 0.5)
	var flash := OmniLight3D.new(); flash.light_color = Color(0.7, 0.4, 1.0); flash.light_energy = 6.0; flash.omni_range = 9.0
	flash.position.y = height
	add_child(flash)
	var tw := flash.create_tween(); tw.tween_property(flash, "light_energy", 0.0, 1.2); tw.tween_callback(flash.queue_free)


# ---------------------------------------------------------------- Casey: always three sheets to the wind

func _casey() -> Vector3:
	# always drunk: flopped down on his backside for a bit, or up and staggering about, never in a straight line
	if clock > extra.get("next_hic", 4.0):
		extra["next_hic"] = clock + randf_range(3.0, 9.0)
		Sfx.play_stream(Folk.voice("hic"), global_position + Vector3.UP * height, -6.0, randf_range(0.9, 1.1), "Voice")
		squash = 0.2
		if randf() < 0.3 and not speech.speaking():
			say("*hic*")
	if extra.get("drunk", "sit") == "sit":
		state = "sit"
		if clock > extra.get("next_smoke", 20.0):                      # and now and then he sparks one up
			if not extra.has("blunt"):
				_blunt(true)
				extra["smoke_until"] = clock + 10.0
			elif clock > extra.get("smoke_until", 0.0):
				_blunt(false)
				extra["next_smoke"] = clock + randf_range(30.0, 50.0)
			else:
				_smoking()
		if clock > extra.get("drunk_until", randf_range(4.0, 9.0)):
			extra["drunk"] = "stagger"
			extra["drunk_until"] = clock + randf_range(7.0, 13.0)
			extra["heading"] = randf() * TAU
			say(Folk.pick(["Alright. Alright. I'm up.", "Whoa, who moved the ground?", "Where's the bar?"]))
		_chatter()
		return Vector3.ZERO
	if clock > extra.get("drunk_until", 0.0) and randf() < 0.02:     # down he goes again
		extra["drunk"] = "sit"
		extra["drunk_until"] = clock + randf_range(8.0, 16.0)
		squash = 0.35
		Sfx.play_near("thud", global_position, 10.0, -18.0, 0.94)
		say(Folk.pick(["*flump*", "I'll just... sit here a sec.", "Ground's comfy."]))
		return Vector3.ZERO
	state = "walk"
	# weaving: the heading swings back and forth, drifts, and turns him round if he wanders too far from home
	var h: float = extra.get("heading", 0.0)
	var away := global_position - home; away.y = 0
	if away.length() > roam:
		h = lerp_angle(h, atan2(-away.x, -away.z), 0.03)
	h += sin(clock * 0.37) * 0.01
	extra["heading"] = h
	var weave := h + sin(clock * 1.7) * 0.9 + sin(clock * 0.63 + 1.0) * 0.6
	var pace := 0.55 + 0.45 * absf(sin(clock * 0.9))                   # speeding up, slowing down
	if clock > extra.get("next_stumble", 5.0):                          # a big lurch sideways
		extra["next_stumble"] = clock + randf_range(3.0, 7.0)
		velocity += Vector3(cos(weave), 0, -sin(weave)) * randf_range(-3.0, 3.0)
		squash = -0.15
	_chatter()
	return Vector3(sin(weave), 0, cos(weave)) * speed * pace


# ---------------------------------------------------------------- Cheeks and the chicks

func _cheeks() -> Vector3:
	if victim and is_instance_valid(victim):
		var d := victim.global_position.distance_to(global_position)
		if clock > state_until or d > 20.0:                          # they've had their fun (or lost you)
			victim = null
			say(Folk.pick(Folk.CHEEKS_RECALL))
			return Vector3.ZERO
		var to := victim.global_position - global_position; to.y = 0
		facing = atan2(to.x, to.z)
		return Vector3.ZERO if to.length() < 5.0 else to.normalized() * speed * 0.8
	var spotted := _nearest_pet(9.0) if mischief() else null
	if spotted and clock > extra.get("cool", 6.0):
		victim = spotted
		state = "harass"
		state_until = clock + 9.0
		extra["cool"] = clock + 22.0
		say(Folk.pick(Folk.CHEEKS_ORDER).replace("{who}", spotted.char_name))
		Anime.emote(self, "shock")
		play_act()
		squash = -0.3
		return Vector3.ZERO
	return _routine(0.75)


func _chick(dt: float) -> Vector3:
	var command: Dictionary = extra.get("player_drill",{})
	if not command.is_empty():
		var caller = command.get("caller")
		if is_instance_valid(caller) and caller.controlled and not caller.puppet and not caller.fainted \
				and is_instance_valid(leader) and leader.hidden_for_player \
				and caller.power_t < float(command["until"]) and leader.extra.has("chick_drill_origin") \
				and Specials.in_chick_yard(caller.global_position,leader.extra["chick_drill_origin"]):
			var target: Vector3 = command["target"]
			var to := target-global_position
			to.y = 0.0
			if to.length() <= .20:
				state = "idle"
				facing = -PI*.5
				if not command.get("saluted",false):
					command["saluted"] = true
					play_act()
				return Vector3.ZERO
			state = "walk"
			return to.normalized()*minf(speed*2.1,to.length()*8.0)
		extra.erase("player_drill")
	var boss := leader
	if boss == null or not is_instance_valid(boss):
		return _wander(1.0)
	var mark: Node3D = boss.victim
	if mark and is_instance_valid(mark) and boss.listening_to == null:
		state = "harass"
		var slot: float = extra.get("slot", 0.0) + clock * 1.6
		var ring := mark.global_position + Vector3(cos(slot), 0, sin(slot)) * 0.9
		var to := ring - global_position; to.y = 0
		var at_mark := mark.global_position - global_position; at_mark.y = 0
		if at_mark.length() < 1.2 and clock > extra.get("next_peck", 0.0):
			extra["next_peck"] = clock + randf_range(0.6, 1.3)
			_peck(mark, at_mark.normalized())
		return to.normalized() * speed * 2.6 if to.length() > 0.2 else Vector3.ZERO
	# otherwise: huddled round the boss, shuffling about but never far
	var a: float = extra.get("slot", 0.0) + sin(clock * 0.4 + extra.get("slot", 0.0)) * 0.25
	var r: float = boss.height * 0.45 + 0.35 + extra.get("row", 0.0)
	var near: Vector3 = boss.global_position + Vector3(cos(a), 0, sin(a)) * r
	if boss.squad_formation.is_valid():
		near = boss.squad_formation.call(self,boss,near)
	var to2: Vector3 = near - global_position; to2.y = 0
	state = "walk" if to2.length() > 0.3 else "idle"
	return to2.normalized() * speed * clampf(to2.length(), 0.0, 2.2) if to2.length() > 0.3 else Vector3.ZERO


func _peck(mark: Node3D, dir: Vector3) -> void:
	squash = -0.35
	play_act()
	facing = atan2(dir.x, dir.z)
	Sfx.play_stream(Folk.voice("chick"), global_position + Vector3.UP * 0.4, -12.0, randf_range(1.0, 1.3), "Voice")
	Sfx.play("punch", mark.global_position + Vector3.UP * 0.5, -14.0, 1.9)
	if "velocity" in mark:
		mark.velocity += dir * 2.5 + Vector3.UP * 1.5
	if "squash" in mark:
		mark.squash = 0.15
	if folk:
		folk.pecked(mark)


## Sent flying (by Belton's fist, a punch, a giant's foot...).
func fling(v: Vector3, line_ := "") -> void:
	if stream_visual and not has_visual():return
	if folk and folk.has_method("witness"):
		folk.witness(self, "fight")
	velocity = v
	state = "flung"
	state_until = clock + 0.6
	if role == "chick":
		Sfx.play_stream(Folk.voice("chick"), global_position, -6.0, 1.4, "Voice")
	say(line_ if line_ != "" and role != "chick" else Folk.pick(Folk.CHICK_FLUNG) if role == "chick" else "")


## Hit by [by] (a head-butt, a charge, a punch...) along [dir], [force] 0.3 a nudge .. 1+ a proper wallop.
## A light hit: a flinch, a yelp, a shove. A big one: sent flying, flat on their back, stars, up again.
func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void:
	if extra.has("checkpoint_bear_controller"):
		extra["checkpoint_bear_controller"].receive_hit(self,dir,force,by)
		return
	if stream_visual and not has_visual():return
	if hidden_for_player or state == "down":
		return
	hits += 1
	if role == "cat" and extra.get("carrying", false) and force >= 0.5:
		_drop_honey()                                                   # (a proper bonk: they drop it)
	act_until = 0.0                                                    # (knocked out of whatever they were doing)
	extra.erase("fly")
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	facing = atan2(-dir.x, -dir.z)                                     # (they turn to face it)
	var heavy := clampf(1.6 / maxf(height, 0.5), 0.5, 2.5)              # the bear barely budges; a chick goes far
	if role in ["bear"]:
		force *= 0.25
	# Only a power-up (gloves, giant, honey rush) or something wild (a penguin out of the sky) sends anyone
	# flying. An ordinary head-butt or charge is a shove, or at most knocks them over where they stand.
	var wild: bool = by == null or ("power" in by and by.power != "")
	_yelp(force)
	if force < 0.7:
		flinch = 1.0
		squash = -0.25
		velocity += dir * 3.0 * force * heavy + Vector3.UP * 1.5 * force
		Anime.emote(self, "sweat" if randf() < 0.5 else "anger", 1.0)
		if not speech.speaking():
			say(Folk.pick(Folk.OUCH_SMALL))
	elif not wild:                                                    # knocked over, about where they stood
		velocity = dir * 2.2 * minf(heavy, 1.3) + Vector3.UP * 2.4
		state = "flung"; state_until = clock + 0.25
		extra["knock_down"] = true
		Anime.emote(self, "anger", 1.0)
		say(Folk.pick(Folk.OUCH_SMALL if force < 1.2 else Folk.OUCH_BIG))
	else:
		velocity = dir * 6.0 * force * heavy + Vector3.UP * (4.0 + 2.0 * force) * minf(heavy, 1.4)
		state = "flung"; state_until = clock + 0.35
		extra["knock_down"] = true
		Anime.emote(self, "anger", 1.2)
		say(Folk.pick(Folk.OUCH_BIG))
		var booze: Node = extra.get("booze")
		if booze and booze.get("trick") == "drink":
			booze.set("trick", "")                                     # Casey loses his grip on the bottle
	extra["hit_by"] = by
	Sfx.play("punch", global_position + Vector3.UP * height * 0.6, -4.0 + force * 4.0, maxf(.30, 1.2 - force * 0.3), 0.25 * force)


## Their own voice, squeezed into a yelp.
func _yelp(force: float) -> void:
	var v := SPECIES_VOICE.choose(species_bank,"surprise") if not species_bank.is_empty() else Folk.voice(voice_name)
	if v:
		if species_bank.is_empty():
			Sfx.play_stream(v, global_position + Vector3.UP * height, -3.0, maxf(.30, voice_pitch * randf_range(1.1, 1.3) - force * 0.1), "Voice")
		else:
			Sfx.play_stream(v, global_position + Vector3.UP * height, -6.0, maxf(.30, voice_pitch * randf_range(1.1, 1.3) - force * 0.1), "Voice", 22.0, 3.5)


## Back on their feet: how they take it depends who they are.
func _after_hit() -> void:
	var by := _alive(extra.get("hit_by"))
	extra.erase("hit_by")
	if by == null:
		return
	match role:
		"belton":
			hold_grudge(by)
		"ralph":
			flip(by)
		"carl":
			if by.get("char_name") in ["Stiffles", "Larry"]:
				say("Ooh. Rough. I like it.")
				Anime.emote(self, "hearts")
			else:
				hold_grudge(by)
		"chick", "ratkid":
			say(Folk.pick(["Waaah!", "I'm telling!", "MOOOM!"]))
		_:
			if randf() < 0.5:
				hold_grudge(by)
			else:
				say(Folk.pick(["...rude.", "What was that for?!", "Watch where you're going!"]))


## Somebody hit us. Most of the town won't stand for it: they go after them for a bit (a fight!).
func hold_grudge(by: Node3D) -> void:
	if role in ["chick", "queenbee", "bear", "ram"] or by == self:
		return
	if role == "belton" or randf() < 0.6:
		extra["grudge"] = by
		extra["grudge_until"] = clock + (8.0 if role == "belton" else 5.0)
		get_tree().create_timer(0.7).timeout.connect(func():
			if is_instance_valid(self) and is_instance_valid(by) and extra.get("grudge") == by and listening_to == null:
				_ambient_say(Powers._pick(Powers.FIGHT_BACK)))


## Off to grab a power-up they've spotted.
func _seek_power() -> Vector3:
	var pu: Node3D = _alive(extra.get("seek"))
	if pu == null or not is_instance_valid(pu) or not pu.visible or clock > extra.get("seek_until", 0.0):
		extra.erase("seek")
		return Vector3.ZERO
	var to := pu.global_position - global_position; to.y = 0
	state = "walk"
	if to.length() < 0.6 and folk and pu.has_method("take"):
		pu.take(self)
		extra.erase("seek")
		return Vector3.ZERO
	return to.normalized() * speed * 1.8


## Up to no good with a power-up (or settling a score).
func _powered(dt: float) -> Vector3:
	power_t += dt
	if power != "" and power_t > power_until:
		Powers.end(self)
		say(Folk.pick(["Whoa... what happened?", "I need a lie down.", "...was that me?"]))
		model.scale = Vector3.ONE * height
		return Vector3.ZERO
	var grudge: Node3D = _alive(extra.get("grudge"))
	if grudge and (not is_instance_valid(grudge) or clock > extra.get("grudge_until", 0.0)):
		extra.erase("grudge"); grudge = null
	match power:
		"honey":                                                       # zooming about, bumping into everyone
			if clock > extra.get("zig", 0.0):
				extra["zig"] = clock + randf_range(0.4, 0.9)
				extra["zig_dir"] = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
				if randf() < 0.25:
					say(Powers._pick(Powers.HONEY_LINES))
			var rush := Vector3(velocity.x,0.,velocity.z)
			for o in Powers._everyone(self):
				var d: Vector3 = o.global_position - global_position; d.y = 0
				if d.length() < 1.0 and clock > extra.get("bump", 0.0):
					# Native Pet contact owns both injury and physical response.
					# A refusal is not a shove and does not spend the bump pulse;
					# nearby ordinary NPCs still receive the comic fling.
					if o is Pet and not townfolk_damage(o,rush.normalized(),.7,"honey"):continue
					extra["bump"] = clock + 0.8
					if o is Npc:
						o.fling(d.normalized() * 4.0 + Vector3.UP * 3.0, Powers._pick(Powers.FLUNG_LINES))
						o.hold_grudge(self)
					elif not o is Pet and "velocity" in o:
						o.velocity += d.normalized() * 4.0 + Vector3.UP * 2.0
						o.squash = 0.2
					Sfx.play("squish", global_position, -6.0, 1.2)
			spin += dt * 6.0
			var home_pull := (home - global_position) * 0.05; home_pull.y = 0
			return (extra.get("zig_dir", Vector3.FORWARD) * speed * 2.6 + home_pull)
		"giant":
			model.scale = model.scale.lerp(Vector3.ONE * height * Powers.GIANT, minf(1.0, dt * 4.0))
			var p := _nearest_pet(16.0)
			if clock > extra.get("stomp", 0.0) and Vector2(velocity.x, velocity.z).length() > 0.5:
				extra["stomp"] = clock + 0.5
				Powers.stomp(self)
			if p:
				var to := p.global_position - global_position; to.y = 0
				return to.normalized() * speed * 0.9 if to.length() > 1.2 else Vector3.ZERO
			return _wander(0.8)
	# gloves, or a grudge: go after somebody and land some punches
	var foe: Node3D = grudge
	if foe == null and power == "":
		return _think(dt)
	if foe == null:
		foe = _alive(extra.get("foe"))
		if foe == null or not is_instance_valid(foe) or clock > extra.get("foe_until", 0.0):
			var all_ := Powers._everyone(self)
			all_ = all_.filter(func(o): return o.global_position.distance_to(global_position) < 12.0)
			foe = all_[randi() % all_.size()] if not all_.is_empty() else null
			extra["foe"] = foe
			extra["foe_until"] = clock + 6.0
			if foe:
				say(Powers._pick(Powers.PUNCH_LINES))
	if foe == null:
		return _wander(1.2)
	state = "fight"
	var to2 := foe.global_position - global_position; to2.y = 0
	if to2.length() < 1.3:
		facing = atan2(to2.x, to2.z)
		if clock > extra.get("next_punch", 0.0):
			extra["next_punch"] = clock + (0.9 if power == "gloves" else 1.4)
			play_act()
			var aim:=to2.normalized()
			var gloved:=power=="gloves"
			# Contact lands in the committed act, not upon proximity or
			# selecting a target. A step sideways, wall or lost grudge avoids it.
			get_tree().create_timer(.34,false).timeout.connect(func():_town_punch(foe,aim,gloved))
			squash = -0.2
		return Vector3.ZERO
	return to2.normalized() * speed * 2.0


## Shared physical contact for delayed town punches and powered stomps.
func townfolk_contact(mark, aim:Vector3, reach:float, cone:float=.55)->bool:
	return TOWN_COMBAT.contact(self,mark,aim,reach,cone)

func townfolk_damage(mark,aim:Vector3,force:float,kind:String)->bool:
	return mark is Pet and TOWN_COMBAT.damage(self,mark,aim,force,kind)

func _town_punch(foe,aim:Vector3,gloved:bool)->void:
	if state!="fight" or not townfolk_contact(foe,aim,1.3):return
	if gloved:
		if power!="gloves" or power_t>power_until or (extra.get("foe")!=foe and extra.get("grudge")!=foe):return
		Powers.punch(self,aim,foe)
	elif power=="" and extra.get("grudge")==foe and clock<=float(extra.get("grudge_until",0.)):
		if Powers.knock(foe,aim,.45,self,true,"grudge"):
			Sfx.play("punch",foe.global_position,-6.,1.2)


# ---------------------------------------------------------------- the rats: grown-ups work, kids play

func _rat() -> Vector3:
	# back and forth between the woodpile and the cart, carrying a crate on the way out
	var spots: Array = extra.get("spots", [home])
	var i: int = extra.get("i", 0)
	var to: Vector3 = spots[i] - global_position; to.y = 0
	if to.length() < 0.5:
		if not extra.has("until"):
			extra["until"] = clock + randf_range(2.0, 4.0)
			squash = 0.3                                               # bend down: pick up / put down
			_set_carry(i == 0)
		if clock > extra["until"]:
			extra.erase("until")
			extra["i"] = (i + 1) % spots.size()
		state = "work"
		_chatter()
		return Vector3.ZERO
	state = "walk"
	_chatter()
	return to.normalized() * speed * (0.75 if extra.get("carrying", false) else 1.0)


## Sweeping the walkways: along the path with a broom, swish, swish, the flagstones showing behind.
func _sweeper() -> Vector3:
	var broom: Node3D = _alive(extra.get("broom"))
	if broom == null:
		broom = Node3D.new()
		var stick := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.015; cm.bottom_radius = 0.015; cm.height = height * 0.95
		cm.material = Mats.wood(); stick.mesh = cm; stick.rotation.x = -0.7; broom.add_child(stick)
		var head := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.28, 0.08, 0.12)
		var straw := StandardMaterial3D.new(); straw.albedo_color = Color(0.8, 0.65, 0.3); bm.material = straw
		head.mesh = bm; head.position = Vector3(0, -height * 0.34, height * 0.3); broom.add_child(head)
		broom.position = Vector3(0.18, height * 0.42, 0.18)
		model_root.add_child(broom)
		extra["broom"] = broom
	broom.rotation.y = sin(clock * 6.0) * 0.6                               # swish, swish
	var fwd := Vector3(sin(facing), 0, cos(facing))
	if global_position.distance_to(extra.get("swept_at", Vector3.INF)) > 0.4 and folk and folk.main and folk.main.level:
		extra["swept_at"] = global_position
		var g = folk.main.level.snow_ground
		if g:
			g.sweep(global_position + fwd * 0.3, 0.55)
		if randf() < 0.3:
			var fx := get_tree().get_first_node_in_group("snowfx")
			if fx:
				fx.puff(global_position + fwd * 0.4 + Vector3(sin(clock * 6.0) * 0.3, 0, 0), 0.25)
	if not path.is_empty():
		return _on_path(0.8)
	return _wander(0.6)


## The rat kids and their snowman: round and round it, patting snow on; once it's done they admire it,
## and after a while somebody "accidentally" knocks it over and they start again.
func _snowman() -> Vector3:
	var sm = folk.main.level.town.snowman if folk and folk.main and folk.main.level and folk.main.level.town else null
	if sm == null:
		return _wander(1.0)
	var slot: float = extra.get("slot", 0.0) + clock * 0.25
	var centre: Vector3 = sm.global_position
	var spot: Vector3 = centre + Vector3(cos(slot), 0, sin(slot)) * 1.0
	var to := spot - global_position; to.y = 0
	var look: Vector3 = centre - global_position
	if sm.progress >= 1.0:                                                  # done: admire it, then...
		state = "idle"
		facing = atan2(look.x, look.z)
		if not extra.has("admire_until"):
			extra["admire_until"] = clock + randf_range(20.0, 35.0)
			if char_name == "Tiny":
				say(Folk.pick(["He's PERFECT.", "Best one yet!", "His name is Mister Carrot."]))
		elif clock > extra["admire_until"]:
			extra.erase("admire_until")
			if char_name == "Bean":                                     # ...oops
				sm.knock_down()
				say(Folk.pick(["Oops.", "It was like that when I got here.", "Again! Again!"]))
		return to.normalized() * speed * 0.5 if to.length() > 0.4 else Vector3.ZERO
	extra.erase("admire_until")
	if to.length() > 0.35:
		state = "walk"
		return to.normalized() * speed * 0.6
	state = "idle"
	facing = atan2(look.x, look.z)
	if clock > extra.get("next_pat", 0.0):
		extra["next_pat"] = clock + randf_range(0.8, 1.6)
		play_act()
		sm.work(0.012)
		_chatter()
	return Vector3.ZERO


func _set_carry(on: bool) -> void:
	extra["carrying"] = on
	var crate: Node3D = _alive(extra.get("crate"))
	if crate == null:
		crate = MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.36, 0.26, 0.3); bm.material = Mats.wood()
		(crate as MeshInstance3D).mesh = bm
		crate.position = Vector3(0, height * 0.62, 0.22)
		model_root.add_child(crate)
		extra["crate"] = crate
	crate.visible = on


## Quest-owned route for the original children only. Their regular tag
## and snowman schedules resume on reaching the street rendezvous.
func hide_seek_ignore(other:PhysicsBody3D)->void:
	# A child shouldn't be able to get stuck forever against a seeker or
	# another small child in the same narrow public entrance. Keep terrain,
	# fences, stairs and all other physics live. Remove only our exceptions.
	if other==self or not is_instance_valid(other) or other in get_collision_exceptions():return
	add_collision_exception_with(other)
	var own:Array=extra.get("hide_seek_exceptions",[])
	own.append(weakref(other));extra["hide_seek_exceptions"]=own

func hide_seek_clear()->void:
	for ref in extra.get("hide_seek_exceptions",[]):
		var other=ref.get_ref()
		if is_instance_valid(other):remove_collision_exception_with(other)
	for key in ["hide_seek_mode","hide_seek_path","hide_seek_spot","hide_seek_return_after","hide_seek_exceptions"]:
		extra.erase(key)

func _hide_seek_want() -> Vector3:
	var mode:String=extra.get("hide_seek_mode","")
	if mode=="hidden":
		var spot:Vector3=extra["hide_seek_spot"]
		var back:Vector3=(spot-global_position).slide(Vector3.UP)
		state="idle"
		if back.length()>.35:
			state="walk"
			return back.normalized()*speed
		return Vector3.ZERO
	if mode=="return" and clock<extra.get("hide_seek_return_after",0.0):
		state="idle"
		return Vector3.ZERO
	var route:Array=extra.get("hide_seek_path",[])
	while not route.is_empty():
		var d:Vector3=(route[0]-global_position).slide(Vector3.UP)
		if d.length()>.32:
			state="walk"
			return d.normalized()*minf(speed*1.7,d.length()*5.0)
		route.pop_front()
	if mode=="hiding":
		extra["hide_seek_mode"]="hidden"
		extra["hide_seek_spot"]=global_position
		state="idle"
	else:
		hide_seek_clear()
		state="idle"
	return Vector3.ZERO


func _ratkid() -> Vector3:
	match extra.get("job", "jump"):
		"jump":                                                         # skipping in the middle
			var rope: JumpRope = extra.get("rope")
			if rope and is_on_floor() and rope.turning() and rope.coming():
				velocity.y = 3.2
			_chatter()
			var to := home - global_position; to.y = 0
			return to * 2.0
		"play":                                                         # tag! with whoever's about
			return _play_tag()
		"snowman":                                                      # building a snowman (tag when naughty)
			if mischief() or extra.has("mark") or clock < extra.get("flee_until", 0.0):
				return _play_tag()
			return _snowman()
		"turn":                                                         # turning an end of the rope
			var to2 := home - global_position; to2.y = 0
			facing = extra.get("face", 0.0)
			_chatter()
			return to2 * 2.0
	return _wander(1.4)


func _play_tag() -> Vector3:
	var mark: Node3D = _alive(extra.get("mark"))
	var chaser: Node3D = _alive(extra.get("chaser"))
	if chaser and is_instance_valid(chaser) and clock < extra.get("flee_until", 0.0):
		var away := global_position - chaser.global_position; away.y = 0
		var back := home - global_position; back.y = 0
		state = "walk"
		return (away.normalized() * 1.0 + back * 0.04).normalized() * speed * 2.3
	var close := _nearest_pet(1.4)
	if close and mark == null:                                         # someone came at us: scatter!
		_tagged_by(close, Folk.pick(["Eeek!", "Can't catch me!", "Hehehee!"]))
		return Vector3.ZERO
	if mark and is_instance_valid(mark):
		var to := mark.global_position - global_position; to.y = 0
		if to.length() < 1.1:
			extra.erase("mark")
			say(Folk.pick(["Tag! You're it!", "TAG!", "Gotcha! Bet you can't catch me!"]))
			Sfx.play_stream(Folk.voice("rat"), global_position + Vector3.UP * 0.4, -10.0, 1.5, "Voice")
			if folk:
				folk.tagged += 1
			_tagged_by(mark, "")
			return Vector3.ZERO
		if clock > state_until:
			extra.erase("mark")
		state = "walk"
		return to.normalized() * speed * 2.2
	if clock > extra.get("next_play", randf_range(3.0, 8.0)):
		extra["next_play"] = clock + randf_range(8.0, 16.0)
		var p := _nearest_pet(14.0)
		if p and mischief():
			extra["mark"] = p
			state_until = clock + 8.0
			return Vector3.ZERO                                         # (and not off wandering: that resets the clock)
	return _wander(1.4)


func _tagged_by(who: Node3D, line_: String) -> void:
	extra["chaser"] = who
	extra["flee_until"] = clock + randf_range(2.5, 4.0)
	extra["next_play"] = clock + randf_range(6.0, 12.0)
	if line_ != "":
		say(line_)


# ---------------------------------------------------------------- Walter, who can fly (he says)

const WALTER_TRY := ["Watch this.", "Today's the day.", "Stand back. I'm going up.", "Penguins are birds. Observe."]
const WALTER_AFTER := ["I meant to do that.", "Wind wasn't right.", "...Nobody saw that.", "Runway's too short.", "Just testing the snow."]

## He leads his penguins round the terrace, and now and then he tries to fly: a lot of flapping, a hop,
## and a belly flop into the snow. A moment lying there, then he gets up and brushes himself off.
func _walter() -> Vector3:
	var stage: String = extra.get("fly", "")
	var fwd := Vector3(sin(facing), 0, cos(facing))
	if stage == "":
		_serve(extra.get("sells", ""), 2.6)
	match stage:
		"":
			if clock < extra.get("next_fly", randf_range(25.0, 45.0)):
				if not extra.has("next_fly"):
					extra["next_fly"] = clock + randf_range(25.0, 45.0)
				if ahead:
					return _single_file()
				return _on_path(1.0) if not path.is_empty() else _wander(1.0)
			extra["fly"] = "flap"; extra["fly_t"] = clock + 1.6
			state = "idle"
			say(Folk.pick(WALTER_TRY))
			hold("flap", 1.6)
		"flap":                                                    # flap flap flap flap
			if clock > extra.fly_t:
				extra["fly"] = "hop"; extra["fly_t"] = clock + 0.3
				velocity.y = 5.5
				hold("special", 4.0)                                       # belly first...
				Sfx.play("whoosh", global_position, -8.0, 1.6)
			return Vector3.ZERO
		"hop":
			if clock > extra.fly_t and is_on_floor():                  # ...FLUMP
				extra["fly"] = "flop"; extra["fly_t"] = clock + 1.5
				extra["flops"] = extra.get("flops", 0) + 1
				if folk and folk.main:
					folk.main.react(self, "OOF!", Color(0.4, 0.7, 1.0))
				squash = 0.45
				Sfx.play_near("thud", global_position, 11.0, -16.0, 1.22)
				var fx := get_tree().get_first_node_in_group("snowfx")
				if fx:
					fx.puff(global_position + fwd * 0.3, 1.2)
				return Vector3.ZERO
			return fwd * 3.2
		"flop":                                                    # lying there a moment, face in the snow
			if clock > extra.fly_t:
				extra["fly"] = "brush"; extra["fly_t"] = clock + 1.8
				hold("brush", 1.8)
				var fx := get_tree().get_first_node_in_group("snowfx")
				if fx:
					fx.puff(global_position + Vector3.UP * height * 0.5, 0.4)
			return Vector3.ZERO
		"brush":                                                   # brushing off the snow
			if clock > extra.fly_t:
				extra["fly"] = ""
				extra["next_fly"] = clock + randf_range(30.0, 60.0)
				act_until = 0.0
				say(Folk.pick(WALTER_AFTER))
			return Vector3.ZERO
	return Vector3.ZERO


# ---------------------------------------------------------------- the old ram and her wind chime

func _ram(dt: float) -> Vector3:
	# Granny's own job press is never the same press as buying charms.
	if char_name=="Granny Ram" and is_instance_valid(folk) and is_instance_valid(folk.main) and is_instance_valid(folk.main.get("quests")):
		for p in _pets():folk.main.quests.granny_stall_press(p,self)
	_serve(extra.get("sells", ""), 2.6)
	var gusty := Wind.strength()
	if gusty > 3.0 and randf() < dt * (gusty - 2.5) * 0.45:          # the chime rings as the wind picks up
		var hz := Synth.note(1.0, randi() % 7)
		Sfx.play_stream(Folk.voice("chime"), global_position + Vector3.UP * height * 0.8, -14.0 + minf(gusty, 9.0) * 0.4, hz * 1.2)
		extra["rang"] = extra.get("rang", 0) + 1
		if randf() < 0.05 and not speech.speaking():
			say(Folk.pick(Folk.RAM_CHIME))
	if gusty > 6.0:                                                    # a real gust: she stops to listen
		state = "idle"
		return Vector3.ZERO
	return _wander(0.45)


## The bear, awake and furious (Story runs the fight; here's how he moves): a lumbering charge at whoever
## Story picked (bowling over anyone in the way), otherwise turning to face the nearest.
func _bear_fight() -> Vector3:
	if extra.has("checkpoint_bear_controller"):
		return extra["checkpoint_bear_controller"].bear_want(self)
	if extra.has("charge_aim"):
		facing = lerp_angle(facing, float(extra["charge_aim"]), 0.15)
		state = "idle"
		return Vector3.ZERO
	state = "walk"
	if extra.has("charge_to") and clock < extra.get("charge_until", 0.0):
		var to: Vector3 = extra["charge_to"] - global_position; to.y = 0
		for p in _pets():
			var off: Vector3 = p.global_position - global_position; off.y = 0
			if not p.puppet and not p.fainted and off.length() < height * 0.6 + 0.8 and not p.has_meta("bear_hit_%d" % int(extra["charge_until"] * 10)):
				p.set_meta("bear_hit_%d" % int(extra["charge_until"] * 10), true)
				p.knocked(off.normalized() * 1.5 if off.length() > 0.1 else Vector3.FORWARD)
				if folk and folk.main:
					folk.main.feel(global_position, 1.0, 8.0)
		if to.length() < 1.0:
			extra.erase("charge_to")
			return Vector3.ZERO
		return to.normalized() * 6.5
	extra.erase("charge_to")
	var p := _nearest_pet(30.0)
	if p:
		var d := p.global_position - global_position
		facing = lerp_angle(facing, atan2(d.x, d.z), 0.08)
	state = "idle"
	return Vector3.ZERO


func _sit_by(_who: String) -> Vector3:
	state = extra.get("pose", "sit")
	if state == "sleep" and clock > extra.get("next_z", 0.0):           # the bear, snoring
		extra["next_z"] = clock + 2.2
		Anime.emote(self, "zzz", 2.0)
	_chatter()
	var to := home - global_position; to.y = 0
	return to * 1.5 if to.length() > 0.3 else Vector3.ZERO


# ---------------------------------------------------------------- moving the body by hand

func _animate(dt: float) -> void:
	var flat := Vector2(velocity.x, velocity.z).length()
	var moving := flat > 0.15 and state != "flung"
	var before := phase
	phase += dt * flat * 4.2 / maxf(height, 0.3)
	if moving and height >= 1.3 and gait != "hover" and floori(before / PI) != floori(phase / PI) and folk:
		folk.footstep(self)                                          # a big animal's foot coming down
	squash = lerpf(squash, 0.0, minf(1.0, dt * 8.0))
	if is_instance_valid(_water_shake_motion):
		var accept:=not puppet and not hidden_for_player and not _use_alt and power.is_empty() and riding==null \
			and state in ["idle","walk"] and clock>=act_until and flinch<=0.0 and fall<=0.0 \
			and not (speech and speech.speaking()) and not extra.has("opening_story_target") and not extra.has("grudge")
		var main:=get_tree().root.get_node_or_null("Main")
		if is_instance_valid(main) and preload("res://scripts/story/voice_scene_gate.gd").cinematic(main):accept=false
		_water_shake_motion.tick(dt,accept,is_on_floor() and flat<.15,is_on_floor() and flat>2.2)
	_drive_anim(flat, dt)
	var reaction := _current_reaction()
	var queen_resting := is_finite(_queen_rest_y) and absf(global_position.y-_queen_rest_y-.009)<.031 and absf(velocity.y)<.14
	if _queen_wing_clock != null:
		_queen_wing_state(queen_resting,dt)
	var bob := 0.0; var roll := 0.0; var pitch := 0.0; var yaw_wig := 0.0
	match gait:
		"waddle":
			roll = sin(phase) * 0.16 if moving else 0.0
			bob = absf(sin(phase)) * 0.05 * height if moving else 0.0
		"stagger":
			roll = sin(clock * 1.4) * 0.12 + sin(clock * 3.3) * 0.05
			pitch = sin(clock * 0.8) * (0.042 if moving and anim else 0.06)
			bob = absf(sin(phase)) * (0.035 if anim else 0.06) * height if moving else 0.0
		"hop":
			bob = absf(sin(phase * 0.8)) * 0.18 * height if moving else 0.0
		"hover":
			var resting := queen_resting
			roll = 0.0 if resting else sin(clock * 3.0) * 0.08
			pitch = 0.0 if resting else 0.1
			if queen_honey_fx != null:
				var near_seat := is_finite(_queen_rest_y) and global_position.y-_queen_rest_y<.115
				queen_honey_fx.set_seat_floor(_queen_rest_y if near_seat else INF)
		_:
			roll = sin(phase) * 0.05 if moving else 0.0
			bob = absf(sin(phase)) * 0.07 * height if moving else 0.0
	if moving:
		pitch += clampf(flat * 0.04, 0.0, 0.18)                       # lean into the walk
	elif speech and speech.speaking() and state in ["idle", "walk"]:
		# On articulated residents keep the feet planted during a line.
		if not reaction:
			pitch += sin(clock * 7.0) * 0.035 + 0.03
			yaw_wig += sin(clock * 2.3) * 0.08
		var to = extra.get("talking_to")
		if to != null and is_instance_valid(to):
			var d: Vector3 = to.global_position - global_position
			facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 5.0))
	match state:
		"listen":                                                      # swaying along to Alf
			roll = sin(clock * 2.2) * 0.1
			bob = absf(sin(clock * 2.2)) * 0.02 * height
		"play":                                                        # Alf, lost in it
			roll = sin(clock * 3.0) * 0.14
			pitch = -0.12
			yaw_wig = sin(clock * 1.5) * 0.2
		"sit":
			# His shoulders shiver above stationary paws at the barrel.
			if role!="gomez":bob = sin(clock * 1.1) * 0.008 * height
		"sleep":                                                       # big slow breaths
			bob = 0.0
			squash = sin(clock * 0.9) * 0.05
		"follow":
			if not moving:                                             # Carl, swooning on the spot
				roll = sin(clock * 1.8) * 0.08
				yaw_wig = sin(clock * 0.9) * 0.15
		"harass":
			if role == "cheeks":
				pitch = -0.1 + sin(clock * 9.0) * 0.05                 # puffed up, barking orders
		"idle":
			bob = sin(clock * 1.6 + phase) * 0.006 * height              # breathing
	fall = move_toward(fall, 1.0 if state == "down" else 0.0, dt * (5.0 if state == "down" else 2.2))
	flinch = move_toward(flinch, 0.0, dt * 4.0)
	if fall > 0.0 or flinch > 0.0:                                     # knocked flat / jerked back
		pitch = lerpf(pitch, -1.45, ease(fall, 0.4)) - flinch * 0.5
		bob = lerpf(bob, -0.05, fall) + flinch * 0.04
		roll *= (1.0 - fall)
	if clock < extra.get("laugh_until", 0.0):                         # a round of frog laughter
		bob = absf(sin(clock * 18.0)) * 0.04 * height
		pitch = -0.15
		if role == "frog":
			roll += sin(clock * 13.0) * 0.12
	if anim:                                                          # the rig walks; keep just a hint of bounce and sway
		bob *= 0.3; roll *= 0.45
	if has_walk_style and anim and cur_anim == "walk" and moving and is_on_floor() and power == "" 			and riding == null and state in ["idle", "walk", "follow"] and fall <= 0.0 and flinch <= 0.0 			and clock >= extra.get("laugh_until", 0.0):
		# Sync the secondary weight shift to the actual steps, not the
		# separate velocity clock. Blend it away near zero speed so actors
		# don't sway in place when the path AI stops.
		var cycle := TAU * (anim.current_animation_position / maxf(anim.current_animation_length, 0.01) + walk_style.w)
		var amount := smoothstep(0.15, maxf(0.53, speed * 0.75), flat)
		var sway := sin(cycle)
		bob = lerpf(bob, (1.0 - absf(sway)) * height * walk_style.z, amount)
		roll = lerpf(roll, sway * walk_style.y, amount * (0.34 if gait == "stagger" else 1.0))
	# Both fitted gaits already include pelvis bounce and lean. Adding
	# the generic motion again lifts their planted feet off the ground.
	if (_ralph_hop or (_brock_patrol and is_instance_valid(alt) and not alt.visible)) and state in ["walk", "idle"] and cur_anim in ["walk", "run", "idle"] and fall <= 0.0 and flinch <= 0.0 and power == "" and clock >= extra.get("laugh_until", 0.0):
		bob = 0.0
		roll = 0.0
		pitch = 0.0
	model_root.rotation = Vector3(pitch, facing + yaw_wig, roll)
	if state == "flung" or power == "honey":
		model_root.rotation.x += spin if state == "flung" else 0.0
		if power == "honey":
			model_root.rotation.y += spin
	model_root.position.y = bob - _step_rise
	var at_stall: bool = role == "alf" and Vector2(global_position.x - 7.4, global_position.z - 40.0).length() < 3.0
	if guitar_visual:
		guitar_visual.tick(state == "play", dt)
	elif role == "alf" and state == "play" and not at_stall:            # fallback for an installation without the separate guitar art
		model_root.rotation.z += PI
		model_root.position.y = height * 1.02 + sin(clock * 6.0) * 0.03 * height
		model_root.rotation.x += sin(clock * 2.1) * 0.08                # (wobbling a bit, as you would)
	var s := 1.0 + squash
	model_root.scale = Vector3(1.0 / sqrt(maxf(s, 0.4)), s, 1.0 / sqrt(maxf(s, 0.4)))
	if reaction:
		reaction.tick(self, flat, dt)


func _queen_wing_state(resting: bool, dt: float) -> void:
	if not is_instance_valid(anim) or anim.current_animation != &"idle":
		return
	_queen_wing_clock.tick(anim,resting,dt)
	if _queen_body_motion!=null:
		_queen_body_motion.tick(dt,resting)
	queen_wing_lines.set_shader_parameter(&"phase", anim.current_animation_position / maxf(anim.current_animation_length,.001))
	queen_wing_lines.set_shader_parameter(&"flight_blur", 0.0 if resting else (queen_honey_fx.wing_flight_weight() if queen_honey_fx != null else 1.0))


## Step out of the world (a player has become this character) or come back.
func set_played(on: bool) -> void:
	hidden_for_player = on
	visible = not on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	col.set_deferred("disabled", on or (stream_visual and not has_visual()))


## Ground contact: every so often, check they're not stood under a floor they got squeezed beneath (a crowd at
## the start, a shove into a wall). If there's floor just above their feet, up they pop onto it.
var _next_unstuck := 0.0
func _unstuck() -> void:
	if clock < _next_unstuck or gait == "hover" or not is_inside_tree():
		return
	_next_unstuck = clock + 0.75 + randf() * 0.5
	var sp := get_world_3d().direct_space_state
	var p := global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), p + Vector3(0, 0.02, 0))
	q.exclude = [get_rid()]
	q.collide_with_areas = false
	var hit := sp.intersect_ray(q)
	if not hit.is_empty() and hit.normal.y > 0.7 and hit.position.y > p.y + 0.1:
		global_position.y = hit.position.y + 0.05
		velocity.y = 0.0


## Larry kin use the player mesh's real import bounds rather than the
## generic one-meter NPC model convention.
func _kin_bounds(n:Node,xf:Transform3D,acc:Array,top:=false)->void:
	var t:=xf
	if n is Node3D and not top:t=xf*(n as Node3D).transform
	if n is MeshInstance3D:
		var b:AABB=t*(n as MeshInstance3D).get_aabb()
		acc[0]=b if acc[0]==null else (acc[0] as AABB).merge(b)
	for c in n.get_children():_kin_bounds(c,t,acc)

