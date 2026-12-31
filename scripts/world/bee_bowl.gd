extends RefCounted
## The ring of old peaks Bee-lantis stands in (tools/land/sculpt_bowl.py): springs of honey in its cliffs, and the first queen, carved out of the back wall.
## It's part of the high mountain, and always there: rock() from mountain_rock.gd. From outside it's one more crown of cold rock with cloud lying in it (hollow_cloud.gd);
## whoever's come in by the gate sees the same cliffs warm, with the honey and the queen: inside(), from bee_latis_arrival.gd.
const AT := "res://assets/models/bee_bowl/"
const HOW := preload("res://scripts/visual/how_fine.gd")
const PATH := preload("res://scripts/bee_latis_path.gd")
const VIEW := preload("res://scripts/bee_latis_view_access.gd")
const QUEEN := Transform3D(Basis(Vector3.UP, 0.2234), Vector3(-27.7, 0, -132.0))          # sculpt_bowl.py QUEEN, QUEEN_TURN
const WARM := Color(1.62, 1.44, 1.14)                                                     # the stone she's of


## Where the city is in the world: everything here's in its metres.
static func there() -> Transform3D: return Transform3D(Basis(Vector3.UP, PATH.YAW), PATH.ORIGIN) * Transform3D(Basis.IDENTITY, PATH.point(PATH.CREST + 4.0))


static func rock(skin: Material) -> Node3D:
	var all := Node3D.new(); all.name = "BeeBowl"; all.transform = there(); var body := StaticBody3D.new(); body.name = "Ring"; body.add_to_group("land"); all.add_child(body)
	for q in _blocks("ring"): _show(body, q[0], skin, VIEW.OUTSIDE if q[1] else 1)
	for q in [["ring_solid", Transform3D.IDENTITY], ["queen_solid", QUEEN]]: var s := CollisionShape3D.new(); s.shape = load(AT + q[0] + ".res"); s.transform = q[1]; body.add_child(s)
	return all


## The same cliffs as they are for those inside. It never snows in there.
static func inside() -> Node3D:
	var all := Node3D.new(); all.name = "InsideTheBowl"; var it: Resource = load("res://assets/land/high_mountain.res"); var warm := (it.land().skin() as ShaderMaterial).duplicate() as ShaderMaterial; warm.set_shader_parameter("snowy", 0.0); warm.set_shader_parameter("lush", 0.8); warm.set_shader_parameter("stone", Color(1.06, 1.0, 0.90))
	for q in _blocks("ring"): if q[1]: _show(all, q[0], warm, VIEW.CLIFFS)
	var hers := warm.duplicate() as ShaderMaterial; hers.set_shader_parameter("stone", WARM); var queen := Node3D.new(); queen.name = "FirstQueen"; queen.transform = QUEEN; all.add_child(queen)
	for q in _blocks("queen"): _show(queen, q[0], hers, VIEW.CLIFFS)
	for name in ["crown", "jar"]: _show(queen, load(AT + name + ".res"), gilt(), VIEW.CLIFFS)
	light(all); return all


static func _blocks(name: String) -> Array: return load(AT + name + ("_light" if HOW.lite else "") + ".res").get_meta("blocks")


static func _show(to: Node3D, m: Mesh, paint: Material, layer: int) -> void: var it := MeshInstance3D.new(); it.mesh = m; it.material_override = paint; it.layers = layer; it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if layer == VIEW.CLIFFS else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; to.add_child(it)


## The trees up there, into what's strewn about on the high mountain ([it], a baked_land.gd), before it's put up: snowy pines outside, and inside, where it's always warm, blossom.
# Spatial bins are 6.5m, the largest exclusion radius. Any point satisfying
# the original strict 3D distance test is in the same or an adjacent bin.
# Preserve the original spot order, accepted-point count, RNG sequence,
# exact distance test and batch order; do not approximate or thin scenery.
static func _near_stood(p:Vector3,apart:float,bins:Dictionary,cell:Vector3i)->bool:
	var squared:=apart*apart
	for z in range(-1,2):
		for y in range(-1,2):
			for x in range(-1,2):
				var key:=cell+Vector3i(x,y,z)
				if not bins.has(key):continue
				for q:Vector3 in bins[key]:
					if q.distance_squared_to(p)<squared:return true
	return false

static func trees(it: Resource) -> void:
	var spots: PackedFloat32Array = load(AT + "spots.res").get_meta("spots"); var here := there(); var r := RandomNumberGenerator.new(); r.seed = 12; var heaps := {}; var stood := {}; var stood_count := 0
	for k in range(0, spots.size(), 5):
		var p := Vector3(spots[k], spots[k + 1], spots[k + 2]); var inner := spots[k + 3] > 0.5; var kind: String = (["blossom", "blossom", "leaning pine", "bush"][r.randi() % 4] if inner else ["pine", "pine", "tall pine", "leaning pine"][r.randi() % 4]); var apart := 6.5 if inner else 4.2
		var bin:=Vector3i(floori(p.x/6.5),floori(p.y/6.5),floori(p.z/6.5))
		if _near_stood(p,apart,stood,bin) or absf(p.x) < 8.0 and p.z > -12.0 and p.y < 16.0 or Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(56, -112), Vector2(100, -98)).distance_to(Vector2(p.x, p.z)) < 24.0: continue      # (nor in the way in, or where the dolphins land)
		if not stood.has(bin):stood[bin]=[]
		stood[bin].append(p); stood_count+=1; if HOW.lite and stood_count % 5 > 1: continue                              # (two in five of them on a phone)
		var w := here * p; var s := r.randf_range(0.55, 1.0) * (0.85 if inner else 1.0); var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s); var snow := 0.0 if inner else 0.85; w.y -= 0.35 * s; var cell := [kind, floori(w.x / 40.0), floori(w.z / 40.0)]
		if not heaps.has(cell): heaps[cell] = [r.randi() % 3, PackedFloat32Array(), []]
		heaps[cell][1].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, w.x, b.x.y, b.y.y, b.z.y, w.y, b.x.z, b.y.z, b.z.z, w.z, 1.0, 1.0, 1.0, 1.0, r.randf(), snow, 0.15 if inner else 0.4, 0.5])); heaps[cell][2].append([Transform3D(b, w), snow])
	for cell in heaps: var all: Array = it.strewn.get(cell[0], []); all.append(heaps[cell]); it.strewn[cell[0]] = all


## Old gold.
static var _gold: StandardMaterial3D
static func gilt() -> StandardMaterial3D:
	if _gold == null: _gold = StandardMaterial3D.new(); _gold.albedo_color = Color(0.93, 0.66, 0.24); _gold.metallic = 0.35; _gold.roughness = 0.36; _gold.emission_enabled = true; _gold.emission = Color(0.30, 0.16, 0.03); _gold.rim_enabled = true; _gold.rim = 0.25
	return _gold


# ------------------------------------------------------------------ the honey: only there for whoever's in the city (bee_latis_arrival.gd puts it up)

static func honey() -> Node3D:
	var all := Node3D.new(); all.name = "CliffHoney"; var more: Resource = load(AT + "spots.res"); var q: PackedFloat32Array = more.get_meta("springs"); var lines: Array = more.get_meta("lines")
	for k in lines.size():
		var lip := Vector3(q[k * 6], q[k * 6 + 1], q[k * 6 + 2]); var a := deg_to_rad(q[k * 6 + 3]); var out := -Vector3(cos(a), 0, sin(a)); var wide: float = q[k * 6 + 4]
		var way: PackedVector3Array = [lip - out * 5.0 + Vector3.UP * 0.55, lip - out * 2.0 + Vector3.UP * 0.5, lip + out * 0.2 + Vector3.UP * 0.42, lip + out * 1.1 + Vector3.UP * 0.05]; way.append_array(lines[k]); all.add_child(flow(way, out, wide, k + 1))
		for s in (2 if HOW.lite else 4):                                     # strings of it that have come away from the side
			var r := RandomNumberGenerator.new(); r.seed = k * 10 + s; var off := (0.52 + r.randf() * 0.16) * wide * (1.0 if s % 2 else -1.0); var thin: PackedVector3Array = []; var side := Vector3.UP.cross(out)
			for i in range(2, way.size()): thin.append(way[i] + side * off * (0.86 + 0.14 * minf(i / 9.0, 1.0)) + out * 0.25)
			if thin.size() > 5: all.add_child(flow(thin.slice(0, thin.size() - r.randi() % (thin.size() / 2)), out, 0.28 + 0.05 * wide * r.randf(), 100 + k * 10 + s))
	var hers := Node3D.new(); hers.name = "OutOfHerJar"; hers.transform = QUEEN; all.add_child(hers)                 # it wells up in the jar she's holding, over its lip, down over her lap and off the edge
	hers.add_child(flow([Vector3(0, 5.8, 12.6), Vector3(0, 6.6, 15.6), Vector3(0, 7.2, 17.9), Vector3(0, 6.6, 19.0), Vector3(0, 3.0, 19.7), Vector3(0, -2.0, 20.6), Vector3(0, -7.0, 20.3), Vector3(0, -12.0, 20.4), Vector3(0, -16.4, 21.4), Vector3(0, -17.9, 23.6), Vector3(0, -18.0, 27.4), Vector3(0, -19.0, 29.6), Vector3(0, -23.0, 30.6), Vector3(0, -38.0, 31.2)], Vector3(0, 0, 1), 5.0, 77))
	return all


## The sun you see in the gap falls on the cliffs across from it; and she who sits there has the glow of her honey on her face.
static func light(to: Node3D) -> void:
	var sun := DirectionalLight3D.new(); sun.name = "BowlSun"; sun.light_color = Color(1.0, 0.80, 0.50); sun.light_energy = 1.5; sun.set_meta(&"day", 1.5); sun.light_specular = 0.1; sun.light_cull_mask = VIEW.CLIFFS; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; sun.look_at_from_position(Vector3(-0.80, 0.42, 0.10), Vector3.ZERO); to.add_child(sun)
	var up := DirectionalLight3D.new(); up.name = "OffTheClouds"; up.light_color = Color(1.0, 0.86, 0.66); up.light_energy = 0.55; up.set_meta(&"day", 0.55); up.light_specular = 0.0; up.light_cull_mask = VIEW.CLIFFS; up.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; up.look_at_from_position(Vector3(0.12, -0.30, -0.94), Vector3.ZERO); to.add_child(up)
	for q in [[Vector3(0, 9.0, 30.0), 9.0, 62.0], [Vector3(0, -14.0, 34.0), 5.0, 46.0]]:
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.70, 0.32); l.light_energy = q[1]; l.omni_range = q[2]; l.omni_attenuation = 0.8; l.light_specular = 0.2; l.light_cull_mask = VIEW.CLIFFS; l.position = QUEEN * q[0]; to.add_child(l)


## Honey along [way], [wide] metres of it, lying on what's behind it ([out]: away from that; nothing, and it's a stream that goes where the way goes). It goes slowly where it's flat and faster where it's steep.
static func flow(way: PackedVector3Array, out: Vector3, wide: float, seed_: int, fine := 1.0) -> MeshInstance3D:
	var c := Curve3D.new(); c.bake_interval = 0.5
	for i in way.size(): var slope := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) / 6.0; c.add_point(way[i], -slope, slope)
	var long := c.get_baked_length(); var rows := maxi(int(long * fine / (1.5 if HOW.lite else 0.75)), 8); var cols := 8 if HOW.lite else 14; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var side := Vector3.UP.cross(out).normalized(); var t := 0.0; var lump := FastNoiseLite.new(); lump.seed = seed_; lump.frequency = 0.05
	for j in rows + 1:
		var s := long * j / rows; var p := c.sample_baked(s, true); var along := (c.sample_baked(minf(s + 0.4, long), true) - c.sample_baked(maxf(s - 0.4, 0.0), true)).normalized(); var steep := clampf(-along.y, 0.0, 1.0); t += long / rows / lerpf(1.6, 8.0, steep * steep)
		if out == Vector3.ZERO: var flat := Vector3(along.x, 0, along.z); side = side.lerp(Vector3.UP.cross(flat.normalized()), 0.35 if j else 1.0).normalized() if flat.length() > 0.12 else side      # (it goes round corners)
		var up := side.cross(along).normalized(); if up.dot((side.cross(Vector3.UP) if out == Vector3.ZERO else out) + Vector3.UP * 0.5) < 0.0: up = -up
		var u := s / long; var half := wide * 0.5 * (1.0 + 0.34 * lump.get_noise_1d(s * 2.2)) * lerpf(1.0, 0.80, smoothstep(0.05, 0.45, u)) * (1.0 + 0.55 * smoothstep(0.82, 1.0, u)); var fat := wide * 0.16 + 0.10; var round_ := 1.0
		if out == Vector3.ZERO: round_ = smoothstep(0.25, 0.75, steep); fat = lerpf(0.07, fat, round_); half = lerpf(wide * 0.5, half, round_)                 # (where it lies in a channel it's level from side to side)
		for i in cols + 1:
			var x := 2.0 * i / cols - 1.0; var body := sqrt(maxf(1.0 - x * x, 0.0)); st.set_normal((up * (0.25 + body) + side * x * lerpf(0.10, 1.0, round_)).normalized()); st.set_tangent(Plane(side, 1.0)); st.set_uv(Vector2(x * half, t)); st.set_uv2(Vector2(x, u)); st.add_vertex(p + side * x * half + up * (fat * body - 0.06))
	for j in rows: for i in cols: var q := j * (cols + 1) + i; for v in [q, q + cols + 1, q + 1, q + 1, q + cols + 1, q + cols + 2]: st.add_index(v)
	var m := MeshInstance3D.new(); m.name = "Honey"; m.mesh = st.commit(); m.material_override = _honey(wide); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.0; return m


static var _paints := {}
static func _honey(wide: float) -> ShaderMaterial:
	var key := snappedf(wide, 0.5)
	if not _paints.has(key): var m := ShaderMaterial.new(); m.shader = load("res://shaders/honey_fall.gdshader"); m.set_shader_parameter("billow", load("res://assets/textures/weather/smoke_billow.png")); m.set_shader_parameter("fat", key); _paints[key] = m
	return _paints[key]
