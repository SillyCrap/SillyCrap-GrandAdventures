extends Node3D
## One local acoustic lease for physically mounted portal/tear anchors.
## No public or saved state, discovery, activation, teleport or protocol.
const DIR:="res://assets/sfx/ambient/"
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const REACH:=20.0
const DISCOVER_REACH:=13.0
const FLOOR_DB:=-60.0
const POLL:=.25
var main:Node
var sources:Dictionary={}
var _lease:=0
var _wanted:Dictionary={}
var _bed:AudioStreamPlayer3D
var _detail:AudioStreamPlayer3D
var _loop:AudioStream
var _until:=0.0
var _next_crackle:=0.0
var _rng:=RandomNumberGenerator.new()

## Only a vetted native runtime calls this. Render-only authoring assets and
## unmounted previews never become sound emitters just because they exist.
static func track(host:Node,anchor:Node3D,offset:Vector3,surface:bool,allow:Callable)->void:
	if not is_instance_valid(host) or not host.is_inside_tree() or not is_instance_valid(anchor) or not anchor.is_inside_tree() or not offset.is_finite() or not allow.is_valid():return
	var director:Node=host.get_node_or_null("PortalSoundscape")
	if director==null:
		director=new().setup(host)
		host.add_child(director)
	director.sources[anchor.get_instance_id()]={"anchor":weakref(anchor),"offset":offset,"surface":surface,"allow":allow}
	director.set_physics_process(true)

func setup(host:Node)->Node3D:
	main=host
	name="PortalSoundscape"
	process_mode=Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	return self

## One shared lease, but any authorized local seat may qualify it.
## Private realms keep their own existing explicit anchor admission.
static func listeners(host:Node)->Array:
	var rows:Array=[]
	if not is_instance_valid(host) or not host.is_inside_tree() or not host.is_playing() or host.get("guest")==true or host.get_tree().paused or GATE.cinematic(host):return rows
	for pl in host.players:
		if pl.remote or pl.leaving or host.menu_for(pl.slot)!=null:continue
		var p=pl.pet
		if not is_instance_valid(p) or not p.visible or p.roster_dormant or p.bubble_visit or p.has_meta("dev_encounter_practice"):continue
		if not is_instance_valid(pl.vp) or not pl.vp.audio_listener_enable_3d or not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam):continue
		var ear:Vector3=pl.cam.cam.global_position
		if not ear.is_finite() or not p.global_position.is_finite():continue
		rows.append({"slot":pl.slot,"pet":p,"ear":ear})
	return rows

static func listener(host:Node)->Dictionary:
	var rows:=listeners(host)
	return rows[0] if not rows.is_empty() else {}

static func _ordinary(host:Node,seat:Dictionary)->bool:
	if host.has_method("dungeon_has_visit") and host.dungeon_has_visit(seat.slot):return false
	for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review"]:
		if seat.pet.has_meta(key):return false
	return true

## Testable eligibility is the actual mounted source, selected local actor,
## 3D distance and runtime-provided realm membership. No audible clue across
## hidden/other realm ownership or a different local viewport.
func wanted(seat:Dictionary)->Dictionary:
	if seat.is_empty():return {}
	var best:=REACH*REACH
	var row:Dictionary={}
	for id in sources.keys():
		var source:Dictionary=sources[id]
		var anchor:Node3D=source.anchor.get_ref()
		if not is_instance_valid(anchor) or not anchor.is_inside_tree() or anchor.is_queued_for_deletion() or not source.allow.is_valid():
			sources.erase(id)
			continue
		if not anchor.is_visible_in_tree() or (source.surface and not _ordinary(main,seat)):continue
		var at:Vector3=anchor.to_global(source.offset)
		if not at.is_finite() or at.distance_squared_to(seat.pet.global_position)>DISCOVER_REACH*DISCOVER_REACH:continue
		var d:float=at.distance_squared_to(seat.ear)
		if d>=best or not bool(source.allow.call(seat.slot,seat.pet)):continue
		if d<best:
			best=d
			row={"id":id,"at":at}
	return row

func wanted_ears(seats:Array)->Dictionary:
	var result:={}
	var best:=INF
	for seat in seats:
		var row:=wanted(seat)
		if row.is_empty():continue
		var dist:float=row.at.distance_squared_to(seat.ear)
		if dist<best:
			best=dist
			result=row
			result["ear"]=seat.ear
	return result

func _player()->AudioStreamPlayer3D:
	var p:=AudioStreamPlayer3D.new()
	p.bus=&"Ambience" if AudioServer.get_bus_index(&"Ambience")>=0 else &"Master"
	p.unit_size=3.5
	p.max_distance=REACH
	p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	p.volume_db=FLOOR_DB
	add_child(p)
	return p

func _stream(path:String)->AudioStream:
	return load(DIR+path+".ogg") as AudioStream if ResourceLoader.exists(DIR+path+".ogg") else null

func _open(row:Dictionary)->void:
	if _loop==null:
		var audio:=_stream("portal_dimensional_bed") as AudioStreamOggVorbis
		if audio==null:return
		audio=audio.duplicate()
		audio.loop=true
		_loop=audio
	if _bed==null:
		_bed=_player();_detail=_player()
	_bed.global_position=row.at
	_detail.global_position=row.at
	_bed.volume_db=FLOOR_DB
	_bed.stream=_loop
	_bed.play(_rng.randf_range(0.0,maxf(0.0,_loop.get_length()-1.0)))
	_lease=row.id
	_next_crackle=_rng.randf_range(6.0,14.0)

func _stop()->void:
	if is_instance_valid(_bed):_bed.stop();_bed.volume_db=FLOOR_DB
	if is_instance_valid(_detail):_detail.stop();_detail.stream=null
	_lease=0
	_wanted={}
	_until=0.0

func _crackle()->void:
	if not is_instance_valid(_detail) or _detail.playing:return
	var stream:=_stream("portal_dimensional_crackle_%02d"%_rng.randi_range(1,2))
	if stream:
		_detail.stream=stream
		_detail.volume_db=-13.0
		_detail.play()

func _physics_process(dt:float)->void:
	var seats:=listeners(main)
	if seats.is_empty():
		_stop()
		return
	_until-=dt
	if _until<=0.0:
		_until=POLL
		_wanted=wanted_ears(seats)
		if sources.is_empty():
			_stop()
			set_physics_process(false)
			return
	if _lease==0 and not _wanted.is_empty():
		_open(_wanted)
	if _lease==0:return
	var live:Dictionary=sources.get(_lease,{})
	var anchor:Node3D=live.anchor.get_ref() if not live.is_empty() else null
	if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not anchor.is_visible_in_tree():
		_stop();return
	# A retired/invalid/private anchor stops now, not after a long fade.
	if _wanted.is_empty() or _wanted.id!=_lease:
		_stop()
		return
	_bed.global_position=_wanted.at
	_detail.global_position=_wanted.at
	_bed.volume_db=move_toward(_bed.volume_db,-13.0,dt*35.0)
	if _wanted.at.distance_squared_to(_wanted.ear)<81.0:
		_next_crackle-=dt
		if _next_crackle<=0.0:
			_next_crackle=_rng.randf_range(10.0,20.0)
			_crackle()

## Call only AFTER authoritative arrival and any required admission succeed.
## Use the actual destination, not a denied approach or the far old portal.
## Do not fabricate a remote guest event or cross-speaker private cue.
static func crossing(host:Node,actor:Node3D)->bool:
	if not listeners(host).any(func(seat):return seat.pet==actor):return false
	var path:=DIR+"portal_dimensional_crossing.ogg"
	if not ResourceLoader.exists(path):return false
	var sound:=load(path) as AudioStream
	var sfx:=host.get_node_or_null("/root/Sfx")
	if sound and sfx:
		sfx.play_stream(sound,actor.global_position+Vector3.UP*.65,-9.0,1.0,"Ambience",16.0,3.5)
		return true
	return false

func _exit_tree()->void:
	_stop()
	sources.clear()
