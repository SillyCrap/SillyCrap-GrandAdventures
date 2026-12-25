extends Node3D
## The Queen Bee's cave (docs/queen-cave.md): the way down from the honey cave's mouth, and at the bottom of it a hall as big as a hill, old and
## broken, with a lake of honey in it and the turtle asleep on its back in that. The Queen lives on its belly.
## The rock's sculpted: tools/land/sculpt_hive.py. Everything here is in metres from the middle of the hall's floor (HOME), heights over the honey.

const LIQUID := preload("res://scripts/liquid/liquid.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const COURT := preload("res://scripts/world/queen_court.gd")
const YARD := preload("res://scripts/world/queen_yard.gd")
const AIR := preload("res://scripts/world/queen_air.gd")
const ROCK_STREAM := preload("res://scripts/world/queen_cave_stream_owner.gd")
const AT := "res://assets/models/hive/"
const HOME := Vector3(-181.0, -58.5, -204.0)
const ROOM := AABB(Vector3(-233.0, -62.0, -252.0), Vector3(99.0, 36.5, 81.0))      # all of the hall, in the world: nothing of the old world's unseen walls stands in it (level.gd wall())
const LAYER := 2                                   # the sun leaves this one alone
const GLOOM := 1 << 13                             # and this one's only the hall: what comes down through the roof and back up off the honey, everywhere at once
const SKY := Vector3(9.0, 44.0, -15.0)             # the hole in the roof
const TURTLE := Vector3(0.0, -1.05, -4.0)
const TURTLE_SIZE := Vector3(12.6, 10.5, 12.6)
const BELLY := Vector3(-2.6, 8.1, -7.0)            # where the Queen sits
const COURT_HEIGHT := 7.6                          # stand higher than this and you're up with her (quests.gd)
const PLACE := {"green": 0.8, "wet": 0.6}
const STONE := Color(1.12, 1.04, 0.93)

var hall := Node3D.new(); var way := Node3D.new()  # the two halves of it: you only ever draw the one you might see
var turtle: Node3D
var spots: Resource
var made := {}
var rock_stream: Node3D
var _rock_artifact: Resource
var _rock_host_verified := false
var prompt: Label3D                                # "Talk to the Queen" (quests.gd shows it)
static var _deep := PackedFloat32Array(); static var _deep_at := PackedFloat32Array()


static func build(rock_artifact: Resource = null, host_verified := false) -> Node3D:
	var me = new(); me.name = "BeeCavern"; me.position = HOME; me._rock_artifact = rock_artifact; me._rock_host_verified = host_verified; me._make(); return me


func _make() -> void:
	spots = load(AT + "spots.res"); hall.name = "Hall"; way.name = "WayDown"; add_child(hall); add_child(way)
	_rock(); _lake(); _asleep(); _honey(); _bridges(); COURT.build(hall, belly); made = YARD.build(hall, way, spots, ground); _light(); _word(); AIR.build(self, made); layers(way); layers(hall, true); _dusk(); if FINE.lite: _lighter()


## For phones: only the rock throws shadows (it's what keeps the sun off you down here), and the big sculpted things go over to their plainer selves sooner.
func _lighter() -> void:
	for g in find_children("*", "GeometryInstance3D", true, false):
		if not String(g.name).begins_with("Rock"): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g in turtle.find_children("*", "MeshInstance3D", true, false) + [hall.find_child("PatchworkQuilt", true, false), hall.find_child("WaxThrone", true, false), hall.find_child("Cushion", true, false)]: g.lod_bias = 0.3


## Everything down here on the cave's own light layer; the lamps shine on that and on whoever walks past.
static func layers(node: Node, of_hall := false) -> void:
	for v in node.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D: v.light_cull_mask = LAYER | 1
		else: v.layers = LAYER | (GLOOM if of_hall else 0)


# ------------------------------------------------------------------ the rock

func _rock() -> void:
	var skin: Material = load("res://scripts/land/skin.gd").material(PLACE, "", true, {"stone": STONE})
	if _rock_artifact != null and _rock_host_verified:
		var candidate = ROCK_STREAM.new()
		if candidate.prepare(self,_rock_artifact,_rock_host_verified,skin):
			rock_stream=candidate;add_child(candidate)
			_stone=TriangleMesh.new();_stone.create_from_faces(candidate.analytic_faces())
			for block in load(AT+("rock_light_down.res" if FINE.lite else "rock_down.res")).get_meta("blocks"):
				var m:=MeshInstance3D.new();m.name="Rock";m.mesh=block;m.material_override=skin;way.add_child(m,true)
			return
		candidate.free()
	for q in [["hall", hall], ["down", way]]:
		for block in load(AT + ("rock_light_" if FINE.lite else "rock_") + q[0] + ".res").get_meta("blocks"): var m := MeshInstance3D.new(); m.name = "Rock"; m.mesh = block; m.material_override = skin; q[1].add_child(m, true)
	var body := StaticBody3D.new(); body.name = "CaveFloor"; body.add_to_group("land"); var shape := CollisionShape3D.new(); shape.shape = load(AT + "solid.res"); body.add_child(shape); add_child(body)


# ------------------------------------------------------------------ the honey

## How deep the honey is there (m), 0 where there's none. [at] is in the world.
static func deep(at: Vector3) -> float:
	if _deep.is_empty(): var r: Resource = load(AT + "spots.res"); _deep_at = r.get_meta("deep_at"); _deep = r.get_meta("deep")
	var x := int(roundf(at.x - HOME.x - _deep_at[0])); var z := int(roundf(at.z - HOME.z - _deep_at[1])); var across := int(_deep_at[3])
	return _deep[z * across + x] if x >= 0 and x < across and z >= 0 and z * across + x < _deep.size() else 0.0


func _lake() -> void:
	var m := MeshInstance3D.new(); m.name = "HoneyLake"; m.mesh = load(AT + "lake.res"); m.material_override = LIQUID.paint("honey lake"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hall.add_child(m)
	LIQUID.sea(m, func(at: Vector3) -> Array: return ["honey", HOME.y] if at.y < HOME.y + 0.4 and at.y > HOME.y - 3.0 and deep(at) > 0.12 else [])


## Down the walls, off the ledges, off the ends of the stalactites.
func _honey() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 8; var n := 0
	for q in spots.get_meta("runs"): n += 1; var run := _run_down(q[0], q[1], q[2], n); run.name = "HoneyDownTheWall%d" % n; hall.add_child(run)
	var tips := []
	for t in spots.get_meta("tips"):
		if t.w < 2.6 or r.randf() < 0.45: continue
		n += 1; var at := Vector3(t.x, t.y + 0.5, t.z); var long := r.randf_range(0.7, 2.2); hall.add_child(LIQUID.hang(at, long, 0.12 + 0.05 * long, n)); if tips.size() < 14 and deep(HOME + at) > 0.2: tips.append(at + Vector3.DOWN * long)
	hall.add_child(LIQUID.drips(tips, 0.0))


## One place where it runs down the rock: a few strands of it, that find each other and part again, hang free where the wall goes back and are gone where it's seeped away.
func _run_down(line: PackedVector3Array, out: Vector3, wide: float, seed_: int) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_ * 77; var side := out.cross(Vector3.DOWN).normalized(); var many := line.size(); var off := PackedFloat32Array(); const COLS := 8; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var first := 0
	for i in many: var best := -INF; for k in range(maxi(i - 3, 0), mini(i + 4, many)): best = maxf(best, (line[k] - line[0]).dot(out)); off.append(best + 0.10)
	for k in 3: var was := off.duplicate(); for i in many: off[i] = (was[maxi(i - 1, 0)] + 2.0 * was[i] + was[mini(i + 1, many - 1)]) * 0.25
	var high := line[0].y; var low := line[-1].y; var wet := low < 1.6; var node := Node3D.new(); var ends := []; var lump := FastNoiseLite.new(); lump.seed = seed_; lump.frequency = 0.5; var strands := 2 + int(wide * 1.3)
	var where := func(y: float, x: float, up: float) -> Vector3: var t := clampf((high - y) / maxf(high - low, 0.1), 0.0, 1.0) * (many - 1); var i := mini(int(t), many - 2); var a: Vector3 = line[i].lerp(line[i + 1], t - i); return a + out * (lerpf(off[i], off[i + 1], t - i) - (a - line[0]).dot(out) + up) + side * x + Vector3.UP * (y - a.y)
	for q in strands:
		var main := q == 0; var x0 := 0.0 if main else r.randf_range(-0.5, 0.5) * wide; var fat := (0.42 if main else r.randf_range(0.10, 0.24)) * minf(wide, 2.2) * 0.5; var top := high - (0.0 if main else r.randf_range(0.0, 0.35) * (high - low)); var foot := low if main and wet else lerpf(low, top, 0.0 if wet and r.randf() < 0.4 else r.randf_range(0.05, 0.6)); var goes_in := wet and foot < low + 0.1; if goes_in: foot = -0.10
		var long := top - foot; if long < 1.2: continue
		var rows := maxi(int(long / 0.24), 8); var bead := fat * 1.25 if not goes_in else 0.0
		for j in rows + 1:
			var s := long * j / rows; var y := top - s; var x := x0 * (1.0 - 0.45 * smoothstep(0.0, 9.0, s)) + 0.55 * wide * 0.5 * lump.get_noise_2d(s * 0.55, q * 9.0); var below := long - s
			var w := fat * (0.72 + 0.55 * absf(lump.get_noise_2d(s * 0.9 + 70.0, q * 5.0)) + 0.55 * exp(-s / 0.5)) * minf(1.0, s / 0.10 + 0.35); if bead > 0.0: w = maxf(w * smoothstep(0.0, bead * 1.6, below), bead * sqrt(maxf(1.0 - pow((below - bead) / bead, 2.0), 0.0)) if below < bead * 2.0 else 0.0)
			else: w *= 1.0 + 1.6 * exp(-below / 0.22)
			for i in COLS + 1:
				var k := 2.0 * i / COLS - 1.0; var round_ := pow(maxf(1.0 - k * k, 0.0), 0.5); var deep_ := minf(w, 0.42) * 0.62 * round_
				st.set_uv(Vector2(k * w, s)); st.set_uv2(Vector2(clampf(s / long, 0.0, 1.0), absf(k))); st.set_color(Color(1, 1, 1, clampf(deep_ / 0.09, 0.05, 1.0))); st.set_normal(out); st.set_tangent(Plane(side, 1.0)); st.add_vertex(where.call(y, x + k * w, deep_ * 1.25 + 0.02 + (0.5 * exp(-below / 0.35) if goes_in else 0.0)))
		for j in rows: for i in COLS: var k := first + j * (COLS + 1) + i; for t in [k, k + COLS + 1, k + 1, k + 1, k + COLS + 1, k + COLS + 2]: st.add_index(t)
		first += (rows + 1) * (COLS + 1); if goes_in and main: ends.append(where.call(0.0, x0, 0.9) * Vector3(1, 0, 1))
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = LIQUID.running(1.6, 0.012); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m)
	if not ends.is_empty(): LIQUID.feet(node, ends)
	return node


# ------------------------------------------------------------------ the turtle

func _asleep() -> void:
	turtle = load("res://assets/models/props/turtle_rigged.glb").instantiate(); turtle.name = "SleepingTurtle"; turtle.scale = TURTLE_SIZE; turtle.position = TURTLE; turtle.rotation.y = PI * 0.25
	for m: MeshInstance3D in turtle.find_children("*", "MeshInstance3D", true, false): var skin := m.get_active_material(0); m.mesh = load(AT + "turtle.res"); m.set_surface_override_material(0, null); m.mesh.surface_set_material(0, skin)      # (the same turtle, on the same bones, nine times as fine)
	var hide_ := preload("res://scripts/bee_colossus_turtle.gd"); hide_.close_to = true; hide_.apply_to(turtle); hide_.close_to = false; hall.add_child(turtle)
	var body := StaticBody3D.new(); body.name = "TurtleStandingSurface"; var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.set_faces(_shell()); solid.backface_collision = true; shape.shape = solid; body.add_child(shape); hall.add_child(body)


static var _top: TriangleMesh; static var _stone: TriangleMesh; static var _faces := PackedVector3Array()
static func _shell() -> PackedVector3Array:
	if _faces.is_empty():
		_faces = load(AT + "court_solid.res").get_faces()                                   # (the quilt, and what of him isn't under it; in the cave's metres)
	return _faces


## How high the turtle's belly is there, and the rock (the first floor under [from]). In the cave's metres.
static func belly(x: float, z: float) -> float:
	if _top == null: _top = TriangleMesh.new(); _top.create_from_faces(_shell())
	var hit := _top.intersect_ray(Vector3(x, 20.0, z), Vector3.DOWN); return hit.position.y if not hit.is_empty() else -50.0


static func ground(x: float, z: float, from := 14.0) -> float:
	if _stone == null: _stone = TriangleMesh.new(); _stone.create_from_faces(load(AT + "solid.res").get_faces())
	var hit := _stone.intersect_ray(Vector3(x, from, z), Vector3.DOWN); return hit.position.y if not hit.is_empty() else -50.0


static func roof(x: float, z: float) -> float:
	if _stone == null: ground(x, z)
	var hit := _stone.intersect_ray(Vector3(x, 11.0, z), Vector3.UP); return hit.position.y if not hit.is_empty() else 26.0


func _bridges() -> void:
	for q in [["BridgeToTheQueen", Vector3(1.2, 9.12, 18.2), Vector3(1.2, 7.88, -1.45), 0.6], ["BridgeToTheOldHive", Vector3(-5.15, 8.05, -10.75), Vector3(-8.55, 8.36, -24.4), 0.6]]:
		var b := RopeBridge.new().build(q[1], q[2], q[3], true, false); b.name = q[0]; hall.add_child(b)


## Where she lives: over the cushion on her seat. (In the cave's metres.)
static func nest() -> Vector3: return Transform3D(Basis(Vector3.UP, COURT.FACES), Vector3(COURT.SEAT.x, belly(COURT.SEAT.x, COURT.SEAT.y), COURT.SEAT.y)) * Vector3(0, 1.16, 0.30)


func _word() -> void:
	prompt = Label3D.new(); prompt.name = "QueenConversationPrompt"; prompt.position = nest() + Vector3(0, 1.9, 0); prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED; prompt.font_size = 59; prompt.outline_size = 15; prompt.pixel_size = 0.006
	prompt.modulate = Color(1.0, 0.88, 0.63); prompt.text = "Talk to the Queen"; prompt.hide(); hall.add_child(prompt)


## The air, for one player's own view (pet_camera.gd): on a PC there's a little honey smoke in it, for the light to catch.
static func air_for(env: Environment, at: Vector3, inside: float) -> void:
	if RenderingServer.get_current_rendering_method() != &"forward_plus": return
	var rel := at - HOME; var here := inside > 0.42 and rel.y > -3.0 and rel.y < 30.0 and Vector2(rel.x, rel.z).length() < 52.0
	if env.volumetric_fog_enabled == here: return
	env.volumetric_fog_enabled = here
	if here: env.volumetric_fog_density = 0.0045; env.volumetric_fog_albedo = Color(1.0, 0.86, 0.62); env.volumetric_fog_emission = Color(0.0, 0.0, 0.0); env.volumetric_fog_length = 80.0; env.volumetric_fog_detail_spread = 1.75; env.volumetric_fog_anisotropy = 0.36; env.volumetric_fog_ambient_inject = 0.0; env.volumetric_fog_sky_affect = 0.0


# ------------------------------------------------------------------ light

func _light() -> void:
	var day := SpotLight3D.new(); day.name = "Daylight"; day.light_color = Color(1.0, 0.93, 0.78); day.light_energy = 9.0; day.spot_range = 62.0; day.spot_angle = 19.0; day.spot_attenuation = 0.35; day.spot_angle_attenuation = 0.7; day.shadow_enabled = not FINE.lite; hall.add_child(day)
	day.look_at_from_position(SKY + Vector3(2.0, 2.0, -1.5), BELLY + Vector3(1.0, 0, 0))
	for i in [1, 3, 5]:
		var p: Vector3 = spots.get_meta("ways").down[i + 1]; var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.60, 0.27); o.light_energy = 1.6; o.omni_range = 11.0; o.position = p + Vector3(1.5, 3.0, 0); way.add_child(o)


## The light that's everywhere in the hall: hardly any. It's a cave: what you see by is the hole in the roof, the fires and the lanterns. (This is only so the dark's got shapes in it; no shadows, so it costs next to nothing.)
func _dusk() -> void:
	for q in [["FromTheRoof", Vector3(-0.35, -1.0, 0.45), Color(0.66, 0.78, 1.0), 0.16], ["OffTheHoney", Vector3(0.25, 1.0, -0.35), Color(1.0, 0.70, 0.38), 0.05]]:
		var d := DirectionalLight3D.new(); d.name = q[0]; d.light_color = q[2]; d.light_energy = q[3]; d.shadow_enabled = false; d.light_cull_mask = GLOOM; d.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; d.light_specular = 0.2; hall.add_child(d); d.look_at_from_position(Vector3.ZERO, q[1], Vector3.RIGHT)
