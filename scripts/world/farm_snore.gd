extends Node3D
## The haystack that snores (farm_folk.gd): it swells with every breath in, and blows hay out with every breath out. Whoever jumps on it finds out who's inside.
const LONG := 3.4
var stack: Node3D; var who: Node; var _t := 0.0; var _voice: AudioStreamPlayer3D; var _woke := 0.0; var _grumbled := 0


func _ready() -> void:
	_voice = AudioStreamPlayer3D.new(); _voice.stream = load("res://assets/audio/farm/snore.ogg"); _voice.bus = &"SFX"; _voice.unit_size = 4.0; _voice.max_distance = 20.0; _voice.volume_db = -4.0; add_child(_voice)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if stack == null or cam == null or cam.global_position.distance_to(global_position) > 60.0: return
	if _woke > 0.0: _woke -= dt; stack.scale = stack.scale.lerp(Vector3.ONE, minf(1.0, dt * 6.0)); return
	var was := _t; _t = fmod(_t + dt, LONG)
	if _t < was: _voice.play()
	var b := sin(PI * minf(_t / 1.7, 1.0)) if _t < 1.7 else 0.0; stack.scale = Vector3(1.0 + 0.035 * b, 1.0 + 0.075 * b, 1.0 + 0.035 * b)
	if was < 1.8 and _t >= 1.8: load("res://scripts/effects/bits.gd").of(self).burst(global_position + stack.global_basis.z * 1.35, "hay", Color("c79c48"), 7)


## Somebody landed on him.
func wake() -> void:
	if _woke > 0.0: return
	_woke = 7.0; _voice.stop(); _grumbled += 1
	if is_instance_valid(who): who.say(["Mmf. Five more winters.", "This hay's taken.", "I'm not asleep. I'm guarding it.", "Was that a llama? That was a llama."][_grumbled % 4])
