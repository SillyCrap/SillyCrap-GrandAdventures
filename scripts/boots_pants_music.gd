extends AudioStreamPlayer
## One soundtrack for the closest eligible couch player; shared speakers still
## hear that same mix. Remote avatars never turn it on for another machine.
const TRACK := "res://assets/music/boots_and_pants.ogg"
const GAIN_DB := -15.0
const SILENCE := 0.012
var _mix := 0.0
var _resume := 0.0

func _ready() -> void:
	name = "DeckMusic"
	bus = &"Music"
	volume_db = -80.0

func _process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group(&"stiffles_graphics_host")
	var seats: Array = game.players if game and game.is_playing() else []
	var guest_here: bool = game != null and game.guest and game.net != null and game.net.is_guest()
	if guest_here and not seats.is_empty():
		seats = [seats[0]] # the guest camera follows only its own host-rendered avatar
	_update_audio(delta,seats,guest_here)

func _update_audio(delta: float, seats: Array, guest := false) -> void:
	var target := 0.0
	for seat in seats:
		if not seat or seat.remote or seat.leaving or not is_instance_valid(seat.pet):
			continue
		var pet: Node3D = seat.pet
		if (not guest and (not pet.controlled or pet.puppet)) or pet.roster_dormant or not pet.is_visible_in_tree():
			continue
		var at := (get_parent() as Node3D).to_local(pet.global_position)
		# Fade outside the building/deck footprint, including above and below.
		var near := at.clamp(Vector3(-1.42,-0.4,-7.70),Vector3(15.0,4.50,9.60))
		target = maxf(target, 1.0-smoothstep(0.85,7.0,at.distance_to(near)))
	_mix = move_toward(_mix,target,delta*(1.85 if target > _mix else 1.5))
	if _mix > SILENCE:
		if stream == null:
			var source := load(TRACK) as AudioStreamOggVorbis
			if source == null:
				return
			var loop := source.duplicate() as AudioStreamOggVorbis
			loop.loop = true
			stream = loop
		volume_db = GAIN_DB + linear_to_db(_mix)
		if not playing:
			play(_resume)
	else:
		if playing:
			_resume = get_playback_position()
			stop()
			stream = null
		volume_db = -80.0
