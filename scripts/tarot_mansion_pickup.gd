extends Area3D
## Owner-approved physical first Tarot in Rider–Waite's actual LowerCourt.
## State is per seat; the shared visual stays available to another local owner.
## First acquisition accidentally awakens Moldfang here, not beside Medusa.
## One physical encounter at a time; leave to reset HP, die to drop the key.
const SOURCE := "rider_waite"
const FACE := preload("res://assets/ui/tarot/face_01.jpg")
const BACK := preload("res://assets/ui/tarot/back.jpg")
const HOME := Vector3(0,0,-10)
const HOVER := 1.13
const PICKUP_NAME := "SporeRotAlchemistTarot"
var _art: Node3D
var _glow: OmniLight3D
var _clock := 0.0
var _manor: Node3D
const LIVE_BOSS:=preload("res://scripts/tarot_mansion_boss.gd")
const CHAIN:=preload("res://scripts/tarot_chain.gd")
var active_boss:Node
var _drops:Dictionary={}
var _intro_t:=0.
var _intro_pending:=false
const COURT:=Rect2(-16.5,-17.5,33.,35.5)

static func install(manor: Node3D) -> Area3D:
	if not is_instance_valid(manor) or manor.name!="ScaryMansion" or manor.get_script()==null or manor.get_script().resource_path!="res://scripts/scary_mansion.gd":
		return null
	var existing := manor.get_node_or_null(PICKUP_NAME) as Area3D
	if existing:
		return existing
	var pickup := load("res://scripts/tarot_mansion_pickup.gd").new() as Area3D
	pickup.name=PICKUP_NAME
	pickup.position=HOME + Vector3.UP*HOVER
	pickup._manor=manor
	manor.add_child(pickup)
	return pickup

func _ready() -> void:
	collision_layer=0
	collision_mask=1
	monitoring=true
	monitorable=false
	var collider:=CollisionShape3D.new()
	var sphere:=SphereShape3D.new()
	sphere.radius=.96
	collider.shape=sphere
	add_child(collider)
	_art=Node3D.new();_art.name="FloatingTarotArt";add_child(_art)
	_picture(FACE,false)
	_picture(BACK,true)
	_glow=OmniLight3D.new();_glow.name="VioletCardGlow"
	_glow.light_color=Color("#bb89ff");_glow.light_energy=.5;_glow.omni_range=2.4
	_glow.shadow_enabled=false
	_art.add_child(_glow)

func _picture(texture: Texture2D,reverse: bool,parent:Node3D=null)->void:
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.63,.84) # Original deck art is exactly 3:4.
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=texture
	mat.roughness=.54
	mat.emission_enabled=true
	mat.emission_texture=texture
	mat.emission=Color("#c2a4ff")
	mat.emission_energy_multiplier=.10
	mat.cull_mode=BaseMaterial3D.CULL_BACK
	mesh.material=mat
	var picture:=MeshInstance3D.new();picture.mesh=mesh
	picture.name="TarotBack" if reverse else "TarotFront"
	picture.position.z=-.006 if reverse else .006
	if reverse:picture.rotation.y=PI
	picture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_art if parent==null else parent).add_child(picture)

func _main() -> Node:
	# The actual Main is above MountainLevel and ScaryMansion. Check the
	# hierarchy rather than assuming title-loading current_scene is ready.
	var p:=get_parent()
	while is_instance_valid(p):
		if p.has_method("player") and p.has_method("is_playing"):
			return p
		p=p.get_parent()
	return null

func _valid_manor() -> bool:
	return is_instance_valid(_manor) and get_parent()==_manor 		and _manor.name=="ScaryMansion" 		and position.distance_to(HOME+Vector3.UP*HOVER)<.01

func _owner_slot(main: Node,body: Node) -> int:
	if not _valid_manor() or not is_instance_valid(main) or not main.is_playing() or main.get("guest")!=false or main.get("level")!=_manor.get_parent():
		return 0
	if not body is Pet or not body.can_return_to_checkpoint() or not body.controlled or body.has_meta("dev_encounter_practice"):
		return 0
	var game:=get_node_or_null("/root/Game")
	if game==null:return 0
	var slot: int=game.wallet_owner(body)
	if slot<=0:return 0
	# Main.player returns a Player wrapper, not directly a Pet.
	var owner=main.player(slot)
	if owner==null or owner.pet!=body or owner.slot!=slot or owner.leaving or (owner.remote and not _remote_owner(main,slot,body)):
		return 0
	return slot

func _note(main:Node,slot:int,message:String)->void:
	var owner=main.player(slot)
	if owner==null:return
	if main.has_method("_show_local_notice") and owner.get("map_notice")!=null:main._show_local_notice(owner,message)
	elif main.has_method("_flash"):main._flash("P%d: %s"%[slot,message])

func _guide_line(main:Node,alias:String,line:String)->void:
	var folk=main.get("folk")
	if not is_instance_valid(folk):return
	for guide in folk.by_name.values():
		if is_instance_valid(guide) and guide.get_meta("character_alias","")==alias and guide.has_method("say"):
			guide.say(line)
			if is_instance_valid(guide.anim) and guide.anim.has_animation("mouth_gesture"):guide.hold("mouth_gesture",guide.anim.get_animation("mouth_gesture").length)
			return

func _inside(pet:Pet)->bool:
	var at:Vector3=_manor.to_local(pet.global_position)
	return at.y>-.8 and at.y<4.8 and COURT.has_point(Vector2(at.x,at.z))

func _remote_owner(main:Node,slot:int,actor:Node)->bool:
	var net=main.get("net")
	return is_instance_valid(net) and net.has_method("tarot_remote_owner") and net.tarot_remote_owner(slot,actor)

func _fresh_owner(main:Node,slot:int,actor:Node)->bool:
	var owner=main.player(slot)
	return owner!=null and (not owner.remote or (_remote_owner(main,slot,actor) and main.net.snow_remote_ready(slot)))

func _start(main:Node,slot:int,body:Pet,first:bool)->bool:
	if is_instance_valid(active_boss) or not _inside(body) or body.menu_input_blocked or not _fresh_owner(main,slot,body):return false
	var boss=LIVE_BOSS.new()
	if not boss.setup_live(main,slot,body,self):boss.free();return false
	# Spawn inside the open lower court, never inside the card, pillars
	# or gate. Validate real floor and actual body-shaped clearance.
	var at:Vector3=_manor.to_global(LIVE_BOSS.SPAWN)
	var space:=get_world_3d().direct_space_state
	var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*.6,1,[body.get_rid()]))
	if floor_hit.is_empty() or floor_hit.normal.y<.8 or absf(floor_hit.position.y-at.y)>.45:
		boss.abandon_live();boss.free();return false
	at.y=floor_hit.position.y+.05
	var capsule:=CapsuleShape3D.new();capsule.radius=boss.body_radius;capsule.height=maxf(boss.body_height,2.*boss.body_radius)
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=capsule;q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*capsule.height*.5);q.collision_mask=1
	if not space.intersect_shape(q,1).is_empty():
		boss.abandon_live();boss.free();return false
	active_boss=boss
	_manor.add_child(boss);boss.global_position=at
	if first:
		_guide_line(main,"Doc","Marty! That reading just spiked. The card is opening a rift!")
		_intro_t=1.2;_intro_pending=true
		_note(main,slot,"Tarot #1 awakened! Moldfang is coming through the rift.")
	else:_note(main,slot,"Moldfang has recovered. Defeat him in the mansion.")
	return true

func _accept(main:Node,body:Node)->bool:
	if not is_instance_valid(body) or not body is Pet or not overlaps_body(body):return false
	var offset:Vector3=body.global_position-global_position
	if Vector2(offset.x,offset.z).length()>1.65 or absf(offset.y)>3.5:return false
	var slot:=_owner_slot(main,body)
	if slot==0 or body.menu_input_blocked or is_instance_valid(active_boss):return false
	if not _fresh_owner(main,slot,body):return false
	var game:=get_node_or_null("/root/Game")
	if game==null:return false
	var chain=game.tarot_progression
	var state:Dictionary=chain.state(slot)
	var first:bool=state.is_empty()
	if first and not chain.find_first(slot,SOURCE,game):return false
	state=chain.state(slot)
	if state.get("card")!=1:return false
	if state.get("phase")==CHAIN.PHASE_DROPPED:return false # separate owner drop
	if state.get("phase")==CHAIN.PHASE_FOUND and not chain.activate(slot,1,SOURCE,game):return false
	return _start(main,slot,body,first)

func _drop_card(slot:int,local:Vector3)->void:
	if _drops.has(slot) and is_instance_valid(_drops[slot]):return
	var area:=Area3D.new();area.name="DroppedTarotP%d"%slot;area.collision_layer=0;area.collision_mask=1;area.monitorable=false
	var shape:=CollisionShape3D.new();var sphere:=SphereShape3D.new();sphere.radius=.96;shape.shape=sphere;area.add_child(shape)
	var art:=Node3D.new();area.add_child(art);_picture(FACE,false,art);_picture(BACK,true,art)
	var label:=Label3D.new();label.text="P%d • Dropped Tarot"%slot;label.font_size=30;label.outline_size=8;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.position.y=.88;area.add_child(label)
	_manor.add_child(area);area.position=local+Vector3.UP*HOVER;_drops[slot]=area

func _remove_drop(slot:int)->void:
	if _drops.has(slot):
		if is_instance_valid(_drops[slot]):_drops[slot].queue_free()
		_drops.erase(slot)

func boss_lost(boss:Node)->void:
	if boss!=active_boss:return
	var main:=_main();var game:=get_node_or_null("/root/Game")
	var local:Vector3=_manor.to_local(boss.player.global_position)
	local.y=0.
	if not COURT.has_point(Vector2(local.x,local.z)):local=HOME
	# Keep the dropped key at a real accessible lower-floor position.
	var at:=_manor.to_global(local)
	var floor_hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.6,at-Vector3.UP*.4,1,[boss.player.get_rid(),boss.get_rid()]))
	if floor_hit.is_empty() or floor_hit.normal.y<.8 or absf(floor_hit.position.y-at.y)>.22:local=HOME
	if game and game.tarot_progression.drop_first(boss.slot,game,Vector2(local.x,local.z)):
		_drop_card(boss.slot,local)
		_note(main,boss.slot,"Tarot #1 dropped. Return from your checkpoint to reclaim it.")
	boss_finished(boss)

func boss_victory(boss:Node)->void:
	if boss!=active_boss or not boss.seal_live():return
	var reward:=load("res://scripts/tarot_reward_popup.gd") if ResourceLoader.exists("res://scripts/tarot_reward_popup.gd") else null
	var seat:int=boss.slot
	var owner=_main().player(seat)
	if reward:
		# Give the genuine reveal room before Marty's directions. A remote
		# owner receives the same popup through the private inventory update.
		var crown:Node3D=boss.ascent.crest if is_instance_valid(boss.ascent) else null
		if owner.remote or reward.show_for(_main(),seat,2,crown):
			var winner:int=owner.pet.get_instance_id()
			await get_tree().create_timer(reward.LIFE).timeout
			var host:=_main()
			if not is_instance_valid(host) or not host.is_playing():return
			var current=host.player(seat)
			if current==null or current.leaving or not is_instance_valid(current.pet) or current.pet.get_instance_id()!=winner:return
	_note(_main(),seat,"Moldfang defeated! You found Tarot #2. Take it to Medusa in her Hollow.")
	_guide_line(_main(),"Marty","Take the next card to Medusa.")

func boss_finished(boss:Node)->void:
	if boss!=active_boss:return
	active_boss=null
	boss.abandon_live();boss.queue_free()

func _available(main: Node)->bool:
	if not _valid_manor():return false
	if not is_instance_valid(main) or not main.is_playing():return true
	if main.get("guest")==true:
		var net=main.get("net")
		return is_instance_valid(net) and net.has_method("tarot_replica") and net.guest_tarot_entry.is_empty() and not is_instance_valid(net.tarot_replica())
	if is_instance_valid(active_boss):return false
	var g:=get_node_or_null("/root/Game")
	if g==null:return true
	for owner in main.players:
		if is_instance_valid(owner.pet):
			var slot:=_owner_slot(main,owner.pet)
			if slot>0 and g.tarot_progression.state(slot).is_empty():return true
	return false

func _physics_process(dt: float)->void:
	var main:=_main()
	if not is_instance_valid(main) or not main.is_playing():return
	if main.get("guest")==true:
		_guest_drop(main);return
	var g:=get_node_or_null("/root/Game")
	if g==null:return
	var chain=g.tarot_progression
	if _intro_pending:
		_intro_t-=dt
		if _intro_t<=0.:
			_intro_pending=false
			_guide_line(main,"Marty","I didn't touch anything! Well... except the card.")
	if is_instance_valid(active_boss):
		var boss=active_boss
		if boss.defeated:return
		if not is_instance_valid(boss.player) or _owner_slot(main,boss.player)!=boss.slot:
			if is_instance_valid(boss.player) and boss.player.death_active:boss_lost(boss)
			else:boss_finished(boss)
		elif not _inside(boss.player):
			_note(main,boss.slot,"You escaped. Moldfang's health will reset when you return.")
			boss_finished(boss)
		return
	for owner in main.players:
		if not is_instance_valid(owner.pet):continue
		var slot:=_owner_slot(main,owner.pet)
		if slot<=0:continue
		var state:Dictionary=chain.state(slot)
		if state.get("card")==1 and state.get("phase")==CHAIN.PHASE_DROPPED:
			var drop:Array=state.get("drop",[HOME.x,HOME.z])
			_drop_card(slot,Vector3(float(drop[0]),0.,float(drop[1])))
			var area:Area3D=_drops[slot]
			if area.overlaps_body(owner.pet) and owner.pet.global_position.distance_to(area.global_position)<2.7 and _fresh_owner(main,slot,owner.pet) and not owner.pet.menu_input_blocked:
				if chain.reclaim_first(slot,SOURCE,g):
					_remove_drop(slot);_start(main,slot,owner.pet,false);return
		elif _drops.has(slot):_remove_drop(slot)
		if state.get("card")==1 and state.get("phase")==CHAIN.PHASE_ACTIVATED and _inside(owner.pet):
			if _start(main,slot,owner.pet,false):return
	for body in get_overlapping_bodies():
		if body is Pet and _accept(main,body):return

func _guest_drop(main:Node)->void:
	var net=main.get("net")
	if not is_instance_valid(net) or not net.has_method("tarot_replica") or net.my_slot<=0:return
	var state:Dictionary=net.guest_tarot_entry
	var slot:int=net.my_slot
	for other in _drops.keys():
		if int(other)!=slot:_remove_drop(int(other))
	if state.get("phase")=="dropped":
		var xy:Array=state.get("drop",[HOME.x,HOME.z])
		_drop_card(slot,Vector3(float(xy[0]),0.,float(xy[1])))
		if _drops.has(slot):_drops[slot].set_deferred("monitoring",false)
	else:_remove_drop(slot)

func _process(delta: float)->void:
	_clock+=delta
	if not is_instance_valid(_art):return
	_art.visible=_available(_main())
	_art.position=Vector3(sin(_clock*.8)*.16,sin(_clock*2.0)*.13,cos(_clock*.7)*.10)
	_art.rotation=Vector3(sin(_clock*1.3)*.10,_clock*.68,sin(_clock*1.7)*.055)
	_glow.light_energy=.42+sin(_clock*2.3)*.12
