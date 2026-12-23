extends Node3D
## A rope of honey (Liquid.pour): it curls up where it lands, swings in the wind and when somebody brushes past, and whoever stands under it gets it on the
## head, where it goes on curling up. Walk off and it stretches after you, lets go, and falls the rest of the way again. Shader: honey_pour.gdshader.
var fall := 2.0; var size := 0.09
var ends := 2.0                          # how far down it gets: less than [fall] while there's a head in the way
var tail := 2.0                          # what was under that is still falling: from here on down
var lean := Vector2.ZERO                 # how far out of the straight its end is, and how fast that goes
var fast := Vector2.ZERO
var on: Node3D                           # whose head
var _drop := 0.0; var _tail := 0.0; var _look := 0.0; var _tell := 0.0; var _glug := 0.0; var _near: Array = []; var _paints: Array[ShaderMaterial] = []; var _cap: MeshInstance3D; var _dice := randf() * TAU
static var _heads := {}                  # who: [their bones, which of them's the head]


func build(from: Vector3, to: float, fat: float) -> Node3D:
	var liquid: Script = load("res://scripts/liquid/liquid.gd"); var small: bool = fat < 0.06 or load("res://scripts/visual/how_fine.gd").lite; name = "HoneyPour"; position = from; fall = from.y - to; size = fat; ends = fall; tail = fall
	for part in 3:                                   # the rope, the mound it lands on, and the one on somebody's head
		var m := MeshInstance3D.new(); m.mesh = liquid.tube(36 if small else 56, 8 if small else 12) if part == 0 else liquid.tube(20 if small or part == 2 else 40, 24 if small or part == 2 else 40); var p := ShaderMaterial.new(); p.shader = load("res://shaders/honey_pour.gdshader"); m.material_override = p; _paints.append(p)
		for k in [["fall", fall], ["size", fat * (0.7 if part == 2 else 1.0)], ["heap", 0.0 if part == 0 else 1.0], ["ends", fall], ["tail", fall]]: p.set_shader_parameter(k[0], k[1])
		m.custom_aabb = AABB(Vector3(-1.2, -fall - 0.1, -1.2), Vector3(2.4, fall + 0.3, 2.4)).grow(fat); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _cap = m
	_cap.name = "OnAHead"; _cap.hide(); return self


func _thin(y: float) -> float: return size / sqrt(1.0 + y * 2.4)


## Where it could land on somebody, in our own metres.
func _tops(p: Node3D, tall: float) -> Array:
	if not _heads.has(p):
		var bones: Skeleton3D = null; var n := -1
		for s: Skeleton3D in p.find_children("*", "Skeleton3D", true, false): n = s.find_bone("head"); if n >= 0: bones = s; break
		_heads[p] = [bones, n]; if not p.tree_exited.is_connected(_forget.bind(p)): p.tree_exited.connect(_forget.bind(p), CONNECT_ONE_SHOT)
	var h: Array = _heads[p]; if h[0] == null or not is_instance_valid(h[0]): return [to_local(p.global_position + Vector3.UP * tall * 0.94)]
	var head: Vector3 = h[0].global_transform * h[0].get_bone_global_pose(h[1]).origin; var out := [to_local(head + Vector3.UP * tall * 0.16)]; var off := (p.global_position - head) * Vector3(1, 0, 1)
	if off.length() > tall * 0.22: out.append(to_local(p.global_position + off * 0.4 + Vector3.UP * tall * 0.66)); out.append(to_local(p.global_position - off * 0.4 + Vector3.UP * tall * 0.7))
	return out


static func _forget(p: Node) -> void: _heads.erase(p)


func _physics_process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_look -= dt
	if _look <= 0.0:                                 # (only looks about now and then for who's anywhere near)
		_look = 0.3; _near.clear(); var here := global_position
		for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"): if p is Node3D and absf(p.global_position.x - here.x) < 6.0 and absf(p.global_position.z - here.z) < 6.0 and p.global_position.y < here.y and p.global_position.y > here.y - fall - 1.5: _near.append(p)
	if _near.is_empty() and on == null and ends >= fall and lean.length_squared() < 0.0004: return
	var give := clampf(0.12 / size, 0.05, 1.0); var best: Node3D = null; var at := Vector3.ZERO; var high := -INF
	for p in _near:
		if not is_instance_valid(p) or not p.is_inside_tree(): continue
		var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var close := false
		for top: Vector3 in _tops(p, tall):                             # (the head; and their back, if they go on four legs)
			var flat := Vector2(top.x, top.z); var down := -top.y; if down < 0.25 or down > fall - 0.12: continue
			var axis := lean * pow(clampf(down / fall, 0.0, 1.0), 1.6) if on == null else Vector2.ZERO; var room := _thin(down) + tall * (0.52 if p == on else 0.24); var d := flat.distance_to(axis); close = close or d < room + 0.25
			if d < room and top.y > high: high = top.y; best = p; at = top
		if close and "velocity" in p: fast += Vector2(p.velocity.x, p.velocity.z) * dt * 5.0 * give                            # (going past sets it swinging)
	var sfx := get_node_or_null("/root/Sfx"); var liquid: Script = load("res://scripts/liquid/liquid.gd")
	if best != on:
		if best != null:
			if on == null: tail = ends if ends < fall else maxf(-at.y, 0.0) + 0.02; _tail = 1.0
			if sfx: sfx.play("squish", to_global(at), -8.0, 0.7)
		elif on != null and is_instance_valid(on): _drop = 0.6
		on = best
	if on != null:
		var to := Vector2(at.x, at.z).limit_length(1.1); lean = lean.lerp(to, 1.0 - exp(-dt * 32.0)); fast = Vector2(on.velocity.x, on.velocity.z) * 0.4 if "velocity" in on else Vector2.ZERO; ends = -at.y + 0.02; _tell -= dt; _glug -= dt
		if _tell <= 0.0 and on is CharacterBody3D: _tell = 0.4; liquid.smeared(on, 3.5)
		if _glug <= 0.0 and sfx: _glug = randf_range(0.7, 1.2); sfx.play("squish", to_global(at), -16.0, randf_range(0.45, 0.6))
	else:
		var wind := Vector2(sin(liquid.one().now * 0.9 + _dice), cos(liquid.one().now * 0.7 + _dice * 2.0)) * 0.05 * give; fast += ((wind - lean) * 26.0 - fast * 2.6) * dt; lean = (lean + fast * dt).limit_length(1.0)
		if ends < fall: _drop += 6.0 * dt; ends += _drop * dt; if ends >= fall: ends = fall; tail = fall; liquid.ring(to_global(Vector3(lean.x, -fall, lean.y)), clampf(size, 0.04, 0.12)); if sfx: sfx.play("plop", to_global(Vector3(0, -fall, 0)), -14.0, 0.7)
	if tail < fall: _tail += 9.0 * dt; tail = minf(tail + _tail * dt, fall)
	_paints[0].set_shader_parameter("ends", ends); _paints[0].set_shader_parameter("tail", maxf(tail, ends)); _paints[0].set_shader_parameter("lean", lean); _cap.visible = on != null
	if on != null: _paints[2].set_shader_parameter("fall", ends); _cap.position = Vector3(lean.x, 0, lean.y)
