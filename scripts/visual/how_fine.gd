extends RefCounted
## How finely the world made by the tools (land, buildings, roads) is drawn: everything on a PC, less on phones and handhelds.
## What's there, what's solid and what happens are the same either way; only how it's drawn changes. To see what a place costs either way,
## and what it looks like: tools/how_heavy.gd, with lite=1.
##
## The sun's shadows are most of the bill: everything that casts one is drawn again for each. So on a phone the plain shape casts it (shade() below).

static var lite := OS.has_feature("mobile") or deck_native_profile() or OS.get_environment("LIGHT_WORLD") == "1"      # (LIGHT_WORLD=1 to try it, or run a test with it, on a PC)


## How far off the detailed one gives way to the plain one, and how far the small stuff goes on. [m] is what a PC gets.
static func swap(m: float, least := 0.0) -> float: return maxf(m * 0.4, least) if lite else m
static func reach(m: float) -> float: return m * 0.75 if lite else m
static func cuts(n: int) -> int: return maxi(roundi(n * 0.7), 3) if lite else n      # (how many faces across one side of a stone, close to)
static func thick() -> float: return 0.6 if lite else 1.0


## Every sibling LOD must measure its visibility distance from one common
## conservative local AABB. Godot measures to the AABB *center*, not the
## shared node origin. Different mesh bounds otherwise make a hole (or
## double draw) between an equal near-end/far-begin distance.
static func align_lod_bounds(parts: Array, shared := AABB()) -> void:
	if parts.size() < 2 and not shared.has_surface(): return
	if not shared.has_surface():
		var first := true
		for node in parts:
			if not is_instance_valid(node) or not node is MeshInstance3D or node.mesh == null: return
			var box: AABB = node.mesh.get_aabb()
			shared = box if first else shared.merge(box)
			first = false
	if not shared.has_surface() or not shared.position.is_finite() or not shared.size.is_finite(): return
	if not shared.has_volume(): shared = shared.grow(0.001) # flat terrain/rail mesh
	for node in parts:
		if not is_instance_valid(node): continue
		node.custom_aabb = shared
		if node is MultiMeshInstance3D and node.multimesh != null:
			node.multimesh.custom_aabb = shared


## All original instances share the same placement buffer; union the LOD
## meshes first, then transform that box once per placement (20-float
## Transform3D + color/custom channels). Do not query the renderer's lazy
## MultiMesh AABB: in headless/Compatibility it may not exist yet.
static func multimesh_lod_bounds(meshes: Array, buffer: PackedFloat32Array) -> AABB:
	if meshes.is_empty() or buffer.is_empty() or buffer.size() % 20 != 0: return AABB()
	var shape: AABB = meshes[0].get_aabb()
	for i in range(1, meshes.size()): shape = shape.merge(meshes[i].get_aabb())
	var shared := AABB()
	for i in range(0, buffer.size(), 20):
		var basis := Basis(Vector3(buffer[i],buffer[i+4],buffer[i+8]), Vector3(buffer[i+1],buffer[i+5],buffer[i+9]), Vector3(buffer[i+2],buffer[i+6],buffer[i+10]))
		var at := Transform3D(basis, Vector3(buffer[i+3],buffer[i+7],buffer[i+11]))
		var box := at * shape
		shared = box if i == 0 else shared.merge(box)
	return shared


## [near] stops casting a shadow and [plain], the same thing with fewer faces, does it instead. Gives the one that casts it,
## to add beside it, or null: on a PC, or with no [plain] (then nothing casts it).
static func shade(near: GeometryInstance3D, plain: Resource) -> GeometryInstance3D:
	if not lite: return null
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s: GeometryInstance3D
	if plain == null: return null
	if plain is MultiMesh: s = MultiMeshInstance3D.new(); s.multimesh = plain
	else: s = MeshInstance3D.new(); s.mesh = plain
	s.name = "Shade"; s.material_override = near.material_override; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; s.visibility_range_end = near.visibility_range_end; s.transform = near.transform; s.set_meta(&"kind", "Shade"); return s


## Does this machine get the plainer materials? (mats.gd sets [handheld]: -1 whatever suits the machine, 0 no, 1 yes. It's kept here so the
## tools can ask without loading the whole game.)
static var handheld := -1
static func deck_native_profile() -> bool:
	return OS.get_name()=="Linux" and OS.has_feature("deck_native_stream")
static func plain_materials() -> bool: return (OS.has_feature("android") or deck_native_profile()) if handheld < 0 else handheld == 1
