extends StaticBody3D
## A wild bees' nest on a rope of its own making, hanging under a bough. Give it a knock and it swings, and some of them come out and see you off: a dozen steps, no more. They've got work to do.
##   add_child(load("res://scripts/props/wild_hive.gd").new().build(under_the_bough, 0.8, seed))        [how long its rope is]
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const MANY := 9
const SEEN := 26.0
var it: Node3D; var rope := 0.8; var knocks := 0
var over := Vector2.ZERO; var fast := Vector2.ZERO; var cross := 0.0; var after: Node3D
var _bees: MultiMeshInstance3D; var _at := PackedVector3Array(); var _t := 0.0; var _shaken := -9.0
var _hum: AudioStreamPlayer3D
static var _bee: ArrayMesh; static var _skin: ShaderMaterial


func build(at: Vector3, long: float, dice: int, place := {}) -> Node3D:
	name = "WildHive"; position = at; rope = long; it = Node3D.new(); it.name = "Swings"; add_child(it); _t = dice * 1.7
	it.add_child(MAKER.own("wild hive %.2f %d" % [long, dice % 3], {"style": "teahouse", "seed": 3 + dice % 3, "place": place, "age": 0.3, "colours": {"straw": Color("a97b45"), "rope": Color("6d5132")}}, _nest.bind(long), 60.0))
	var c := CollisionShape3D.new(); var b := CapsuleShape3D.new(); b.radius = 0.36; b.height = 1.0; c.shape = b; c.position.y = -long - 0.5; add_child(c)
	if _bee == null: _bee = load("res://scripts/world/bog_sneeze.gd")._bee(); _skin = ShaderMaterial.new(); _skin.shader = load("res://shaders/tiny_bee.gdshader")
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = _bee; m.instance_count = MANY; _bees = MultiMeshInstance3D.new(); _bees.name = "Bees"; _bees.multimesh = m; _bees.material_override = _skin; _bees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bees.visibility_range_end = SEEN; _bees.top_level = true; _bees.custom_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0); add_child(_bees)
	for i in MANY: _at.append(Vector3.DOWN * (long + 0.5)); m.set_instance_custom_data(i, Color(i * 0.137, 0, 0, 1)); m.set_instance_color(i, Color.WHITE)
	return self


static func _nest(s, r: RandomNumberGenerator, _look, _p, long: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var n := 9 if s.low else 20; var y := -long; var fat := 0.40
	s.tube(PackedVector3Array([Vector3(0, 0.10, 0), Vector3(0.02, -long * 0.5, 0.01), Vector3(0, -long - 0.10, 0)]), 0.045, "rope", 6)
	var out := PackedVector2Array([Vector2(0.0, y - 1.02)]); var rings := 7       # (paper, put on in rounds, one under the other: from the bottom up)
	for k in range(rings - 1, -1, -1):
		var u := (k + 0.5) / rings; var w: float = fat * sqrt(clampf(sin(PI * (0.10 + 0.86 * pow(u, 0.85))), 0.0, 1.0)) * r.randf_range(0.97, 1.03); var y1 := y - 1.0 * (k + 1.0) / rings; var y2 := y - 1.0 * k / rings
		out.append(Vector2(w * 0.86, y1 + 0.004)); out.append(Vector2(w * 1.02, lerpf(y1, y2, 0.22))); out.append(Vector2(w * 1.0, lerpf(y1, y2, 0.55))); out.append(Vector2(w * 0.90, y2 - 0.004))
	out.append(Vector2(0.0, y + 0.02)); s.turned(out, Vector3.ZERO, "straw", n)
	s.egg(Vector3(0.0, y - 0.60, fat * 0.94), Vector3(0.105, 0.12, 0.05), "dark"); s.egg(Vector3(0, y - 0.70, fat * 0.97), Vector3(0.13, 0.03, 0.07), "straw")
	for k in (2 if s.low else 7): var a := r.randf_range(-0.9, 0.9) if k else 0.1; var long_ := r.randf_range(0.10, 0.34); var foot := Vector3(sin(a) * fat * 0.98, y - r.randf_range(0.62, 0.80), cos(a) * fat * 0.98); s.tube(PackedVector3Array([foot + Vector3.UP * 0.05, foot, foot + Vector3(-sin(a) * 0.05, -long_, -cos(a) * 0.05)]), 0.030, "honey", 7); s.egg(foot + Vector3(-sin(a) * 0.05, -long_, -cos(a) * 0.05), Vector3(0.042, 0.06, 0.042), "honey", Basis.IDENTITY, 8, 6)


func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, _where: Vector3, normal: Vector3) -> bool: knock(-normal * (3.0 if charged else 1.8)); return not charged
func get_hit(dir: Vector3, hard := 1.0, who: Node = null) -> void: knock(dir.normalized() * (1.4 + 0.5 * hard), who as Node3D)
func shake() -> void: if Time.get_ticks_msec() / 1000.0 - _shaken > 0.6: _shaken = Time.get_ticks_msec() / 1000.0; knock(Vector3(1.2, 0, 0.3))


func knock(push: Vector3, who: Node3D = null) -> void:
	knocks += 1; push = global_basis.inverse() * push; fast += Vector2(push.x, push.z) / (rope + 0.5); cross = 5.0; after = who if who else _nearest(4.0); var s := get_node_or_null("/root/Sfx")
	if s and is_inside_tree(): s.play_near("thud", global_position + Vector3.DOWN * rope, 18.0, -14.0, 1.5)
	if _hum == null: _hum = AudioStreamPlayer3D.new(); _hum.stream = load("res://assets/audio/bees/bee_hum_loop.ogg"); _hum.bus = "SFX"; _hum.max_distance = 16.0; _hum.unit_size = 3.0; _hum.position.y = -rope - 0.5; it.add_child(_hum)
	_hum.pitch_scale = 1.35; _hum.volume_db = -6.0; if is_inside_tree(): _hum.play(randf() * 3.0)
	if after: Anime.emote(after, "sweat", 1.6)


func _nearest(far: float) -> Node3D:
	var best: Node3D = null; var here := global_position + Vector3.DOWN * (rope + 0.5)
	for p: Node3D in get_tree().get_nodes_in_group("pet"): var d := p.global_position.distance_to(here); if d < far: far = d; best = p
	return best


func _process(dt: float) -> void:
	dt = minf(dt, 0.05); _t += dt; if not is_inside_tree(): return
	if Engine.get_process_frames() % 20 == get_instance_id() % 20: _bees.visible = _nearest(SEEN) != null
	if not _bees.visible: return
	var w := get_node_or_null("/root/Wind"); if w: var b: Vector3 = global_basis.inverse() * w.at(global_position); fast += Vector2(b.x, b.z) * 0.045 * dt * (1.0 + sin(_t * 2.1))
	fast += (-over * 9.8 / (rope + 0.5) - fast * 0.35) * dt; over = (over + fast * dt).limit_length(0.9); it.basis = Basis(Vector3(over.y, 0, -over.x).normalized(), over.length()) if over.length() > 0.0005 else Basis.IDENTITY
	cross = maxf(cross - dt, 0.0); if cross <= 0.0: after = null; if _hum and _hum.playing: _hum.stop()
	if _hum and _hum.playing: _hum.volume_db = lerpf(-30.0, -6.0, clampf(cross / 1.5, 0.0, 1.0))
	var home := it.to_global(Vector3(0, -rope - 0.55, 0)); var m := _bees.multimesh; _bees.global_transform = Transform3D(Basis.IDENTITY, global_position)
	for i in MANY:
		var a := _t * (1.5 + 0.23 * (i % 4)) * (1.0 if i % 2 else -1.0) + i * 2.4; var far := 0.55 + 0.17 * (i % 5); var to := home + Vector3(cos(a) * far, sin(a * 1.7 + i) * 0.35, sin(a) * far)
		if after and is_instance_valid(after) and i < MANY - 2: to = after.global_position + Vector3(cos(a * 2.6) * 0.5, 0.9 + 0.3 * sin(a * 3.0 + i), sin(a * 2.6) * 0.5); if to.distance_to(home) > 12.0: to = home
		var was := _at[i] + global_position; var go := (to - was) * minf(dt * (5.5 if after else 7.0), 1.0); go = go.limit_length(9.0 * dt); _at[i] = was + go - global_position; var look := go.normalized() if go.length() > 0.0005 else Vector3.FORWARD
		if absf(look.y) > 0.95: look = Vector3.FORWARD
		m.set_instance_transform(i, Transform3D(Basis.looking_at(look).scaled(Vector3.ONE * 0.7), _at[i]))
