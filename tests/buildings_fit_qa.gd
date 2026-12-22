extends SceneTree
## Does anything in a made-up building grow through anything else? Measures the box every piece really fills, and
## compares the ones that ought to have room round them. Also says where the triangles go (tris=1).
##   godot --headless --path . --script res://tests/buildings_fit_qa.gd -- seeds=1-6 style=all
const THINGS := ["hanging", "sign", "awning", "chimney", "yard", "plant", "guard", "street", "shingle", "strung", "vine", "charm", "crop", "backyard", "room", "sill"]
const FIXED := ["post", "steps", "rail", "door", "fence", "gate", "bracket"]
## Pairs that are meant to touch.
## (Plants may lean on things, and go round posts.)
const FINE := ["plant post", "room steps", "rail vine", "hanging vine", "fence plant", "plant plant", "plant sill", "plant rail", "plant vine", "crop crop", "charm door", "charm post", "sill window", "bracket hanging", "bracket sign", "awning bracket", "post shingle", "post sign", "bracket shingle", "bracket strung", "door sign", "post vine", "bracket vine", "post strung", "bracket charm"]
var opt := {"seeds": "1-6", "style": "all", "tris": "0", "order": "{}"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opt[kv[0]] = kv[1]
	var maker = load("res://scripts/buildings/building_maker.gd"); var ab: PackedStringArray = opt.seeds.split("-"); var pairs := {}; var tris := {}; var made := 0; var all := 0
	for style in (maker.STYLES.keys() if opt.style == "all" else Array(opt.style.split(","))):
		for seed_ in range(int(ab[0]), int(ab[-1]) + 1):
			var order: Dictionary = JSON.parse_string(opt.order); order.merge({"style": style, "seed": seed_})
			var log := []; var s = maker._put_together(maker.roll(order), false, log); made += 1; all += s.triangles()
			for q in log.duplicate():                                    # (a post's a shaft on a wide foot: two boxes, not one)
				if q.slot == "post":
					var b: AABB = q.box; var in_: float = b.size.x * 0.23 if b.size.y > 2.0 and q.name == "round" else 0.0; q.box = AABB(b.position + Vector3(in_, 0.3, in_), b.size - Vector3(in_ * 2.0, 0.3, in_ * 2.0)); b = q.own; q.own = AABB(b.position + Vector3(in_, 0.3, in_), b.size - Vector3(in_ * 2.0, 0.3, in_ * 2.0))
			for q in log:
				var k: String = q.slot + " " + q.name; var t: Array = tris.get(k, [0, 0]); tris[k] = [t[0] + 1, t[1] + q.tris]
			for i in log.size():
				var a: Dictionary = log[i]
				if not a.slot in THINGS or a.box.size == Vector3.ZERO: continue
				for j in log.size():
					var b: Dictionary = log[j]
					if i == j or (b.slot in THINGS and j < i) or not (b.slot in THINGS or b.slot in FIXED): continue
					var both := [a.slot, b.slot]; both.sort()
					if " ".join(both) in FINE or not a.box.intersects(b.box): continue
					var over := _into(a, b)
					if over > 0.12:                                 # (less than that is leaning on it)
						var k := "%s with %s" % [a.slot + " " + a.name, b.slot + " " + b.name]
						if not pairs.has(k): pairs[k] = []
						pairs[k].append("%s %d (%.2f at %s, %s)" % [style, seed_, over, str(a.box.get_center().snappedf(0.1)), str(b.box.get_center().snappedf(0.1))])
	var list := pairs.keys(); list.sort_custom(func(a, b): return pairs[a].size() > pairs[b].size()); var n := 0
	for k in list:
		n += pairs[k].size(); print("  clash %d x %s: %s" % [pairs[k].size(), k, ", ".join(pairs[k].slice(0, 4))])
	if opt.tris == "1":
		var by := tris.keys(); by.sort_custom(func(a, b): return tris[a][1] > tris[b][1])
		for k in by.slice(0, 32): print("  tris %6d a building, %5d each: %s" % [tris[k][1] / made, tris[k][1] / tris[k][0], k])
		print("  tris %d a building in all" % (all / made))
	print("FIT %s: %d buildings, %d clashes" % ["PASS" if n == 0 else "FAIL", made, n])
	quit(1 if n else 0)


## How far one's into the other, metres: their own boxes, whichever way they're turned (seen from above, and by height).
func _into(a: Dictionary, b: Dictionary) -> float:
	var both: Vector3 = a.box.intersection(b.box).size; var least := minf(both.y, minf(both.x, both.z)); var pa := _corners(a); var pb := _corners(b)
	for of in [a, b]:
		for way in [of.at.basis.x, of.at.basis.z]:
			var n := Vector2(way.x, way.z)
			if n.length() < 0.01: continue
			n = n.normalized(); var a0 := INF; var a1 := -INF; var b0 := INF; var b1 := -INF
			for q in pa: a0 = minf(a0, n.dot(q)); a1 = maxf(a1, n.dot(q))
			for q in pb: b0 = minf(b0, n.dot(q)); b1 = maxf(b1, n.dot(q))
			least = minf(least, minf(a1, b1) - maxf(a0, b0))
	return least


func _corners(q: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		var v: Vector3 = q.at * q.own.get_endpoint(i); out.append(Vector2(v.x, v.z))
	return out
