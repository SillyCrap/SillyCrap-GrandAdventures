extends AudioStreamPlayer
## One soundtrack for the closest eligible couch player; shared speakers still
## hear that same mix. Remote avatars never turn it on for another machine.
const TRACK := "res://assets/music/boots_and_pants.ogg"
const GAIN_DB := -15.0
const SILENCE := 0.012
const OUTSIDE_CUTOFF := 105.0
const INSIDE_CUTOFF := 19000.0
const OUTSIDE_GAIN_DB := -4.0
# Both floors share the enclosed timber shell. The front deck and upstairs
# balcony are outside, even when they're closer to the speaker.
const PLAN:=preload("res://scripts/boots_pants_plan.gd")
const ROOM_MIN := PLAN.ROOM_MIN
const ROOM_MAX := PLAN.ROOM_MAX
const FADE_DISTANCE := 11.0
# A visitor sees the hall dance before the bass is audible. Use one musical
# timeline for the building and patrons, including quiet approach frames.
const SECONDS_PER_BEAT := 60.0 / 112.0
const LOOP_SECONDS := SECONDS_PER_BEAT * 128.0
const VISTA_DISTANCE := 42.0
var beat_seconds := 0.0
var visual_strength := 0.0
var _last_playback_sample := -1.0
var _mix := 0.0
var _room_mix := 0.0
var _filter := AudioEffectLowPassFilter.new()
var _club_bus: StringName

func _ready() -> void:
	name = "DeckMusic"
	process_priority = -10
	_club_bus=StringName("BootsAndPants_%s"%get_instance_id())
	AudioServer.add_bus()
	var index:=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,_club_bus)
	AudioServer.set_bus_send(index,&"Music" if AudioServer.get_bus_index(&"Music")>=0 else &"Master")
	_filter.cutoff_hz=OUTSIDE_CUTOFF
	_filter.resonance=0.5
	_filter.db=AudioEffectFilter.FILTER_24DB
	AudioServer.add_bus_effect(index,_filter)
	bus=_club_bus
	volume_db = -80.0


func _exit_tree() -> void:
	stop()
	var index:=AudioServer.get_bus_index(_club_bus)
	if index>0:
		AudioServer.remove_bus(index)


static func room_openness(at: Vector3) -> float:
	var lower:=at-ROOM_MIN
	var upper:=ROOM_MAX-at
	var margin:=minf(minf(lower.x,upper.x),minf(lower.y+.15,upper.y))
	margin=minf(margin,minf(lower.z,upper.z))
	var lower_s:=at-PLAN.SKY_MIN
	var upper_s:=PLAN.SKY_MAX-at
	var sky_margin:=minf(minf(lower_s.x,upper_s.x),minf(lower_s.y+.15,upper_s.y))
	sky_margin=minf(sky_margin,minf(lower_s.z,upper_s.z))
	return smoothstep(-.10,.26,maxf(margin,sky_margin))

func _process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group(&"stiffles_graphics_host")
	var seats: Array = game.players if game and game.is_playing() else []
	var guest_here: bool = game != null and game.guest and game.net != null and game.net.is_guest()
	if guest_here and not seats.is_empty():
		seats = [seats[0]] # the guest camera follows only its own host-rendered avatar
	_update_audio(delta,seats,guest_here)

func _update_audio(delta: float, seats: Array, guest := false) -> void:
	var target := 0.0
	var room_target := 0.0
	var visual_target := 0.0
	var index:=AudioServer.get_bus_index(_club_bus)
	if index>0 and AudioServer.get_bus_index(&"Music")>=0 and AudioServer.get_bus_send(index)!=&"Music":
		AudioServer.set_bus_send(index,&"Music")
	for seat in seats:
		if not seat or seat.remote or seat.leaving or not is_instance_valid(seat.pet):
			continue
		var pet: Node3D = seat.pet
		if (not guest and (not pet.controlled or pet.puppet)) or pet.roster_dormant or not pet.is_visible_in_tree():
			continue
		var at := (get_parent() as Node3D).to_local(pet.global_position)
		# Fade outside the building/deck footprint, including above and below.
		var near := at.clamp(Vector3(0.,-.4,-21.),Vector3(52.,12.6,22.))
		var proximity:=1.0-smoothstep(0.55,FADE_DISTANCE,at.distance_to(near))
		target=maxf(target,proximity)
		var sight_near := at.clamp(PLAN.VIS_MIN,PLAN.VIS_MAX)
		visual_target=maxf(visual_target,1.0-smoothstep(19.0,VISTA_DISTANCE,at.distance_to(sight_near)))
		room_target=maxf(room_target,room_openness(at)*proximity)
	visual_strength=move_toward(visual_strength,visual_target,delta*2.4)
	if visual_strength > SILENCE:
		beat_seconds=fposmod(beat_seconds+delta,LOOP_SECONDS)
		# Follow the audible stream when its mixer clock is available. The
		# continuous visual clock still advances in a silent/muted mixer.
		if playing and DisplayServer.get_name() != "headless":
			var sample:=get_playback_position()
			if sample != _last_playback_sample and sample>0.0:
				var audible:=fposmod(sample+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency(),LOOP_SECONDS)
				var error:=fposmod(audible-beat_seconds+LOOP_SECONDS*.5,LOOP_SECONDS)-LOOP_SECONDS*.5
				beat_seconds=fposmod(beat_seconds+error*(1.0 if absf(error)>.30 else minf(delta*9.0,1.0)),LOOP_SECONDS)
			_last_playback_sample=sample
	_mix = move_toward(_mix,target,delta*(1.85 if target > _mix else 1.5))
	_room_mix=move_toward(_room_mix,room_target,delta*3.3)
	_filter.cutoff_hz=OUTSIDE_CUTOFF*pow(INSIDE_CUTOFF/OUTSIDE_CUTOFF,_room_mix)
	if _mix > SILENCE:
		if stream == null:
			var source := load(TRACK) as AudioStreamOggVorbis
			if source == null:
				return
			var loop := source.duplicate() as AudioStreamOggVorbis
			loop.loop = true
			stream = loop
		volume_db = GAIN_DB + lerpf(OUTSIDE_GAIN_DB,0.0,_room_mix) + linear_to_db(_mix)
		if not playing:
			_last_playback_sample=-1.0
			play(beat_seconds)
	else:
		if playing:
			stop()
			stream = null
		volume_db = -80.0
