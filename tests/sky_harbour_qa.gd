extends SceneTree
## Cloud Dock's floating harbour by itself (docs/cloud-dock.md): square-footed walkers, as wide as Stiffles and as Larry, over every bridge, stair, pier and street while
## the island goes up and down, there and back, all of them at once; others who only stand there for a whole rise and fall, on everything there is to stand on; the bridge to the shore
## meeting the island at the top and at the bottom of it; and the berths clear for the dolphins.
const WAYS := {
	"in over the wind bridge": [Vector2(148.0, -71.8), Vector2(164.0, -66.4), Vector2(180.6, -60.9), Vector2(188.0, -59.6), Vector2(204.0, -58.0), Vector2(222.0, -55.6), Vector2(231.4, -54.1)],
	"from island to island": [Vector2(230.0, -54.1), Vector2(250.0, -53.7), Vector2(270.6, -53.3), Vector2(284.0, -57.6), Vector2(292.0, -60.4)],
	"up to the flying club": [Vector2(216.6, -56.0), Vector2(216.6, -53.0), Vector2(216.6, -48.2), Vector2(217.4, -45.0)],
	"up the ramp": [Vector2(217.4, -44.6), Vector2(220.0, -42.2), Vector2(222.4, -43.0), Vector2(234.6, -46.14)],
	"up the great stairs": [Vector2(297.0, -60.0), Vector2(297.0, -50.4), Vector2(297.0, -44.8), Vector2(297.0, -41.0)],
	"up to the lookout": [Vector2(299.6, -43.4), Vector2(302.6, -43.4), Vector2(308.4, -43.1), Vector2(309.9, -42.4), Vector2(310.4, -37.6)],
	"over the brook": [Vector2(308.6, -50.4), Vector2(312.0, -49.9), Vector2(319.8, -49.1), Vector2(323.4, -49.2)],
	"out to the passengers' gangway": [Vector2(297.0, -66.0), Vector2(297.0, -80.0), Vector2(297.0, -92.0), Vector2(297.0, -102.0)],
	"down the freight pier": [Vector2(206.0, -64.0), Vector2(206.6, -74.0), Vector2(205.0, -84.0), Vector2(206.0, -92.0)],
	"out on the east pier": [Vector2(322.0, -49.3), Vector2(330.0, -49.3), Vector2(338.0, -49.3), Vector2(345.0, -49.3)],
	"round the freight square": [Vector2(200.0, -62.6), Vector2(207.0, -65.0), Vector2(212.0, -66.4), Vector2(207.0, -70.0), Vector2(199.0, -66.0)],
	"to the tickets and the turtle": [Vector2(293.0, -65.0), Vector2(284.4, -66.6), Vector2(288.8, -67.6), Vector2(292.6, -71.6)],
}
const STAND := {"the wind bridge": Vector2(172.0, -63.6), "the link bridge": Vector2(250.0, -53.7), "the ground": Vector2(192.0, -52.6), "the freight square": Vector2(204.0, -66.6), "the club's stairs": Vector2(216.6, -51.0), "the club's yard": Vector2(218.0, -44.6), "the ramp": Vector2(229.0, -44.7),
	"the great stairs": Vector2(297.0, -48.0), "the hall's terrace": Vector2(293.6, -42.4), "the lookout": Vector2(311.4, -35.4), "the passengers' square": Vector2(297.0, -62.0), "the passengers' pier": Vector2(297.0, -84.0), "the gangway": Vector2(297.0, -100.0), "the freight pier": Vector2(206.0, -88.0),
	"the east pier": Vector2(338.0, -49.3), "the brook's bridge": Vector2(316.0, -49.45), "a snowy corner": Vector2(275.6, -58.0), "the hall's floor": Vector2(296.0, -34.4), "the ticket office": Vector2(279.6, -66.6)}
var h: Node3D; var bad := 0; var done := 0; var walkers := []; var space: PhysicsDirectSpaceState3D


class Walker extends CharacterBody3D:
	const STEP := preload("res://scripts/step_up.gd")
	var called := ""; var way := []; var k := 1; var best := INF; var stuck := 0; var result := ""; var air := 0; var island; var off := 0.0; var low := INF; var high := -INF; var ticks := 0; var from_y := INF
	func _physics_process(dt: float) -> void:
		var want := Vector2.ZERO; ticks += 1
		if not way.is_empty() and result == "" and ticks > 20:
			var d: Vector2 = way[k] - Vector2(global_position.x, global_position.z)
			if d.length() < 0.35:
				k += 1; best = INF; stuck = 0
				if k >= way.size(): result = "ok"
			else:
				want = d.normalized() * 0.8 * 6.5; if d.length() < best - 0.03: best = d.length(); stuck = 0
				else: stuck += 1
				if stuck > 110:
					result = "stuck at %s on the way to %s" % [global_position.snappedf(0.1), way[k]]
					for i in get_slide_collision_count(): var c := get_slide_collision(i); result += "\n        against %s/%s, facing %s" % [c.get_collider().get_parent().name, c.get_collider().name, c.get_normal().snappedf(0.01)]
			if global_position.y < 20.0: result = "fell off near %s" % way[mini(k, way.size() - 1)]
		var f := Vector2(velocity.x, velocity.z).move_toward(want, (45.0 if is_on_floor() else 24.0) * dt); velocity.x = f.x; velocity.z = f.y; velocity.y -= 30.0 * dt; var before := Vector2(velocity.x, velocity.z); move_and_slide(); STEP.over(self, before, get_child(0).shape.size.x * 0.5, dt)
		if way.is_empty() and ticks > 40:
			if from_y == INF: from_y = global_position.y - island.position.y; off = 0.0
			var y: float = global_position.y - island.position.y; low = minf(low, y); high = maxf(high, y); if not is_on_floor(): air += 1


func _initialize() -> void: create_timer(400.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1; if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)


func floor_at(p: Vector2, from: float, down: float) -> float: var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, from, p.y), Vector3(p.x, from - down, p.y), 1)); return r.position.y if not r.is_empty() else -INF


func walker(called: String, wide: float, at: Vector2, way := []) -> Walker:
	var w := Walker.new(); w.called = called; w.way = way; w.island = h.island; w.floor_snap_length = 0.6; w.floor_max_angle = deg_to_rad(50.0); w.collision_layer = 0; w.collision_mask = 1; w.process_physics_priority = 0
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(wide, 1.2, wide); c.shape = s; c.position.y = 0.6; w.add_child(c); root.add_child(w); var guess: float = h.top(at.x, at.y) if h.top(at.x, at.y) > 0.0 else 34.0
	var y := floor_at(at, UP.get(called, maxf(guess, 34.4) + 1.6) + h.island.position.y, 9.0); w.global_position = Vector3(at.x, y + 0.1, at.y); walkers.append(w); return w
const UP := {"back up the ramp": 42.6, "the ramp": 42.5, "back up the great stairs": 43.2, "back up to the lookout": 49.6, "up to the lookout": 43.2, "the lookout": 49.6, "the hall's floor": 43.6, "the ticket office": 39.2, "the great stairs": 42.5, "back up to the flying club": 39.2,
	"out to the passengers' gangway": 39.0, "back out to the passengers' gangway": 39.0, "the passengers' pier": 39.0, "the gangway": 39.0, "the east pier": 39.0, "back out on the east pier": 39.0}


func run() -> void:
	h = load("res://scripts/world/sky_harbour.gd").new().build(null, false); root.add_child(h); h._look = INF; for i in 3: await physics_frame
	space = root.world_3d.direct_space_state
	# the bridge from the shore, at the top of the rise and at the bottom of the fall
	h.set_physics_process(false)
	for phase in [0.25, 0.75, 0.0]:
		h.set_bob_phase(phase); await physics_frame; await physics_frame; var line: PackedVector3Array = h.bridges[1]; var end: Vector3 = h.hinge.transform * line[-1]; var start: Vector3 = h.hinge.transform * line[0]
		check(absf(end.y - (h.ASHORE[1].y + h.island.position.y)) < 0.12 and start.distance_to(line[0]) < 0.1, "the wind bridge meets the island %.1f m up or down (%.2f apart)" % [h.island.position.y, end.y - h.ASHORE[1].y - h.island.position.y])
		for q: Vector3 in [h.SADDLE, h.FREIGHT[0], h.FREIGHT[1]]:                       # nothing solid where a dolphin lies: under the saddle, along her back, and out over her wings
			var way: Vector3 = Vector3(0, 0, -1) if q != h.FREIGHT[1] else Vector3(1, 0, 0); var side := Vector3(way.z, 0, -way.x); var hit := ""
			for z in range(-6, 14, 2): for x in [-12.0, -6.0, 0.0, 6.0, 12.0]:
				var p: Vector3 = q + way * float(z) + side * x + Vector3.UP * (h.island.position.y - 2.5); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 16.0, 1)); if not r.is_empty() and hit == "" and absf(x) < 7.0: hit = "%s at %s" % [r.collider.name, r.position.snappedf(0.1)]
			check(hit == "", "room for a dolphin at %s %s" % [q.snappedf(1.0), hit])
	h.set_physics_process(true); walkers.clear()
	for k in STAND: walker(k, 0.9 if walkers.size() % 2 else 1.1, STAND[k])
	for k in WAYS: for wide in [0.9, 1.1]: walker(k, wide, WAYS[k][0], WAYS[k]); var home: Array = WAYS[k].duplicate(); home.reverse(); walker("back " + k, wide, home[0], home)
	for i in 60 * 26: await physics_frame
	for w: Walker in walkers:
		if w.way.is_empty(): check(w.high - w.low < (1.3 if w.called == "the wind bridge" else 0.16) and w.air < 12, "stands on %s right through it (moves %.2f, in the air for %d of %d)" % [w.called, w.high - w.low, w.air, w.ticks])
		else: check(w.result == "ok", "%s, %.1f m wide %s" % [w.called, w.get_child(0).shape.size.x, w.result if w.result != "ok" else ""])
	# nothing that followed the ground over the edge
	for f in h.place.FENCES:
		var worst := 0.0; var where := Vector2.ZERO; var yard: float = h.plan().isles[f[0]].top
		for i in f[1].size() - 1:
			for k in 21: var p: Vector2 = f[1][i].lerp(f[1][i + 1], k / 20.0); var off: float = absf(h.top(p.x, p.y) - yard); if off > worst: worst = off; where = p
		check(worst < 1.3, "the fence by %s stays on the island (%.1f m off at %s)" % [f[1][0], worst, where.snappedf(0.1)])
	for q in h.place.THINGS: var yard: float = h.top(q[3].x, q[3].y); check([h.plan().isles.a.top, h.plan().isles.b.top].any(func(y): return absf(y - yard) < 0.5 or absf(y + 2.9 - yard) < 0.5 or absf(y + 4.2 - yard) < 0.5), "the %s stands on level ground (%.1f)" % [q[1], yard])
	print("FLOATING HARBOUR %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)
