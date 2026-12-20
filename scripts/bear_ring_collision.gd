extends RefCounted
## Physics is authored against the existing 9 m kit, not a solid box
## enclosing the arena. Leave an opening where the south stairs meet it.
const DECK_TOP := 1.19
const ENTRY_X := -1.58


static func install(ring: Node3D) -> void:
	if ring == null or ring.has_node("BearRingCollision"):
		return
	var body := StaticBody3D.new()
	body.name = "BearRingCollision"
	ring.add_child(body)
	_floor_and_stairs(body)
	_box(body,"WestRopes",Vector3(-2.43,2.02,-.55),Vector3(.18,1.66,6.69))
	_box(body,"EastRopes",Vector3(3.19,2.02,-.55),Vector3(.18,1.66,6.69))
	_box(body,"NorthRopes",Vector3(.38,2.02,-3.72),Vector3(5.62,1.66,.18))
	# Keep both sides of the south ropes solid, but no collision across
	# the actual stair landing (width ~1.9 m, room for Larry).
	_box(body,"SouthWestRopes",Vector3(-2.53,2.02,2.59),Vector3(.34,1.66,.20))
	_box(body,"SouthEastRopes",Vector3(1.29,2.02,2.59),Vector3(3.80,1.66,.20))


static func _floor_and_stairs(body: StaticBody3D) -> void:
	# One continuous walk surface: a solid deck box puts a vertical face
	# ahead of the stairs that catches a player's front hooves.
	var faces := PackedVector3Array()
	_panel(faces,-2.80,3.64,-4.07,2.91,DECK_TOP,DECK_TOP)
	_panel(faces,ENTRY_X-.93,ENTRY_X+.93,2.91,3.24,DECK_TOP,DECK_TOP)
	_panel(faces,ENTRY_X-.93,ENTRY_X+.93,3.24,4.60,DECK_TOP,.34)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var floor := CollisionShape3D.new()
	floor.name = "CanvasAndStairRun"
	floor.shape = shape
	body.add_child(floor)


static func _panel(faces: PackedVector3Array, left: float, right: float, front: float, back: float,
		high: float, low: float) -> void:
	var a := Vector3(left,high,front)
	var b := Vector3(right,high,front)
	var c := Vector3(left,low,back)
	var d := Vector3(right,low,back)
	faces.append_array(PackedVector3Array([a,c,b,b,c,d]))


static func _box(body: StaticBody3D, label: String, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = label
	collider.position = at
	collider.shape = shape
	body.add_child(collider)
