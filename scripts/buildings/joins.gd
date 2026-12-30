extends RefCounted
## What goes between buildings: bridges from floor to floor, and things strung across the street. See BuildingMaker.join().

const PIECES := preload("res://scripts/buildings/pieces.gd")
const EVEN := 0.24                         # how steep a bridge may be


static func join(parent: Node3D, made: Array, how := {}) -> Array[Node3D]:
	var maker = load("res://scripts/buildings/building_maker.gd"); var out: Array[Node3D] = []
	var r := RandomNumberGenerator.new(); r.seed = hash("join %d" % int(how.get("seed", 1)))
	var reach: float = how.get("reach", 13.0); var bridges := []; var opened := {}; var used := {}
	for i in made.size():
		for j in range(i + 1, made.size()):
			var a: Node3D = made[i]; var b: Node3D = made[j]
			if a.position.distance_to(b.position) > reach + (a.get_meta("size") + b.get_meta("size")).length() * 0.5:
				continue
			var best := _meeting(a, b, reach, made) if used.get(i, 0) < 2 and used.get(j, 0) < 2 and r.randf() < how.get("bridges", 0.6) else {}
			if not best.is_empty():
				bridges.append(best); used[i] = used.get(i, 0) + 1; used[j] = used.get(j, 0) + 1
				for q in [[i, best.a], [j, best.b]]:
					if not opened.has(q[0]): opened[q[0]] = {}
					var at: String = "%d:%d" % [q[1].part, q[1].floor]
					if not opened[q[0]].has(at): opened[q[0]][at] = []
					opened[q[0]][at].append(q[1].face)
			if r.randf() < how.get("strings", 0.8):
				out.append_array(_strings(maker, parent, a, b, r, how, reach, made))
	for i in opened:                                      # a way out, where a bridge lands
		var old: Node3D = made[i]; var plan: Dictionary = old.get_meta("order").duplicate(true)
		for at in opened[i]:
			var was: Array = plan.gaps.get(at, []); plan.gaps[at] = was + opened[i][at]
		var new: Node3D = maker.make(plan)
		new.transform = old.transform; old.get_parent().add_child(new); old.get_parent().move_child(new, old.get_index()); made[i] = new; old.queue_free()
	for q in bridges:
		var a: Vector3 = q.a.at; var b: Vector3 = q.b.at; var flat := Vector3(b.x - a.x, 0, b.z - a.z); var long := flat.length() + 0.3; var x := flat.normalized()
		var kind: String = how.get("bridge", ["covered", "covered", "arched", "rope"][r.randi() % 4] if long > 3.4 else "arched" if long > 1.9 else "plank")
		var n: Node3D = maker.piece("bridge", kind, Vector3(snappedf(long, 0.05), snappedf(b.y - a.y, 0.05), 1.9), how.get("order", {}).merged({"seed": r.randi() % 50, "style": "teahouse"}), 110.0)
		n.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5); n.set_meta("ends", PackedVector3Array([a, b])); parent.add_child(n, true); out.append(n)
	return out


## The best place for a bridge between two buildings: faces that look at each other, floors that are nearly level.
static func _meeting(a: Node3D, b: Node3D, reach: float, made: Array) -> Dictionary:
	var best := {}; var least := 1e9
	for p in _doorsteps(a):
		for q in _doorsteps(b):
			var flat := Vector3(q.at.x - p.at.x, 0, q.at.z - p.at.z); var long := flat.length()
			if long < 0.12 or long > reach or absf(q.at.y - p.at.y) > long * EVEN + 0.1:
				continue
			var dir := flat / long
			if p.out.dot(dir) < 0.82 or q.out.dot(-dir) < 0.82:
				continue
			var cost: float = long + absf(q.at.y - p.at.y) * 6.0 - minf(p.floor, 3) * 1.5 + (0.0 if p.deck and q.deck else 2.0)
			if cost < least and _clear(p.at, q.at, made, a, b):
				least = cost; best = {"a": p, "b": q}
	return best


## Nothing else in the way between two places?
static func _clear(u: Vector3, v: Vector3, made: Array, a: Node3D, b: Node3D, room := 0.4) -> bool:
	var maker = load("res://scripts/buildings/building_maker.gd")
	for n: Node3D in made:
		if n == a or n == b or n.position.distance_to((u + v) * 0.5) > 30.0:
			continue
		var g: Rect2 = maker.plot(n.get_meta("order")).grow(room); var back := n.transform.affine_inverse(); var tall: float = n.get_meta("size").y
		for i in 9:
			var q := back * u.lerp(v, 0.06 + 0.11 * i)
			if q.y < tall and g.has_point(Vector2(q.x, q.z)):
				return false
	return true


static func _doorsteps(n: Node3D) -> Array:
	var out := []; var wings := []
	for q in load("res://scripts/buildings/building_maker.gd")._wings(n.get_meta("order")):
		wings.append(q[0])
	for l in n.get_meta("levels", []):
		if not l.deck:                                   # (you need a balcony to step off onto)
			continue
		var sides: int = l.sides if l.sides > 0 else 4
		for face in sides:
			var turn := Basis(Vector3.UP, TAU * face / sides); var far_: float = l.half.x if l.sides > 0 or face % 2 == 1 else l.half.y; var at: Transform3D = n.transform * l.at
			var away: Vector3 = (l.at.basis * (turn * Vector3.BACK)); var blocked := false
			for w: Transform3D in wings:                    # (not over the roof of its own wing)
				if l.part == 0 and (w.origin * Vector3(1, 0, 1)).normalized().dot(away) > 0.6: blocked = true
			if blocked or l.part > 0:
				continue
			out.append({"floor": l.floor, "part": l.part, "face": face, "deck": l.deck, "at": at * (turn * Vector3(0, -0.02, far_ - 0.1)), "out": (at.basis * (turn * Vector3.BACK)).normalized()})
	return out


static func _strings(maker, parent: Node3D, a: Node3D, b: Node3D, r: RandomNumberGenerator, how: Dictionary, reach: float, made: Array) -> Array[Node3D]:
	var pairs := []; var out: Array[Node3D] = []
	for p: Vector3 in a.get_meta("ties", []):
		for q: Vector3 in b.get_meta("ties", []):
			var u := a.transform * p; var v := b.transform * q; var long := Vector2(u.x - v.x, u.z - v.z).length()
			var low := minf(u.y, v.y) - 0.95 - long * 0.075 - maxf(a.position.y, b.position.y)          # (nobody's to walk into them)
			if long > 2.6 and long < reach and low > how.get("over", 2.3) and absf(u.y - v.y) < long * 0.5 and _clear(u, v, made, a, b) and _clear(u, v, [a, b], null, null, -0.6):
				pairs.append([u.distance_to(v), u, v])
	pairs.sort_custom(func(x, y): return x[0] < y[0])
	if pairs.is_empty(): return out
	pairs = pairs.filter(func(q): return q[0] < pairs[0][0] * 1.45)
	var what: Array = how.get("what", ["lanterns", "lanterns", "flags", "prayer_flags", "cloths", "ropes", "washing"])
	for k in mini(pairs.size(), 1 + r.randi() % 3):
		var q: Array = pairs.pop_at(r.randi() % pairs.size()); var n := string(maker, q[1], q[2], what[r.randi() % what.size()], r.randi() % 12, how.get("order", {}))
		parent.add_child(n); out.append(n)
	return out


## One of them, from [a] to [b], swaying: "lanterns", "flags", "prayer_flags", "cloths", "ropes", "washing" or "bells".
static func string(maker, a: Vector3, b: Vector3, what: String, seed_ := 0, order := {}) -> Node3D:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z); var long := maxf(flat.length(), 0.1); var x := flat / long
	var n: Node3D = maker.piece("strung", what, Vector3(snappedf(long, 0.1), snappedf(0.25 + long * 0.075, 0.05), snappedf(b.y - a.y, 0.1)), order.merged({"seed": seed_, "style": "house"}), 80.0)
	n.transform = Transform3D(Basis(x * (long / snappedf(long, 0.1)), Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5)
	return n
