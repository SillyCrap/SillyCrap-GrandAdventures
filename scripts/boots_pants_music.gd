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
const ROOM_MIN := Vector3(-1.72,-0.15,-7.60)
const ROOM_MAX := Vector3(14.82,6.40,2.84)
const FADE_DISTANCE := 11.0
var _mix := 0.0
var _resume := 0.0
var _room_mix := 0.0
var _filter := AudioEffectLowPassFilter.new()
var _club_bus: StringName

func _ready() -> void:
	name = "DeckMusic"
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
	return smoothstep(-.10,.26,margin)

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
		var near := at.clamp(Vector3(-1.42,-0.4,-7.70),Vector3(15.0,4.50,9.60))
		var proximity:=1.0-smoothstep(0.55,FADE_DISTANCE,at.distance_to(near))
		target=maxf(target,proximity)
		room_target=maxf(room_target,room_openness(at)*proximity)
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
			play(_resume)
	else:
		if playing:
			_resume = get_playback_position()
			stop()
			stream = null
		volume_db = -80.0
