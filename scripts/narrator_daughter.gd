extends Node3D
## Persistent single narrator daughter. The opening story may temporarily claim
## her but never creates another NPC or mutates quests/saves through this node.
const TRAVEL=preload("res://scripts/narrator_daughter_travel.gd")
const TOWNS=preload("res://scripts/narrator_daughter_towns.gd")
const SPOTS=preload("res://scripts/narrator_daughter_spots.gd")
const SHADOW=preload("res://shaders/narrator_daughter_shadow.gdshader")
const MANSION_GLITCH=preload("res://shaders/narrator_child_mansion_glitch.gdshader")
const MANSION_GLITCH_ALPHA=preload("res://shaders/narrator_child_mansion_glitch_alpha.gdshader")
const VOICE_GATE=preload("res://scripts/story/voice_scene_gate.gd")
const INK=preload("res://scripts/narrator_daughter_ink.gd")
const STEP_UP=preload("res://scripts/step_up.gd")
const BEE_VIEW=preload("res://scripts/bee_latis_view_access.gd")
const DAUGHTER_SPEECH=preload("res://scripts/narrator_daughter_speech.gd")
const FACE_OVERLAY=preload("res://scripts/narrator_daughter_expression.gd")
const GIGGLE=preload("res://scripts/narrator_child_giggle.gd")
const FORM=preload("res://scripts/narrator_child_form.gd")
const SON_RIG:="res://assets/models/characters/narrator_son/narrator_son_motion.gltf"
const EXACT_RIG:="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
const STABLE_ID:="narrator_daughter"
const DISPLAY_NAME:="Narrator's Daughter"
const BODY_HEIGHT:=1.90
const BODY_RADIUS:=.38
const WALK_SPEED:=1.1128527
const WALK_CYCLE_DISTANCE:=1.2241379 # measured actual planted source cycle (1.10s)
signal departure_started(town:String)
signal arrived_in_town(town:String)
signal story_line(line:String)
var main
var available:=false
var body:CharacterBody3D
var model:Node3D
var anim:AnimationPlayer
var speech:Speech
var travel=TRAVEL.new()
var spots=SPOTS.new()
var rng:=RandomNumberGenerator.new()
var facing:=0.
var walk_stride:=WALK_CYCLE_DISTANCE
var town_scan:=0.
var seen_town:=""
var inside_old:=false
var destination_retry:=0.
# Normal travel is tied to a physical area entry/checkpoint, never to a
# constantly moving player. Story staging uses its own existing lease.
const ARRIVAL_LOCAL_REACH:=24.0
const ROAM_REACH:=8.0
var normal_town:=""
var normal_entry:=Vector3.INF
var normal_anchor:=Vector3.INF
var roam_home:=Vector3.INF
var walk_target:=Vector3.INF
var roam_wait:=0.
var stall:=0.
var previous_walk_dist:=INF
var ambient_wait:=30.
var story_owner:=""
var story_fast:=false
var story_point:=Vector3.INF
var story_goal:=Vector3.INF
var story_reached:=false
var story_departing:=false
var story_gesture_left:=0.
var ambient_index:=0
var materials:Array=[]
var original_layers:Dictionary={}
var city_layer:=false
var shadow_active:=false
var network_shadow:=0.0
var network_point:=Vector3.INF
var network_facing:=0.0
var network_speech_revision:=-1
var ink_fx:Node3D
var current_anim:=""
var face_overlay=FACE_OVERLAY.new()
var giggle:SkeletonModifier3D
var current_form:=FORM.DAUGHTER
var pending_form:=""
var pending_model:Dictionary={}
var form_retry:=0.0
# Mansion instability is a cosmetic form lease, never a quest or second actor.
var mansion_wait:=8.0
var mansion_glitch:=-1.0
var glitch_active:=false
var mansion_swapped:=false
var mansion_scene_cache:Dictionary={}
const GLITCH_HALF:=.24
const GLITCH_DURATION:=.58
var conversation:Node
var pause_motion:=false
var asset_failure_reason:=""
var arrival_blocked_reason:=""

static func install(main_node:Node)->Node:
	var old:=main_node.get_node_or_null("NarratorDaughter")
	if old!=null:return old
	var instance=load("res://scripts/narrator_daughter.gd").new()
	instance.main=main_node;instance.name="NarratorDaughter"
	main_node.add_child(instance)
	return instance

func _notification(what:int)->void:
	# Single-player pause can stop physics ticks before the menu-input guard runs.
	if what==NOTIFICATION_PAUSED:
		_cancel_mansion_glitch()
		face_overlay.clear()
		_clear_giggle()

func _ready()->void:
	rng.randomize()
	# Exact static T-pose alone is intentionally not sufficient for gameplay.
	available=_prepare_exact_actor()
	if not available:push_warning("Narrator child unavailable: "+asset_failure_reason)
	else:
		conversation=load("res://scripts/story/child_conversation.gd").new().setup(main,self)
		add_child(conversation)

## Read-only diagnostic: no new spawn, story enrollment or save mutation.
func arrival_status()->Dictionary:
	return {"available":available,"form":current_form,"phase":travel.phase,"town":travel.town,"observed":seen_town,"asset_failure":asset_failure_reason,"arrival_blocker":arrival_blocked_reason}

func _load_form(path:String,mansion_cache:=false)->Dictionary:
	asset_failure_reason=""
	if not ResourceLoader.exists(path):asset_failure_reason="missing rig: "+path;return {}
	var packed:PackedScene=mansion_scene_cache.get(path) if mansion_cache else null
	if packed==null:packed=load(path) as PackedScene
	if packed==null:asset_failure_reason="rig failed to load: "+path;return {}
	var candidate:=packed.instantiate() as Node3D
	if candidate==null:asset_failure_reason="rig is not a Node3D: "+path;return {}
	var player:=_animation_player(candidate)
	if player==null or candidate.find_children("*","Skeleton3D",true,false).is_empty():
		asset_failure_reason="missing animation player or skeleton: "+path
		candidate.free();return {}
	for clip in ["idle","walk","salute"]:
		if not player.has_animation(clip) or player.get_animation(clip).get_track_count()==0:
			asset_failure_reason="missing or empty "+clip+" action: "+path
			candidate.free();return {}
	var salute_length:float=player.get_animation("salute").length
	if salute_length<.4 or salute_length>4.8:
		asset_failure_reason="invalid salute duration: "+path
		candidate.free();return {}
	var bounds:Array=[null];_bounds(candidate,Transform3D.IDENTITY,bounds,true)
	if bounds[0]==null:
		asset_failure_reason="missing mesh bounds: "+path
		candidate.free();return {}
	var a:AABB=bounds[0]
	if a.size.y<1.5 or a.size.y>2.3:
		asset_failure_reason="invalid model height: "+path
		candidate.free();return {}
	if mansion_cache:mansion_scene_cache[path]=packed
	return {"model":candidate,"anim":player,"bounds":a}

func _prepare_exact_actor()->bool:
	var first:=_load_form(EXACT_RIG)
	if first.is_empty():return false
	body=CharacterBody3D.new();body.name="NarratorDaughterActor"
	body.collision_layer=0;body.collision_mask=1;body.floor_snap_length=.6;body.floor_max_angle=deg_to_rad(50.)
	body.set_meta("stable_character_id",STABLE_ID)
	body.set_meta("shared_narrator_identity","narrator_child")
	var shape:=CapsuleShape3D.new();shape.radius=BODY_RADIUS;shape.height=BODY_HEIGHT
	var col:=CollisionShape3D.new();col.shape=shape;col.position.y=BODY_HEIGHT*.5;body.add_child(col)
	_install_form(first,FORM.DAUGHTER)
	ink_fx=INK.new();ink_fx.name="NarratorDaughterInk";body.add_child(ink_fx)
	speech=DAUGHTER_SPEECH.new().setup(BODY_HEIGHT,null,1.);body.add_child(speech)
	body.hide();body.position=Vector3(0.,-4000.,0.);add_child(body)
	return true

## Ordinary travel swaps under ink; the mansion instead swaps abruptly under
## a local dimensional interference. The existing body, travel state,
## quest/story lease, speech and ink remain the same physical identity.
func _install_form(source:Dictionary,form:String)->void:
	face_overlay.clear()
	_clear_giggle()
	if is_instance_valid(model):
		# Release temporary shader overrides before detaching the old rig.
		_set_mansion_glitch(-1.)
		_set_shadow(0.)
		# Persistent ink/speech retain their original private-city layer.
		# Only old visual-model entries are invalidated on form replacement.
		for g in original_layers.keys():
			if not is_instance_valid(g) or model.is_ancestor_of(g):original_layers.erase(g)
		body.remove_child(model)
		model.queue_free()
	materials.clear();shadow_active=false;glitch_active=false
	model=source.model;anim=source.anim
	var a:AABB=source.bounds
	var scale_:float=BODY_HEIGHT/a.size.y
	walk_stride=WALK_CYCLE_DISTANCE*scale_
	model.scale=Vector3.ONE*scale_
	model.position=Vector3(-(a.position.x+a.size.x*.5)*scale_,-a.position.y*scale_,-(a.position.z+a.size.z*.5)*scale_)
	model.rotation.y=facing
	body.add_child(model)
	face_overlay=FACE_OVERLAY.new();face_overlay.setup(model,anim)
	var skeleton:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	giggle=GIGGLE.new();giggle.name="NarratorChildGiggle";giggle.model=model;giggle.use_jaw=face_overlay.shape_slot("smile").is_empty();giggle.neck_amplitude=.008 if form==FORM.SON else .022;skeleton.add_child(giggle)
	for clip in ["idle","walk"]:anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.get_animation("salute").loop_mode=Animation.LOOP_NONE
	current_anim=""
	current_form=form
	body.set_meta("narrator_form",form)
	body.set_meta("display_name","Narrator's Son" if form==FORM.SON else DISPLAY_NAME)
	body.set_meta("role","narrator_son" if form==FORM.SON else "narrator_daughter")
	_collect_materials()
	if is_instance_valid(speech):_set_city_layers(city_layer)

func _discard_pending_form()->void:
	if not pending_model.is_empty():
		var n:Node=pending_model.model
		if is_instance_valid(n):n.free()
	pending_model={};pending_form=""

func _exit_tree()->void:
	_set_mansion_glitch(-1.)
	_discard_pending_form()

func _cancel_mansion_glitch()->void:
	if mansion_glitch<0. and not glitch_active:return
	_set_mansion_glitch(-1.)
	mansion_glitch=-1.;mansion_swapped=false
	_discard_pending_form()
	mansion_wait=rng.randf_range(7.,13.)

func _tick_mansion_glitch(dt:float,player=null)->bool:
	# The mansion uses a separate, full-opacity, in-place visual lease.
	# Cancel rather than leaving half-glitched art on a menu, exit or scene.
	var inside:bool=story_owner.is_empty() and travel.phase==TRAVEL.Phase.PRESENT and travel.town=="haunted_mansion" and seen_town=="haunted_mansion"
	if inside and is_instance_valid(main) and VOICE_GATE.cinematic(main):
		_cancel_mansion_glitch()
		return true # a private camera lease must not start another form/travel event
	if inside and is_instance_valid(player) and not _in_town(player.global_position,"haunted_mansion"):inside=false
	if not inside:
		_cancel_mansion_glitch()
		mansion_scene_cache.clear();mansion_wait=8.;return false
	if mansion_glitch<0.:
		mansion_wait-=dt
		if mansion_wait>0.:return true
		# A genuine spoken reply completes before a new instability cycle.
		if is_instance_valid(conversation) and conversation.replying():return true
		_discard_pending_form()
		pending_form=FORM.SON if current_form==FORM.DAUGHTER else FORM.DAUGHTER
		pending_model=_load_form(SON_RIG if pending_form==FORM.SON else EXACT_RIG,true)
		if pending_model.is_empty():
			_discard_pending_form();mansion_wait=5.;return true
		mansion_glitch=0.;mansion_swapped=false
		walk_target=Vector3.INF;body.velocity=Vector3.ZERO
		speech.until=speech.clock;speech.hide()
		_play("idle")
	mansion_glitch+=maxf(dt,0.)
	if not mansion_swapped and mansion_glitch>=GLITCH_HALF:
		# Same physical child; instantaneous replacement of the source
		# mesh/rig. No hidden body, shadow sink, opacity dissolve or teleport.
		var next:=pending_model
		var form:=pending_form
		pending_model={};pending_form=""
		_install_form(next,form)
		_play("idle")
		mansion_swapped=true
	if mansion_glitch>=GLITCH_DURATION:
		_set_mansion_glitch(-1.)
		mansion_glitch=-1.;mansion_wait=rng.randf_range(7.,13.)
		roam_wait=1.
		return true
	_set_mansion_glitch(mansion_glitch)
	return true

func _tick_form(dt:float,p)->void:
	# Existing story camera lease stays authoritative until its scene ends.
	if not story_owner.is_empty():return
	form_retry=maxf(0.,form_retry-dt)
	var game=get_node_or_null("/root/Game")
	var desired:=FORM.desired_for(main,game)
	if desired==current_form:
		_discard_pending_form();return
	if pending_form!=desired:
		_discard_pending_form()
		if form_retry>0.:return
		pending_model=_load_form(SON_RIG if desired==FORM.SON else EXACT_RIG)
		if pending_model.is_empty():
			form_retry=3.;return
		pending_form=desired
	if travel.phase==TRAVEL.Phase.PRESENT:
		_begin_departure(p)
	elif travel.phase==TRAVEL.Phase.WAITING and not body.visible:
		var next:=pending_model
		pending_model={};pending_form=""
		_install_form(next,desired)
		_set_shadow(1.)
		# Actual arrival continues through existing checked town placement.

func _animation_player(node:Node)->AnimationPlayer:
	if node is AnimationPlayer:return node
	for child in node.get_children():
		var p:=_animation_player(child)
		if p:return p
	return null

func _bounds(n:Node,xf:Transform3D,out:Array,top:=false)->void:
	var t:=xf
	if n is Node3D and not top:t=xf*(n as Node3D).transform
	if n is MeshInstance3D:
		var a:AABB=t*(n as MeshInstance3D).get_aabb()
		out[0]=a if out[0]==null else (out[0] as AABB).merge(a)
	for c in n.get_children():_bounds(c,t,out)

func _collect_materials()->void:
	for node in model.find_children("*","MeshInstance3D",true,false):
		var m:=node as MeshInstance3D
		if m.mesh==null:continue
		var rows:Array=[]
		for i in m.mesh.get_surface_count():
			var orig:=m.get_active_material(i)
			var fx:=ShaderMaterial.new();fx.shader=SHADOW
			var glitch:=ShaderMaterial.new()
			glitch.shader=MANSION_GLITCH_ALPHA if orig is StandardMaterial3D and orig.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA else MANSION_GLITCH
			if orig is StandardMaterial3D:
				for mat in [fx,glitch]:
					mat.set_shader_parameter("source_albedo",orig.albedo_texture)
					mat.set_shader_parameter("base_tint",orig.albedo_color)
					mat.set_shader_parameter("source_roughness",orig.roughness)
				glitch.set_shader_parameter("source_metallic",orig.metallic)
			rows.append({"previous":m.get_surface_override_material(i),"fx":fx,"glitch":glitch})
		materials.append({"mesh":m,"override":m.material_override,"rows":rows})

func _set_mansion_glitch(phase:float)->void:
	if phase<0.:
		if glitch_active:
			for e in materials:
				var m:MeshInstance3D=e.mesh
				if not is_instance_valid(m):continue
				m.material_override=e.override
				for i in e.rows.size():m.set_surface_override_material(i,e.rows[i].previous)
		glitch_active=false
		return
	if not is_instance_valid(body) or not is_instance_valid(model):return
	if shadow_active:_set_shadow(0.)
	if not glitch_active:
		face_overlay.clear();_clear_giggle()
	for e in materials:
		var m:MeshInstance3D=e.mesh
		if not is_instance_valid(m):continue
		if not glitch_active:m.material_override=null
		for i in e.rows.size():
			var fx:ShaderMaterial=e.rows[i].glitch
			fx.set_shader_parameter("glitch_phase",clampf(phase,0.,GLITCH_DURATION))
			fx.set_shader_parameter("actor_origin",body.global_position)
			if not glitch_active:m.set_surface_override_material(i,fx)
	glitch_active=true

func _set_shadow(amount:float)->void:
	if amount>.001 and glitch_active:_set_mansion_glitch(-1.)
	network_shadow=amount
	if amount>.001:
		face_overlay.clear()
		_clear_giggle()
	if is_instance_valid(ink_fx):ink_fx.update_shadow(amount,facing)
	if amount<=.001:
		if shadow_active:
			for e in materials:
				var m:MeshInstance3D=e.mesh
				m.material_override=e.override
				for i in e.rows.size():m.set_surface_override_material(i,e.rows[i].previous)
		shadow_active=false;return
	for e in materials:
		var m:MeshInstance3D=e.mesh
		if not shadow_active:m.material_override=null
		for i in e.rows.size():
			var fx:ShaderMaterial=e.rows[i].fx
			fx.set_shader_parameter("shadow_amount",minf(amount/.81,1.))
			fx.set_shader_parameter("actor_origin",body.global_position)
			if not shadow_active:m.set_surface_override_material(i,fx)
	shadow_active=true

func _seat1(story_mode:=false):
	if main==null or not main.is_playing() or main.guest:return null
	var pl=main.player(1)
	if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet):return null
	var p=pl.pet
	if p.has_meta("dev_encounter_practice"):return null
	if not p.visible or not p.controlled or p.puppet or p.fainted or p.menu_input_blocked or p.bubble_visit or p.dozing:return null
	if not story_mode and (p.frozen or main.in_cutscene):return null
	for key in ["passing","dolphin_ride","jade_cart_ride","jade_incline_ride"]:
		if p.has_meta(key):return null
	return p

func _physics_process(dt:float)->void:
	if not available:return
	if main.guest:
		# Host drives the single identity; interpolate only visual motion.
		if body.visible and network_point.is_finite():
			body.global_position=body.global_position.lerp(network_point,minf(1.,dt*14.))
			facing=lerp_angle(facing,network_facing,minf(1.,dt*14.));model.rotation.y=facing
			if not shadow_active and not glitch_active:face_overlay.tick(dt)
		return
	var p=_seat1(not story_owner.is_empty())
	if p==null:
		_cancel_mansion_glitch()
		arrival_blocked_reason="waiting_for_eligible_P1"
		face_overlay.clear()
		_clear_giggle()
		# Do not advance a fade, move between towns, or interrupt a menu/transport.
		body.velocity=Vector3.ZERO
		if anim.is_playing():anim.pause();pause_motion=true
		return
	if travel.phase==TRAVEL.Phase.PRESENT:arrival_blocked_reason=""
	elif seen_town.is_empty():arrival_blocked_reason="waiting_for_P1_town"
	var mansion_override:=_tick_mansion_glitch(dt,p)
	if not mansion_override:_tick_form(dt,p)
	if mansion_glitch>=0.:
		_ground_stop(dt)
		return
	if pause_motion:
		pause_motion=false
		if not current_anim.is_empty() and travel.phase!=TRAVEL.Phase.WAITING:anim.play(current_anim)
	town_scan-=dt
	if town_scan<=0.:
		town_scan=.25
		if story_owner.is_empty():
			seen_town=_town_for(p,p.global_position) if p.is_on_floor() else ""
			inside_old=not travel.town.is_empty() and _town_for(p,p.global_position,travel.town,2.5)==travel.town
			if not seen_town.is_empty() and seen_town!=normal_town:
				_set_normal_entry(p,seen_town)
			# A cold/removed owner is not a reason to materialize at P1.
			# Return to the same area anchor if native support returns.
			if travel.phase==TRAVEL.Phase.PRESENT and not _normal_owner_ready(body.global_position,travel.town):
				_begin_departure(p)
		else:
			seen_town="" if story_departing else "story:"+story_owner
			inside_old=not story_departing and travel.town==seen_town
	var event:String=travel.tick(dt,seen_town,inside_old)
	match event:
		"depart":_begin_departure(p)
		"shadow_out":
			if story_fast:travel.duration=.35
			_set_shadow(.002)
		"hide":
			_set_shadow(1.);body.hide();anim.pause()
			body.velocity=Vector3.ZERO;walk_target=Vector3.INF
			if story_fast:travel.observed_for=TRAVEL.ENTER_DELAY;destination_retry=0.
		"seek":
			destination_retry-=dt
			if destination_retry<=0.:
				destination_retry=.65
				var where:=_destination(p,seen_town)
				if where.is_finite():
					arrival_blocked_reason=""
					_appear(where,p,seen_town)
				else:arrival_blocked_reason="no_safe_arrival_path"
		"ready":
			_set_shadow(0.);_play("idle");roam_wait=1.5
			if story_owner.is_empty():arrived_in_town.emit(travel.town)
			else:story_reached=true
	if travel.phase in [TRAVEL.Phase.SHADOW_IN,TRAVEL.Phase.SHADOW_OUT]:
		_set_shadow(travel.shadow_amount())
	if travel.phase==TRAVEL.Phase.WAITING:return
	if travel.phase==TRAVEL.Phase.PRESENT:
		if is_instance_valid(conversation) and conversation.replying() and story_owner.is_empty():
			var target:Vector3=conversation.look_target()
			if target.is_finite():
				var to:=target-body.global_position
				if Vector2(to.x,to.z).length()>.2:
					facing=lerp_angle(facing,atan2(to.x,to.z),minf(1.,dt*5.));model.rotation.y=facing
			_ground_stop(dt)
			_play("speak" if anim.has_animation("speak") else "idle")
		else:
			if story_owner.is_empty() and (not is_instance_valid(giggle) or not giggle.running):_roam(dt,p)
			_walk(dt,p)
	else:
		_ground_stop(dt)
	if (not story_owner.is_empty() and story_ready(story_owner) or is_instance_valid(giggle) and giggle.running or is_instance_valid(conversation) and conversation.replying()) and not shadow_active:face_overlay.tick(dt)
	else:face_overlay.clear()
	if travel.phase==TRAVEL.Phase.PRESENT and story_owner.is_empty():_ambient(dt,p)

func _begin_departure(p)->void:
	if not travel.depart(anim.get_animation("salute").length):return
	face_overlay.clear()
	_clear_giggle()
	walk_target=Vector3.INF;body.velocity=Vector3.ZERO;story_reached=false;story_gesture_left=0.
	speech.visible=false
	var to:Vector3=p.global_position-body.global_position
	if Vector2(to.x,to.z).length()>.1:facing=atan2(to.x,to.z)
	model.rotation.y=facing
	_play("salute")
	departure_started.emit(travel.town)

func _appear(where:Vector3,p,town:String)->void:
	if not travel.appear(town):return
	if story_fast:travel.duration=.40
	# Relocation only happens after complete invisibility; body never overlaps a player.
	body.global_position=where;body.velocity=Vector3.ZERO
	if story_owner.is_empty():roam_home=where
	_set_city_layers(_in_private_city(p,where))
	var d:Vector3=p.global_position-where
	facing=atan2(d.x,d.z);model.rotation.y=facing
	_set_shadow(1.);_play("idle");body.show()
	walk_target=Vector3.INF;story_reached=false

func _play(name_:String)->void:
	if current_anim==name_ and anim.is_playing() and name_!="salute":return
	current_anim=name_;anim.speed_scale=1.;anim.play(name_,.12 if name_!="salute" else .08)

func _ground_stop(dt:float)->void:
	body.velocity.x=0.;body.velocity.z=0.
	body.velocity.y-=18.*dt;body.move_and_slide()

func _space()->PhysicsDirectSpaceState3D:return body.get_world_3d().direct_space_state
func _exclude()->Array[RID]:return [body.get_rid()]

func _players()->Array:
	return main.players.map(func(pl):return pl.pet)

func _resident_clear(point:Vector3)->bool:
	var folk=main.get_node_or_null("Folk")
	if folk==null:return true
	for n in folk.all:
		if is_instance_valid(n) and n.visible and not n.hidden_for_player and n.global_position.distance_to(point)<1.20:return false
	return true

func _bee_city()->Node3D:
	return get_tree().get_first_node_in_group(BEE_VIEW.GROUP) as Node3D

func _in_private_city(p,at:Vector3)->bool:
	var city:=_bee_city()
	# Only the existing view/access system records gate traversal. Never grant it here.
	return is_instance_valid(p) and p.has_meta(BEE_VIEW.CAME_IN) and is_instance_valid(city) and BEE_VIEW.player_inside(city,p.global_position) and city.to_local(at).z<-.42 and BEE_VIEW.player_inside(city,at)

func _town_for(p,at:Vector3,only:="",margin:=0.)->String:
	if (only.is_empty() or only=="grand_bee_latis") and _in_private_city(p,at):return "grand_bee_latis"
	if only=="grand_bee_latis":return ""
	var id:=TOWNS.town_at(main.exploration_map,at,only,margin)
	# An atlas pin is never permission to see the private city.
	return "" if id=="grand_bee_latis" else id

func _set_city_layers(inside:bool)->void:
	city_layer=inside
	for n in body.find_children("*","GeometryInstance3D",true,false):
		var g:=n as GeometryInstance3D
		if g==speech.bubble or g==speech.label or g.has_meta("speech_pull_visual"):continue
		if not original_layers.has(g):original_layers[g]=g.layers
		g.layers=BEE_VIEW.MASK if inside else original_layers[g]
	speech.set("city_mask",BEE_VIEW.MASK if inside else 0)
	if speech.speaking():speech._presentation()

func _in_town(at:Vector3,id:String)->bool:
	return _town_for(_seat1(true),at,id)==id and spots.dry(id,at)

func _set_normal_entry(p,town:String)->void:
	normal_town=town;normal_entry=p.global_position;normal_anchor=Vector3.INF

func _normal_owner_ready(point:Vector3,town:String)->bool:
	if not point.is_finite() or not _in_town(point,town):return false
	# Pending authored detail can have a placeholder/retained floor but no
	# full barriers or nearby NPCs. Never admit a region on Bella's behalf.
	var level=main.get("level")
	if is_instance_valid(level):
		var path:="Valley/JadeValley" if town=="jade_valley" else "Valley/HoneyBog" if town=="honey_bog" else "HighMountain/Three Lantern City" if town=="three_lantern_city" else "HighMountain/Saddle" if town in ["wind_bell","lantern_pass"] else ""
		var owner:Node=level.get_node_or_null(path) if not path.is_empty() else null
		if not path.is_empty() and not is_instance_valid(owner):return false
		if is_instance_valid(owner):
			if owner.has_method("home_detail_pending") and owner.home_detail_pending():return false
			if owner.has_method("is_resident") and not owner.is_resident():return false
	var stream=main.get("world_stream_host")
	if is_instance_valid(stream):
		for owner in stream.building_owners:
			if is_instance_valid(owner) and owner.requires_point(point,1.0) and not owner.resident():return false
		for owner in stream.cave_owners:
			if not is_instance_valid(owner) or owner.state==owner.State.READY:continue
			if owner._touches(AABB(point-Vector3(.55,.1,.55),Vector3(1.1,2.1,1.1)),owner._guards):return false
		var exclude:=_exclude()
		for hero in _players():
			if is_instance_valid(hero):exclude.append(hero.get_rid())
		var hit:=_space().intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.45,point-Vector3.UP*.65,1,exclude))
		if not stream._floor_owner(hit):return false
	return true

func _anchor_floor(p,at:Vector3,town:String)->Vector3:
	if not at.is_finite() or normal_entry.distance_to(at)>ARRIVAL_LOCAL_REACH or not _in_town(at,town):return Vector3.INF
	var exclude:=_exclude();exclude.append(p.get_rid())
	var point:=spots.floor_at(_space(),at,exclude,1.8)
	return point if point.is_finite() and _normal_owner_ready(point,town) else Vector3.INF

func _choose_normal_anchor(p,town:String)->Vector3:
	# Real registered P1 respawn pad, then nearest registered local pad.
	# Pads are already surveyed native standing surfaces; never unlock them.
	var center:Vector3=Game.checkpoint_for(1)
	var registry:Dictionary=Game.get("_checkpoint_site_pads")
	var pads:Variant=registry.get(Vector3i((center*10.).round()))
	if pads is PackedVector3Array and not pads.is_empty():
		var saved:=_anchor_floor(p,pads[0],town)
		if saved.is_finite():return saved
	var best:=Vector3.INF
	for key in registry:
		var row:Variant=registry[key]
		if not row is PackedVector3Array or row.is_empty():continue
		var point:Vector3=row[0]
		if normal_entry.distance_to(point)>ARRIVAL_LOCAL_REACH or normal_entry.distance_to(point)>=normal_entry.distance_to(best):continue
		var safe:=_anchor_floor(p,point,town)
		if safe.is_finite():best=safe
	if best.is_finite():return best
	# Authored actual area arrivals may exist where there is no checkpoint.
	var atlas=main.exploration_map
	if atlas!=null:
		var area:Vector3=atlas._real_anchors.get(town,atlas._passenger_arrivals.get(town,Vector3.INF))
		var safe:=_anchor_floor(p,area,town)
		if safe.is_finite():return safe
	# Last resort: the first grounded entrance into this area, not the live
	# player position. All subsequent candidates remain physically checked.
	return _anchor_floor(p,normal_entry,town)

func _normal_clear(point:Vector3,p,town:String,spawning:=true)->bool:
	# Walking visibly across the town is fine; only a new materialization
	# must avoid the forward cone. Existing walk/player spacing still applies.
	return _normal_owner_ready(point,town) and spots.separated(point,p,_players()) and _resident_clear(point) and (not spawning or not _in_player_lane(point))

func _in_player_lane(point:Vector3)->bool:
	# Nearby seats' actual forward/travel lanes, regardless of camera
	# orientation. The child can be seen at a side, but not summoned in
	# front of a running hero. No change to actual collision masks.
	for hero in _players():
		if not is_instance_valid(hero) or not hero.visible:continue
		var delta:=Vector2(point.x-hero.global_position.x,point.z-hero.global_position.z)
		if delta.length()>16. or absf(point.y-hero.global_position.y)>3.:continue
		var facing_:Vector3=hero.facing
		var forward:=Vector2(facing_.x,facing_.z).normalized()
		var moving:=Vector2(hero.velocity.x,hero.velocity.z)
		if forward.length_squared()>.1 and delta.normalized().dot(forward)>.45:return true
		if moving.length()>1. and delta.normalized().dot(moving.normalized())>.45:return true
	return false

func _destination(p,town:String)->Vector3:
	if town.is_empty():return Vector3.INF
	if not story_owner.is_empty():
		var point:=spots.floor_at(_space(),story_point,_exclude(),.60)
		if point.is_finite() and _story_spacing(point):return point
		return Vector3.INF
	if not p.is_on_floor():return Vector3.INF
	if normal_town!=town:_set_normal_entry(p,town)
	if not normal_anchor.is_finite():normal_anchor=_choose_normal_anchor(p,town)
	if not normal_anchor.is_finite():return Vector3.INF
	if not _normal_owner_ready(normal_anchor,town):return Vector3.INF
	var best:=Vector3.INF
	var checked_paths:=0
	var offset:=rng.randf_range(0.,TAU)
	var exclude:=_exclude();exclude.append(p.get_rid())
	for radius:float in [3.8,5.2,7.0]:
		for j in 12:
			var angle:=offset+TAU*float(j)/12.
			var sample:=normal_anchor+Vector3(cos(angle)*radius,0.,sin(angle)*radius)
			var point:=spots.floor_at(_space(),sample,_exclude(),1.4)
			if not point.is_finite() or not _normal_clear(point,p,town):continue
			if checked_paths>=6:return best
			checked_paths+=1
			if not spots.walkable(_space(),normal_anchor,point,exclude,func(v):return _normal_owner_ready(v,town)):continue
			# Do not favor an on-screen materialization. A side/back location
			# remains a fallback when local walls constrain the area.
			if not _onscreen(point):return point
			if not best.is_finite():best=point
	return best

func _onscreen(where:Vector3)->bool:
	for c in get_tree().get_nodes_in_group("player_cam"):
		if c is Camera3D and c.global_position.distance_to(where)<45. and c.is_position_in_frustum(where+Vector3.UP*.8):return true
	return false

func _roam(dt:float,p)->void:
	if walk_target.is_finite():return
	roam_wait-=dt
	if roam_wait>0.:return
	roam_wait=rng.randf_range(2.0,4.5)
	var center:=body.global_position
	if not roam_home.is_finite():roam_home=center
	var toward:Vector3=roam_home-center;toward.y=0.
	var base:=atan2(toward.z,toward.x) if toward.length()>ROAM_REACH*.58 else rng.randf_range(0.,TAU)
	var angles:=[0.,.7,-.7,1.4,-1.4,PI]
	for offset:float in angles:
		var angle:float=base+offset
		var point:=spots.floor_at(_space(),center+Vector3(cos(angle),0.,sin(angle))*rng.randf_range(2.4,4.7),_exclude(),.75)
		if not point.is_finite() or point.distance_to(roam_home)>ROAM_REACH or not _normal_clear(point,p,travel.town,false):continue
		if spots.walkable(_space(),center,point,_exclude(),func(v):return _normal_owner_ready(v,travel.town)):
			_set_walk(point);return

func _set_walk(point:Vector3)->void:
	walk_target=point;stall=0.;previous_walk_dist=INF

func _walk(dt:float,p)->void:
	if not walk_target.is_finite():
		_ground_stop(dt)
		if not story_owner.is_empty() and story_gesture_left>0.:
			story_gesture_left=maxf(0.,story_gesture_left-dt);return
		_play("idle");return
	var d:=walk_target-body.global_position;d.y=0.
	var distance:=d.length()
	if distance<.17:
		walk_target=Vector3.INF;roam_wait=rng.randf_range(2.,4.)
		if not story_owner.is_empty():story_reached=true
		_ground_stop(dt);_play("idle");return
	for pl in _players():
		if is_instance_valid(pl) and pl.visible and pl.global_position.distance_to(body.global_position)<1.35:
			_ground_stop(dt);_play("idle");return
	var move:=d.normalized()*minf(WALK_SPEED,distance/maxf(dt,.001))
	body.velocity.x=move.x;body.velocity.z=move.z;body.velocity.y-=18.*dt
	var floor:=body.is_on_floor();body.move_and_slide()
	if floor and body.is_on_wall():STEP_UP.over(body,Vector2(move.x,move.z),BODY_RADIUS,dt)
	facing=lerp_angle(facing,atan2(move.x,move.z),minf(1.,dt*7.));model.rotation.y=facing
	if distance<previous_walk_dist-.008:stall=0.
	else:stall+=dt
	previous_walk_dist=distance
	if stall>1.3:
		walk_target=Vector3.INF;story_reached=false;_ground_stop(dt);_play("idle");return
	var real:=Vector2(body.get_real_velocity().x,body.get_real_velocity().z).length()
	if real<.16:_play("idle")
	else:
		_play("walk")
		anim.speed_scale=clampf(real*anim.get_animation("walk").length/walk_stride,.55,1.5)

func _ambient(dt:float,p)->void:
	if is_instance_valid(conversation) and conversation.engaged():return
	ambient_wait-=dt
	if ambient_wait>0. or speech.speaking() or p.char_name!="Stiffles":return
	var d:float=p.global_position.distance_to(body.global_position)
	if d<2.2 or d>6.5:return
	var ray:=PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*1.4,p.global_position+Vector3.UP*.9,1,[body.get_rid(),p.get_rid()])
	if not _space().intersect_ray(ray).is_empty():return
	if speech.reserve_ambient():
		var lines:=["Stiffles! There you are.","Stiffles! Looking wonderfully heroic. In your own way.","Your bell makes everything more dramatic, Stiffles."]
		speech.say(lines[ambient_index%lines.size()],true)
		# Occasional mischievous reaction, never a constant motion loop.
		if ambient_index%3==1 and not walk_target.is_finite():
			_begin_giggle()
		ambient_index+=1;ambient_wait=75.

func _story_spacing(point:Vector3)->bool:
	if not _resident_clear(point):return false
	for p in _players():
		if is_instance_valid(p) and p.visible and p.global_position.distance_to(point)<1.9:return false
	return true

func can_prepare_story()->bool:
	return current_form==FORM.DAUGHTER and available and is_instance_valid(body) and is_instance_valid(model) and model.scene_file_path==EXACT_RIG and is_instance_valid(anim) and anim.has_animation("idle") and anim.has_animation("walk") and anim.has_animation("salute")

## Exclusive asynchronous lease for separately-authored opening/cutscene beats.
## The caller waits for story_ready; neither quest progress nor speaker names change.
func story_claim(stage_id:String,at:Vector3,fast:=false)->bool:
	if not available or mansion_glitch>=0. or stage_id.is_empty() or story_departing or (not story_owner.is_empty() and story_owner!=stage_id):return false
	if current_form!=FORM.DAUGHTER and stage_id.get_slice(":",0) in ["meet_queen","meet_mayor","cave_reveal"]:return false
	var p=_seat1(true)
	if p==null:return false
	var point:=spots.floor_at(_space(),at,_exclude(),.65)
	if not point.is_finite() or not _story_spacing(point):return false
	if story_owner==stage_id and story_point.distance_to(point)<.45:return true
	face_overlay.clear()
	_clear_giggle()
	story_fast=fast
	story_owner=stage_id;story_point=point;story_goal=Vector3.INF;story_reached=false;story_gesture_left=0.;story_departing=false
	walk_target=Vector3.INF;town_scan=0.
	if travel.phase==TRAVEL.Phase.PRESENT:
		if body.global_position.distance_to(point)<1.25:
			travel.town="story:"+stage_id;story_reached=true
		else:
			_begin_departure(p)
			if story_fast and travel.phase==TRAVEL.Phase.SALUTE:travel.duration=.18
	if story_fast and travel.phase==TRAVEL.Phase.WAITING:
		travel.observed="story:"+story_owner;travel.observed_for=TRAVEL.ENTER_DELAY;destination_retry=0.
	return true

func story_ready(stage_id:String)->bool:
	return available and not story_departing and story_owner==stage_id and travel.town=="story:"+stage_id and travel.phase==TRAVEL.Phase.PRESENT and body.visible

func story_focal_point()->Vector3:
	return body.global_position+Vector3.UP*1.60 if available and body.visible else Vector3.INF

func story_say(line:String,show_world_bubble:=true)->bool:
	if line.is_empty() or story_owner.is_empty() or not story_ready(story_owner) or speech.speaking():return false
	if show_world_bubble:speech.say(line,false)
	story_line.emit(line);return true

## Optional real-source expression, independent of the playing gesture/walk and blink.
## Unsupported older rigs simply return false; never synthesize mouth poses.
func story_expression(stage_id:String,shape:String,strength:=.65,duration:=1.2)->bool:
	if not story_ready(stage_id) or shadow_active or _seat1(true)==null:return false
	return face_overlay.begin(shape,strength,duration)

func story_play(stage_id:String,clip:String)->bool:
	if not story_ready(stage_id) or walk_target.is_finite() or clip not in ["idle","salute","fidget","speak"] or not anim.has_animation(clip):return false
	_play(clip);story_gesture_left=anim.get_animation(clip).length
	return true

## Both forms share the same timing/semantic joint modifier; the actual
## form's fitted smile shape remains optional and never invented.
func _begin_giggle()->bool:
	if shadow_active or travel.phase!=TRAVEL.Phase.PRESENT or walk_target.is_finite() or not is_instance_valid(giggle):
		return false
	if not giggle.begin():
		return false
	face_overlay.begin("smile",.62,GIGGLE.LENGTH)
	return true

func _clear_giggle()->void:
	if is_instance_valid(giggle):giggle.clear()

func story_giggle(stage_id:String)->bool:
	return story_ready(stage_id) and _begin_giggle()

func story_walk_to(stage_id:String,at:Vector3)->bool:
	if not story_ready(stage_id):return false
	var point:=spots.floor_at(_space(),at,_exclude(),.65)
	if not point.is_finite() or not _story_spacing(point) or not spots.walkable(_space(),body.global_position,point,_exclude(),func(_v):return true):return false
	story_goal=point;story_reached=false;story_gesture_left=0.;_set_walk(point);return true

func story_arrived(stage_id:String)->bool:
	return story_ready(stage_id) and story_reached

## Explicit authored scene departure, using the exact same real travel sequence.
## No replacement/respawn until the existing story owner releases the lease.
func story_depart(stage_id:String)->bool:
	if not story_ready(stage_id):return false
	var p=_seat1(true)
	if p==null:return false
	story_departing=true;town_scan=0.;_begin_departure(p)
	return travel.phase==TRAVEL.Phase.SALUTE

func story_departed(stage_id:String)->bool:
	return available and story_owner==stage_id and story_departing and travel.phase==TRAVEL.Phase.WAITING and not body.visible

func story_release(stage_id:String)->bool:
	if story_owner!=stage_id or stage_id.is_empty():return false
	face_overlay.clear()
	_clear_giggle()
	story_fast=false
	story_owner="";story_point=Vector3.INF;story_goal=Vector3.INF;story_reached=false;story_gesture_left=0.;story_departing=false;walk_target=Vector3.INF
	town_scan=0.;roam_wait=1.5
	var p=_seat1(true)
	if p!=null and travel.phase==TRAVEL.Phase.PRESENT:
		var id:=_town_for(p,p.global_position)
		if not id.is_empty() and _in_town(body.global_position,id):
			travel.town=id
			_set_normal_entry(p,id);roam_home=body.global_position
	return true


## Host's exact logical actor; guest presentation does not acquire story claims.
func opening_network_row(p:Node3D)->Array:
	if not available or not is_instance_valid(body) or not body.visible or not is_instance_valid(p) or p.global_position.distance_to(body.global_position)>75.:return []
	var row:Array=[body.global_position,facing,current_form,current_anim,network_shadow,anim.current_animation_position if anim.is_playing() else 0.,city_layer,
		[face_overlay.shape,face_overlay.strength,face_overlay.duration,face_overlay.elapsed] if face_overlay.active else [],
		giggle.elapsed if is_instance_valid(giggle) and giggle.running else -1.,
		[speech.revision,speech.text.left(300),speech.ambient_line] if not glitch_active and speech.speaking() and p.global_position.distance_to(body.global_position)<18. else []]
	# Keep ordinary snapshots byte-shape-compatible with shipped guests.
	if glitch_active:row.append(mansion_glitch)
	return row

func apply_opening_network_row(row:Array)->void:
	if not main.guest or not available:return
	if row.size() not in [10,11]:
		_cancel_mansion_glitch();body.hide();anim.pause();face_overlay.clear();_clear_giggle();network_point=Vector3.INF;speech.until=speech.clock;speech.hide();return
	if not row[0] is Vector3 or not row[0].is_finite() or not is_finite(float(row[1])) or row[2] not in [FORM.DAUGHTER,FORM.SON] or row[3] not in ["idle","walk","salute",""] or not is_finite(float(row[4])) or not is_finite(float(row[5])):return
	var phase:float=-1.
	if row.size()==11:
		if not (row[10] is float or row[10] is int) or not is_finite(float(row[10])) or float(row[10])< -1. or float(row[10])>GLITCH_DURATION:return
		phase=float(row[10])
		if phase<0. and phase!=-1.:return
		if phase>=0. and float(row[4])>.001:return # never mix ordinary ink travel with a mansion glitch
	if current_form!=row[2]:
		var source:=_load_form(SON_RIG if row[2]==FORM.SON else EXACT_RIG)
		if source.is_empty():
			_cancel_mansion_glitch();return
		if phase<0.:body.hide()
		_install_form(source,row[2])
	network_point=row[0];network_facing=float(row[1])
	if not body.visible or body.global_position.distance_to(network_point)>5.:
		body.global_position=network_point;facing=network_facing;model.rotation.y=facing
	if city_layer!=bool(row[6]):_set_city_layers(bool(row[6]))
	if phase>=0.:
		_set_shadow(0.);mansion_glitch=phase;_set_mansion_glitch(phase)
	else:
		_cancel_mansion_glitch();_set_shadow(clampf(float(row[4]),0.,1.))
	var clip:String=row[3]
	if clip!="" and anim.has_animation(clip):
		if current_anim!=clip or not body.visible:
			_play(clip);anim.seek(clampf(float(row[5]),0.,anim.get_animation(clip).length),true)
		elif absf(anim.current_animation_position-float(row[5]))>.36:
			anim.seek(clampf(float(row[5]),0.,anim.get_animation(clip).length),true)
	if not shadow_active and not glitch_active:
		if row[7] is Array and row[7].size()==4:
			var shape:String=str(row[7][0])
			var duration:=clampf(float(row[7][2]),.35,3.)
			var elapsed:=clampf(float(row[7][3]),0.,duration)
			if not face_overlay.active or face_overlay.shape!=shape or elapsed+.15<face_overlay.elapsed:
				face_overlay.begin(shape,clampf(float(row[7][1]),0.,1.),duration)
			if face_overlay.active:face_overlay.elapsed=elapsed
		else:face_overlay.clear()
		var pulse:=float(row[8])
		if pulse>=0. and pulse<GIGGLE.LENGTH:
			if not giggle.running or pulse+.15<giggle.elapsed:giggle.begin()
			if giggle.running:giggle.elapsed=pulse
		else:_clear_giggle()
	if not glitch_active and row[9] is Array and row[9].size()==3:
		if int(row[9][0])>network_speech_revision:
			network_speech_revision=int(row[9][0]);speech.say(str(row[9][1]).left(300),bool(row[9][2]))
	else:speech.until=speech.clock;speech.hide()
	body.show()

func clear_opening_network_row()->void:
	if not available:return
	_cancel_mansion_glitch();body.hide();anim.pause();_set_shadow(0.);face_overlay.clear();_clear_giggle();network_point=Vector3.INF;network_speech_revision=-1;speech.until=speech.clock;speech.hide()
