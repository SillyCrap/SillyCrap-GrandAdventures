extends "res://scripts/mountain_locals.gd".Resident
## Ballast: what Cloud Dock's crane lifts (tread_crane.gd). He stands on its platform and goes up and down with it, and he'd like it noted that he didn't ask to.

const LOCAL := preload("res://scripts/mountain_locals.gd")

var crane
var moving := 0.0
var _next := {}
var _scan := 0.0


## One of [some], if he's not said one of them just now. [now]: whatever he was saying.
func tell(some: Array, now := false, wait := 0.0) -> void:
	var key: String = some[0]; if clock < _next.get(key, 0.0) or not now and speech.speaking(): return
	_next[key] = clock + 7.0; if wait > 0.0: await get_tree().create_timer(wait).timeout
	if is_inside_tree(): say(some.pick_random())


func _physics_process(dt: float) -> void:
	clock += dt; velocity = Vector3.ZERO; state = "idle"; extra["at_stop"] = absf(moving) < 0.05; _scan -= dt
	var p := _nearest_pet(9.0) as Pet; if p: var d := p.global_position - global_position; facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 4.0))
	if _scan <= 0.0:
		_scan = 0.15; if extra["at_stop"]: _local_conversation()
		if p and p.global_position.distance_to(global_position) < 1.1 and (p.butt > 0.0 or p.charging > 0.0) and clock > extra.get("next_hit", 0.0): extra["next_hit"] = clock + 1.0; get_hit(p.facing, 0.8, p)
	_animate(dt); model_root.rotation.x += -0.35 * clampf(-moving - 0.6, 0.0, 1.0)


func _drive_anim(flat: float, dt: float) -> void:
	if anim == null or moving > -0.9 or not anim.has_animation("air"): super(flat, dt); return
	if cur_anim != "air" or not anim.is_playing(): anim.play("air", 0.1); cur_anim = "air"
	anim.speed_scale = 2.2


func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void:
	hits += 1; squash = -0.35; flinch = 0.6; _yelp(force); crane._sound("punch", global_position + Vector3.UP * 0.6, -5.0, 1.0); load("res://scripts/anime.gd").emote(self, "anger", 1.4)
