extends Node3D
## The first informal deck reel. Anonymous visual patrons: no Folk entry,
## quest, body, passenger, or new player input. Two local seats share one cast.
const ENTER := 24.0
const LEAVE := 31.0
const BEAT := 60.0/112.0
var music: AudioStreamPlayer
# Groups occupy distinct party patches; the through corridors and both
# ramps are intentionally empty. Three levels share one dance clock.
const POSITIONS := [
	Vector3(10.,.03,0.),Vector3(14.,.03,-2.5),Vector3(18.,.03,0.4),Vector3(21.,.03,3.6),
	Vector3(12.,.03,4.8),Vector3(19.8,.03,-3.6),Vector3(7.,.03,2.0),
	Vector3(39.,.03,4.),Vector3(42.2,.03,7.7),Vector3(48.8,.03,5.),Vector3(48.5,.03,-1.5),
	Vector3(39.5,.03,-3.1),Vector3(48.,.03,16.7),Vector3(38.5,.03,19.),
	Vector3(5.4,4.63,-8.2),Vector3(20.,4.63,6.6),Vector3(31.4,4.63,-11.5),
	Vector3(21.5,8.83,2.7),Vector3(28.2,8.83,2.6),Vector3(10.8,8.83,-1.0)]
const MODELS := ["rat","yak","cat_frantic","ram","ratkid","cat_honey","gomez","rat","walter","yak",
	"cat_honey","ram","cat_frantic","ratkid","rat","ram","gomez","cat_frantic","rat","yak"]
const TINTS := [Color("#eec7a2"),Color("#b4d2e5"),Color("#e4cca6"),Color("#d6b6cf"),Color("#cbd9ae")]
var _scan := 0.0
var _clock := 0.0
var _models: Array[Node3D] = []
var _players: Array[AnimationPlayer] = []
var _clips: Array[StringName] = []

func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = .36
		var game = get_tree().get_first_node_in_group(&"stiffles_graphics_host")
		var seats: Array = game.players if game and game.is_playing() else []
		var guest_here: bool = game != null and game.guest and game.net != null and game.net.is_guest()
		if guest_here and not seats.is_empty(): seats = [seats[0]]
		var active := _near(seats, LEAVE if not _models.is_empty() else ENTER, guest_here)
		if active and _models.is_empty():
			_wake()
		elif not active and not _models.is_empty():
			_sleep()
	if not _models.is_empty():
		_clock = fposmod(music.beat_seconds if is_instance_valid(music) else _clock + delta, 16.0 * BEAT)
		_pose()

func _near(seats: Array, radius: float, guest := false) -> bool:
	var region_min:=Vector3(0.,-1.,-20.)
	var region_max:=Vector3(52.,12.6,22.)
	for seat in seats:
		var pet: Node3D = seat.pet if seat else null
		if not is_instance_valid(pet) or seat.remote or seat.leaving:
			continue
		if (not guest and (not pet.controlled or pet.puppet)) or pet.roster_dormant or not pet.is_visible_in_tree():
			continue
		var p:=to_local(pet.global_position)
		if p.distance_squared_to(p.clamp(region_min,region_max))<=radius*radius:
			return true
	return false

func _wake() -> void:
	if not _models.is_empty():
		return
	for i in MODELS.size():
		var packed := load("res://assets/models/folk/%s.glb" % MODELS[i]) as PackedScene
		if not packed:
			continue
		var animal := packed.instantiate() as Node3D
		if not animal:
			continue
		var found := animal.find_children("*","AnimationPlayer",true,false)
		var anim: AnimationPlayer = found[0] if not found.is_empty() else null
		if not anim or not anim.has_animation(&"walk") or not anim.has_animation(&"act"):
			animal.free()
			continue
		# Private clip settings avoid turning other town residents' clips into loops.
		var lib := anim.get_animation_library(&"").duplicate() as AnimationLibrary
		for key: StringName in [&"walk",&"act"]:
			var clip := lib.get_animation(key).duplicate() as Animation
			clip.loop_mode = Animation.LOOP_LINEAR if key == &"walk" else Animation.LOOP_NONE
			lib.remove_animation(key)
			lib.add_animation(key,clip)
		anim.remove_animation_library(&"")
		anim.add_animation_library(&"",lib)
		for mesh: MeshInstance3D in animal.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for surface in mesh.mesh.get_surface_count() if mesh.mesh else 0:
				var base := mesh.get_active_material(surface) as BaseMaterial3D
				if base:
					var cloth := base.duplicate() as BaseMaterial3D
					cloth.albedo_color *= TINTS[i%TINTS.size()]
					mesh.set_surface_override_material(surface,cloth)
		animal.name = "DeckPatron%d" % i
		animal.scale = Vector3.ONE*(.91+.20*fposmod(i*.377,1.0))
		animal.set_meta(&"formation",i)
		add_child(animal)
		_models.append(animal)
		_players.append(anim)
		_clips.append(&"")
	_pose()

func _sleep() -> void:
	for animal in _models:
		remove_child(animal)
		animal.queue_free()
	_models.clear()
	_players.clear()
	_clips.clear()
	_clock = 0.0

func _pose() -> void:
	for n in _models.size():
		var model := _models[n]
		var slot: int = model.get_meta(&"formation")
		var count := fposmod(_clock / BEAT + float(slot)*.23, 8.0)
		var sway := sin(count * PI * .5)
		var facing:float=slot*2.39996
		var center: Vector3 = POSITIONS[slot]
		# The pairs step out and reunite, then turn in and show their own clip.
		# All steps stay within the inset party patch, away from the main lane.
		var kick := pow(maxf(sin(count * TAU),0.0),2.0)
		var celebratory := count >= 6.0
		var step := .44 if slot%4==1 else .63
		var side := Vector3(cos(facing),0,-sin(facing))
		var out := Vector3(sin(facing),0,cos(facing))
		model.position = center + side*sway*step + out*(1.0-cos(count*PI))*.075
		model.position.y += kick*(.12 if slot == 2 else .15)
		model.rotation = Vector3(-.14*kick, facing+.43*sway, .21*sway)
		var clip := &"act" if celebratory else &"walk"
		if _clips[n] != clip:
			var anim := _players[n]
			var length := anim.get_animation(clip).length
			anim.play(clip,.10,length/(BEAT*(1.38 if celebratory else 2.0)))
			_clips[n] = clip
