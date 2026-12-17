extends Node3D
class_name BearWharf
## The cold end of the Gloom crossing. The western end is a trestle, the eastern end
## bites into the north shoulder of Bear's Peak. Riders arrive here, not in the arena.
const SADDLE := Vector3(-41.0, 192.82, -950.05)
const LAND := Vector3(-39.3, 192.67, -943.8)
const EXIT := Vector3(-17.5, 192.06, -943.8)
const DECK_Y := 192.67
const AISLE_Z := -943.8

var wood: Material
var beam: Material
var copper: Material
var snow: Material


func build(high: HighMountain) -> BearWharf:
	name = "BearWharf"
	wood = Mats.wood()
	beam = Mats.dark_wood()
	copper = Mats.lacquer()
	var frost := StandardMaterial3D.new()
	frost.albedo_color = Color(0.76, 0.84, 0.89)
	frost.roughness = 0.92
	snow = frost
	var frame := StaticBody3D.new()
	frame.name = "BearLanding"
	add_child(frame)
	_slab(frame, Vector3(16.6, 0.34, 7.0), Vector3(-35.0, DECK_Y - 0.17, AISLE_Z))
	for i in 33:
		var x := -43.08 + i * 0.506
		_box(frame, Vector3(0.482, 0.09, 7.04), Vector3(x, DECK_Y - 0.045, AISLE_Z), wood if i % 4 != 2 else beam)
		if i % 7 == 3:
			for side in [-1, 1]:
				_box(frame, Vector3(0.40, 0.045, 0.5), Vector3(x, DECK_Y + 0.013, AISLE_Z + side * 2.94), snow)
	# Two separate rows of angled bents extend down into the surveyed terrain.
	for i in 4:
		var x := -41.6 + i * 3.75
		for side in [-1, 1]:
			var z: float = AISLE_Z + side * 2.83
			var bed := high.ground_y(x + (2.1 if side > 0 else -0.54), z)
			_timber(frame, Vector3(x, DECK_Y - 0.25, z), Vector3(x + (2.1 if side > 0 else -0.54), minf(bed, DECK_Y - 1.8) - 1.5, z), 0.39, beam)
		if i < 3:
			var ground := high.ground_y(x + 2.4, AISLE_Z - 2.9)
			_timber(frame, Vector3(x, DECK_Y - 0.5, AISLE_Z - 2.9), Vector3(x + 2.9, minf(ground, DECK_Y - 2.6), AISLE_Z - 2.9), 0.23, beam)
	var near_z := AISLE_Z + 3.3
	var berth_z := AISLE_Z - 3.3
	_rail(frame, Vector3(-43.12, DECK_Y, near_z), Vector3(-27.0, DECK_Y, near_z))
	_rail(frame, Vector3(-43.12, DECK_Y, near_z), Vector3(-43.12, DECK_Y, berth_z))
	# Narrow cut in the north rails aligns with the saddle's open end as it arrives.
	_rail(frame, Vector3(-43.12, DECK_Y, berth_z), Vector3(-42.11, DECK_Y, berth_z))
	_rail(frame, Vector3(-38.57, DECK_Y, berth_z), Vector3(-27.0, DECK_Y, berth_z))
	_box(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30), beam)
	_slab(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30))
	# The exit ramp is broad enough for co-op.
	_ramp(frame, Vector3(-27.6, DECK_Y, AISLE_Z), EXIT)
	_shelter(frame, Vector3(-35.7, DECK_Y, AISLE_Z + 2.20))
	for i in 4:
		var at := Vector3(-16.9 + i * 2.05, 0, AISLE_Z + 1.0 + i * 2.1)
		at.y = high.ground_y(at.x, at.z)
		Paths.cairn(self, at, 90 + i)
	return self


func _shelter(frame: StaticBody3D, at: Vector3) -> void:
	for x in [-1.92, 1.92]:
		for z in [-0.78, 0.78]:
			_box(frame, Vector3(0.18, 2.7, 0.18), at + Vector3(x, 1.35, z), copper)
	var roof := Architecture.roof(4.15, 1.95, 0.9, 0.55, 0.42, Mats.roof("green"))
	frame.add_child(roof)
	roof.position = at + Vector3(0, 2.6, 0)
	_box(frame, Vector3(3.65, 0.15, 0.25), at + Vector3(0, 2.32, -0.8), beam)
	_box(frame, Vector3(0.7, 0.62, 0.65), at + Vector3(1.1, 0.31, 0.40), wood)
	_box(frame, Vector3(0.82, 0.66, 0.68), at + Vector3(-1.25, 0.33, 0.44), wood)
	frame.add_child(HangingLantern.new().build(at + Vector3(-1.2, 2.62, -0.77), 0.30, false))
	frame.add_child(HangingLantern.new().build(at + Vector3(1.2, 2.62, -0.77), 0.30, false))
	var sign := Label3D.new()
	sign.text = "BEAR'S PEAK  ›"
	sign.font_size = 52
	sign.pixel_size = 0.0065
	sign.outline_size = 9
	sign.modulate = Color(1.0, 0.81, 0.54)
	sign.position = at + Vector3(0, 2.04, -0.96)
	sign.rotation.y = PI
	frame.add_child(sign)


func _ramp(frame: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var along := (b - a).normalized()
	var cross := Vector3.BACK
	var normal := cross.cross(along)
	var orientation := Basis(along, normal, cross)
	var center := (a + b) * 0.5 - normal * 0.13
	var size := Vector3(a.distance_to(b) + 0.20, 0.26, 3.3)
	var m := _box(frame, size, center, wood)
	m.basis = orientation
	var floor_shape := _slab(frame, size, center)
	floor_shape.basis = orientation


func _rail(frame: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var span := a.distance_to(b)
	_timber(frame, a + Vector3.UP * 1.0, b + Vector3.UP * 1.0, 0.127, beam)
	_timber(frame, a + Vector3.UP * 0.46, b + Vector3.UP * 0.46, 0.081, wood)
	var posts := maxi(1, int(ceilf(span / 2.1)))
	for i in posts + 1:
		var at := a.lerp(b, float(i) / float(posts))
		_box(frame, Vector3(0.18, 1.11, 0.18), at + Vector3.UP * 0.55, beam)
	var slab := _slab(frame, Vector3(0.15, 1.13, span), (a + b) * 0.5 + Vector3.UP * 0.565)
	var d := b - a
	slab.rotation.y = atan2(d.x, d.z)


func _timber(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var d := b - a
	var m := _box(parent, Vector3(width, d.length(), width), (a + b) * 0.5, mat)
	m.basis = Basis(Quaternion(Vector3.UP, d.normalized()))


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	parent.add_child(n)
	return n


func _slab(parent: StaticBody3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var n := CollisionShape3D.new()
	n.shape = shape
	n.position = at
	parent.add_child(n)
	return n
