extends RefCounted
## Cloud Dock's physical passenger route is on the FAR floating island.
## These in-world signs advertise the actual DolphinFerry fare; no collision changes.
## Cargo dolphins remain scenic. Attach the real signal to the exact
## built passenger gangway's existing signal post; no ground search.

const SIGNAL := preload("res://scripts/buildings/berth_signal.gd")

static func saddle_local(length: float) -> Vector3:
	return Vector3(0, 0, length + 2.7)


static func passenger_signal(gangway: Node3D, width: float, length: float) -> Node3D:
	# Same placement as BUILDINGS/harbour.gd's authored static signal post.
	# Both this post and the real saddle inherit the island's vertical bob.
	var at := Transform3D(Basis.IDENTITY, Vector3(width * 0.5 - 0.38, 0, length - 0.95))
	return SIGNAL.on(gangway, at, saddle_local(length), {}, false)


static func mainland(main_wharf: Node3D, gangway: Node3D) -> void:
	_notice(main_wharf, Vector3(-6.5, 0, 2.0), "CARGO WHARF",
		"Passenger ferry: east boardwalk\nCross BOTH floating-island bridges")
	_notice(gangway, Vector3(-2.6, 0, 0.95), "FREIGHT ONLY",
		"This dolphin stays here.\nPassenger ferry on the far island.", PI * 0.5)


static func island_pier(kind: String, pier: Node3D, gangway: Node3D,
		width: float, length: float) -> void:
	if kind == "Passengers":
		_notice(pier, Vector3(-5.0, 0, 3.0), "PASSENGER FERRY",
			"West Switchback next. 6 gold/player.\nGREEN: walk on and confirm fare.")
		_notice(gangway, Vector3(-2.6, 0, length - 2.5), "BOARD HERE",
			"6 gold/player. GREEN = walk on.\nAccept fare to ride.", PI * 0.5)
		passenger_signal(gangway, width, length)
	else:
		_notice(pier, Vector3(-4.6, 0, 2.0), "FREIGHT ONLY",
			"No passenger service.\nUse the Passengers pier on far island.")


static func _notice(parent: Node3D, at: Vector3, title: String, detail: String, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "FerryWayfinding"
	n.position = at
	n.rotation.y = yaw
	n.add_to_group("ferry_wayfinding")
	n.set_meta("heading", title)
	n.set_meta("detail", detail)
	parent.add_child(n, true)
	var wood := Mats.dark_wood()
	var trim := Mats.wood()
	# Two faces for anyone walking back; no obstacle in the gangway.
	_box(n, Vector3(3.6, 1.16, 0.12), Vector3(0, 1.92, 0), wood)
	for side in [-1.0, 1.0]:
		_box(n, Vector3(0.08, 1.16, 0.17), Vector3(side * 1.76, 1.92, 0), trim)
		# Butt the horizontal trim into the vertical pieces (inside width 3.44m).
		# Overlapping coplanar front/back faces at the corners can Z-fight.
		_box(n, Vector3(3.44, 0.08, 0.17), Vector3(0, 1.92 + side * 0.54, 0), trim)
		_box(n, Vector3(0.12, 1.38, 0.12), Vector3(side * 1.35, 0.69, 0), wood)
		var face := Node3D.new()
		face.position.z = side * 0.076
		face.rotation.y = 0.0 if side > 0 else PI
		n.add_child(face)
		_label(face, title, 0.28, 44, 0.0046, Color("#f9d890"))
		_label(face, detail, -0.14, 30, 0.0040, Color("#f3ebd9"))
	return n


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.position = at
	m.material_override = material
	parent.add_child(m)


static func _label(parent: Node3D, caption: String, offset: float, font: int,
		pixel: float, ink: Color) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = Vector3(0, 1.92 + offset, 0.008)
	label.font_size = font
	label.pixel_size = pixel
	label.outline_size = 4
	label.modulate = ink
	label.double_sided = false
	# Retain the renderer's original readable-distance cutoff, but let
	# each camera cross a small separate enter/leave band. A bobbing
	# island or camera should not flash the painted text around 65m.
	label.visibility_range_end = 65.0
	label.visibility_range_end_margin = 4.0
	parent.add_child(label)
