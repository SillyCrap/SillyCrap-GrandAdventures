extends RefCounted
## Independent original accepted-point scan, retained only for QA.
const AT := "res://assets/models/bee_bowl/"
const HOW := preload("res://scripts/visual/how_fine.gd")
static func there()->Transform3D:return load("res://scripts/world/bee_bowl.gd").there()

static func trees(it: Resource) -> void:
	var spots: PackedFloat32Array = load(AT + "spots.res").get_meta("spots"); var here := there(); var r := RandomNumberGenerator.new(); r.seed = 12; var heaps := {}; var stood: Array[Vector3] = []
	for k in range(0, spots.size(), 5):
		var p := Vector3(spots[k], spots[k + 1], spots[k + 2]); var inner := spots[k + 3] > 0.5; var kind: String = (["blossom", "blossom", "leaning pine", "bush"][r.randi() % 4] if inner else ["pine", "pine", "tall pine", "leaning pine"][r.randi() % 4]); var apart := 6.5 if inner else 4.2
		if stood.any(func(q): return q.distance_squared_to(p) < apart * apart) or absf(p.x) < 8.0 and p.z > -12.0 and p.y < 16.0 or Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(56, -112), Vector2(100, -98)).distance_to(Vector2(p.x, p.z)) < 24.0: continue      # (nor in the way in, or where the dolphins land)
		stood.append(p); if HOW.lite and stood.size() % 5 > 1: continue                              # (two in five of them on a phone)
		var w := here * p; var s := r.randf_range(0.55, 1.0) * (0.85 if inner else 1.0); var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s); var snow := 0.0 if inner else 0.85; w.y -= 0.35 * s; var cell := [kind, floori(w.x / 40.0), floori(w.z / 40.0)]
		if not heaps.has(cell): heaps[cell] = [r.randi() % 3, PackedFloat32Array(), []]
		heaps[cell][1].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, w.x, b.x.y, b.y.y, b.z.y, w.y, b.x.z, b.y.z, b.z.z, w.z, 1.0, 1.0, 1.0, 1.0, r.randf(), snow, 0.15 if inner else 0.4, 0.5])); heaps[cell][2].append([Transform3D(b, w), snow])
	for cell in heaps: var all: Array = it.strewn.get(cell[0], []); all.append(heaps[cell]); it.strewn[cell[0]] = all
