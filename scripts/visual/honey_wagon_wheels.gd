extends Node3D
## Source mesh wheel separation for the moving Honey Patrol only. Original
## Meshy wagon remains untouched for buildings / parked decorative props.
## Axles are local Z; source tow shaft points down +X.
const CENTERS := [Vector3(-.365,.146,.245),Vector3(-.365,.146,-.245),Vector3(.258,.122,.23),Vector3(.258,.122,-.23)]
const MASK_RADIUS := [.149,.149,.118,.118]
const EDGE_LIMIT := [.168,.168,.135,.135]
const ROLL_RADIUS := [.146,.146,.116,.116]
static var _parts: Array[ArrayMesh] = []
static var _support_hulls: Array[PackedVector2Array] = []
var _pivots: Array[Node3D] = []
var _previous: Array[Vector3] = []
var _previous_forward := Vector3.ZERO
var _valid := false

## Existing Kit wrapper uses -X forward (driver, rope, collision). Rotate the
## visual root only; do not rotate the wrapper or unrelated attached nodes.
static func configure(kit_root: Node3D) -> Node3D:
	if not is_instance_valid(kit_root):
		return null
	var existing := kit_root.find_child("HoneyWagonWheelMotion",true,false)
	if existing:
		return existing as Node3D
	var candidates := kit_root.find_children("*","MeshInstance3D",true,false)
	if candidates.size()!=1:
		return null
	var visual := candidates[0] as MeshInstance3D
	if not visual.mesh is ArrayMesh or visual.mesh.get_surface_count()!=1:
		return null
	var src := visual.mesh as ArrayMesh
	var box := src.get_aabb()
	if absf(box.size.x-1.6683856)>.01 or absf(box.size.y-1.)>.01 or absf(box.size.z-.7588904)>.01:
		return null # fail closed if replacement source does not match
	if _parts.is_empty():
		_parts = _split(src)
	if _parts.size()!=5:
		return null
	var active_material := visual.get_active_material(0)
	var motion := new()
	motion.name = "HoneyWagonWheelMotion"
	visual.add_child(motion)
	visual.rotate_y(PI)
	visual.mesh = _parts[0]
	visual.set_surface_override_material(0,active_material)
	for i in 4:
		var pivot := Node3D.new()
		pivot.name = "OriginalWheel%d" % i
		pivot.position = CENTERS[i]
		motion.add_child(pivot)
		var mesh := MeshInstance3D.new()
		mesh.name = "OriginalWheelMesh"
		mesh.mesh = _parts[i+1]
		mesh.position = -CENTERS[i]
		mesh.set_surface_override_material(0,active_material)
		mesh.material_override = visual.material_override
		mesh.cast_shadow = visual.cast_shadow
		pivot.add_child(mesh)
		motion._pivots.append(pivot)
		if _support_hulls.size()<=i:
			var points := PackedVector2Array()
			var vertices: PackedVector3Array = _parts[i+1].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in vertices:
				points.append(Vector2(v.x-CENTERS[i].x,v.y-CENTERS[i].y))
			_support_hulls.append(Geometry2D.convex_hull(points))
		motion._support(i)
	return motion

static func _wheel_for(a: Vector3,b: Vector3,d: Vector3) -> int:
	var p := (a+b+d)/3.
	for i in 4:
		var c: Vector3 = CENTERS[i]
		var side := signf(c.z)
		var radius: float = MASK_RADIUS[i]
		var minimum_z := (.234 if p.y>.20 else .208) if i<2 else (.220 if p.y>.16 else .195)
		if Vector2(p.x-c.x,p.y-c.y).length() >= radius or p.z*side <= minimum_z:
			continue
		var edge_limit: float = EDGE_LIMIT[i]
		if maxf(Vector2(a.x-c.x,a.y-c.y).length(),maxf(Vector2(b.x-c.x,b.y-c.y).length(),Vector2(d.x-c.x,d.y-c.y).length())) < edge_limit:
			return i+1
	return 0

## Every original triangle is assigned exactly once. Position, normal, UV,
## tangent and active imported material are retained; compact only indices.
static func _split(src: ArrayMesh) -> Array[ArrayMesh]:
	var raw := src.surface_get_arrays(0)
	var pos: PackedVector3Array = raw[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = raw[Mesh.ARRAY_INDEX]
	if pos.size()!=26793 or idx.size()!=48000:
		return []
	var groups: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
	for j in range(0,idx.size(),3):
		var target := _wheel_for(pos[idx[j]],pos[idx[j+1]],pos[idx[j+2]])
		groups[target].append(idx[j])
		groups[target].append(idx[j+1])
		groups[target].append(idx[j+2])
	var out: Array[ArrayMesh] = []
	for group in groups:
		if group.is_empty():
			return []
		var mapping := {}
		var source := PackedInt32Array()
		var indices := PackedInt32Array()
		for old in group:
			if not mapping.has(old):
				mapping[old] = source.size()
				source.append(old)
			indices.append(mapping[old])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_TANGENT]:
			if raw[attr] == null or raw[attr].is_empty():
				continue
			var component = raw[attr].duplicate()
			component.clear()
			for old in source:
				if attr==Mesh.ARRAY_TANGENT:
					for c in 4:
						component.append(raw[attr][old*4+c])
				else:
					component.append(raw[attr][old])
			arrays[attr] = component
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,src.surface_get_material(0))
		out.append(mesh)
	return out

## Real source wheel outlines are not perfect circles. A very short visual
## axle suspension travel keeps the actual rotated rim tangent to the wagon
## road plane rather than clipping/floating as the uneven rim rolls.
func _support(i: int) -> void:
	var p := _pivots[i]
	var sine := sin(p.rotation.z)
	var cosine := cos(p.rotation.z)
	var lowest := INF
	for point in _support_hulls[i]:
		lowest = minf(lowest,point.x*sine+point.y*cosine)
	if is_finite(lowest):
		p.position.y = -lowest

func reset_motion() -> void:
	_valid = false
	_previous.clear()

## Call after the route updates the wagon transform. Distance is measured
## at each actual wheel center (inside/outside turns roll independently).
## The visual's +X points forward; rotation about +Z must be negative
## when rolling forward, so the bottom rim moves backward relative to hub.
func update_roll() -> void:
	var forward := global_basis.x.normalized()
	var now: Array[Vector3] = []
	for p in _pivots:
		now.append(p.global_position)
	if not _valid or _previous.size()!=now.size():
		_previous=now
		_previous_forward=forward
		_valid=true
		return
	var tangent := (_previous_forward+forward).normalized()
	var scale_x := global_basis.x.length()
	for i in now.size():
		var step := now[i]-_previous[i]
		if step.length()>1.5 or tangent.length_squared()<.5:
			continue # teleport/turn discontinuity, not driven travel
		var travel := step.dot(tangent)
		if absf(travel) > .0001:
			var angle := _pivots[i].rotation.z - travel/maxf(.001,ROLL_RADIUS[i]*scale_x)
			_pivots[i].rotation.z = wrapf(angle,-PI,PI)
			_support(i)
	_previous=now
	_previous_forward=forward
