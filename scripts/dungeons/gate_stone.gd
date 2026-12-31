extends RefCounted
## The hidden gates' stone (shaders/dungeons/gate_stone.gdshader). The picture baked for the gate is one sheet for a hundred thousand little faces, most of them a few dots wide:
## smeared from close up, and 60 MB of it on a phone. This is the same stone as the mountain's, put on from outside.
##   load("res://scripts/dungeons/gate_stone.gd").dress(gate)        every gate mesh under it
## The gate's own pull (portal_pull.gd) finds it by its group and tells it where the hole is, how cold it is there and when it strikes.
const FINE := preload("res://scripts/visual/how_fine.gd")
const GROUP := "hidden_gate_stone"
const BAKED := "HiddenPaifang_BakedStoneSnow"


static func dress(root: Node) -> int:
	var many := 0
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.mesh.get_surface_count() == 0: continue
		var was := m.mesh.surface_get_material(0)
		if m.is_in_group(GROUP) or not (was != null and was.resource_name == BAKED or m.mesh.has_meta(GROUP)): continue
		m.material_override = stone(); m.add_to_group(GROUP); many += 1
		if was != null and m.mesh is ArrayMesh: m.mesh.set_meta(GROUP, true); m.mesh.surface_set_material(0, null)      # (and the big sheet can go)
	return many


## (whole = it isn't laid of blocks each a bit another colour: its corners' UVs mean something else)
static func stone(whole := false) -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/dungeons/gate_stone.gdshader")
	for n in ["ground", "close", "close_n"]: s.set_shader_parameter(n, load("res://assets/textures/land/%s.webp" % n))
	s.set_shader_parameter("lite", 1.0 if FINE.lite else 0.0); s.set_shader_parameter("mouth", Vector3(0, -1000, 0)); s.set_shader_parameter("whole", 1.0 if whole else 0.0); return s


## Steps and pads: what's seen is rough blocks laid in rows, with worn tops. Hung in the middle of [body], a box as big as [size]; the box is what's stood on.
static func steps(body: Node3D, size: Vector3) -> void:
	var rocks = load("res://scripts/land/rocks.gd"); var rows := maxi(1, roundi(size.z / 0.80)); var paint := stone(true)
	var seen := Node3D.new(); seen.name = "Blocks"; body.add_child(seen)
	for i in rows:
		var row: MultiMeshInstance3D = rocks.one(rocks.step(31 + i * 7 + int(size.z * 100.0), size.x, FINE.lite), {"rock": 1.0}, Vector4(0.35, 0.0, 0.1, 0.12), Color.WHITE)
		row.material_override = paint; row.add_to_group(GROUP); seen.add_child(row); row.position = Vector3(0.0, size.y * 0.5 + 0.005, size.z * ((i + 0.5) / rows - 0.5)); row.scale = Vector3(1.02, size.y / 0.56, size.z / rows / 0.90)


## The outcrop a gate stands in (tools/land/sculpt_gate_rock.py): the same stone and snow as the mountain round it. [place]: whose.
static func outcrop(gate: Node3D, which: String, place: Dictionary) -> StaticBody3D:
	const AT := "res://assets/models/dungeons/gate_rock/"
	var paint: ShaderMaterial = load("res://scripts/land/skin.gd").material(place, "", false, {"climate": true}); load("res://scripts/land/tread.gd").tell(paint)
	var body := StaticBody3D.new(); body.name = "Outcrop"; body.collision_layer = 1; gate.add_child(body); var solid := CollisionShape3D.new(); solid.shape = load(AT + which + "_solid.res"); body.add_child(solid)
	for light: bool in ([true] if FINE.lite else [false, true]):
		for q in load(AT + which + ("_light.res" if light else ".res")).get_meta("blocks"):
			var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = paint; body.add_child(m)
			if FINE.lite: continue
			if light: m.visibility_range_begin = 60.0
			else: m.visibility_range_end = 60.0
	return body

## Exact raw compact gate for recesses: their authentic lower-course collision
## relies on GLTFDocument's original arrays, not compressed editor meshes.
static func native_compact_gate(source_path: String) -> Node3D:
	const GEOMETRY := "res://assets/models/dungeons/hidden_paifang/compact_paifang_geometry.json"
	if FileAccess.file_exists(GEOMETRY):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_buffer(FileAccess.get_file_as_bytes(GEOMETRY), GEOMETRY.get_base_dir()+"/", state) == OK:
			var built := doc.generate_scene(state) as Node3D
			if built != null: return built
	var original := GLTFDocument.new()
	var original_state := GLTFState.new()
	if original.append_from_file(source_path, original_state) != OK: return null
	return original.generate_scene(original_state) as Node3D
