extends Node3D
## Somebody turns up in a blob of honey: it drops in, splats, gathers itself, wobbles with them inside, and pops.
##   HoneyArrival.bring(pet)                 where they're standing; await its `popped` to know they're out
## They can't move till it pops (pet.dozing). With other players coming too, [after] seconds from now.

signal popped

const LIQUID := preload("res://scripts/liquid/liquid.gd")
const SIZE := 0.42                               # the blob's own radius: how thick the honey looks. The rest is scale
const FALL := 0.36
const OPEN := 1.62

var pet: Pet
var blob: MeshInstance3D
var _t := 0.0
var _did := 0
var _high := 3.0
var _tall := 1.2


static func bring(who: Pet, after := 0.0) -> Node3D:
	var me = new(); me.name = "HoneyArrival"; me.pet = who; me._t = -after
	who.dozing = true; who.visible = false; who.get_parent().add_child(me); return me


func _ready() -> void:
	top_level = true; _tall = maxf(pet.body_h, 0.8)
	blob = LIQUID.blob(SIZE); blob.visible = false; add_child(blob)
	var threaded:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))
	set_process(not threaded);set_physics_process(threaded)


func _process(dt: float) -> void:
	_tick(dt)


func _physics_process(dt: float) -> void:
	_tick(dt)


func _tick(dt: float) -> void:
	if not is_instance_valid(pet): queue_free(); return
	_t += dt
	if _t < 0.0: return
	if _did == 0:
		_did = 1; global_position = _floor(pet.global_position); blob.visible = true
		var up := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * (_tall + 0.3), global_position + Vector3.UP * 7.0, 1, [pet.get_rid()]))
		_high = clampf((up.position.y - global_position.y if not up.is_empty() else 7.0) - 0.4, _tall + 0.4, 6.5)      # (indoors: from the ceiling)
	var wide := 0.0; var tall := 0.0; var mid := 0.0; var full := Vector2(maxf(_tall * 0.72, 0.78), _tall * 0.70)      # (half as wide, half as tall: once it's them in there)
	if _t < FALL:                                                       # down it comes, long and thin
		var k := _t / FALL; wide = 0.30; tall = 0.42 + 0.22 * k; mid = lerpf(_high, 0.30, k * k)
	elif _t < 0.62:                                                     # splat
		if _did == 1:
			_did = 2; LIQUID.splash(global_position, 0.75, "honey"); LIQUID.puddle(get_parent(), global_position, 0.85, 9.0, [pet.get_rid()]); _sound("honey_ploop", 0.92)
		var k := (_t - FALL) / (0.62 - FALL); wide = lerpf(0.45, 1.0, 1.0 - pow(1.0 - k, 3.0)); tall = lerpf(0.30, 0.12, sqrt(k)); mid = tall * 0.8
	elif _t < OPEN:                                                     # gathers itself up round somebody, and wobbles
		if _did == 2: _did = 3; pet.visible = true; _sound("honey_squelch", 1.0 + 0.1 * randf())
		var k := (_t - 0.62) / (OPEN - 0.62); var up := 1.0 - exp(-7.0 * k) * cos(k * 15.0); var shiver := 0.055 * smoothstep(0.55, 1.0, k) * sin(_t * 46.0)
		wide = full.x * (lerpf(1.35, 1.0, up) + shiver); tall = maxf(lerpf(0.12, full.y, up) - shiver * full.y, 0.1); mid = tall * 0.86
		pet.model_root.scale = Vector3.ONE * clampf(up, 0.05, 1.0)
	else:
		if _did == 3:
			_did = 4; pet.model_root.scale = Vector3.ONE; pet.visible = true; pet.dozing = false; pet.velocity.y = 4.6; pet.squash = -0.28; pet.fidget = "shake"; pet.fidget_t = 1.1
			LIQUID.splash(global_position + Vector3.UP * _tall * 0.5, 1.0, "honey", true); _sound("honey_bubble_pop", 1.0); pet.play_sound("hello"); popped.emit()
		var k := (_t - OPEN) / 0.22; wide = full.x * (1.0 + 0.5 * k); tall = full.y * maxf(1.0 - k, 0.0); mid = tall * 0.7      # and what's left falls down round their feet
		if k >= 1.0: queue_free(); return
	blob.scale = Vector3(wide, tall, wide) / SIZE; blob.position = Vector3(0, mid, 0)


## If it's stopped half way, they're still let out.
func _exit_tree() -> void:
	if is_instance_valid(pet) and _did < 4: pet.dozing = false; pet.visible = true; pet.model_root.scale = Vector3.ONE


func _floor(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 6.0, 1, [pet.get_rid()])); return hit.position if not hit.is_empty() else at


func _sound(name_: String, pitch: float) -> void:
	var s = get_node_or_null("/root/Sfx"); if s: s.play_stream(load("res://assets/audio/bog/%s.ogg" % name_), global_position + Vector3.UP * 0.5, -3.0, pitch)
