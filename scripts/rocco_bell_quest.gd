extends Node
## Optional summit-side job. The boxing referee is fussy about his bell.
## The existing map, summit trigger and bear encounter are never mutated.
enum Stage { OFFER, FIND, RETURN, DONE }
const CARRIER_SEATS := preload("res://scripts/quest_carrier_seats.gd")
const CACHE_XZ := Vector2(17.4,-912.6)
const BELL_XZ := Vector2(13.0,-926.3)
const PAY := 3
const TALK_RANGE := 3.15
const PICK_RANGE := 1.80
const PROP_ART := preload("res://scripts/quest_prop_art.gd")
const THIEF_DROP := preload("res://scripts/quest_thief_drop.gd")
const LOAD_RADIUS:=12.
const KEEP_RADIUS:=22.

var stage: int = Stage.OFFER
var main
var cache: Node3D
var bell: Node3D
var clapper: MeshInstance3D
var referee: Npc
var carrier: Pet
var carrier_seat := 1
var remote_claim:=false
var carried_prop: Node3D
var prompt: Label3D
var clue: Label3D
var ring_animation: AnimationPlayer
var ring_count := 0
var reward_count := 0
var _credit_delay := 0.0
var cache_delivered:=false
var _cache_drop:Node3D
var _brass: Material
var _dark: Material


func setup(game):
	main = game
	name = "RoccosMissingBellClapper"
	_place.call_deferred()
	return self


func to_save() -> int:
	return stage


func restore(value: int, seat = 1, delivered = false) -> void:
	stage = clampi(value,Stage.OFFER,Stage.DONE)
	carrier_seat = CARRIER_SEATS.read_slot(seat)
	cache_delivered=stage>=Stage.RETURN or (stage==Stage.FIND and delivered is bool and delivered)
	_clear_cache_visual()
	_clear_carried()
	carrier = null
	if cache != null:
		_refresh()


func _clear_carried() -> void:
	CARRIER_SEATS.free_prop(carried_prop)
	carried_prop = null


func _sync_carrier() -> void:
	var p := CARRIER_SEATS.pet_for(main,carrier_seat,not remote_claim)
	carrier = p
	if is_instance_valid(carried_prop) and p != null and carried_prop.get_parent() == p.model_root:
		return
	_clear_carried()
	if p == null:
		return
	carried_prop = Node3D.new()
	carried_prop.name = "RoccosClapperCarried"
	p.model_root.add_child(carried_prop)
	carried_prop.position = Vector3(.22,p.body_h*.85,-.10)
	PROP_ART.clapper_mesh(carried_prop,Vector3.ZERO).rotation.z = .58


func _place() -> void:
	if main == null or main.level == null or main.folk == null:
		return
	referee = main.folk.by_name.get("Ringside Rocco")
	if not is_instance_valid(referee):
		return
	var high: HighMountain = main.level.high
	var base := Vector3(BELL_XZ.x,high.ground_y(BELL_XZ.x,BELL_XZ.y),BELL_XZ.y)
	var stand := Node3D.new()
	stand.name = "RingsideBellStand"
	main.level.add_child(stand)
	stand.global_position = base
	_brass = _material(Color(.53,.30,.095),.56,.64)
	_dark = _material(Color(.20,.13,.09),.94,0.0)
	var wood := Mats.dark_wood()
	for x in [-.64,.64]:
		_box(stand,Vector3(x,.86,0),Vector3(.16,1.77,.19),wood)
		_box(stand,Vector3(x,.13,.02),Vector3(.39,.25,.37),_dark)
	_box(stand,Vector3(0,1.78,0),Vector3(1.52,.16,.19),wood)
	bell=Node3D.new()
	bell.name="SwingingRingsideBell"
	bell.position=Vector3(0,1.66,0)
	stand.add_child(bell)
	_make_bell(bell)
	# Restored clapper is created only when returned. The empty bell is
	# part of the actual local landmark, not a hidden quest prop.
	_make_animation(stand)
	prompt = _label(stand,Vector3(0,2.16,0),Color(.98,.85,.61))
	cache=Node3D.new()
	cache.name="RoccosWindblownClapper"
	main.level.add_child(cache)
	cache.global_position=Vector3(CACHE_XZ.x,high.ground_y(CACHE_XZ.x,CACHE_XZ.y)+.18,CACHE_XZ.y)
	clue = _label(cache,Vector3(0,.74,0),Color(.95,.83,.53))
	_refresh()


func _refresh() -> void:
	cache.visible=stage==Stage.FIND
	if stage==Stage.DONE and not is_instance_valid(clapper):
		clapper=PROP_ART.clapper_mesh(bell,Vector3(0,-.40,0),_brass)
		clapper.name="RecoveredClapper"
	elif stage!=Stage.DONE and is_instance_valid(clapper):
		clapper.get_parent().remove_child(clapper);clapper.queue_free();clapper=null
	if stage!=Stage.FIND:_clear_cache_visual()
	prompt.hide()
	clue.hide()


func _clear_cache_visual()->void:
	if is_instance_valid(_cache_drop):
		if _cache_drop.get_parent():_cache_drop.get_parent().remove_child(_cache_drop)
		_cache_drop.queue_free()
	_cache_drop=null

func _sync_cache_visual(dt:float)->void:
	if main.guest or stage!=Stage.FIND or not is_instance_valid(cache):
		_clear_cache_visual();return
	var nearest:Pet
	var radius:=KEEP_RADIUS if is_instance_valid(_cache_drop) else LOAD_RADIUS
	var distance:=radius*radius
	for pl in main.players:
		var p:Pet=pl.pet
		if not CARRIER_SEATS.eligible(main,p) or p!=CARRIER_SEATS.pet_for(main,carrier_seat,not remote_claim):continue
		var d:=p.global_position.distance_squared_to(cache.global_position)
		if d<distance:distance=d;nearest=p
	if not is_instance_valid(nearest):
		_clear_cache_visual();return
	if not is_instance_valid(_cache_drop):
		_cache_drop=THIEF_DROP.new()
		_cache_drop.name="NearbyClapperDrop"
		cache.add_child(_cache_drop)
		_cache_drop.setup(PROP_ART.clapper_drop(),nearest.global_position,cache_delivered)
	if _cache_drop.step(dt):cache_delivered=true

func offer_available()->bool:
	if stage!=Stage.OFFER or not is_instance_valid(referee) or referee.hidden_for_player:return false
	var q=main.get("quests")
	if not is_instance_valid(q):return false
	var w:Dictionary=q.schedule.window("Ringside Rocco")
	return w.open and absi(("%d|Rocco|%s"%[q.schedule._seed,w.index]).hash())%100<80

func step(_dt: float, seen: Dictionary, eligible_pets=null) -> void:
	if main.guest or not is_instance_valid(referee) or not is_instance_valid(cache):
		return
	_credit_delay=maxf(0.0,_credit_delay-_dt)
	if eligible_pets==null:
		eligible_pets=[]
		for pl in main.players:
			if CARRIER_SEATS.eligible(main,pl.pet):eligible_pets.append(pl.pet)
	var local:Array=[]
	for p in eligible_pets:
		if p.global_position.distance_squared_to(referee.global_position)<=KEEP_RADIUS*KEEP_RADIUS or p.global_position.distance_squared_to(cache.global_position)<=KEEP_RADIUS*KEEP_RADIUS:local.append(p)
	if local.is_empty():_clear_cache_visual()
	elif stage==Stage.FIND or is_instance_valid(_cache_drop):_sync_cache_visual(_dt)
	if stage==Stage.RETURN:
		_sync_carrier()
	prompt.hide()
	clue.hide()
	for p:Pet in local:
		if not CARRIER_SEATS.eligible(main,p,true):
			continue
		var dist:=p.global_position.distance_to(referee.global_position)
		var clue_dist:=p.global_position.distance_to(cache.global_position)
		var pressed: bool=p.power_t-p.last_interact_t>=0. and p.power_t-p.last_interact_t<.20 and seen.get(p,-1.0)!=p.last_interact_t
		if stage==Stage.FIND and clue_dist<6.5:
			clue.text="Pick up the bell clapper" if clue_dist<PICK_RANGE and is_instance_valid(_cache_drop) and _cache_drop.can_pick_up() else ("Red ribbon" if cache_delivered else "Watch the Thief Cat")
			clue.show()
		if dist<7.0 and stage!=Stage.DONE and (stage!=Stage.OFFER or offer_available()) and not referee.speech.speaking():
			prompt.text=["Talk to Ringside Rocco","Ask Rocco for a hint","Return the bell clapper",""][stage]
			prompt.show()
		if _credit_delay<=0.0:
			if stage==Stage.FIND and p==CARRIER_SEATS.pet_for(main,carrier_seat,not remote_claim) and clue_dist<PICK_RANGE and cache_delivered and is_instance_valid(_cache_drop) and _cache_drop.can_pick_up():
				preload("res://scripts/ui/context_interaction_offers.gd").publish(p,cache,"Pick up bell clapper","interact",PICK_RANGE)
			elif dist<TALK_RANGE and stage!=Stage.DONE and (stage!=Stage.OFFER or offer_available()):
				preload("res://scripts/ui/context_interaction_offers.gd").publish(p,referee,["Talk to Rocco","Ask Rocco for a hint","Return bell clapper",""][stage],"interact",TALK_RANGE)
		if not pressed or _credit_delay>0.0:
			continue
		if stage==Stage.FIND and p==CARRIER_SEATS.pet_for(main,carrier_seat,not remote_claim) and clue_dist<PICK_RANGE and cache_delivered and is_instance_valid(_cache_drop) and _cache_drop.can_pick_up():
			seen[p]=p.last_interact_t
			_pickup(p)
			break
		if dist<TALK_RANGE and stage!=Stage.DONE and (stage!=Stage.OFFER or offer_available()):
			seen[p]=p.last_interact_t
			_talk(p)
			break


func _talk(p: Pet) -> void:
	_credit_delay=.48
	var delta:=p.global_position-referee.global_position
	referee.facing=atan2(delta.x,delta.z)
	match stage:
		Stage.OFFER:
			if not offer_available():return
			var seat:=CARRIER_SEATS.owner(main,p)
			if seat<=0:return
			carrier_seat=seat;remote_claim=main.player(seat).remote
			stage=Stage.FIND
			Narrator.tell(p, "job_bell", p)
			referee.say("No clapper, no ding. The wind knocked it loose and that cat ran off with it. Look for my red ribbon on the east shelf. Three gold if you bring it back.")
			_note("Rocco's Missing Bell: look for a red ribbon on the east shelf.",p)
			_refresh()
		Stage.FIND:
			referee.say("East of the ring. Same height. If you're falling, you've gone too far.")
		Stage.RETURN:
			if p==carrier:
				_finish(p)
			else:
				referee.say("Bring me the clapper. The bell's embarrassing me in front of the mountain.")


func _pickup(p: Pet) -> void:
	if stage!=Stage.FIND or not CARRIER_SEATS.eligible(main,p,true) or p!=CARRIER_SEATS.pet_for(main,carrier_seat,not remote_claim) or not cache_delivered or not is_instance_valid(_cache_drop) or not _cache_drop.can_pick_up():return
	_credit_delay=.58
	stage=Stage.RETURN
	if not remote_claim:carrier_seat=CARRIER_SEATS.owner(main,p)
	_sync_carrier()
	if p.speech:
		p.speech.say("Found the bell's ding!")
	_note("Return the clapper to Ringside Rocco.",p)
	_refresh()


func _finish(p: Pet) -> void:
	if stage!=Stage.RETURN or not CARRIER_SEATS.eligible(main,p,true) or p!=carrier:return
	carrier_seat=CARRIER_SEATS.owner(main,p)
	stage=Stage.DONE
	reward_count+=1
	Narrator.tell(p, "job_bell_done", p)
	_clear_carried()
	carrier=null
	referee.say("Ding ding! Clean fight, please. That includes the wind.")
	referee.hold("act",1.25)
	Anime.emote(referee,"sparkle",1.25)
	var game:=get_node_or_null("/root/Game")
	if game!=null:
		game.add_gold(PAY,game.wallet_owner(p))
	_note("Rocco's Missing Bell complete: +3 gold.",p)
	_refresh()
	if is_instance_valid(ring_animation):
		ring_animation.play("restored_ring")
	var net=main.get("net")
	if is_instance_valid(net) and net.has_method("side_job_cue"):net.side_job_cue(carrier_seat,"rocco",bell.global_position,0)
	var at:=bell.global_position
	get_tree().create_timer(.22,false).timeout.connect(_strike.bind(at,1.07))
	get_tree().create_timer(.68,false).timeout.connect(_strike.bind(at,.88))


func _strike(at: Vector3, pitch: float) -> void:
	ring_count+=1
	Sfx.play("bell",at,-3.0,pitch,.12)
	var lamp:=OmniLight3D.new()
	lamp.position=Vector3(0,-.31,0)
	lamp.light_color=Color(1.0,.72,.38)
	lamp.light_energy=.69
	lamp.omni_range=2.3
	bell.add_child(lamp)
	var flicker:=lamp.create_tween()
	flicker.tween_property(lamp,"light_energy",0.,.34)
	flicker.tween_callback(lamp.queue_free)


func _note(value: String, p: Pet) -> void:
	var net=main.get("net")
	if is_instance_valid(net) and net.has_method("side_job_note"):net.side_job_note(Game.wallet_owner(p),value)
	if main.has_method("folk_note"):
		main.folk_note(value,p.global_position)


func _make_animation(stand: Node3D) -> void:
	ring_animation=AnimationPlayer.new()
	stand.add_child(ring_animation)
	var kick:=Animation.new()
	kick.length=1.64
	var track:=kick.add_track(Animation.TYPE_VALUE)
	kick.track_set_path(track,NodePath("SwingingRingsideBell:rotation:z"))
	kick.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
	for key:Vector2 in [Vector2(0,0),Vector2(.12,.12),Vector2(.22,-.39),Vector2(.44,.26),
		Vector2(.60,-.17),Vector2(.68,.36),Vector2(.86,-.25),Vector2(1.06,.16),Vector2(1.23,-.10),
		Vector2(1.40,.044),Vector2(1.64,0)]:
		kick.track_insert_key(track,key.x,key.y,1.)
	var bank:=AnimationLibrary.new()
	bank.add_animation("restored_ring",kick)
	ring_animation.add_animation_library("",bank)


func _make_bell(parent: Node3D) -> void:
	# A flared, open lip with a dark inside instead of a closed cone.
	var sections: Array[Vector2]=[Vector2(.085,0.0),Vector2(.19,-.10),Vector2(.253,-.37),Vector2(.336,-.48),Vector2(.31,-.50),Vector2(.25,-.43),Vector2(.16,-.22)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sections.size()-1:
		for j in 24:
			var a:=float(j)*TAU/24.0
			var b:=float(j+1)*TAU/24.0
			var p:=sections[i]
			var q:=sections[i+1]
			for v in [Vector3(p.x*cos(a),p.y,p.x*sin(a)),Vector3(q.x*cos(a),q.y,q.x*sin(a)),Vector3(q.x*cos(b),q.y,q.x*sin(b)),
				Vector3(p.x*cos(a),p.y,p.x*sin(a)),Vector3(q.x*cos(b),q.y,q.x*sin(b)),Vector3(p.x*cos(b),p.y,p.x*sin(b))]:
				st.add_vertex(v)
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.mesh=st.commit()
	var metal:=_brass.duplicate() as StandardMaterial3D
	metal.cull_mode=BaseMaterial3D.CULL_DISABLED
	mi.material_override=metal
	parent.add_child(mi)


static func _label(parent: Node3D,at: Vector3,col: Color) -> Label3D:
	var hint:=Label3D.new()
	hint.position=at
	hint.modulate=col
	hint.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	hint.font_size=44
	hint.pixel_size=.0064
	hint.outline_size=10
	parent.add_child(hint)
	hint.hide()
	return hint


static func _material(col: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=roughness
	m.metallic=metallic
	return m


static func _box(parent: Node3D,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	m.mesh=mesh
	m.material_override=mat
	m.position=at
	parent.add_child(m)
	return m
