extends StaticBody3D
## A development-only, isolated encounter using the real Tarot source and
## battle timing. Does not call Game.tarot_progression, grant loot or save.
const CATALOG := preload("res://scripts/tarot_boss_catalog.gd")
const BATTLE := preload("res://scripts/tarot_boss_battle.gd")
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
	var bounds:=_bounds(model,Transform3D.IDENTITY)
	if bounds.size.y<.25 or not bounds.position.is_finite() or not bounds.size.is_finite():return false
	model.position.y-=bounds.position.y
	body_radius=clampf(minf(bounds.size.x,bounds.size.z)*.40,.40,1.1);body_height=clampf(bounds.size.y*.94,1.0,4.5)
	var shape:=CollisionShape3D.new(); var capsule:=CapsuleShape3D.new()
	capsule.radius=body_radius; capsule.height=maxf(body_height,2.*body_radius); shape.shape=capsule; shape.position.y=capsule.height*.5; add_child(shape)
	collision_layer=1; collision_mask=0
	label=Label3D.new(); label.font_size=52; label.outline_size=12; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.modulate=Color("#e7c9ff"); label.position=Vector3(0,bounds.size.y+.45,0); add_child(label)
	_play("Idle"); _label(); return true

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

func _play(clip: String) -> void:
	if not is_instance_valid(anim):return
	if anim.has_animation(clip):anim.play(clip,.12)
	else:
		for name_ in anim.get_animation_list():
			if str(name_).ends_with("/"+clip):anim.play(name_,.12);break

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
		"charge":return player.charging>0.0
		"butt":return player.butt>0.0
		"scoot":return player.scooting
		"glide":return player.glide>0.0
		"slug_check":return player.who=="super_slug" and player.power_t<player._snow_slug_ram_until
		"bottle":return player.who=="casey" and player._casey_arc>=0.0
	return false

func accept_player_ram(source: Node3D, direction: Vector3, force: float, epoch: int) -> bool:
	if defeated or not is_inside_tree() or not _valid_player() or source!=player or not is_finite(force) or force<.89 or force>1.41 or epoch<=last_ram or epoch<=0 or epoch!=player.snow_ram_epoch:return false
	if get_tree().root.get_node_or_null("Main")!=main or main.state!=1 or player.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(slot)!=null) or not _deliberate_attack():return false
	var toward:=global_position-player.global_position;toward.y=0.0
	if toward.length()>body_radius+2.2 or (not toward.is_zero_approx() and direction.normalized().dot(toward.normalized())<.25) or not _clear_sight():return false
	last_ram=epoch
	defeated=battle.receive_verified_hit(clampf(force,0.8,1.4)*18.0)
	if defeated:
		_play("Idle"); _clear_markers()
	_label()
	return true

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

func _physics_process(delta: float) -> void:
	if battle==null or defeated or not _valid_player() or main.state!=1 or player.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(slot)!=null):return
	if player.global_position.distance_to(global_position)>21.0:return
	for i in range(markers.size()-1,-1,-1):
		marker_times[i]-=delta
		if marker_times[i]<=0.0:markers[i].queue_free();markers.remove_at(i);marker_times.remove_at(i)
	var b:=Vector2(global_position.x,global_position.z);var p:=Vector2(player.global_position.x,player.global_position.z)
	if model and b.distance_to(p)>.01 and battle.snapshot().phase!=BATTLE.WINDUP:model.rotation.y=atan2(p.x-b.x,p.y-b.y)
	var events: Array[Dictionary]=battle.step(minf(delta,.25),{"boss_pos":b,"player_pos":p,"player_facing":Vector2(player.facing.x,player.facing.z),"clear_sight":_clear_sight()})
	for e in events:
		match e.kind:
			"telegraph":
				_play(e.motion)
				var windup:=1.7
				for attack in BATTLE.ATTACKS[card_id]:
					if attack.id==e.attack:windup=float(attack.windup)+.05;break
				if e.pattern=="directed_lunge":_cone_marker(b,e.direction,e.radius,windup)
				else:_marker(e.target if e.pattern=="ground_pool" else b,e.radius,windup,Color(1,.4,.15,.25))
			"spawn_pool": _marker(e.position,e.radius,e.duration,Color(.55,.95,.12,.38))
			"resolve": pass
			"player_hit_request":
				player_hits-=1
				if player_hits<=0:
					# Separate private practice health; never call Pet.respawn()
					# or the normal checkpoint/story/damage authority.
					player_hits=3;player.velocity=Vector3.ZERO;player.global_position=global_position+Vector3(0,.35,9)
				_label()
