extends RefCounted
## The eyes are painted into the two imported meshes. Reuse the skinned
## triangles around the eyes for a tiny, normally hidden eyelid surface.

const FACE = preload("res://scripts/face_pose.gd")
const SHADER = preload("res://scripts/props/dolphin_eyelid.gdshader")
# These imports are immutable at runtime. PackedScene residency can end while
# a tiny derived eye mesh remains useful; ObjectIDs are recreated on reload.
const AUTHORED_MODELS := ["res://assets/models/sky/dolphin_seraphic.glb", "res://assets/models/sky/dolphin_angelwing.glb"]
static var _eye_patches: Dictionary = {}
static var _transient_sources: Dictionary = {}


static func _eye_cache_key(model: Node3D, mesh: ArrayMesh) -> Variant:
	# Raw GLTF-generated or custom meshes have no stable authored identity.
	# Preserve identity-only reuse for them, without accumulating stale patches.
	for id in _transient_sources.keys():
		if _transient_sources[id].get_ref() == null:
			_transient_sources.erase(id)
			_eye_patches.erase(id)
	var path := mesh.resource_path
	if model.scene_file_path in AUTHORED_MODELS and path.begins_with(model.scene_file_path + "::"):
		return path
	var id := mesh.get_instance_id()
	_transient_sources[id] = weakref(mesh)
	return id


static func attach(model: Node3D, offset: float) -> SkeletonModifier3D:
	var pose := FACE.on_model(model, offset)
	if pose == null:
		return null
	pose.dolphin = true
	pose.active = true
	var mi := _skin(model)
	if mi == null or not mi.mesh is ArrayMesh:
		return pose
	var mat := mi.get_active_material(0) as BaseMaterial3D
	if mat == null or mat.albedo_texture == null:
		return pose
	var is_angel := String(mi.name).to_lower().contains("angelwing")
	var eye := Vector4(0.436, 0.454, 0.431, 0.457) if is_angel else Vector4(0.439, 0.453, 0.440, 0.453)
	# Same immutable eye mesh for every instance of each source model.
	var key: Variant = _eye_cache_key(model, mi.mesh)
	if not _eye_patches.has(key):
		_eye_patches[key] = _eye_mesh(mi.mesh, eye)
	var patch := _eye_patches[key] as ArrayMesh
	if patch == null:
		return pose
	var lids := MeshInstance3D.new()
	lids.name = "Eyelids"
	lids.mesh = patch
	lids.skin = mi.skin
	lids.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Applied per camera, including each split-screen view.
	lids.visibility_range_end = 100.0
	lids.visible = false
	mi.add_child(lids)
	var sk := mi.get_node_or_null(mi.skeleton)
	if sk:
		lids.skeleton = lids.get_path_to(sk)
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = SHADER
	shader_mat.set_shader_parameter("base_map", mat.albedo_texture)
	shader_mat.set_shader_parameter("eye_yz", eye)
	shader_mat.set_shader_parameter("lid_left", Color8(105, 110, 122) if is_angel else Color8(101, 108, 121))
	shader_mat.set_shader_parameter("lid_right", Color8(105, 111, 123) if is_angel else Color8(96, 104, 116))
	lids.material_override = shader_mat
	pose.lids = lids
	pose.lid_material = shader_mat
	return pose


static func _skin(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).skin:
		return n as MeshInstance3D
	for child in n.get_children():
		var result := _skin(child)
		if result:
			return result
	return null


static func _eye_mesh(mesh: Mesh, eye: Vector4) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if ii.is_empty() or a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null:
		return null
	var stride := roundi(float(a[Mesh.ARRAY_BONES].size()) / float(v.size()))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if stride == 8:
		tool.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
	for tri in range(0, ii.size(), 3):
		var p := (v[ii[tri]] + v[ii[tri + 1]] + v[ii[tri + 2]]) / 3.0
		var ctr := Vector2(eye.z, eye.w) if p.x > 0.0 else Vector2(eye.x, eye.y)
		if absf(p.x) < 0.083 or absf(p.y - ctr.x) > 0.043 or absf(p.z - ctr.y) > 0.063:
			continue
		for n in range(tri, tri + 3):
			var ix := ii[n]
			tool.set_normal(a[Mesh.ARRAY_NORMAL][ix])
			tool.set_uv(a[Mesh.ARRAY_TEX_UV][ix])
			# Keep unskinned source-space eye coordinates through the GPU skin pass.
			# VERTEX can already be animated in a skinned vertex shader.
			tool.set_uv2(Vector2(v[ix].y, v[ix].z))
			tool.set_color(Color(1.0 if v[ix].x > 0.0 else 0.0, 0.0, 0.0, 1.0))
			tool.set_bones(a[Mesh.ARRAY_BONES].slice(ix * stride, (ix + 1) * stride))
			tool.set_weights(a[Mesh.ARRAY_WEIGHTS].slice(ix * stride, (ix + 1) * stride))
			tool.add_vertex(v[ix])
	if tool.get_aabb().size.length_squared() < 0.0001:
		return null
	tool.index()
	return tool.commit()

