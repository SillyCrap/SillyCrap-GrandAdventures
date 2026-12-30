extends RefCounted
## Who lives in the monks' forest (docs/monk-forest.md). Eight goats and eight llamas, Stiffles' and Larry's kin with everything they'd carried taken off them and a robe put on
## (the owner, Dec 30; scripts/visual/monk_wear.gd), and a rat with the towels.
## The five who've always walked it have a job each now: Brother Jun, who floats (nearly); Brother Pine, who sweeps, and the wind, who doesn't; Sister Mei at the censer; Brother Moss, who took a vow
## of silence; and Novice Cloud, who's counting the steps. Whoever's new goes by what they do (docs/NAMES.md): the Statue Champion, among the stone goats since spring; the Teacher and three
## who aren't listening; four in the bath; the Pilgrim; and two who sit with the big one under the trees.

const LAND := preload("res://scripts/world/monk_land.gd")
const GROVE := preload("res://scripts/world/monk_grove.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const ANIME := "res://scripts/anime.gd"
const WEAR := preload("res://scripts/visual/monk_wear.gd")
## Who isn't in plain saffron, and whose coat's another colour (0 as Stiffles and Larry have it, 1 greyer, 2 paler, 3 browner).
const WEARS := {"Brother Jun": ["brother", 2], "Sister Mei": ["brother", 3], "Novice Cloud": ["novice", 2], "The Statue Champion": ["brother", 0], "The First Pupil": ["novice", 1], "The Third Pupil": ["novice", 3], "The Third Bather": ["brother", 1], "The Quiet One": ["brother", 0],
	"Brother Pine": ["brother", 1], "Brother Moss": ["brother", 3], "The Teacher": ["teacher", 1], "The Second Pupil": ["novice", 0], "The First Bather": ["pilgrim", 2], "The Second Bather": ["brother", 3], "The Pilgrim": ["pilgrim", 0], "The Other Quiet One": ["brother", 2]}
const CLASS := Vector2(-53.6, -455.6)                           # (where the Teacher stands, with his back to the hall)
const SWEEPS := [Vector2(-64.6, -455.0), Vector2(-66.4, -453.8), Vector2(-65.0, -456.6)]
const PILE := Vector2(-63.4, -453.6)
const BATHERS := [["The First Bather", "llama", 1.38, Vector2(-99.6, -478.4), 20.0, 0.80, ["It's not hot. It's 'attentive'.", "I came for a weekend. What year is it?", "There's room. There's always room. Mind the tail."]],
	["The Second Bather", "llama", 1.44, Vector2(-102.4, -474.4), 90.0, 0.86, ["Bubbles? What bubbles. That's the spring.", "...All right, some of it's the spring.", "Shhh. I'm marinating."]],
	["The Third Bather", "goat", 1.05, Vector2(-97.0, -471.8), 200.0, 0.95, ["My beard's never been this clean. Or this long.", "The trick is never to get out. Out is cold.", "They found this pool by falling in it. It's a very old tradition."]],
	["The Towel Monk", "ratkid", 0.66, Vector2(-92.9, -473.4), -80.0, 0.0, ["Towel? ...That's a robe. That's also a robe.", "Five sandals. FIVE. I count them every night.", "Hooves off the soap."]]]
const HUSH := ["SHHH!", "Shhhh.", "SHHHHH!!", "Shh! ...sorry. Shh.", "QUIET!", "We've got a SIGN!"]


static func _on(p: Vector2, up := 0.03) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
static func _add(folk, n, title: String, model: String, height: float, at: Vector3, voice: String, pitch: float, face: float, says: Array): return load("res://scripts/world/canyon_folk.gd")._add(folk, n, title, model, height, at, voice, pitch, face, says)
static func _way(line: Array) -> Array: return line.map(func(p): return _on(Vector2(p.x, p.z)))


static func build(folk, place: Node3D) -> Array:
	var all := []; var made: Dictionary = place.made; var D := func(a: float) -> float: return deg_to_rad(a)
	# the five
	var jun = _add(folk, Floating.new(), "Brother Jun", "goat", 1.06, _on(Vector2(-47.6, -456.4)), "ram", 0.92, D.call(-30.0), ["I'm not floating. I'm just not sitting.", "Eleven years. Forty centimetres. You do the sums.", "Don't poke. It's very delicate, what I'm d--", "It's mostly breathing. And the bowl."]); all.append(jun); _cushion(place, Vector2(-47.6, -456.4), "cloth")
	var pine = _add(folk, Sweeper.new(), "Brother Pine", "llama", 1.40, _on(SWEEPS[0]), "alpaca", 0.97, D.call(-40.0), ["Every day I sweep it up. Every day it comes back. We understand each other.", "It isn't about the leaves. ...It's a bit about the leaves.", "Walk round. ROUND."]); all.append(pine)
	var leaves := Leaves.new(); leaves.name = "Leaves"; leaves.position = _on(PILE, 0.02); place.add_child(leaves); made["Leaves"] = leaves; leaves.sweeper = pine; pine.leaves = leaves
	all.append(_add(folk, null, "Sister Mei", "goat", 1.02, _on(GROVE.CENSER + Vector2(-1.5, -1.0)), "ram", 1.18, D.call(60.0), ["It's incense. ...It's mostly incense.", "Breathe in. Hold it. Hold it. Now, what were we talking about?", "It's never gone out. Neither have I, much.", "Stand there a minute. Everything's funnier over there."]))
	var moss = _add(folk, null, "Brother Moss", "llama", 1.36, _on(Vector2(GROVE.GONG.x - 1.9, GROVE.GONG.z + 1.7)), "alpaca", 1.02, D.call(40.0), ["I took a vow of silence. I'm not very good at it.", "I haven't said a word since breakfast. Apart from these. And those.", "Shh. Listen. ...That's me not talking. Lovely, isn't it?", "They gave me the sign to look after. It keeps falling over."]); all.append(moss)
	var cloud = _add(folk, Counter.new(), "Novice Cloud", "goat", 0.90, _on(Vector2(LAND.STAIRS[1].x, LAND.STAIRS[1].z)), "ram", 1.30, 0.0, ["Forty-one, forty-two... hello! ...Oh no.", "They asked me how many steps there are. That was in March.", "One. Two. No, I did two. One."]); cloud.routine = _steps(); all.append(cloud)
	# in the row, fifth along
	var spot: Vector2 = GROVE.ROW[GROVE.TAKEN]; var champion = _add(folk, Statue.new(), "The Statue Champion", "goat", 1.12, _on(spot), "ram", 0.88, D.call(-6.0), []); all.append(champion); made["StatueChampion"] = champion
	# the lesson
	all.append(_add(folk, Teacher.new(), "The Teacher", "llama", 1.58, _on(CLASS), "alpaca", 0.76, 0.0, ["Empty your mind. ...Some of you are ahead of the rest.", "What is the sound of one hoof clapping? It's 'clop'. Next question.", "The mountain does not hurry. You there, stop hurrying.", "Today, nothing. Tomorrow, more of it."]))
	for i in 3:
		var p := CLASS + Vector2(-2.0 + 2.0 * i, 3.1 + 0.4 * (i % 2)); _cushion(place, p, ["cloth_blue", "cloth", "cloth_green"][i]); var n = _add(folk, Sleeper.new(), ["The First Pupil", "The Second Pupil", "The Third Pupil"][i], ["goat", "llama", "goat"][i], [1.0, 1.32, 1.08][i], _on(p, 0.12), ["ram", "alpaca", "ram"][i], [1.1, 1.05, 0.9][i], PI + [0.2, 0.0, -0.2][i], [["I wasn't asleep. I was emptying my mind.", "Is it lunch? It feels like lunch."], ["Zz-- the MOUNTAIN! ...What was the question?", "I've reached nothing. It's nice. There's a chair."], ["Shh, I'm nearly not here.", "My leg's gone. I haven't told him."]][i]); n.after = i * 1.3; all.append(n)
	# in the hot water, up to the neck
	for q in BATHERS:
		var foot := _on(q[3])
		if q[5] > 0.0: foot.y = LAND.BATH_Y - q[2] * q[5] * 0.62
		var n = _add(folk, Bather.new() if q[5] > 0.0 else null, q[0], q[1], q[2], foot, {"ratkid": "rat", "llama": "alpaca"}.get(q[1], "ram"), 1.35 if q[1] == "ratkid" else 0.9, D.call(q[4]), q[6]); all.append(n)
	# the road, end to end
	var road := _way(LAND.ROAD); road.append_array(_way(LAND.ROAD_ON)); var stops := []; var there_and_back := road.duplicate(); for k in range(road.size() - 2, 0, -1): there_and_back.append(road[k])
	for k in there_and_back.size(): var p: Vector3 = there_and_back[k]; p.y = maxf(p.y, _over(p)); stops.append([p + Vector3(0.7, 0, 0.5), "view" if k in [7, 12] else "walk", 6.0 if k in [7, 12] else 0.2])
	var pilgrim = _add(folk, null, "The Pilgrim", "llama", 1.42, stops[0][0], "alpaca", 0.95, 0.0, ["I've walked nine hundred miles to be here. I've left the stove on.", "I asked how far it was. They said 'exactly'.", "Have you tried the bath? I've tried the bath. I'm going back to the bath."]); pilgrim.routine = stops; all.append(pilgrim)
	# with the big one, under the trees
	for i in 2: var p: Vector2 = [Vector2(-22.6, -428.6), Vector2(-16.2, -428.8)][i]; _cushion(place, p, ["cloth", "cloth_blue"][i]); var n = _add(folk, load("res://scripts/world/city_folk.gd").Sitter.new(), ["The Quiet One", "The Other Quiet One"][i], ["goat", "llama"][i], [1.05, 1.38][i], _on(p, 0.12), ["ram", "alpaca"][i], [0.9, 0.8][i], [0.35, -0.35][i] + PI, []); n.extra["quiet_meditation"] = true; all.append(n)
	for n in all: if WEARS.has(n.char_name): var w: Array = WEARS[n.char_name]; WEAR.dress(n, {"order": w[0], "coat": w[1], "wet": 1.0 if n is Bather else 0.0})
	# QUIET
	var shush := Shush.new(); shush.name = "Shush"; shush.who = [moss, jun, pine, all[2]]; shush.sign_keeper = moss; place.add_child(shush); made["Shush"] = shush; if made.has("QuietGong"): made.QuietGong.gone.connect(shush.heard)
	if made.has("EveningBell"): made.EveningBell.rung.connect(shush.rung)
	return all


## The bridge goes up and comes down again.
static func _over(p: Vector3) -> float:
	var a: Vector3 = LAND.BRIDGE[0]; var b: Vector3 = LAND.BRIDGE[1]; var way := Vector2(b.x - a.x, b.z - a.z); var long := way.length(); var x := (Vector2(p.x - a.x, p.z - a.z)).dot(way / long); if x < 0.0 or x > long: return -INF
	return (a.y + b.y) * 0.5 + load("res://scripts/buildings/moon_bridge.gd").deck(x - long * 0.5, long, b.y - a.y, 1.25)


static func _steps() -> Array:
	var line := _way(LAND.STAIRS); line.append_array(_way(LAND.STAIRS_2.slice(1))); var out := []; for p in line: out.append([p, "walk", 0.1])
	out[-1][1] = "view"; out[-1][2] = 3.0; for k in range(line.size() - 2, 0, -1): out.append([line[k], "walk", 0.1])
	out[0][1] = "view"; out[0][2] = 3.0; return out


static func _cushion(place: Node3D, p: Vector2, cloth: String) -> void:
	var n := MAKER.own("monk's cushion %s" % cloth, {"style": "temple", "seed": 2, "place": {"snow": 0.0}, "age": 0.3}, func(s, _r, _look, _p):
		s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.40, 0.0), Vector2(0.47, 0.05), Vector2(0.45, 0.10), Vector2(0.30, 0.135), Vector2(0.0, 0.12)]), Vector3.ZERO, cloth, 18), 40.0)
	n.name = "Cushion"; n.position = _on(p, 0.0); place.add_child(n)


# ------------------------------------------------------------------------------------------- the five

## He really does. Forty centimetres, turning a little. A poke, and he's sitting like everybody else.
class Floating extends "res://scripts/world/city_life.gd".Fixed:
	const HIGH := 0.42; const AGAIN := 6.5
	const SAID := ["Almost had it.", "THAT was my personal best.", "I forgive you. In about an hour.", "Ow. My aura."]
	var up := 0.0; var _wait := 0.0; var fell := 0; var _fast := 0.0
	func _where(dt: float) -> Vector3:
		pose = "crouch"; _wait = maxf(_wait - dt, 0.0)
		if _wait > 0.0:
			if up > 0.0: _fast += 9.8 * dt; up = maxf(up - _fast * dt, 0.0); if up <= 0.0: _plop()
		else: _fast = 0.0; up = move_toward(up, HIGH, dt * 0.085)
		return routine[0][0] + Vector3.UP * (0.12 + up + sin(clock * 1.3) * 0.035 * up / HIGH)
	func _look() -> float: return float(routine[0][3]) + sin(clock * 0.37) * 0.35 * up / HIGH
	func _plop() -> void:
		squash = -0.4; fell += 1; var s := get_node_or_null("/root/Sfx"); if s: s.play_near("squish", global_position, 18.0, -8.0, 0.8)
		load("res://scripts/anime.gd").emote(self, "anger", 1.0); say(SAID[fell % SAID.size()])
	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void: super(dir, force, by); _wait = AGAIN


## Up and down with a broom. The pile gets bigger; and then.
class Sweeper extends "res://scripts/world/city_life.gd".Fixed:
	var leaves; var broom: Node3D; var _k := 0; var _t := 0.0; var _p := Vector3.INF; var cross := 0.0
	func _where(dt: float) -> Vector3:
		cross = maxf(cross - dt, 0.0); if _p == Vector3.INF: _p = routine[0][0]; on_visual_ready(func(_m): _give())
		var to: Vector3 = load("res://scripts/world/monk_folk.gd")._on(SWEEPS[_k]); var go := to - _p; go.y = 0.0; _t += dt
		if cross > 0.0: pace = 0.0
		elif go.length() > 0.05: pace = 0.55; _p = _p.move_toward(to, dt * 0.55)
		else: pace = 0.0; if _t > 4.0: _t = 0.0; _k = (_k + 1) % SWEEPS.size()
		if broom: broom.rotation.z = sin(clock * 3.4) * 0.45 if cross <= 0.0 else 0.0
		if leaves and cross <= 0.0: leaves.grow(dt)
		return _p
	func _look() -> float: var d := Vector2(PILE.x - global_position.x, PILE.y - global_position.z); return atan2(d.x, d.y)
	func _give() -> void:
		if broom: return
		broom = MAKER.own("monk's broom", {"style": "temple", "seed": 2, "place": {"snow": 0.0}, "age": 0.3}, func(s, _r, _look, _p):
			s.tube(PackedVector3Array([Vector3(0, 0.12, 0.12), Vector3(0, -0.52, 0.42)]), 0.018, "bamboo", 7)
			for k in 9: var a := TAU * k / 9.0; s.tube(PackedVector3Array([Vector3(sin(a) * 0.015, -0.46, 0.39 + cos(a) * 0.015), Vector3(sin(a) * 0.13, -0.74, 0.52 + cos(a) * 0.07)]), 0.016, "straw", 5), 30.0)
		model_root.add_child(broom); broom.position = Vector3(0, height * 0.79, height * 0.43); broom.scale = Vector3.ONE * height; broom.rotation.x = 0.22      # (he holds it in his teeth)
	func blown() -> void: cross = 3.2; load("res://scripts/anime.gd").emote(self, "anger", 1.4); say(["...", "Every. Time.", "It's fine. It's FINE.", "The wind is my teacher. I hate my teacher."][hits % 4]); hits += 1


## His pile. It lies there getting bigger till the wind sees it, or you do.
class Leaves extends Node3D:
	const FULL := 34.0
	var sweeper; var much := 0.35; var blown := 0; var _it: MeshInstance3D
	func _ready() -> void:
		var MAKER_ = load("res://scripts/buildings/building_maker.gd"); var n: Node3D = MAKER_.own("a pile of leaves", {"style": "temple", "seed": 2, "place": {"snow": 0.0}, "age": 0.2}, func(s, r: RandomNumberGenerator, _look, _p):
			for k in (26 if s.low else 90):
				var a := r.randf() * TAU; var d := sqrt(r.randf()) * 0.75; var foot := Vector3(cos(a) * d, 0.30 * (1.0 - d / 0.8) * r.randf_range(0.5, 1.0) + 0.02, sin(a) * d); var way := Vector3(r.randf_range(-1, 1), r.randf_range(-0.1, 0.5), r.randf_range(-1, 1)).normalized() * r.randf_range(0.10, 0.17); s.leaf(foot, foot + way, 0.09, ["gold", "lantern", "chilli", "straw"][k % 4]), 45.0); add_child(n); n.name = "Pile"
	func grow(dt: float) -> void: much = minf(much + dt / FULL, 1.0)
	func _physics_process(_dt: float) -> void:
		var n := get_node_or_null("Pile") as Node3D; if n: n.scale = Vector3.ONE * lerpf(0.25, 1.15, much)
		if much > 0.3:
			for p in get_tree().get_nodes_in_group("pet"): if p.global_position.distance_to(global_position) < 0.95 and p.velocity.length() > 1.5: burst(p.velocity * 0.4); return
		if much >= 1.0: var w := get_node_or_null("/root/Wind"); burst((w.at(global_position) as Vector3) * 0.5 + Vector3(0.6, 0, 1.0) if w else Vector3(1, 0, 1))
	func burst(push: Vector3) -> void:
		much = 0.0; blown += 1; load("res://scripts/effects/bits.gd").of(self).burst(global_position + Vector3.UP * 0.3, "leaf", Color("e8a92c"), 22, (Vector3.UP * 1.4 + push).normalized(), Vector3(0.7, 0.4, 0.7), 3.4); var s := get_node_or_null("/root/Sfx"); if s: s.play_near("whoosh", global_position, 20.0, -14.0, 1.3)
		if sweeper and is_instance_valid(sweeper): sweeper.blown()


## Up the stairs and down the stairs. Say anything to him and he has to start again.
class Counter extends "res://scripts/mountain_locals.gd".Resident:
	var lost := 0
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; lost += 1; squash = -0.25; flinch = 0.4; _yelp(force); if not speech.speaking(): say(["...sixty-- NO. One.", "I was at THREE HUNDRED.", "You did that on purpose. One. Two.", "Was that a step? Does that count as a step?"][lost % 4])


# ------------------------------------------------------------------------------------------- the others

## He hasn't moved since spring. Not when you're looking. Go away again, though...
class Statue extends "res://scripts/world/city_life.gd".Fixed:
	const NEAR := 7.0
	var _seen := 0.0; var given := 0; var _t := 0.0
	func _where(dt: float) -> Vector3:
		pose = "crouch"; _t = maxf(_t - dt, 0.0); if anim: anim.speed_scale = 0.0 if _t <= 0.0 else 1.0
		var p := _nearest_pet(NEAR)
		if p: _seen = minf(_seen + dt, 4.0)
		elif _seen > 1.5: _seen = 0.0; _give()
		return routine[0][0]
	func _look() -> float: return float(routine[0][3])
	func _local_conversation() -> void: pass
	func _give() -> void:
		_t = 1.6; given += 1; squash = 0.30; load("res://scripts/anime.gd").emote(self, ["sweat", "shock", "sparkle"][given % 3], 1.2); say(["ah-- CHOO.", "Phew.", "Still winning.", "Three hundred and one days."][given % 4])
	func get_hit(_dir: Vector3, _force: float, _by: Node3D = null) -> void: hits += 1; flinch = 0.0; var s := get_node_or_null("/root/Sfx"); if s: s.play_near("thud", global_position, 14.0, -10.0, 1.6)      # (not a thing. Professional)
	func ensure_visual() -> void:
		super(); on_visual_ready(func(m: Node3D):
			for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): q.material_overlay = _chalk())
	static var _paint: StandardMaterial3D
	static func _chalk() -> Material:
		if _paint == null: _paint = StandardMaterial3D.new(); _paint.albedo_color = Color(0.60, 0.63, 0.64, 0.80); _paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _paint.roughness = 1.0
		return _paint


class Teacher extends "res://scripts/mountain_locals.gd".Resident:
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); if not speech.speaking(): say(["And THAT, class, was a blow. Note how I am calm.", "I am calm.", "I AM CALM."][mini(hits - 1, 2) if hits < 4 else hits % 3])


## Nodding off, and off, and then up with a start.
class Sleeper extends "res://scripts/world/city_life.gd".Fixed:
	var after := 0.0; var _next := 3.0; var starts := 0
	func _where(dt: float) -> Vector3:
		pose = "sit" if anim and anim.has_animation("sit") else "crouch"; _next -= dt; var u := fposmod(clock + after * 4.0, 16.0); var nod := smoothstep(2.0, 13.0, u) * (1.0 - smoothstep(13.0, 13.25, u)); model_root.rotation.x = nod * 0.34
		if _next <= 0.0 and nod > 0.4 and _nearest_pet(20.0): _next = 3.4 + after * 0.4; load("res://scripts/anime.gd").emote(self, "zzz", 1.6)
		if u > 13.0 and u - dt <= 13.0 and _nearest_pet(20.0): squash = 0.25; starts += 1; load("res://scripts/anime.gd").emote(self, "shock", 0.8)
		return routine[0][0]


## Up to the neck. They go up and down a bit.
class Bather extends "res://scripts/world/city_life.gd".Fixed:
	func _where(_dt: float) -> Vector3: pose = "sit" if anim and anim.has_animation("sit") else "crouch"; return routine[0][0] + Vector3.UP * sin(clock * 0.9 + routine[0][0].x) * 0.02
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void:
		hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); load("res://scripts/liquid/liquid.gd").splash(Vector3(global_position.x, load("res://scripts/world/monk_land.gd").BATH_Y, global_position.z), 0.7)
		if not speech.speaking(): say(["Not in the BATH!", "You've let the cold in!", "Splash me again and I'm getting out. And nobody wants that."][hits % 3])


## The sign's gone over again, and the gong's gone with it. They've all got something to say about noise. Loudly.
class Shush extends Node:
	var who := []; var sign_keeper; var times := 0; var _queue := []; var _t := 0.0; var _quiet := 0.0
	var _rang := 0
	## The evening bell. Once is supper, twice is bed. After that they've had enough.
	func rung(hard: float, by) -> void:
		if by == null or not (by as Node).is_in_group("pet"): return
		_rang += 1; if _rang % 3 == 0: heard(hard)
	func heard(_hard: float) -> void:
		if _quiet > 0.0: return
		_quiet = 5.0; _t = 0.0; times += 1; for k in who.size(): _queue.append([0.5 + 0.38 * k, who[(k + times) % who.size()], HUSH[(times * 2 + k) % HUSH.size()]])
		if sign_keeper: _queue.append([3.6, sign_keeper, ["It does that.", "I'll get it. I'll get it.", "That's nine today.", "...I was being so quiet."][times % 4]])
	func _process(dt: float) -> void:
		_quiet = maxf(_quiet - dt, 0.0); if _queue.is_empty(): return
		_t += dt
		while not _queue.is_empty() and _queue[0][0] < _t:
			var q: Array = _queue.pop_front(); var n = q[1]; if is_instance_valid(n) and n.has_visual(): n.say(q[2]); if n != sign_keeper: load("res://scripts/anime.gd").emote(n, "anger", 0.8)
