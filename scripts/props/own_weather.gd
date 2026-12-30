extends Node3D
## Some weather of your own: it follows you for a quarter of a minute, half a metre over your head, and doesn't care where you go. (weather_jar.gd)
##   OWN.give(pet, "RAIN"|"SNOW"|"SUN"|"STORM"|"WIND", where it came out of)

const LASTS := 15.0
const UP := 0.62
var kind := "RAIN"
var who: Node3D
var left := LASTS
var _body: Node3D
var _lamp: OmniLight3D
var _bolt: MeshInstance3D
var _next := 2.2
var _flash := 0.0
var _zapped := false
var _t := 0.0


static func give(pet: Node3D, what: String, from: Vector3) -> Node3D:
	for o in pet.get_tree().get_nodes_in_group("own_weather"): if o.who == pet: o.left = minf(o.left, 0.4)      # (one at a time)
	if what == "WIND": _gust(pet, from); return null
	var it: Node3D = load("res://scripts/props/own_weather.gd").new(); it.kind = what; it.who = pet; pet.get_parent().add_child(it); it.global_position = from; it.add_to_group("own_weather"); it._make()
	if pet.has_method("play_sound"): pet.play_sound("hey", 1.15)
	load("res://scripts/anime.gd").emote(pet, "sparkle" if what == "SUN" else "sweat", 1.6); return it


## The one that says it's empty.
static func _gust(pet: Node3D, from: Vector3) -> void:
	var sfx := pet.get_node_or_null("/root/Sfx"); if sfx: sfx.play("whoosh", from, 0.0, 0.7, 0.4)
	for p in pet.get_tree().get_nodes_in_group("pet"):
		var d: Vector3 = p.global_position - from; d.y = 0.0; if d.length() < 3.4 and p.has_method("gusted") and not p.get("roster_dormant"): p.gusted(d if d.length() > 0.1 else -p.facing, 5.2)
	load("res://scripts/props/smoke_plume.gd").burst_at(pet, from, Vector3.UP, "exhale").surge(1.4)


func _make() -> void:
	_body = Node3D.new(); add_child(_body); var maker = load("res://scripts/buildings/building_maker.gd"); var o := {"style": "house", "seed": 3, "place": {}, "snow": 0.0, "sky": 0.7}
	if kind == "STORM": o.finishes = {"wool": Color(0.23, 0.25, 0.30)}
	elif kind == "RAIN": o.finishes = {"wool": Color(0.62, 0.67, 0.73)}
	else: o.finishes = {"wool": Color(0.93, 0.95, 0.98)}
	var m: Node3D = maker.own("own weather " + kind, o, _draw.bind(kind), 60.0); _body.add_child(m); _body.scale = Vector3.ONE * 0.05; create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_body, "scale", Vector3.ONE, 0.5)
	if kind in ["SUN", "STORM"]: _lamp = OmniLight3D.new(); _lamp.light_color = Color(1.0, 0.80, 0.42) if kind == "SUN" else Color(0.72, 0.82, 1.0); _lamp.light_energy = 1.7 if kind == "SUN" else 0.0; _lamp.omni_range = 6.0; _lamp.position.y = 0.05; add_child(_lamp)
	if kind != "SUN": _falling()
	if kind == "STORM":
		_bolt = MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var line := [Vector2(0.02, 0.0), Vector2(-0.10, -0.30), Vector2(0.06, -0.36), Vector2(-0.05, -0.72), Vector2(0.10, -0.78), Vector2(0.0, -1.25)]
		for i in 5: var a: Vector2 = line[i]; var b: Vector2 = line[i + 1]; var w := Vector2(0.045 - 0.007 * i, 0); var v := Vector2(0.045 - 0.007 * (i + 1), 0); for q in [a - w, b - v, a + w, a + w, b - v, b + v]: st.set_normal(Vector3.BACK); st.add_vertex(Vector3(q.x, q.y, 0))
		var paint := StandardMaterial3D.new(); paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paint.albedo_color = Color(0.92, 0.96, 1.0); paint.cull_mode = BaseMaterial3D.CULL_DISABLED; paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; _bolt.mesh = st.commit(); _bolt.material_override = paint; _bolt.visible = false; add_child(_bolt)


static func _draw(s, r: RandomNumberGenerator, _look, _p, what: String) -> void:
	if what == "SUN":
		s.egg(Vector3.ZERO, Vector3.ONE * 0.17, "lantern", Basis.IDENTITY, 18, 12)
		for i in 11: var a := i * TAU / 11.0; var way := Vector3(cos(a), sin(a), 0); s.tube(PackedVector3Array([way * 0.20, way * (0.34 if i % 2 else 0.29)]), PackedFloat32Array([0.036, 0.006]), "gold", 7)
		return
	for i in 11: var a := i * 2.4; var out := 0.055 * i; s.egg(Vector3(cos(a) * out * 0.85, 0.10 * exp(-out * 2.0) + r.randf_range(-0.03, 0.04), sin(a) * out * 0.60), Vector3(0.21, 0.155, 0.19) * lerpf(1.25, 0.70, i / 10.0), "wool", Basis.IDENTITY, 13, 9)


func _falling() -> void:
	var p := CPUParticles3D.new(); p.name = "Falling"; var snow := kind == "SNOW"; p.amount = 26 if snow else 44; p.lifetime = 2.2 if snow else 0.62; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.40, 0.03, 0.30); p.direction = Vector3.DOWN; p.spread = 14.0 if snow else 2.0
	p.gravity = Vector3(0, -0.5, 0) if snow else Vector3(0, -9.0, 0); p.initial_velocity_min = 0.35 if snow else 1.2; p.initial_velocity_max = 0.6 if snow else 1.7; p.local_coords = false; var q := QuadMesh.new(); q.size = Vector2(0.032, 0.032) if snow else Vector2(0.010, 0.105)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if not snow else BaseMaterial3D.SHADING_MODE_PER_PIXEL; m.albedo_color = Color(0.95, 0.97, 1.0) if snow else Color(0.60, 0.74, 0.86, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if snow else BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if snow else BaseMaterial3D.BILLBOARD_FIXED_Y; q.material = m; p.mesh = q; p.position.y = -0.08; add_child(p); p.reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree(): queue_free(); return
	_t += dt; left -= dt; var tall := tall_of(who); var to := who.global_position + Vector3(0, tall + UP + 0.06 * sin(_t * 1.9), 0)
	global_position = global_position.lerp(to, 1.0 - exp(-dt * 5.0)); if global_position.distance_to(to) > 14.0: global_position = to      # (you were carried off)
	if left <= 0.0:
		left = 99.0; set_physics_process(false); var f := get_node_or_null("Falling"); if f: f.emitting = false
		var t := create_tween(); t.tween_property(_body, "scale", Vector3.ONE * 0.02, 0.35); if _lamp: t.parallel().tween_property(_lamp, "light_energy", 0.0, 0.35)
		t.tween_interval(1.2); t.tween_callback(queue_free); return
	if kind == "SUN": _body.rotation.z += dt * 0.8; return
	if kind != "STORM": return
	_flash = maxf(_flash - dt, 0.0); _lamp.light_energy = 5.0 * _flash / 0.22 * (0.6 + 0.4 * sin(_t * 90.0)); _bolt.visible = _flash > 0.06; _next -= dt
	if _next <= 0.0: _next = randf_range(2.6, 4.2); _strike()


## Mostly it only shows off. Once it means it.
func _strike() -> void:
	_flash = 0.22; _bolt.rotation.y = randf() * TAU; var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("boom", global_position, -13.0, 1.7, 0.1)
	if _zapped or left > LASTS - 4.0: return
	_zapped = true; load("res://scripts/anime.gd").emote(who, "shock", 1.6); if sfx: sfx.play("ice_shatter", global_position, -14.0, 2.2)
	if who.has_method("play_sound"): who.play_sound("hey", 1.35)
	if who is CharacterBody3D and who.is_on_floor() and not who.get("frozen"): who.velocity.y = 5.5
	if who.get("squash") != null: who.squash = 0.35
	load("res://scripts/props/smoke_plume.gd").burst_at(who, who.global_position + Vector3.UP * tall_of(who), Vector3.UP, "exhale")


static func tall_of(p: Node3D) -> float: return p.body_h if p.get("body_h") != null else 1.1
