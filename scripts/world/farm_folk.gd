extends RefCounted
## Who lives on the farm terraces (docs/farm-terraces.md): the cow folk, with Carl's build and coats and jobs of their own, and the four who were here before them.
##
## Cow tipping: four of them sleep standing up, in a row, at the top of the farm. Run into one, or butt her, and over she goes, stiff as a board, and takes the
## next one with her if you hit her the right way. Then they get up, and have something to say about it.
## The Leaky Delivery: Butter Bean carries water up from the well to the barn, all day. It's never there when he is.
## The haystack snores. That's Brother Bo.
## The dinner bell: ring it, and everybody who's awake drops what they're doing and comes running. There's no dinner.

const FARM := preload("res://scripts/world/farm_land.gd")
const FINISH := preload("res://scripts/visual/wind_bell_cow_finish.gd")
const SLEEPERS := [["Dozy Lu", 1.46, 0.94, Vector2(75.0, 12.6)], ["Big Nap", 1.66, 0.76, Vector2(76.75, 12.6)], ["Sister Snooze", 1.50, 1.04, Vector2(78.45, 12.6)], ["Five More Minutes", 1.40, 1.18, Vector2(80.05, 12.6)]]
const UP_AGAIN := ["Every. Single. Day.", "I was having the one with the clover.", "Who DOES that?", "Timber. Very funny.", "I sleep like this so I DON'T fall over.", "My good side, too.", "You tell nobody.", "I'm telling Carl."]
## name, height, pitch, coat, job, [[where, doing what, how long, facing (degrees)], ...], what they say
const COWS := [
	["Auntie Clover", 1.44, 1.10, 1, "dairy farmer", [[Vector2(59.8, 25.4), "cow_mill", 6.0, 180.0], [Vector2(57.0, 26.6), "view", 2.5, 90.0], [Vector2(53.2, 26.2), "cow_feed", 4.0, 180.0]], ["Milk, butter, cheese, and one yoghurt that answers back.", "Carl? He moved up the mountain for the quiet. We're very proud. We're also very loud."]],
	["Hooftread", 1.70, 0.72, 4, "porter", [[Vector2(69.0, 42.6), "cow_feed", 6.0, 230.0], [Vector2(70.6, 45.2), "view", 2.0, 90.0], [Vector2(69.2, 40.9), "cow_mill", 5.0, 200.0]], ["Built that barn myself. It leans because I lean.", "If the haystack snores, leave it be. It's had a long week."]],
	["Daisy Wu", 1.52, 1.02, 5, "terrace gardener", [[Vector2(91.4, 35.6), "cow_feed", 5.0, 20.0], [Vector2(91.4, 31.0), "view", 3.0, 270.0], [Vector2(91.6, 28.6), "cow_mill", 4.0, 120.0]], ["That's a wolf. Terrifying, isn't it? I sewed the ears on.", "Mind the carrots. They're counted."]],
]
const WATER_ROUND := [Vector2(49.4, 21.4), Vector2(50.6, 26.4), Vector2(54.8, 29.8), Vector2(60.0, 30.4), Vector2(62.5, 34.0), Vector2(62.1, 38.6), Vector2(65.0, 41.6), Vector2(66.6, 44.0)]
const NO_DINNER := ["There's no dinner.", "Who rang that?", "That's not dinner. That's a goat.", "I RAN for this.", "Every time. I fall for it every time."]
const EMPTY := ["Full when I left!", "...Where does it all GO?", "It's evaporation. It's a dry mountain.", "Right. Again."]


## One of the cow folk: as the mountain's other locals, but she can be tipped over.
class Cow extends "res://scripts/mountain_locals.gd".Resident:
	const WAKES := 26.0
	var sleeper := false; var bed := Vector3.ZERO; var awake_until := 0.0; var tipped := 0; var row: Array = []
	var _tip := -1.0; var _way := Vector3.RIGHT; var _by: Node3D; var _stood: Transform3D; var _passed := false; var _snore := 0.0; var paid := {}        # (whose purse has had it today: the row shares one list)

	var _dinner := -1.0; var _not_again := 0.0; var _table := Vector3.ZERO; var called := 0

	## The bell went.
	func dinner(at: Vector3, i: int) -> void:
		if _tip >= 0.0 or clock < _not_again: return                      # (they won't fall for it twice running)
		if asleep(): if i % 2 == 0: say(["Save me some.", "Five more minutes..."][i / 2 % 2]); return
		called += 1; _dinner = clock + 9.0 + i * 0.35; _not_again = _dinner + 25.0; var a := TAU * i / 7.0 + 0.5; _table = at + Vector3(sin(a), 0, cos(a)) * 2.3; load("res://scripts/anime.gd").emote(self, "sparkle", 1.2); act_until = 0.0
		if i % 3 == 0: say(["Dinner!", "DINNER?", "Is it hay? I hope it's hay."][i / 3 % 3])

	func _think(dt: float) -> Vector3:
		if _dinner < 0.0: return super(dt)
		if clock > _dinner:
			_dinner = -1.0; load("res://scripts/anime.gd").emote(self, "anger", 1.0); say(NO_DINNER[randi() % NO_DINNER.size()]); return Vector3.ZERO
		var to := _table - global_position; to.y = 0.0
		if to.length() < 0.5: state = "idle"; return Vector3.ZERO
		state = "walk"; return to.normalized() * 3.6

	func asleep() -> bool: return sleeper and _tip < 0.0 and clock > awake_until

	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void:
		if _tip >= 0.0: return
		if sleeper: tip(dir, by)
		else: super(dir, force, by)

	## Over she goes.
	func tip(dir: Vector3, by: Node3D = null) -> void:
		if puppet or _tip >= 0.0: return
		dir.y = 0.0; _way = dir.normalized() if dir.length() > 0.01 else Vector3.RIGHT; _by = by; _tip = 0.0; _passed = false; _stood = model_root.transform; velocity = Vector3.ZERO; tipped += 1; hits += 1
		if anim: anim.pause()                                                # (stiff as a board)
		var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(load("res://assets/audio/farm/moo_tip.ogg"), global_position + Vector3.UP, -3.0, 1.5 / height * randf_range(0.94, 1.06), "SFX", 1.0, 9.0)
		load("res://scripts/anime.gd").emote(self, "shock", 1.0)

	func _physics_process(dt: float) -> void:
		if puppet:super(dt);return
		if stream_visual and not has_visual():clock+=dt;return
		if _tip >= 0.0: clock += dt; _fall(dt); return
		if sleeper and clock > awake_until:
			for p in folk.pets():
				var to: Vector3 = global_position - p.global_position
				if absf(to.y) > 1.2 or Vector2(to.x, to.z).length() > 0.62 + 0.30 * height: continue
				var v: Vector3 = p.velocity; v.y = 0.0; to.y = 0.0
				if v.length() > 3.2 and v.normalized().dot(to.normalized()) > 0.35: tip(v, p); return
			_snore -= dt
			if _snore <= 0.0: _snore = randf_range(3.2, 4.4); load("res://scripts/anime.gd").emote(self, "zzz", 1.6)
		super(dt)

	## A wobble, the fall, a bounce, a lie-down, one go at getting up that doesn't work and one that does.
	func _fall(dt: float) -> void:
		var was := _tip; _tip += dt; var t := _tip; var a := 0.0
		if t < 0.42: a = 0.11 * sin(t * 15.0) + 0.16 * t
		elif t < 0.98: a = lerpf(0.09, 1.0, pow((t - 0.42) / 0.56, 2.3))
		elif t < 1.30: a = 1.0 - 0.10 * sin(PI * (t - 0.98) / 0.32)
		elif t < 4.6: a = 1.0 - 0.012 * maxf(0.0, sin(t * 5.0))
		elif t < 5.5: a = 1.0 - 0.36 * sin(PI * (t - 4.6) / 0.9)
		elif t < 5.9: a = 1.0
		else: a = 1.0 - smoothstep(0.0, 1.0, (t - 5.9) / 0.9) * 1.0 + 0.10 * sin(PI * clampf((t - 6.4) / 0.6, 0.0, 1.0)) * -1.0
		var side := (global_basis.inverse() * _way); side.y = 0.0; side = side.normalized(); var turn := Basis(Vector3.UP.cross(side).normalized(), a * PI * 0.5)
		model_root.transform = Transform3D(turn, Vector3.UP * sin(clampf(a, 0.0, 1.0) * PI * 0.5) * 0.24 * height + side * 0.10 * a) * _stood
		if was < 0.72 and t >= 0.72: _next_one()
		if was < 0.98 and t >= 0.98: _landed()
		if was < 1.7 and t >= 1.7: load("res://scripts/anime.gd").emote(self, "dizzy", 2.4)
		if t >= 6.9:
			_tip = -1.0; model_root.transform = _stood; awake_until = clock + WAKES + randf() * 6.0
			if anim: anim.play()
			load("res://scripts/anime.gd").emote(self, "anger", 1.2); say(UP_AGAIN[randi() % UP_AGAIN.size()])

	## Whoever's standing where she's going goes too.
	func _next_one() -> void:
		for other in row:
			if other == self or not other.asleep(): continue
			var to: Vector3 = other.global_position - global_position; to.y = 0.0
			if to.length() < 2.3 and to.normalized().dot(_way) > 0.72: other.tip(to, _by); _passed = true

	func _landed() -> void:
		var at := global_position + _way * height * 0.6; var sfx := get_node_or_null("/root/Sfx")
		if sfx: sfx.play("thud", at, 1.0, 0.8, 0.5); sfx.rumble_at(at, 0.35, 9.0)
		load("res://scripts/effects/bits.gd").of(self).burst(at + Vector3.UP * 0.1, "dust", Color(0.62, 0.55, 0.42), 14)
		if _passed or _by == null or not is_instance_valid(_by) or not "controlled" in _by: return
		var game := get_node_or_null("/root/Game"); var slot: int = game.wallet_owner(_by) if game else 0       # the last one down: what was in her apron goes to whoever started it, once a day each
		if slot < 1: return
		var down: int = row.filter(func(c): return c._tip >= 0.0).size(); var day := int(clock / 420.0)
		if paid.get(slot, -1) == day: return
		paid[slot] = day; game.add_gold(maxi(1, down), slot); load("res://scripts/anime.gd").emote(_by, "sparkle", 1.4)
		if sfx: sfx.play("pop", at, 0.0, 1.5)
		if down >= row.size() and folk and folk.main and folk.main.get("narrator"): folk.main.narrator.beat("cow_dominoes", _by)


## The one with the yoke. The buckets are full at the well and empty at the barn, and there's a wet trail in between.
class Carrier extends Cow:
	var full := 1.0; var buckets: Array = []; var drips: Array = []; var _leg := 0; var _pause := 0.0; var trips := 0

	func _think(dt: float) -> Vector3:
		if _dinner >= 0.0: return super(dt)
		var to: Vector3 = routine[_leg][0] - global_position; to.y = 0.0
		for d in drips: d.emitting = full > 0.02 and _pause <= 0.0 and _leg > 0
		if _pause > 0.0:
			_pause -= dt; state = "idle"
			if _pause <= 0.0 and _leg == 0: full = 1.0; _pour()
			if _pause <= 0.0: _leg = (_leg + 1) % routine.size()
			return Vector3.ZERO
		if to.length() < 0.45:
			if routine[_leg][1] == "well": _pause = 4.0; facing = routine[_leg][3]; return Vector3.ZERO
			if routine[_leg][1] == "barn": _pause = 4.5; trips += 1; full = 0.0; _pour(); say(EMPTY[trips % EMPTY.size()]); load("res://scripts/anime.gd").emote(self, "sweat", 1.4); return Vector3.ZERO
			_leg = (_leg + 1) % routine.size(); return Vector3.ZERO
		if full > 0.0 and _leg > 0 and _leg <= routine.size() / 2: full = maxf(0.0, full - dt * 0.037); _pour()
		state = "walk"; return to.normalized() * speed

	func _pour() -> void: for b in buckets: b.position.y = lerpf(-0.13, 0.10, full); b.visible = full > 0.03


static func build(folk: Node, place: Node3D) -> Array:
	var all := []; var row := []; var paid := {}; var deg := func(a: float) -> float: return deg_to_rad(a)
	for q in SLEEPERS:
		var c := _cow(folk, Cow.new(), q[0], q[1], q[2], all.size() + 2, "dairy farmer", [[q[3], "idle", 99.0, 0.0]], UP_AGAIN); c.sleeper = true; c.row = row; c.paid = paid; row.append(c); all.append(c)
	for q in COWS: all.append(_cow(folk, Cow.new(), q[0], q[1], q[2], q[3], q[4], q[5].map(func(s): return [s[0], s[1], s[2], deg.call(s[3])]), q[6]))
	var round_ := []; for i in WATER_ROUND.size(): round_.append([WATER_ROUND[i], "well" if i == 0 else "barn" if i == WATER_ROUND.size() - 1 else "walk", 1.0, PI if i == 0 else PI * 0.5])
	for i in range(WATER_ROUND.size() - 2, 0, -1): round_.append([WATER_ROUND[i], "walk", 1.0, 0.0])
	var bean := _cow(folk, Carrier.new(), "Butter Bean", 1.50, 0.98, 6, "", round_, ["Best water on the mountain. You'll taste it. Any day now.", "They're good buckets. They were my grandfather's. So are the holes."]) as Carrier; _yoke(bean); all.append(bean)
	if place.made.has("Bell"): place.made.Bell.rung.connect(func(hard: float, by: Node) -> void: if by != null and hard > 0.2: for i in all.size(): if all[i] is Cow: all[i].dinner(place.made.Bell.global_position, i))
	# and the ones who were here before
	var local := func(name_: String, model: String, height: float, at: Vector2, voice: String, pitch: float, roam: float) -> Node: return folk._add({"name": name_, "role": "local", "model": model, "height": height, "at": FARM_AT(at), "voice": voice, "pitch": pitch, "roam": roam, "speed": 0.9})
	all.append(local.call("Little Lin", "ratkid", 0.55, Vector2(70.0, 48.2), "rat", 1.45, 2.2)); all.append(local.call("Auntie Mei", "ram", 1.05, Vector2(55.4, 26.0), "ram", 0.9, 1.6)); all.append(local.call("Old Shu", "rat", 0.9, Vector2(71.4, 6.0), "rat", 0.8, 1.0))
	var bo = local.call("Brother Bo", "gomez", 1.15, Vector2(69.0, 48.0), "gomez", 0.85, 0.0); all.append(bo)
	if place.made.has("Haystack"): _snorer(bo, place.made.Haystack)
	return all


static func FARM_AT(p: Vector2) -> Vector3: return Vector3(p.x, FARM.ground_y(p.x, p.y), p.y)


static func _cow(folk: Node, n: Cow, title: String, height: float, pitch: float, look: int, job: String, stops: Array, words: Array) -> Cow:
	var round_ := []; for q in stops: round_.append([FARM_AT(q[0]), q[1], q[2], q[3]])
	n.setup({"name": title, "role": "cowfolk", "model": "carl", "height": height, "at": round_[0][0], "voice": "carl", "pitch": pitch, "roam": 0.0, "speed": 1.05, "vary": false}, folk)
	n.lines.assign(words); n.routine = round_; n.collision_layer = 0; n.facing = round_[0][3]; n.next_line = INF; n.extra["routine_reach"] = 0.46
	folk.add_child(n); folk.all.append(n); folk.by_name[title] = n
	n.on_visual_ready(func(m):
		FINISH.apply(m,look)
		if job!="":FINISH.attach_job_wear(m,job,look))
	return n


static func _yoke(n: Carrier) -> void:
	var MAKER = load("res://scripts/buildings/building_maker.gd"); var it: Node3D = MAKER.own("a yoke and two buckets", {"style": "workshop", "seed": 1, "place": {"snow": 0.0}}, func(s, _r, _l, _p):
		s.tube(PackedVector3Array([Vector3(-0.86, 0.0, 0), Vector3(-0.4, 0.08, 0), Vector3(0, 0.10, 0), Vector3(0.4, 0.08, 0), Vector3(0.86, 0.0, 0)]), 0.035, "wood", 7)
		for k in [-1.0, 1.0]:
			for q in [[0.13, 0.0], [-0.13, 0.0], [0.0, 0.13]]: s.tube(PackedVector3Array([Vector3(k * 0.82, 0.0, 0), Vector3(k * 0.82 + q[0], -0.52, q[1])]), 0.008, "straw", 4)
			s.turned(PackedVector2Array([Vector2(0, -0.80), Vector2(0.13, -0.80), Vector2(0.165, -0.50), Vector2(0.15, -0.50), Vector2(0.12, -0.77)]), Vector3(k * 0.82, 0, 0), "wood", 14)
			for y in [-0.72, -0.57]: s.turned(PackedVector2Array([Vector2(0.138 + (y + 0.80) * 0.11, y - 0.012), Vector2(0.146 + (y + 0.80) * 0.11, y), Vector2(0.138 + (y + 0.80) * 0.11, y + 0.012)]), Vector3(k * 0.82, 0, 0), "bronze", 14), 26.0)
	it.position = Vector3(0, n.height * 0.80, -0.06); n.model_root.add_child(it)
	var wet := StandardMaterial3D.new(); wet.albedo_color = Color(0.30, 0.52, 0.56); wet.roughness = 0.06; wet.metallic_specular = 0.8
	for k in [-1.0, 1.0]:
		var top := MeshInstance3D.new(); var disc := CylinderMesh.new(); disc.top_radius = 0.142; disc.bottom_radius = 0.13; disc.height = 0.02; disc.radial_segments = 14; disc.material = wet; top.mesh = disc; top.visibility_range_end = 22.0; var hang := Node3D.new(); hang.position = Vector3(k * 0.82, -0.65, 0); it.add_child(hang); hang.add_child(top); n.buckets.append(top)
		var d := CPUParticles3D.new(); d.amount = 7; d.lifetime = 0.5; d.local_coords = false; d.gravity = Vector3(0, -9.8, 0); d.direction = Vector3.DOWN; d.spread = 14.0; d.initial_velocity_min = 0.1; d.initial_velocity_max = 0.4; var drop := SphereMesh.new(); drop.radius = 0.016; drop.height = 0.05; drop.radial_segments = 5; drop.rings = 3; drop.material = wet; d.mesh = drop; d.position = Vector3(k * 0.82, -0.80, 0); d.visibility_range_end = 26.0; it.add_child(d); n.drips.append(d)
	n._pour()


## Brother Bo, in the haystack: his feet stick out, and it goes up and down.
static func _snorer(bo: Node, stack: Node3D) -> void:
	var at: Vector3 = stack.to_global(Vector3(0, 0.0, 1.62)); bo.global_position = at; bo.home = at; bo.facing = PI; bo.collision_layer = 0; bo.next_line = INF; bo.routine = [[at, "sleep", 99.0, PI]]
	var beat := Node3D.new(); beat.name = "Snoring"; beat.set_script(load("res://scripts/world/farm_snore.gd")); beat.set("stack", stack); beat.set("who", bo); stack.get_parent().add_child(beat); beat.global_position = stack.global_position + Vector3.UP * 0.8
