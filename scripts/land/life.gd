extends Node
## Tells everything that grows who's about: leaves part round them, and trees that have been knocked swing till they've had enough.
## (shaders/land_plant.gdshader does the moving.)      poke(where, which way) sets one swinging, from anywhere.

static var _me: Node
var at := PackedVector3Array()
var off := PackedVector3Array()
var speed := PackedVector3Array()
var movers := PackedVector4Array()
var _next := 0
var _still := false
var _t := 0.0


static func wake(tree: SceneTree) -> void:
	if not is_instance_valid(_me): _me = new(); _me.name = "LandLife"; tree.root.add_child.call_deferred(_me)


static func poke(where: Vector3, shove: Vector3) -> void:
	if not is_instance_valid(_me): return
	var i: int = _me._next
	for k in 8: if _me.at[k].distance_to(where) < 0.6: i = k
	if i == _me._next: _me._next = (i + 1) % 8; _me.off[i] = Vector3.ZERO; _me.speed[i] = Vector3.ZERO
	_me.at[i] = where; _me.speed[i] += shove * 5.0; _me._still = false


func _init() -> void: at.resize(8); off.resize(8); speed.resize(8); movers.resize(8)


func _physics_process(dt: float) -> void:
	var m := load("res://scripts/land/plants.gd").paint() as ShaderMaterial; var most := 0.0; var k := 0; _t += dt; var look := _t > 0.12
	if look: _t = 0.0
	for i in 8:
		speed[i] += (-off[i] * 46.0 - speed[i] * 1.6) * dt; off[i] = (off[i] + speed[i] * dt).limit_length(0.8); most = maxf(most, off[i].length() + speed[i].length() * 0.1); movers[i] = Vector4.ZERO
	var things: Array = get_tree().get_nodes_in_group("land_things") if look else ([] as Array[Node])
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if k >= 8 or not p is CharacterBody3D or not p.is_visible_in_tree(): continue
		var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var where: Vector3 = p.global_position; movers[k] = Vector4(where.x, where.y + tall * 0.35, where.z, tall * 0.40); k += 1
		if look and p.velocity.length() > 1.2:
			for t in things:                                                     # (brushing past a bush, or a low bough: the snow comes off)
				var i: int = t.nearest(where + Vector3.UP * 0.3, 0.5 + tall * 0.45); if i >= 0: t.shed(i); if p.velocity.length() > 5.0: poke(t.to_global(t.list[i][4].origin), p.velocity.limit_length(9.0) * 0.05)
	if k == 0 and most < 0.01:
		if not _still: _still = true; m.set_shader_parameter("stirred", false)
		return
	_still = false; m.set_shader_parameter("stirred", true); m.set_shader_parameter("movers", movers); m.set_shader_parameter("stirs", at); m.set_shader_parameter("shoves", off)
