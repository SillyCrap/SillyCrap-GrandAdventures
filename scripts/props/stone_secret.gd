extends StaticBody3D
## A cat who'd been holding it in when she looked. It's still in there. Knock three times. (medusa_hollow.gd)

signal out(who: Node3D)
const AGAIN := 75.0                       # till there's enough again
var knocks := 0
var rest := 0.0
var _last := -9.0
var _clock := 0.0


func _physics_process(dt: float) -> void: _clock += dt


func smash(_charged := false) -> bool: _knock(null); return false
func smash_at(_charged: bool, _at: Vector3, _normal: Vector3) -> bool: _knock(null); return false
func get_hit(_dir: Vector3, _hard := 1.0, who: Node = null) -> void: _knock(who as Node3D)


## Where it'll come from.
func behind() -> Vector3: return global_transform * Vector3(0, 0.42, -0.42)


func _knock(who: Node3D) -> void:
	var now := _clock; if now - _last < 0.35 or now < rest: return
	_last = now; knocks += 1; var sfx := get_node_or_null("/root/Sfx"); var bits = load("res://scripts/effects/bits.gd").of(self); bits.burst(global_position + Vector3.UP * 0.7, "clay", Color(0.62, 0.64, 0.62), 5 + knocks * 3, -global_basis.z, Vector3(0.2, 0.3, 0.2), 1.8)
	if sfx: sfx.play("thud", global_position, -5.0, 1.4 - 0.15 * knocks)
	if knocks == 2: load("res://scripts/props/smoke_plume.gd").burst_at(self, behind(), -global_basis.z, "fart"); if sfx: sfx.play("squish", behind(), -14.0, 1.8)      # (a hint)
	if knocks < 3: return
	knocks = 0; rest = now + AGAIN; if who == null: who = _near(4.0)
	for i in 3: get_tree().create_timer(0.25 + i * 0.55, false).timeout.connect(_puff.bind(i))
	get_tree().create_timer(1.3, false).timeout.connect(_smell); out.emit(who)


func _puff(i: int) -> void:
	if not is_inside_tree(): return
	load("res://scripts/props/smoke_plume.gd").burst_at(self, behind(), (-global_basis.z + Vector3.UP * 0.25).normalized(), "fart").surge(1.2 + 0.7 * i)
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(load("res://assets/sounds/fart.wav"), behind(), 1.0 + i, 0.78 - 0.13 * i)


## Decades old.
func _smell() -> void:
	if is_inside_tree(): for p in get_tree().get_nodes_in_group("pet"): if p.global_position.distance_to(behind()) < 5.0 and p.has_method("_whiff") and not p.get("roster_dormant") and not p.get("fainted"): p._whiff(behind())


func _near(far: float) -> Node3D:
	var best: Node3D = null
	for p in get_tree().get_nodes_in_group("pet"): var d: float = p.global_position.distance_to(global_position); if d < far and not p.get("roster_dormant"): far = d; best = p
	return best
