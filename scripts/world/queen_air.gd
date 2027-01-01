extends Node3D
## What moves in the Queen's cave: the daylight through the roof and the dust in it, the workers, the smoke, and the turtle, who's had some.
## It also puts the hall away while nobody could see it.

const FINE := preload("res://scripts/visual/how_fine.gd")
const SMOKE := preload("res://scripts/props/smoke_plume.gd")
const SNEEZE := preload("res://scripts/world/bog_sneeze.gd")
const STOPS := [Vector3(-30.5, 3.0, -4.5), Vector3(-3.0, 15.2, -8.0), Vector3(36.0, 11.6, -3.0), Vector3(-37.6, 4.6, 8.6), Vector3(8.0, 30.0, -14.0), Vector3(-13.0, 12.5, -31.0), Vector3(5.0, 17.5, 18.0), Vector3(20.0, 5.0, -24.0)]
const SOUNDS := [["honey_pour_loop", Vector3(-39.0, 3.0, -8.0), -8.0, 5.0, 40.0], ["honey_pour_loop", Vector3(24.0, 2.0, -28.0), -9.0, 5.0, 40.0], ["swamp_bed_loop", Vector3(0.0, 4.0, 0.0), -22.0, 14.0, 70.0]]
const SNORE := 8.4                                  # how long he takes over one breath (s)

var hall: Node3D; var way: Node3D
var _made := {}; var _t := 2.0; var _look := 0.0; var _nose: Node3D; var _tip: Node3D; var _ember: MeshInstance3D


static func build(cave: Node3D, made: Dictionary) -> Node3D:
	var me = new(); me.name = "Air"; me.hall = cave.hall; me.way = cave.way; cave.hall.add_child(me); me._make(cave, made); return me


func _make(cave: Node3D, made: Dictionary) -> void:
	_made = made
	var sky: Vector3 = cave.SKY; var lands: Vector3 = cave.BELLY + Vector3(1.0, 0, 0); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const N := 40; const M := 10
	var along := lands - sky; var x := along.cross(Vector3.FORWARD).normalized(); var z := x.cross(along).normalized()
	for j in M + 1: for i in N + 1: var a := TAU * i / N; var t := float(j) / M; var o := (x * cos(a) + z * sin(a)) * lerpf(3.3, 6.4, t); st.set_uv(Vector2(float(i) / N, t)); st.set_normal(o.normalized()); st.add_vertex(along * t * 1.06 + o)
	for j in M: for i in N: var k := j * (N + 1) + i; for q in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]: st.add_index(q)
	var beam := MeshInstance3D.new(); beam.name = "DaylightBeam"; beam.mesh = st.commit(); beam.position = sky; var light := ShaderMaterial.new(); light.shader = load("res://shaders/hive_beam.gdshader"); light.set_shader_parameter("billow", load("res://assets/textures/weather/smoke_billow.png")); beam.material_override = light; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(beam)
	var r := RandomNumberGenerator.new(); r.seed = 12; var many := 90 if FINE.lite else 420; var quad := QuadMesh.new(); quad.size = Vector2.ONE
	_many("Dust", quad, "res://shaders/hive_mote.gdshader", many, func(i: int) -> Vector3:
		if i % 3 == 0: return Vector3(r.randf_range(-36, 34), r.randf_range(2, 17), r.randf_range(-34, 22))
		var t := r.randf(); var a := r.randf() * TAU; return sky + along * t + (x * cos(a) + z * sin(a)) * lerpf(3.0, 5.6, t) * sqrt(r.randf()), r)
	var bees := _many("Workers", SNEEZE._bee(), "res://shaders/hive_bee.gdshader", 14 if FINE.lite else 46, func(_i: int) -> Vector3: return Vector3.ZERO, r); bees.material_override.set_shader_parameter("stops", PackedVector3Array(STOPS)); bees.material_override.set_shader_parameter("many", STOPS.size())
	# smoke: her two bowls, the kiln
	var court: Node3D = cave.hall.get_node_or_null("QueenBeeCourtDetail"); var its: Dictionary = court.get_meta("sockets", {}) if court else {}
	for k in its: if str(k).begins_with("smoke"): add_child(SMOKE.new().build(court.transform * _at(its[k]), "queen's bowl"))
	var kiln: Node3D = made.get("kiln"); if kiln: add_child(SMOKE.new().build(kiln.transform * _at(kiln.get_meta("sockets").smoke), "chimney"))
	_smoker(cave.turtle)
	for s in SOUNDS: _hum(s)


static func _at(place: Variant) -> Vector3: return place.origin if place is Transform3D else place


func _many(title: String, mesh: Mesh, shader: String, many: int, at: Callable, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = many
	for i in many: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at.call(i))); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(r.randf() * 0.999, r.randf() * 0.999, r.randf(), r.randf()))
	var m := MultiMeshInstance3D.new(); m.name = title; m.multimesh = mm; m.custom_aabb = AABB(Vector3(-48, -1, -46), Vector3(96, 48, 74)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var paint := ShaderMaterial.new(); paint.shader = load(shader); m.material_override = paint; add_child(m); return m


## He's been given the big one. It hangs out of the corner of his mouth, and glows when he breathes in.
func _smoker(turtle: Node3D) -> void:
	var rigs := turtle.find_children("*", "Skeleton3D", true, false); if rigs.is_empty(): return
	var rig: Skeleton3D = rigs[0]; var jaw := rig.find_bone("Head"); if jaw < 0: return
	var on := BoneAttachment3D.new(); on.name = "HisLips"; on.bone_name = "Head"; rig.add_child(on)
	var roll: Node3D = load("res://scripts/buildings/building_maker.gd").own("the big one", {"style": "frog", "seed": 3, "snow": 0.0}, func(s, _r, _look, _p): load("res://scripts/world/queen_yard.gd")._big_one(s, 2.2); s.socket("tip", Vector3(1.14, 0.46, 0)), 90.0); roll.name = "TheBigOne"; add_child(roll); roll.transform = HIS
	_ember = MeshInstance3D.new(); _ember.name = "Ember"; var ball := SphereMesh.new(); ball.radius = 0.17; ball.height = 0.14; ball.radial_segments = 14; ball.rings = 6; _ember.mesh = ball; var hot := StandardMaterial3D.new(); hot.albedo_color = Color("3a1408"); hot.emission_enabled = true; hot.emission = Color("ff5a14"); _ember.material_override = hot
	_ember.position = Vector3(1.10, 0.46, 0); _ember.rotation.z = PI * 0.5; roll.add_child(_ember); _tip = SMOKE.new().build(HIS * Vector3(1.2, 0.5, 0), "campfire"); add_child(_tip); _nose = SMOKE.new().build(NOSE, "nostril"); _nose.scale = Vector3.ONE; add_child(_nose)
const HIS := Transform3D(Basis(Vector3.UP, -0.95) * Basis(Vector3.BACK, -0.14), Vector3(10.15, 1.62, 6.95))      # (the end he hasn't got in his mouth is +x)
const NOSE := Vector3(10.2, 2.7, 6.4)


func _hum(s: Array) -> void:
	var p := AudioStreamPlayer3D.new(); var clip: AudioStreamOggVorbis = load("res://assets/audio/bog/%s.ogg" % s[0]); clip.loop = true; p.stream = clip; p.bus = &"Ambience"; p.position = s[1]; p.volume_db = s[2]; p.unit_size = s[3]; p.max_distance = s[4]; add_child(p)
	p.ready.connect(func(): p.play(randf() * clip.get_length()))


func _process(dt: float) -> void:
	_look -= dt; if _look <= 0.0: _look = 0.25; _watch()
	if not hall.visible: return
	var was := fposmod(_t, SNORE); _t += dt; var now := fposmod(_t, SNORE); var in_ := smoothstep(0.0, 1.0, now) * (1.0 - smoothstep(2.6, 3.4, now))
	if _ember: _ember.material_override.emission_energy_multiplier = 0.7 + 4.2 * in_
	if _nose and was < 3.9 and now >= 3.9: _nose.surge(4.0); _snore("ralph_wheeze_01", 0.40, -3.0)
	if was > now: _snore("frog_croak_03", 0.34, -5.0)


func _snore(what: String, pitch: float, db: float) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx == null: return
	sfx.play_stream(load("res://assets/audio/bog/%s.ogg" % what), to_global(NOSE), db, pitch, "Ambience", 62.0, 9.0)


## The hall's only drawn while one of the players could see it, and so's the way down.
func _watch() -> void:
	var cams := get_tree().get_nodes_in_group("player_cam"); if cams.is_empty() or get_node_or_null("/root/Main") == null: return
	var story = get_node("/root/Main").get("story"); var safe: bool = story != null and story.beaten      # (once the bear's been fed, she fills her shelves again)
	if _made.has("restocked") and _made.restocked.visible != safe: _made.restocked.visible = safe; _made.raided.visible = not safe
	var mid: Vector3 = hall.global_position; var near := false; var on_way := false
	for c: Node3D in cams:
		var p := c.global_position - mid
		# The authored roof opening reaches y=44 above the honey. A flying
		# hero or the camera itself can rise through its shaft; hiding
		# the entire hall at y=38 removes visible court and rock below.
		# Keep the conservative reveal confined to the shaft, not all
		# of the outdoor ground above the cavern.
		var sky: Vector3 = hall.get_parent().SKY
		# sculpt_hive.py's chimney leans east by .25 m per metre
		# above the hall and widens toward the opening.
		var shaft_center := Vector2(sky.x + .25 * (p.y - 30.0), sky.z)
		var shaft_radius := 6.5 + .10 * maxf(0.0, p.y - sky.y)
		var shaft := p.y >= 38.0 and p.y < sky.y + 6.0 and Vector2(p.x, p.z).distance_squared_to(shaft_center) < shaft_radius * shaft_radius
		if absf(p.x) < 62.0 and p.y > -12.0 and p.y < 38.0 and p.z > -62.0:
			near = near or p.z < 67.0; on_way = on_way or p.z < 100.0
		near = near or shaft
	if hall.visible != near: hall.visible = near
	if way.visible != on_way: way.visible = on_way
