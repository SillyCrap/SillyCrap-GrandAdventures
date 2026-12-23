extends RefCounted
## Snow coming down off a tree somebody's hit, whoever's tree it is (things.gd's by the thousand, props/tree.gd's one at a time).
## [at]: its foot. [crown]: how high its lowest boughs are, how high the top is, how far they reach. [much]: 0 to 1.

const WHITE := Color(0.93, 0.955, 0.99)


## Some of it, on its way: [was] and [now] are how far through it is (0 to 1), the top goes first.
static func rain(near: Node3D, at: Vector3, crown: Vector3, was: float, now: float, much: float) -> void:
	var bits = load("res://scripts/effects/bits.gd").of(near); var fx := near.get_tree().get_first_node_in_group("snowfx")
	for k in maxi(1, int(26.0 * much * (now - was) + randf())):
		var a := randf() * TAU; var h := lerpf(crown.y, crown.x, clampf(now + randf_range(-0.2, 0.2), 0.0, 1.0)); var far := crown.z * randf_range(0.25, 1.0) * lerpf(0.35, 1.0, (crown.y - h) / maxf(crown.y - crown.x, 0.1)); var big := randf_range(0.10, 0.34)
		bits.throw(at + Vector3(cos(a) * far, h, sin(a) * far), Vector3(cos(a) * 0.5, randf_range(-0.8, 0.0), sin(a) * 0.5), Vector3(big, big * 0.7, big), WHITE, "snow")
	if fx and int(was * 4.0) != int(now * 4.0): fx.puff(at + Vector3.UP * lerpf(crown.y, crown.x, now), 0.7 + 0.9 * much)


## And there it is: in a heap, mostly on whoever hit it. [shove]: which way they were going.
static func land(near: Node3D, at: Vector3, crown: Vector3, much: float, shove: Vector3) -> void:
	var way := (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() - Vector3(shove.x, 0, shove.z).normalized() * 0.8).normalized(); var fx := near.get_tree().get_first_node_in_group("snowfx")
	load("res://scripts/snow/snow.gd").fall(near, at + way * clampf(crown.z * 0.55, 0.9, 1.6) + Vector3.UP * 1.4, 0.30 * much * minf(crown.z / 2.4, 1.3))
	var sfx = near.get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", at, -2.0, 0.55)
	for p in near.get_tree().get_nodes_in_group("pet"):
		if p is Node3D and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < crown.z * 0.8 and much > 0.35 and absf(p.global_position.y - at.y) < 3.0:
			if "squash" in p: p.squash = 0.35
			if fx: fx.puff(p.global_position + Vector3.UP, 0.8)


## A twig or two, when it's been hit properly.
static func twigs(near: Node3D, at: Vector3, crown: Vector3, shove: Vector3, big := 1.0) -> void:
	var many := randi_range(1, 2) if shove.length() > 0.9 else 1 if randf() < 0.55 else 0
	for k in many: var a := randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); load("res://scripts/land/twig.gd").off(near, at + o * crown.z * randf_range(0.45, 0.8) + Vector3.UP * minf(lerpf(crown.x, crown.y, randf_range(0.10, 0.45)), 7.5), o * randf_range(0.5, 1.8) + shove * 0.8 + Vector3.UP * randf_range(0.0, 1.2), clampf(big, 0.7, 1.2))
