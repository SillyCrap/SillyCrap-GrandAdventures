extends Area3D
class_name HoneyDrop
## A glowing blob of honey, out of a broken pot (or knocked out of a thieving cat): it pops out, lands,
## bobs and turns, and whoever touches it gets the honey.

var t := 0.0
var blob: MeshInstance3D
var base_y := 0.0
var landing := false
var collected := false
var collectible_id := ""
var persistence_position := Vector3.ZERO
var persistence_fallback_world := Vector3.INF


func build(at: Vector3, persistent_id := "") -> HoneyDrop:
	position = at
	collectible_id = persistent_id
	persistence_position = at
	if not collectible_id.is_empty():
		add_to_group("authored_honey_drop")
	base_y = at.y
	add_to_group("honeydrop")
	var col := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.55
	col.shape = s
	add_child(col)
	blob = Liquid.blob(0.2)
	add_child(blob)
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.7, 0.2); glow.light_energy = 0.35; glow.omni_range = 2.1
	add_child(glow)
	body_entered.connect(_on_body)
	return self


## Out it pops, in a little arc, and settles.
func pop(dir: Vector3) -> void:
	landing = true
	var to := position + dir.normalized() * 0.8 if dir.length() > 0.01 else position
	persistence_position = to
	var tw := create_tween()
	tw.tween_property(self, "position", position.lerp(to, 0.5) + Vector3.UP * 0.8, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", to, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): base_y = position.y; landing = false; Liquid.puddle(get_parent(), global_position, 0.32, 20.0))


func _process(dt: float) -> void:
	t += dt
	blob.rotation.y = t * 2.0
	blob.scale = Vector3(1.0 + sin(t * 5.0) * 0.06, 1.0 - sin(t * 5.0) * 0.06, 1.0 + sin(t * 5.0) * 0.06)
	if not landing:
		position.y = base_y + sin(t * 2.5) * 0.08


func _on_body(b: Node) -> void:
	if b is Pet and Game.wallet_owner(b)>0 and not collected:
		collected = true
		if not collectible_id.is_empty():
			Game.record_finite_pot(collectible_id)
		if is_in_group("authored_honey_drop"):
			remove_from_group("authored_honey_drop")
		(b as Pet).play_sound("happy", 1.15)
		(b as Pet).event.emit("honey")
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("pop", global_position, -2.0, 1.3, 0.25)
			s.play("bell", global_position, -8.0, 1.6)
		Game.add_honey(Game.wallet_owner(b))
		queue_free()
