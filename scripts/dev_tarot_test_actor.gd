extends CharacterBody3D
## A development-only, isolated encounter using the real Tarot source and
## battle timing. Does not call Game.tarot_progression, grant loot or save.
const CATALOG := preload("res://scripts/tarot_boss_catalog.gd")
const BATTLE := preload("res://scripts/tarot_boss_battle.gd")
const MOTION := preload("res://scripts/visual/tarot_boss_motion.gd")
const ASCENT := preload("res://scripts/visual/tarot_ascension.gd")
var ascent:Node3D
var card_id := 0
var player: Pet
var main: Node
var slot := 0
var battle
var anim: AnimationPlayer
var model: Node3D
var label: Label3D
var last_ram := -1
var player_hits := 3
var markers: Array[MeshInstance3D] = []
var marker_times: Array[float] = []
var defeated := false
var body_radius := .7
var body_height := 2.0
# Authored 24-fps source cue times, not arbitrary hit delays. Match the exact
# key pose to the battle resolve, then retime follow-through to recovery.
const MOTION_CUES := {
	"toxic_brew":14./24., "caustic_fumigation":18./24.,
	"venomous_gaze":17./24., "toxic_serpent_strike":14./24.,
	"six_wing_razor_surge":18./24., "venom_stinger_dive":22./24.
}
var motion_clip: StringName
var impact_pose := 0.
var motion_recovery := 0.
var motion_resolved := false
var clip_paused := false
var hit_popup: Label3D
var hit_time := 0.
var stagger_left := 0.
var approaching := false
const STANCE:=preload("res://scripts/visual/tarot_stance.gd")
var stance:STANCE
var flash_material: StandardMaterial3D
var flashed: Array[MeshInstance3D]=[]

static func available(card: int) -> bool:
	var row: Dictionary=CATALOG.source_for(card)
	return BATTLE.ATTACKS.has(card) and not row.is_empty() and ResourceLoader.exists(str(row.get("path","")))

func setup(owner: Node, player_slot: int, card: int, pet: Pet) -> bool:
	main=owner; slot=player_slot; player=pet
	if not available(card) or not _valid_player(): return false
	var row: Dictionary=CATALOG.source_for(card)
	var scene := load(row.path) as PackedScene
	if scene == null: return false
	card_id=card; battle=BATTLE.new()
	if not battle.configure(card): return false
	name="DevTarotBoss%d"%card
	model=scene.instantiate() as Node3D
	if model==null: return false
	add_child(model)
	anim=_find_anim(model)
	if anim==null: return false
	_install_motion(card_id)
	var bounds:=_bounds(model,Transform3D.IDENTITY)
	if bounds.size.y<.25 or not bounds.position.is_finite() or not bounds.size.is_finite():return false
	model.position.y-=bounds.position.y
	body_radius=clampf(minf(bounds.size.x,bounds.size.z)*.40,.40,1.1);body_height=clampf(bounds.size.y*.94,1.0,4.5)
	var shape:=CollisionShape3D.new(); var capsule:=CapsuleShape3D.new()
	capsule.radius=body_radius; capsule.height=maxf(body_height,2.*body_radius); shape.shape=capsule; shape.position.y=capsule.height*.5; add_child(shape)
	collision_layer=1; collision_mask=1
	label=Label3D.new(); label.font_size=52; label.outline_size=12; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.modulate=Color("#e7c9ff"); label.position=Vector3(0,bounds.size.y+.45,0); add_child(label)
	hit_popup=Label3D.new();hit_popup.position=Vector3(0,bounds.size.y*.82,0);hit_popup.font_size=64;hit_popup.outline_size=14;hit_popup.billboard=BaseMaterial3D.BILLBOARD_ENABLED;hit_popup.modulate=Color("#ffd975");hit_popup.hide();add_child(hit_popup)
	flash_material=StandardMaterial3D.new();flash_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;flash_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;flash_material.albedo_color=Color(1.,.68,.23,.25);flash_material.emission_enabled=true;flash_material.emission=Color(1.,.43,.14);flash_material.no_depth_test=false
	_play("Idle"); _label(); return true

func _install_motion(card:int) -> void:
	MOTION.install(model,anim,card,BATTLE.ATTACKS[card],MOTION_CUES)
	var impact:=preload("res://scripts/visual/tarot_impact.gd").attach(self,card,BATTLE.ATTACKS[card],MOTION_CUES)
	if impact:stance=STANCE.attach(impact.get_parent(),self,card)

# Keep the authoritative bearing in the normal network row. The visual
# pivot follows the committed clip, never the player's subsequent position.
func _face_bearing(target_yaw:float) -> void:
	var turn:=angle_difference(model.rotation.y,target_yaw)
	model.rotation.y=target_yaw
	if stance:stance.commit(turn)

func _bounds(node: Node, parent: Transform3D) -> AABB:
	var current:=parent
	if node is Node3D: current=parent*(node as Node3D).transform
	var has:=false; var total:=AABB()
	if node is MeshInstance3D and node.mesh!=null:
		total=current*node.get_aabb();has=total.size.length_squared()>0.0
	for child in node.get_children():
		var b:=_bounds(child,current)
		if b.size.length_squared()<=0.0:continue
		total=total.merge(b) if has else b;has=true
	return total

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:return n
	for child in n.get_children():
		var found:=_find_anim(child)
		if found:return found
	return null

func _clip(clip: String) -> StringName:
	if not is_instance_valid(anim):return &""
	if anim.has_animation("Duel/"+clip):return StringName("Duel/"+clip)
	if anim.has_animation(clip):return StringName(clip)
	for name_ in anim.get_animation_list():
		if str(name_).ends_with("/"+clip):return name_
	return &""

func _play(clip: String, speed:=1.) -> bool:
	var key:=_clip(clip)
	if key.is_empty():return false
	anim.speed_scale=speed;anim.play(key,.10);clip_paused=false
	return true

func _attack_config(id: String) -> Dictionary:
	for row in BATTLE.ATTACKS[card_id]:
		if row.id==id:return row
	return {}

func _begin_motion(attack: Dictionary) -> void:
	var config:=_attack_config(str(attack.attack))
	motion_clip=_clip(str(attack.motion));motion_resolved=false
	if motion_clip.is_empty() or config.is_empty():return
	var length:=anim.get_animation(motion_clip).length
	impact_pose=clampf(float(MOTION_CUES.get(attack.attack,length*.5)),.05,length-.05)
	# Resolve and recover on the timings fixed when this attack was shown.
	motion_recovery=float(attack.get("recovery",config.recovery))
	_play(str(attack.motion),impact_pose/maxf(.05,float(attack.get("windup",config.windup))))
	anim.seek(0.,true)

func _resolve_motion(id: String) -> void:
	var config:=_attack_config(id)
	if motion_clip.is_empty() or config.is_empty():return
	var length:=anim.get_animation(motion_clip).length
	# Snap only a sub-frame fractional error at the authoritative resolve.
	# The animation and hit geometry remain on the same fixed aim.
	anim.seek(impact_pose,true)
	anim.speed_scale=(length-impact_pose)/maxf(.05,motion_recovery)
	motion_resolved=true

func _hit_feedback(amount: int) -> void:
	hit_time=.27
	hit_popup.text="−%d"%amount if not defeated else "TEST DEFEAT"
	hit_popup.show()
	for m in model.find_children("*","MeshInstance3D",true,false):
		if m.material_overlay==null:
			m.material_overlay=flash_material;flashed.append(m)

func _tick_hit_feedback(delta: float) -> void:
	if hit_time<=0.:return
	hit_time=maxf(0.,hit_time-delta)
	var progress:=1.-hit_time/.27
	flash_material.albedo_color=Color(1.,.68,.23,.28*(1.-progress))
	hit_popup.modulate.a=1.-progress
	if hit_time<=0.:
		for mesh in flashed:
			if is_instance_valid(mesh) and mesh.material_overlay==flash_material:mesh.material_overlay=null
		flashed.clear();hit_popup.hide()

func _label() -> void:
	if not is_instance_valid(label):return
	var row:Dictionary=CATALOG.source_for(card_id); var st:Dictionary=battle.snapshot()
	label.text="DEV • %s\nBoss %d / %d   |   Test health %d/3"%[row.title,int(st.health),int(st.max_health),player_hits]
	if defeated:label.text="DEV TEST COMPLETE\nNo card, reward or progress granted"

func _valid_player() -> bool:
	if not is_instance_valid(main) or not is_instance_valid(player) or not player.can_return_to_checkpoint() or main.guest or (main.net and main.net.mode!=NetCoop.Mode.OFF):return false
	var seat=main.player(slot)
	var game=main.get_node_or_null("/root/Game")
	return seat!=null and not seat.remote and not seat.leaving and seat.pet==player and game!=null and game.wallet_owner(player)==slot

func _authority_context()->bool:
	return get_tree().root.get_node_or_null("Main")==main and main.state==1

func get_hit(_direction: Vector3, _force: float, _source: Node) -> void:
	# Pet calls accept_player_ram for real deliberate slide/swept bottle hits.
	pass

func _clear_sight() -> bool:
	if get_world_3d()==null:return false
	var a:=player.global_position+Vector3.UP*.6;var b:=global_position+Vector3.UP*.6
	if a.distance_squared_to(b)<.002:return true
	var ray:=PhysicsRayQueryParameters3D.create(a,b,1,[get_rid(),player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _deliberate_attack() -> bool:
	match player.snow_ram_kind:
		"roster": return player.moves.sweep_live
		"charge":return player.charging>0.0
		"butt":return player.butt>0.0
		"scoot":return player.scooting
		"glide":return player.glide>0.0
		"slug_check":return player.who=="super_slug" and player.power_t<player._snow_slug_ram_until
		"bottle":return player.who=="casey" and player._casey_arc>=0.0
	return false

func accept_player_ram(source: Node3D, direction: Vector3, force: float, epoch: int) -> bool:
	if defeated or not is_inside_tree() or not _valid_player() or source!=player or not is_finite(force) or force<.89 or force>1.41 or epoch<=last_ram or epoch<=0 or epoch!=player.snow_ram_epoch:return false
	if not _authority_context() or player.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(slot)!=null) or not _deliberate_attack():return false
	var toward:=global_position-player.global_position;toward.y=0.0
	if toward.length()>body_radius+2.2 or (not toward.is_zero_approx() and direction.normalized().dot(toward.normalized())<.25) or not _clear_sight():return false
	last_ram=epoch
	if _guard_contact(source,direction,force):return true
	var before:float=battle.snapshot().health
	defeated=_apply_verified_hit(_ram_damage(force))
	_hit_feedback(roundi(before-float(battle.snapshot().health)))
	if not defeated and stagger_left<=0. and battle.snapshot().phase=="idle" and _play("Stagger_Preview"):
		stagger_left=anim.get_animation(_clip("Stagger_Preview")).length
		approaching=false
	if defeated:
		stagger_left=0.
		if _play("Ascension"):_begin_ascent()
		else:_play("Defeat_Preview")
		set_deferred("collision_layer",0)
		set_deferred("collision_mask",0)
		_clear_markers()
	_label()
	return true

func _begin_ascent() -> void:
	if is_instance_valid(ascent):return
	label.hide()
	ascent=ASCENT.new()
	add_child(ascent)
	ascent.begin(model,anim)

func _guard_contact(_source:Node3D,_direction:Vector3,_force:float)->bool:return false

func _ram_damage(force:float)->float:return clampf(force,0.8,1.4)*18.0

func _apply_verified_hit(damage:float)->bool:
	return battle.receive_verified_hit(damage)

func _player_hit(_event:Dictionary)->void:
	player_hits-=1
	if player_hits<=0:
		# Practice health only; production override invokes real death.
		player_hits=3;player.velocity=Vector3.ZERO;player.global_position=global_position+Vector3(0,.35,9)
	_label()

func _clear_markers() -> void:
	for m in markers:
		if is_instance_valid(m):m.queue_free()
	markers.clear(); marker_times.clear()

func _marker(point: Vector2, radius: float, duration: float, color: Color) -> void:
	var m:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=radius;mesh.bottom_radius=radius;mesh.height=.035;mesh.radial_segments=48;m.mesh=mesh
	var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.emission_enabled=true;mat.emission=color;m.material_override=mat
	add_child(m);m.global_position=Vector3(point.x,global_position.y+.065,point.y);markers.append(m);marker_times.append(duration)

func _cone_marker(point: Vector2,direction: Vector2,radius: float,duration: float) -> void:
	# The visible wedge is the same dot>0.80 cone used by the actual battle
	# check. Keep aim fixed during windup, never secretly track a dodging pet.
	if direction.is_zero_approx():return
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angle:=direction.angle();var half:=acos(.80)
	for i in 20:
		var a:=Vector2.from_angle(angle-half+2.*half*float(i)/20.)*radius
		var b:=Vector2.from_angle(angle-half+2.*half*float(i+1)/20.)*radius
		tool.add_vertex(Vector3.ZERO);tool.add_vertex(Vector3(b.x,0,b.y));tool.add_vertex(Vector3(a.x,0,a.y))
	var m:=MeshInstance3D.new();m.mesh=tool.commit();var mat:=StandardMaterial3D.new();mat.albedo_color=Color(1,.36,.1,.36);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;m.material_override=mat
	add_child(m);m.global_position=Vector3(point.x,global_position.y+.08,point.y);markers.append(m);marker_times.append(duration)

func _hazard_contact_allowed()->bool:return true

func _age_markers(delta: float) -> void:
	for i in range(markers.size()-1,-1,-1):
		marker_times[i]-=delta
		if marker_times[i]<=0.0:markers[i].queue_free();markers.remove_at(i);marker_times.remove_at(i)

# Stagger and pursuit can interrupt the next swing, never an existing pool.
func _ongoing(delta: float) -> void:
	var b:=Vector2(global_position.x,global_position.z)
	var p:=Vector2(player.global_position.x,player.global_position.z)
	var obs:={"boss_pos":b,"player_pos":p,"player_facing":Vector2(player.facing.x,player.facing.z),"clear_sight":true,"ground_contact":_hazard_contact_allowed()}
	for event in battle.step_persistent(minf(delta,.25),obs):_player_hit(event)

func _physics_process(delta: float) -> void:
	if battle==null:return
	var suspended: bool=not _valid_player() or not _authority_context() or player.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(slot)!=null)
	if suspended or player.global_position.distance_to(global_position)>21.0:
		if anim.is_playing() and not clip_paused:anim.pause();clip_paused=true
		return
	if clip_paused:
		anim.play();clip_paused=false
	_tick_hit_feedback(delta)
	if defeated:
		if not anim.is_playing():label.show()
		return
	_age_markers(delta)
	if stagger_left>0.:
		stagger_left=maxf(0.,stagger_left-delta)
		_ongoing(delta)
		return
	# Use the genuine new Wasp advance only between attacks. An authored
	# clip can therefore be swapped without changing authority/telegraphs.
	# The body really advances via collision rather than sliding its mesh,
	# and cannot move the fixed attack origin after windup begins.
	var offset:=player.global_position-global_position;offset.y=0.
	if card_id==3 and battle.snapshot().phase=="idle" and offset.length()>4.1 and anim.has_animation(&"Duel/Advance"):
		if not approaching or not anim.is_playing():_play("Duel/Advance")
		approaching=true
		var direction:=offset.normalized()
		var bearing:=atan2(direction.x,direction.z)
		if stance:stance.steer(angle_difference(model.rotation.y,bearing),delta)
		model.rotation.y=lerp_angle(model.rotation.y,bearing,1.-exp(-delta*8.))
		move_and_collide(direction*minf(offset.length()-4.1,delta*1.7))
		_ongoing(delta)
		return
	approaching=false
	var b:=Vector2(global_position.x,global_position.z);var p:=Vector2(player.global_position.x,player.global_position.z)
	var events: Array[Dictionary]=battle.step(minf(delta,.25),{"boss_pos":b,"player_pos":p,"player_facing":Vector2(player.facing.x,player.facing.z),"clear_sight":_clear_sight(),"ground_contact":_hazard_contact_allowed()})
	for e in events:
		match e.kind:
			"rally":
				_play("LastStand" if e.stage==2 else "Rally")
				if b.distance_to(p)>.01:_face_bearing(atan2(p.x-b.x,p.y-b.y))
			"telegraph":
				_begin_motion(e)
				if not e.direction.is_zero_approx():_face_bearing(atan2(e.direction.x,e.direction.y))
				var windup:=float(e.windup)+.05
				if e.pattern=="directed_lunge":_cone_marker(b,e.direction,e.radius,windup)
				else:_marker(e.target if e.pattern=="ground_pool" else b,e.radius,windup,Color(1,.4,.15,.25))
			"spawn_pool": _marker(e.position,e.radius,e.duration,Color(.55,.95,.12,.38))
			"resolve": _resolve_motion(str(e.attack))
			"player_hit_request":
				_player_hit(e)
