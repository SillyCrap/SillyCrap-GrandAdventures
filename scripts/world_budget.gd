extends RefCounted
## Keeps the big world cheap to draw, without taking anything out of it. Run once, when the world's just been built:
##   1. merge   hundreds of little still pieces (a beam, a step, a window bar) that share a material become one mesh
##   2. split   a grove spread over half the map becomes patches, so each can drop its own detail (and be skipped)
##   3. range   everything gets a distance past which it's too small to see, by its size
##   4. lamps   lights fade out when they're too far off to light anything you can make out
## Nothing that moves, has a script, a name or a group, or is held by a script is ever merged: only the anonymous,
## unmoving bits. (A merged piece keeps its node, with no mesh, so nothing that points at it breaks.)

const PIXELS := 105.0               # an object [size] metres across is dropped at size x this many metres (~5 pixels at 720p)
const HANDHELD_PIXELS := 78.0
const ALWAYS := 15.0                # this big or bigger: always drawn (hills, halls, bridges)
const NEAREST := 26.0               # nothing disappears closer than this
const CELL := 26.0                  # merged pieces stay in patches this wide, so they can still be skipped
const GROVE := 42.0
const LAMP_FROM := 46.0
const LAMP_FADE := 14.0

## Named pieces that are only ever still scenery (nothing looks them up): fine to merge like the nameless ones.
const STILL := ["BatchedWindowLattice", "LandingBoards", "LandingJoists", "SisalAndBindings", "TimberTrestle", "CurvedTiledRoof",
	"RegionalShelter", "QuayJoineryBatch", "WindPennant", "HewnRockShelf", "PaintedBracketSets", "ChippedFoundation"]

static var _shader_ok := {}         # shader -> can its meshes be merged (it doesn't look at their own coordinates)?

var merged := 0                     # (for the tests and the log)
var into := 0
var groves := 0
var ranged := 0
var lamps := 0
var _held := {}                     # nodes some script keeps hold of
var _seen := {}


static func tidy(root: Node3D, handheld := false) -> RefCounted:
	var b = load("res://scripts/world_budget.gd").new()
	var profile=preload("res://scripts/startup_profile.gd").begin("world_budget")
	b._find_held(root)
	profile.mark("protect script-held instances")
	b._merge_under(root)
	profile.mark("merge static pieces")
	b._split_groves(root)
	profile.mark("split foliage cells")
	b.set_ranges(root, handheld)
	profile.mark("visibility range and lights")
	b._held.clear(); b._seen.clear()
	return b


# ------------------------------------------------------------------ what mustn't be touched

func _find_held(n: Node) -> void:
	if n.get_script() != null:
		_look_in(n, 0)
	for c in n.get_children():
		_find_held(c)


## Every node the script variables of [o] lead to (through lists, tables and plain objects).
func _look_in(o: Object, deep: int) -> void:
	if _seen.has(o.get_instance_id()):
		return
	_seen[o.get_instance_id()] = true
	for p in o.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_note(o.get(p.name), deep)


func _note(v, deep: int) -> void:
	var kind := typeof(v)
	if kind == TYPE_OBJECT:
		if not is_instance_valid(v):
			return
		if v is Node:
			_held[v] = true
		elif v is RefCounted and v.get_script() != null and deep < 4:
			_look_in(v, deep + 1)
	elif kind == TYPE_ARRAY:
		if deep > 4 or v.is_empty() or v.is_read_only():                  # (a const list can't hold a node)
			return
		var n: int = v.size()
		if n > 48 and not _worth_it(v):                                  # (a long list of numbers or points)
			return
		for x in v:
			var k := typeof(x)
			if k == TYPE_OBJECT or k == TYPE_ARRAY or k == TYPE_DICTIONARY:
				_note(x, deep + 1)
	elif kind == TYPE_DICTIONARY:
		if deep > 4 or v.is_empty() or v.is_read_only():
			return
		var vals: Array = v.values(); var keys: Array = v.keys()
		if typeof(keys[0]) == TYPE_OBJECT:
			_note(keys, deep + 1)
		_note(vals, deep + 1)


## Does this long list (or the lists in it) hold anything but numbers? A look at both ends and the middle.
func _worth_it(v: Array, deep := 0) -> bool:
	var n := v.size()
	for i in [0, 1, n / 2, n - 1]:
		if i < 0 or i >= n:
			continue
		var x = v[i]
		var k := typeof(x)
		if k == TYPE_OBJECT:
			return x is Node or x is RefCounted
		if k == TYPE_DICTIONARY or (k == TYPE_ARRAY and deep < 3 and _worth_it(x, deep + 1)):
			return true
	return false


## Could something move, hide or look for this node? (Then what's under it is merged under it, not past it.)
func _own_thing(n: Node) -> bool:
	if n.get_script() != null or _held.has(n) or not n is Node3D or n.top_level or not n.visible or not n.get_groups().is_empty() \
			or n is AnimatableBody3D or n is RigidBody3D or n is CharacterBody3D:
		return true
	if n is MeshInstance3D:                                          # (a mesh with a name of its own stays as it is)
		return not String(n.name).begins_with("@") and not String(n.name).rstrip("0123456789") in STILL
	return false


# ------------------------------------------------------------------ 1. merging

func _merge_under(box: Node3D) -> void:
	var piles := {}
	_gather(box, Transform3D.IDENTITY, piles)
	for key in piles:
		var pile: Array = piles[key]
		if pile.size() < 2:
			continue
		var st := SurfaceTool.new()
		for it in pile:
			st.append_from(it[0].mesh, 0, it[1])
		var first: MeshInstance3D = pile[0][0]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = pile[0][2]
		mi.cast_shadow = first.cast_shadow
		mi.layers = first.layers
		mi.gi_mode = first.gi_mode
		mi.set_meta("piece", pile.reduce(func(big, it): return maxf(big, it[3]), 0.0))      # (its biggest piece: how far off it can be seen)
		box.add_child(mi)
		into += 1
		for it in pile:
			it[0].mesh = null
			merged += 1


func _gather(n: Node, at: Transform3D, piles: Dictionary) -> void:
	for c in n.get_children():
		if c is Skeleton3D or c is AnimationPlayer or c is AnimationTree:
			continue
		if _own_thing(c):
			if c is Node3D and not c.has_node("AnimationPlayer") and c.visible:
				_merge_under(c)
			elif not c is Node3D and c.get_child_count() > 0:
				_gather_apart(c)
			continue
		var t: Transform3D = at * (c as Node3D).transform
		if c is MeshInstance3D:
			_offer(c, t, piles)
		_gather(c, t, piles)


func _gather_apart(n: Node) -> void:
	for c in n.get_children():
		if c is Node3D:
			_merge_under(c)


func _offer(m: MeshInstance3D, t: Transform3D, piles: Dictionary) -> void:
	if m.mesh == null or m.mesh.get_surface_count() != 1 or m.skin != null or m.visibility_range_end > 0.0 or m.visibility_range_begin > 0.0 \
			or m.transparency > 0.0 or m.material_overlay != null or m.custom_aabb.has_volume():
		return
	var mesh := m.mesh
	var flags := 0
	if mesh is ArrayMesh:
		if mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES or mesh.get_blend_shape_count() > 0 or mesh.surface_get_array_len(0) > 6000:
			return
		flags = mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FORMAT_TANGENT
			| Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3)
	elif not mesh is PrimitiveMesh:
		return
	var s := t.basis.get_scale()
	if t.basis.determinant() <= 0.0001 or maxf(s.x, maxf(s.y, s.z)) - minf(s.x, minf(s.y, s.z)) > 0.002 * s.x:      # (squashed: its shading would come out wrong)
		return
	var mat: Material = m.material_override if m.material_override else m.get_active_material(0)
	if not _mergeable(mat):
		return
	var size := mesh.get_aabb().size.length() * s.x
	var at := t * mesh.get_aabb().get_center()
	var grade := 0 if size < 0.8 else (1 if size < 2.6 else (2 if size < 8.0 else 3))
	var key := [Vector3i((at / CELL).floor()), mat, flags, m.cast_shadow, m.layers, grade, m.gi_mode, mesh is ArrayMesh]
	if not piles.has(key):
		piles[key] = []
	piles[key].append([m, t, mat, size])


static func _mergeable(mat: Material) -> bool:
	if mat is StandardMaterial3D or mat is ORMMaterial3D:
		return mat.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR] \
			and mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not mat.no_depth_test and mat.next_pass == null \
			and not (mat.uv1_triplanar and not mat.uv1_world_triplanar) and not (mat.uv2_triplanar and not mat.uv2_world_triplanar)
	if not mat is ShaderMaterial or mat.shader == null or mat.next_pass != null:
		return false
	var sh: Shader = mat.shader
	if not _shader_ok.has(sh):
		_shader_ok[sh] = _reads_world_only(sh.code)
	return _shader_ok[sh]


## A shader that works from world positions looks the same merged. One that uses the mesh's own coordinates, its
## origin or per-object settings, or that's see-through (drawn in order), does not.
static func _reads_world_only(code: String) -> bool:
	for word in ["NODE_POSITION", "instance uniform", "INSTANCE_", "blend_add", "blend_mix", "ALPHA", "world_vertex_coords", "skip_vertex_transform", "#include"]:
		if word in code:
			return false
	var vertex := code.get_slice("void fragment", 0)
	vertex = vertex.replace(" ", "")
	vertex = vertex.replace("MODEL_MATRIX*vec4(VERTEX,1.0)", "").replace("MODEL_MATRIX*vec4(VERTEX,1.)", "").replace("VERTEX+=NORMAL*", "")
	return not "VERTEX" in vertex


# ------------------------------------------------------------------ 2. groves

func _split_groves(n: Node) -> void:
	for c in n.get_children():
		_split_groves(c)
	if n is MultiMeshInstance3D:
		_split(n)


func _split(g: MultiMeshInstance3D) -> void:
	var mm := g.multimesh
	if mm == null or mm.mesh == null or _held.has(g) or g.get_script() != null or not g.get_groups().is_empty() or mm.instance_count < 8 \
			or mm.visible_instance_count >= 0 or mm.transform_format != MultiMesh.TRANSFORM_3D or g.visibility_range_end > 0.0 or g.custom_aabb.has_volume():
		return
	var buf := mm.buffer
	var stride := 12 + (4 if mm.use_colors else 0) + (4 if mm.use_custom_data else 0)
	if buf.size() != mm.instance_count * stride:
		return
	var patches := {}
	for i in mm.instance_count:
		var k := i * stride
		var cell := Vector2i(floori(buf[k + 3] / GROVE), floori(buf[k + 11] / GROVE))
		if not patches.has(cell):
			patches[cell] = PackedInt32Array()
		patches[cell].append(k)
	if patches.size() < 2 or patches.size() > mm.instance_count / 3:
		return
	var first := true
	for cell in patches:
		var part := PackedFloat32Array()
		for k in patches[cell]:
			part.append_array(buf.slice(k, k + stride))
		var pm := MultiMesh.new()
		pm.transform_format = MultiMesh.TRANSFORM_3D
		pm.use_colors = mm.use_colors; pm.use_custom_data = mm.use_custom_data
		pm.mesh = mm.mesh
		pm.instance_count = patches[cell].size()
		pm.buffer = part
		var to := g                                                # (the first patch stays on the node everyone knows)
		if not first:
			to = MultiMeshInstance3D.new()
			to.material_override = g.material_override; to.cast_shadow = g.cast_shadow; to.layers = g.layers; to.lod_bias = g.lod_bias
			to.gi_mode = g.gi_mode
			g.add_child(to)
		to.multimesh = pm
		first = false
	groves += 1


# ------------------------------------------------------------------ 3. and 4. how far off it's worth drawing

func set_ranges(root: Node, handheld := false) -> void:
	_range(root, 1.0, HANDHELD_PIXELS if handheld else PIXELS)


func _range(n: Node, scale: float, pixels: float) -> void:
	if n is Node3D:
		var s := (n as Node3D).transform.basis.get_scale()
		scale *= maxf(absf(s.x), maxf(absf(s.y), absf(s.z)))
	if n is GeometryInstance3D and n.visibility_range_end <= 0.0:
		_range_one(n, scale, pixels)
	elif (n is OmniLight3D or n is SpotLight3D) and not n.distance_fade_enabled:
		n.distance_fade_enabled = true
		n.distance_fade_begin = maxf(LAMP_FROM, (n.omni_range if n is OmniLight3D else n.spot_range) * 4.0)
		n.distance_fade_length = LAMP_FADE
		n.distance_fade_shadow = LAMP_FROM * 0.6
		lamps += 1
	for c in n.get_children():
		_range(c, scale, pixels)


func _range_one(g: GeometryInstance3D, scale: float, pixels: float) -> void:
	var piece := 0.0; var half := 0.0
	if g is MeshInstance3D:
		if g.mesh == null or g.skin != null:
			return
		half = g.mesh.get_aabb().size.length() * scale
		piece = g.get_meta("piece", half)
	elif g is MultiMeshInstance3D:
		if g.multimesh == null or g.multimesh.mesh == null or g.multimesh.instance_count == 0:
			return
		var buf: PackedFloat32Array = g.multimesh.buffer
		var stride: int = buf.size() / int(g.multimesh.instance_count)
		if stride < 12:
			return
		var lo := Vector3(INF, INF, INF); var hi := -lo; var grow := 0.0
		for k in range(0, buf.size(), stride):
			var o := Vector3(buf[k + 3], buf[k + 7], buf[k + 11])
			lo = lo.min(o); hi = hi.max(o)
			grow = maxf(grow, maxf(Vector3(buf[k], buf[k + 4], buf[k + 8]).length(), maxf(Vector3(buf[k + 1], buf[k + 5], buf[k + 9]).length(),
				Vector3(buf[k + 2], buf[k + 6], buf[k + 10]).length())))
		piece = g.multimesh.mesh.get_aabb().size.length() * grow * scale
		half = (hi - lo).length() * scale + piece
	elif g is Label3D:
		piece = 0.5
	else:
		return                                                     # (particles look after themselves)
	if piece >= ALWAYS:
		return
	g.visibility_range_end = maxf(NEAREST, piece * pixels) + half * 0.5      # (measured to the middle of the lot)
	g.visibility_range_end_margin = 4.0
	ranged += 1
