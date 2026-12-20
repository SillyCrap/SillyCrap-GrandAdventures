extends RefCounted
## Static boxes and braces in parent-local metres. One unit mesh per
## builder. Cap batch extents so each camera can cull distant portions.
## The caller owns collision, interactions, and moving parts.
var _cells := {}
var _span: float


func _init(cell_metres := 12.0) -> void:
	_span = maxf(1.0, cell_metres)


func box(at: Vector3, size: Vector3, finish: Material, axes := Basis.IDENTITY) -> void:
	assert(size.x > 0.0 and size.y > 0.0 and size.z > 0.0)
	var key := Vector3i((at / _span).floor())
	if not _cells.has(key):
		_cells[key] = {}
	var cell: Dictionary = _cells[key]
	if not cell.has(finish):
		cell[finish] = []
	cell[finish].append(Transform3D(axes.scaled_local(size),at))


func beam(a: Vector3, b: Vector3, width: float, finish: Material) -> void:
	var delta := b - a
	if delta.length_squared() < 0.000001:
		return
	box((a+b)*0.5, Vector3(width,delta.length(),width), finish,
			Basis(Quaternion(Vector3.UP,delta.normalized())))


func install(parent: Node3D, label := "Timber", shadows := true) -> int:
	var cube := BoxMesh.new()
	var count := 0
	for cell: Dictionary in _cells.values():
		for finish: Material in cell:
			var transforms: Array = cell[finish]
			var data := MultiMesh.new()
			data.transform_format = MultiMesh.TRANSFORM_3D
			data.mesh = cube
			data.instance_count = transforms.size()
			for i in transforms.size():
				data.set_instance_transform(i,transforms[i])
			var part := MultiMeshInstance3D.new()
			part.name = label + str(count)
			part.multimesh = data
			part.material_override = finish
			if not shadows:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(part)
			count += 1
	_cells.clear()
	return count
