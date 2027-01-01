extends Node3D
## Quiet physical transport sounds; no new gameplay authority, animation
## clock, route, motion or listener. Cart/bridge source calls this on actual
## native travel and supported load samples.
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const DIR:="res://assets/sfx/ambient/"
const CART_GROUP:=&"local_rail_foley_source"
const MAX_CART_VOICES:=3
const CART_REACH:=23.
const BRIDGE_REACH:=18.
var _clips:Dictionary={}
var _wheel:AudioStreamPlayer3D
var _rail_live:=false
var _rolling_left:=0.
var _rail_hearing:=false
var _was_traveling:=false
var _peak_speed:=0.
var _brake_latched:=false
var _brake_at_speed:=0.
var _brake_left:=0.
var _trip_motion:=0.
var _bridge_hearing:=false
var _load:=0.
var _centroid:=Vector3.INF
var _sway:=0.
var _strain:=0.
var _creak_left:=0.
var _creak_variant:=0

## Each cart or bridge uses the nearest eligible local ordinary-world
## ear. Shared device voices are still bounded globally below.
static func listeners(anchor:Node)->Array[Camera3D]:
	var ears:Array[Camera3D]=[]
	if not is_instance_valid(anchor) or not anchor.is_inside_tree() or anchor.get_tree().paused:return ears
	var main=anchor.get_tree().get_first_node_in_group(&"stiffles_graphics_host")
	if not is_instance_valid(main) or not main.is_playing() or GATE.cinematic(main):return ears
	for pl in main.players:
		if pl.remote or pl.leaving or main.menu_for(pl.slot)!=null:continue
		var pet=pl.pet
		if not is_instance_valid(pet) or not pet.visible or pet.roster_dormant or pet.bubble_visit:continue
		if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot):continue
		if pet.has_method("_wonderland_test_visit") and is_instance_valid(pet._wonderland_test_visit()):continue
		if ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"].any(func(key):return pet.has_meta(key)):continue
		if not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam) or not is_instance_valid(pl.vp) or not pl.vp.audio_listener_enable_3d:continue
		ears.append(pl.cam.cam)
	return ears

static func listener(anchor:Node)->Camera3D:
	var ears:=listeners(anchor)
	var nearest:Camera3D
	var best:=INF
	for ear in ears:
		var d:float=anchor.global_position.distance_squared_to(ear.global_position) if anchor is Node3D else 0.
		if d<best:best=d;nearest=ear
	return nearest

static func _nearest_distance(at:Vector3,ears:Array)->float:
	var best:=INF
	for ear in ears:best=minf(best,at.distance_squared_to(ear.global_position))
	return best

func _clip(file:String)->AudioStream:
	if not _clips.has(file):
		var path:=DIR+file+".ogg"
		_clips[file]=load(path) as AudioStream if ResourceLoader.exists(path,"AudioStream") else null
	return _clips[file]

func _one_shot(file:String,at:Vector3,db:float,pitch:float,reach:float)->bool:
	var clip:=_clip(file)
	if clip==null or not at.is_finite():return false
	var sfx=get_node_or_null("/root/Sfx")
	if not is_instance_valid(sfx):return false
	sfx.play_stream(clip,at,db,pitch,"SFX",reach,3.2)
	return true

func configure_cart()->void:
	add_to_group(CART_GROUP)
	name="RailContactFoley"

func _wheel_player()->AudioStreamPlayer3D:
	if is_instance_valid(_wheel):return _wheel
	var source:=_clip("minecart_wheel_loop") as AudioStreamOggVorbis
	if source==null:return null
	var clip:=source.duplicate() as AudioStreamOggVorbis
	clip.loop=true
	_wheel=AudioStreamPlayer3D.new()
	_wheel.name="WheelRattle"
	_wheel.stream=clip
	_wheel.bus="SFX"
	_wheel.unit_size=3.5
	_wheel.max_distance=CART_REACH
	_wheel.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_wheel.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	_wheel.volume_db=-34.
	add_child(_wheel)
	return _wheel

func _wheel_off()->void:
	if is_instance_valid(_wheel) and _wheel.playing:_wheel.stop()

## Fixed device-wide voice limit, ranked by each cart's nearest local
## ear, never three copies per split seat or remote player.
func _cart_ranked(ear:Camera3D)->bool:
	var ears:Array=listeners(self)
	if ears.is_empty():ears=[ear]
	var distance:=_nearest_distance(global_position,ears)
	var closer:=0
	for other in get_tree().get_nodes_in_group(CART_GROUP):
		if other==self or not other._rail_live:continue
		var d:=_nearest_distance(other.global_position,ears)
		if d<distance-.001 or (absf(d-distance)<=.001 and other.get_instance_id()<get_instance_id()):closer+=1
		if closer>=MAX_CART_VOICES:return false
	return true

func _brake(speed:float)->void:
	# This is the rolling steel slowing down, not a door/UI/impact cue.
	if _one_shot("minecart_brake",global_position,-9.,lerpf(.87,1.10,smoothstep(1.,19.,speed)),CART_REACH):
		_brake_left=2.1
		_brake_latched=true
		_brake_at_speed=speed

## Native host supplies actual travelled step. Guest only supplies its
## actual continuous interpolated displacement; initial/jump snaps do not
## become imaginary motion or braking. A small gap tolerates 20 Hz samples.
func cart_step(dt:float,speed:float,traveling:bool,moved:float,snapped:=false)->void:
	if not is_finite(dt) or dt<=0. or not is_finite(speed) or not is_finite(moved):return
	speed=maxf(0.,speed)
	_brake_left=maxf(0.,_brake_left-dt)
	if snapped:
		_rolling_left=0.;_rail_live=false;_rail_hearing=false
		_was_traveling=traveling;_peak_speed=speed;_trip_motion=0.;_brake_latched=false
		_wheel_off();return
	if moved>.001 and traveling:_rolling_left=.23;_trip_motion+=moved
	else:_rolling_left=maxf(0.,_rolling_left-dt)
	_rail_live=traveling and speed>.35 and _rolling_left>0.
	var ear:=listener(self)
	var near:=is_instance_valid(ear) and global_position.distance_squared_to(ear.global_position)<CART_REACH*CART_REACH
	if not near:
		_wheel_off()
		_rail_hearing=false;_was_traveling=traveling;_peak_speed=speed;_brake_latched=false;_trip_motion=0.
		return
	if not _rail_hearing:
		# No stale braking when a listener opens a menu, arrives mid-trip,
		# or resumes from a private/cinematic view.
		_rail_hearing=true;_was_traveling=traveling;_peak_speed=speed;_brake_latched=false;_trip_motion=0.
	elif traveling:
		if not _was_traveling:
			_peak_speed=speed;_trip_motion=0.;_brake_latched=false
		_peak_speed=maxf(_peak_speed,speed)
		if _brake_latched and speed>_brake_at_speed+1.6:
			_brake_latched=false;_peak_speed=speed
		if _rail_live and not _brake_latched and _brake_left<=0. and _peak_speed-speed>=1.15 and _trip_motion>=.7:
			_brake(speed)
	elif _was_traveling:
		if _brake_left<=0. and _trip_motion>=1.5 and _peak_speed>=1.5:_brake(_peak_speed)
		_trip_motion=0.;_peak_speed=0.;_brake_latched=false
	_was_traveling=traveling
	if not _rail_live or not _cart_ranked(ear):
		_wheel_off();return
	var voice:=_wheel_player()
	if voice==null:return
	var roll:=smoothstep(.35,22.,speed)
	var goal:=lerpf(-25.,-11.,roll)
	if not voice.playing:
		voice.volume_db=-34.
		voice.pitch_scale=lerpf(.72,1.30,roll)
		voice.play()
	var ease:=1.-exp(-dt*9.)
	voice.volume_db=lerpf(voice.volume_db,goal,ease)
	voice.pitch_scale=lerpf(voice.pitch_scale,lerpf(.72,1.30,roll),ease)

## A true deck load and structural movement, never a generic footstep.
## The bridge samples native supported feet; a weighted strain accumulator
## and per-bridge refractory window keep this intermittent even for crowds.
func bridge_step(dt:float,weight:float,at:Vector3,centroid:Vector3,sway:float,ear:Camera3D)->void:
	if not is_finite(dt) or dt<=0.:return
	_creak_left=maxf(0.,_creak_left-dt)
	if not is_instance_valid(ear):
		_bridge_hearing=false;_load=0.;_centroid=Vector3.INF;_strain=0.
		return
	if not _bridge_hearing:
		_bridge_hearing=true;_load=weight;_centroid=centroid;_sway=sway;_strain=0.
		return
	if weight<=.02 or not at.is_finite() or not centroid.is_finite():
		_load=0.;_centroid=Vector3.INF;_sway=sway;_strain=0.
		return
	var load_change:=absf(weight-_load)
	var movement:=minf(centroid.distance_to(_centroid),1.4) if _centroid.is_finite() else 0.
	_strain=clampf(_strain+load_change*1.45+movement*.035+absf(sway-_sway)*.75,0.,.6)
	_load=weight;_centroid=centroid;_sway=sway
	if _creak_left>0. or _strain<.16 or at.distance_squared_to(ear.global_position)>BRIDGE_REACH*BRIDGE_REACH:return
	var file:="rope_bridge_creak_%02d"%[1+_creak_variant%2]
	if _one_shot(file,at,lerpf(-17.,-10.,clampf(weight/.55,0.,1.)),randf_range(.92,1.06),BRIDGE_REACH):
		_creak_variant+=1
		_creak_left=2.2+randf_range(0.,.8)
		_strain=0.
