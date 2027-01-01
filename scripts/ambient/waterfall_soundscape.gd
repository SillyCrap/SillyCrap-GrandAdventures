extends Node3D
## Crash of actual tall water falling into its authored impact pool.
## Markers are cheap scene metadata; at most two local 3D roar players are
## created, using the existing liquid layer's local listener/scene policy.
const GROUP:=&"world_waterfall_impact_audio"
const MAX_VOICES:=2
const FLOOR_DB:=-60.0
const POLL:=.4
const CRASH:="res://assets/sfx/ambient/waterfall_crash_loop.ogg"
const LEGACY:="res://assets/sfx/waterfall_loop.ogg"
var liquid:Node
var leases:Dictionary={}
var until:=0.0
var clip:AudioStream
var _rng:=RandomNumberGenerator.new()

## Geometry builders add only this static marker. They may be preparing a
## detached tree, so no audio playback, device or SceneTree lookup here.
static func mark(parent:Node3D,at:Vector3,width:float,drop:float)->Node3D:
	if not is_instance_valid(parent) or not at.is_finite() or not is_finite(width) or not is_finite(drop) or width<=0.0 or drop<2.0:return null
	var n:=Node3D.new()
	n.name="WaterfallImpactSound"
	n.position=at
	n.set_meta(&"width",width)
	n.set_meta(&"drop",drop)
	n.add_to_group(GROUP)
	parent.add_child(n)
	return n

func setup(owner:Node)->Node3D:
	liquid=owner
	name="WaterfallSoundscape"
	process_mode=Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	return self

static func valid_source(n:Node)->bool:
	return is_instance_valid(n) and n is Node3D and n.is_inside_tree() and not n.is_queued_for_deletion() and n.is_visible_in_tree() and n.global_position.is_finite()

## Near a real plunge pool, the close generic river bed is not also an
## emitter for that same water. Separate lake/river and honey sources stay.
static func plunge_points(tree:SceneTree,ear:Vector3,world:World3D)->Array[Vector3]:
	var out:Array[Vector3]=[]
	for n in tree.get_nodes_in_group(GROUP):
		if valid_source(n) and n.get_world_3d()==world and n.global_position.distance_squared_to(ear)<484.0:out.append(n.global_position)
	return out

static func at_plunge(points:Array[Vector3],at:Vector3)->bool:
	for p in points:
		if p.distance_squared_to(at)<144.0:return true
	return false

static func profile(width:float,drop:float)->Vector3:
	var strength:=clampf((maxf(0.0,drop-8.0)/26.0+maxf(0.0,width-2.0)/7.0)*.5,0.0,1.0)
	# volume, unit distance, hard range. Strong right beside a broad plume,
	# smooth inverse-distance tail; gain never exceeds -5 dB.
	return Vector3(lerpf(-10.0,-5.0,strength),lerpf(4.5,8.0,strength),lerpf(48.0,86.0,strength))

func wanted(ear:Vector3)->Dictionary:return wanted_ears([ear])

func wanted_ears(ears:Array)->Dictionary:
	var rows:Array=[]
	for n in get_tree().get_nodes_in_group(GROUP):
		if not valid_source(n) or n.get_world_3d()!=get_world_3d():continue
		var p:=profile(float(n.get_meta(&"width",1.0)),float(n.get_meta(&"drop",8.0)))
		var d:=INF
		for ear:Vector3 in ears:d=minf(d,n.global_position.distance_to(ear))
		if d>=p.z:continue
		rows.append({"id":n.get_instance_id(),"at":n.global_position,"source":weakref(n),"profile":p,"dist":d})
	rows.sort_custom(func(a,b):return a.dist<b.dist)
	var result:Dictionary={}
	for row in rows:
		var duplicate:=false
		for old in result.values():
			if row.at.distance_squared_to(old.at)<144.0:
				duplicate=true;break
		if duplicate:continue
		result[row.id]=row
		if result.size()>=MAX_VOICES:break
	return result

func _audio()->AudioStream:
	if clip:return clip
	var path:=CRASH if ResourceLoader.exists(CRASH) else LEGACY
	if not ResourceLoader.exists(path):return null
	var audio:=load(path) as AudioStreamOggVorbis
	if audio==null:return null
	audio=audio.duplicate()
	audio.loop=true
	clip=audio
	return clip

func _open(id:int,row:Dictionary)->void:
	var audio:=_audio()
	if not audio:return
	var p:=AudioStreamPlayer3D.new()
	p.name="WaterfallCrashVoice"
	p.bus=&"Ambience" if AudioServer.get_bus_index(&"Ambience")>=0 else &"Master"
	p.unit_size=row.profile.y
	p.max_distance=row.profile.z
	p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	p.attenuation_filter_cutoff_hz=16000.0
	p.volume_db=FLOOR_DB
	p.stream=audio
	add_child(p)
	p.global_position=row.at
	p.play(_rng.randf_range(0.0,maxf(0.0,audio.get_length()-1.0)))
	leases[id]={"player":p,"source":row.source,"at":row.at,"profile":row.profile,"target":row.profile.x,"cutoff":16000.0}

func _remove(id:int)->void:
	if not leases.has(id):return
	var p:AudioStreamPlayer3D=leases[id].player
	if is_instance_valid(p):p.stop();p.queue_free()
	leases.erase(id)

func _clear()->void:
	for id in leases.keys():_remove(id)
	until=0.0

func _target(row:Dictionary,ear:Vector3)->void:
	var blocked:bool=liquid._occluded(ear,row.at)
	var p:Vector3=row.profile
	var tail:=smoothstep(p.y,p.z,row.at.distance_to(ear))*4.0
	row.target=p.x-tail-(8.0 if blocked else 0.0)
	row.cutoff=2600.0 if blocked else 16000.0

func _update(ear:Vector3)->void:_update_ears([ear])

func _update_ears(ears:Array)->void:
	var next:=wanted_ears(ears)
	for id in leases.keys():
		var row:Dictionary=leases[id]
		if not next.has(id):row.target=FLOOR_DB
	for id in next:
		if not leases.has(id) and leases.size()<MAX_VOICES:_open(id,next[id])
		if not leases.has(id):continue
		var row:Dictionary=leases[id]
		row.at=next[id].at
		_target(row,liquid.closest_ear(ears,row.at))

func _physics_process(dt:float)->void:
	if not is_instance_valid(liquid) or get_tree().paused:
		_clear();return
	var ears:Array=liquid.listeners().map(func(cam):return cam.global_position)
	if ears.is_empty():
		_clear();return
	until-=dt
	if until<=0.0:
		until=POLL
		_update_ears(ears)
	for id in leases.keys():
		var row:Dictionary=leases[id]
		var source:Node3D=row.source.get_ref()
		if not valid_source(source):_remove(id);continue
		var p:AudioStreamPlayer3D=row.player
		p.global_position=row.at
		p.volume_db=move_toward(p.volume_db,float(row.target),dt*35.0)
		p.attenuation_filter_cutoff_hz=lerpf(p.attenuation_filter_cutoff_hz,float(row.cutoff),minf(dt*4.0,1.0))
		if row.target<=FLOOR_DB and p.volume_db<=FLOOR_DB+.01:_remove(id)

func _exit_tree()->void:
	for id in leases:
		var p:AudioStreamPlayer3D=leases[id].player
		if is_instance_valid(p):p.stop()
	leases.clear()
