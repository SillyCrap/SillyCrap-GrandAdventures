extends RefCounted
## Who's about in the Ice Canyon and the Chasm Settlements (docs/ice-canyon.md). None of them has a name yet, so they go by what they do (docs/NAMES.md).
##
## The judges: chicks who dropped out of Cheeks's camp and live on the needle. Whoever falls into the chasm gets marks for it, for time in the air. All nines and it's gold.
## The stuck rat: somebody told him it tastes of honey. Give him a shove and he comes off. He'll be back.
## The frozen thief: in the ice across the canyon, in mid-stride, since who knows when. Break the ice and he finishes the job.
## The bell founder is as deaf as his bells. The yaks have been about to get up since Tuesday.

const LAND := preload("res://scripts/world/canyon_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const ANIME := "res://scripts/anime.gd"


static func build(folk, place: Node3D) -> Array:
	var all := []; var D := func(a: float) -> float: return deg_to_rad(a)
	# the judges, along the needle's rail
	var bench := []
	for q in [["Head Judge", 0.62, 1.02, Vector3(1.6, 8.45, -125.0), 70.0, ["No whistles up here. No sergeants. Bliss.", "We don't push anybody. We only judge.", "Style, height, screaming. In that order.", "The record's nine point eight. He's fine. He's a cloud now."]],
			["Second Judge", 0.52, 1.24, Vector3(2.0, 8.45, -123.7), 95.0, ["Lean out a bit further. No, further.", "Cheeks said we'd never amount to anything. Look at us now. Cards.", "I gave a rock a six once. Good rock."]],
			["Third Judge", 0.56, 1.14, Vector3(1.5, 8.45, -122.0), 110.0, ["I've only got a four and a card for lunch.", "Is that llama going to jump? He looks like a jumper.", "Fall well, or fall again. That's our motto."]]]:
		var c = _add(folk, Judge.new(), q[0], "chick", q[1], q[3], "chick", q[2], D.call(q[4]), q[5]); bench.append(c); all.append(c)
	var table := ScoreTable.new(); table.name = "Judges"; table.folk = folk; table.bench = bench; place.add_child(table); place.made["Judges"] = table
	all.append(_add(folk, null, "Lookout Chick", "chick", 0.5, Vector3(-9.6, 22.10, -125.2), "chick", 1.3, 0.0, ["Gravity: still on.", "I can see Cheeks's camp from here. That's why I'm facing this way.", "Watch your step! That's not advice, that's what I'm up here to watch."]))
	# the foundry
	var boss = _add(folk, null, "The Bell Founder", "badger", 1.25, Vector3(19.4, 9.95, -107.4), "gomez", 0.72, D.call(-60.0), ["WHAT?", "NO THANKS, I'VE EATEN.", "BELLS? I DON'T HEAR ANY BELLS.", "SPEAK UP! I'VE BEEN STANDING NEXT TO MY WORK!", "THAT ONE CAME OUT QUIET. THEY'VE ALL BEEN COMING OUT QUIET.", "A GOAT? WHERE?"])
	boss.routine = [[Vector3(19.4, 10.02, -107.4), "idle", 9.0, D.call(-60.0)], [Vector3(22.4, 10.03, -103.2), "work", 8.0, D.call(200.0)], [Vector3(25.6, 10.0, -106.6), "idle", 5.0, PI]]; all.append(boss)
	if place.made.has("Bell"): place.made.Bell.rung.connect(func(hard: float, by) -> void: if by != null and hard > 0.25 and is_instance_valid(boss) and boss.clock > boss.extra.get("asked", 0.0): boss.extra["asked"] = boss.clock + 9.0; boss.say(["DID SOMEBODY SAY SOMETHING?", "WAS THAT THE WIND?", "I FELT THAT IN MY TEETH. SOMEBODY'S FOOTSTEPS.", "LUNCH ALREADY?"].pick_random()))
	# south bank
	all.append(_add(folk, null, "The Rope Seller", "ram", 1.1, place.made.Supplies.global_transform * Vector3(0, 0, -0.75) if place.made.has("Supplies") else Vector3(12.4, 8.4, -105.4), "ram", 0.9, 0.0, ["Rope, dear? You'll want rope. Everybody wants rope on the way down.", "Buy two. The first one's always too short.", "No refunds. Nobody's ever come back up for one."]))
	var rat := _add(folk, Stuck.new(), "The Stuck Rat", "rat", 0.95, LICK, "rat", 1.05, 0.0, ["Ith fine. I like it here.", "Thomebody thaid it taththted of honey.", "Don't jutht thtand there! ...Actually, do.", "Hewwo. Nithe weather."]) as Stuck; rat.ice = ICE; all.append(rat)
	var cat := _add(folk, Thief.new(), "The Frozen Thief", "cat_honey", 1.0, Vector3(LAND.GATE.x, LAND.HIGH + 0.06, LAND.GATE.z), "cat", 1.05, atan2(-LAND.THROUGH.x, -LAND.THROUGH.y), []) as Thief; cat.wait_for(folk.main.level.ice if folk.main and folk.main.level else null); all.append(cat)
	# north bank
	all.append(_add(folk, null, "The Tea Goat", "goat", 1.05, place.made.Snacks.global_transform * Vector3(0, 0, -0.75) if place.made.has("Snacks") else Vector3(11.2, 8.4, -136.4), "ram", 1.2, -PI * 0.5, ["Tea. It was hot when I started climbing.", "One cup and you can feel your hooves. Two and you can't.", "The yaks are regulars. They've never paid. They've never got up."]))
	for q in [["First Yak", 1.8, Vector3(-32.7, 12.62, -138.0), 150.0, 0.44, ["I'll get up in a minute.", "It's a very heavy blanket. I'm a very light sleeper.", "You go on ahead. Tell me what it's like.", "Mind the hammock. The hammock minds."]], ["Second Yak", 1.7, Vector3(-19.6, 10.24, -141.9), 60.0, 0.5, ["Are we there yet? I've been here nine years.", "The garden? That's not weeds. Well. It is.", "My cousin crossed that bridge once. Said it was mostly bridge."]]]:
		var y = _add(folk, null, q[0], "yak", q[1], q[2], "ram", q[4], D.call(q[3]), q[5]); y.routine = [[q[2], "sit", 99.0, D.call(q[3])]]; all.append(y)
	return all


## Where the rat stands, and what he's stuck to (on the ice's west wall, tests/canyon_qa.gd looks after it).
const LICK := Vector3(1.70, 8.45, -79.0)
const ICE := Vector3(0.98, 9.28, -79.0)


static func _add(folk, n, title: String, model: String, height: float, at: Vector3, voice: String, pitch: float, face: float, says: Array, showcase:=false):
	if n == null: n = load("res://scripts/mountain_locals.gd").Resident.new()
	n.setup({"name": title, "role": "local", "model": model, "height": height, "at": at, "voice": voice, "pitch": pitch, "roam": 0.0, "speed": 1.05, "vary": false, "wardrobe_showcase":showcase}, folk)
	n.lines.assign(says); if not says.is_empty(): n.extra["heckles"] = says
	n.routine = [[at, "idle", 99.0, face]]; n.collision_layer = 0; n.facing = face; n.next_line = INF; n.extra["routine_reach"] = 0.46
	folk.add_child(n); folk.all.append(n); folk.by_name[title] = n; return n


# ------------------------------------------------------------------------------------------- the judges

## One of the three, with a card on a stick.
class Judge extends "res://scripts/mountain_locals.gd".Resident:
	var card: Node3D; var mark: Label3D; var _up := 0.0; var shown := ""

	func show_card(text: String, secs := 4.2) -> void:
		shown = text; _up = secs
		if card == null:
			card = Node3D.new(); card.name = "ScoreCard"; add_child(card); var it: Node3D = MAKER.own("judge's card", {"style": "dock", "seed": 1, "place": {"snow": 0.0}}, func(s, _r, _l, _p):
				s.beam(Vector3(0, -0.45, 0), Vector3(0, 0.2, 0), 0.03, 0.03, "wood"); s.box(Vector3(0.50, 0.38, 0.025), Vector3(0, 0.34, 0), "cream"); for e in [-1.0, 1.0]: s.box(Vector3(0.03, 0.40, 0.035), Vector3(e * 0.25, 0.34, 0), "red_paint"); s.box(Vector3(0.52, 0.03, 0.035), Vector3(0, 0.34 + e * 0.19, 0), "red_paint"), 45.0); card.add_child(it)
			for e in 2: var l := Label3D.new(); l.font_size = 80; l.pixel_size = 0.0034; l.modulate = Color(0.12, 0.07, 0.05); l.outline_size = 0; l.position = Vector3(0, 0.34, 0.016 * (1 - 2 * e)); l.rotation.y = PI * e; l.double_sided = false; l.visibility_range_end = 40.0; card.add_child(l); if e == 0: mark = l
		for l in card.get_children(): if l is Label3D: l.text = text; l.font_size = 80 if text.length() < 4 else 52

	func _process(dt: float) -> void:
		if card == null: return
		_up = maxf(_up - dt, 0.0); var k := smoothstep(0.0, 0.25, _up); card.visible = k > 0.01; card.position = Vector3(0.0, lerpf(height * 0.3, height * 1.35, k) + 0.02 * sin(clock * 9.0) * k, 0) + Basis(Vector3.UP, facing) * Vector3(0.22, 0, 0.16); card.rotation = Vector3(0, facing + 0.10 * sin(clock * 5.0), 0.06 * sin(clock * 7.0))


## Watches everybody's feet: whoever goes down the chasm gets marks, and whoever lands on the pillar gets tens.
class ScoreTable extends Node3D:
	var folk; var bench: Array = []; var air := {}; var out := {}; var best := 0.0; var judged := 0; var paid := {}

	func _physics_process(dt: float) -> void:
		if folk == null or folk.main == null or folk.main.get("guest"): return
		for p in folk.pets():
			var id: int = p.get_instance_id(); var at: Vector3 = p.global_position
			if absf(at.x) > 50.0 or at.z > -96.0 or at.z < -150.0: air.erase(id); out.erase(id); continue
			if out.has(id):
				if at.y > 5.0 and p.is_on_floor() and Vector2(at.x, at.z).distance_to(Vector2(PILLAR.x, PILLAR.z)) > 3.0: out.erase(id)
				continue
			if LAND.lost(at): out[id] = true; judge(p, float(air.get(id, 0.4)), at)
			elif p.is_on_floor():
				if float(air.get(id, 0.0)) > 0.7 and at.y > 7.5 and Vector2(at.x, at.z).distance_to(Vector2(PILLAR.x, PILLAR.z)) < 2.4: out[id] = true; _tens(p)
				air[id] = 0.0
			else: air[id] = float(air.get(id, 0.0)) + dt

	const PILLAR := Vector3(8.8, 8.4, -118.4)

	func _tell(marks: Array, says: Array) -> void:
		judged += 1
		for i in bench.size():
			var c = bench[i]; if not is_instance_valid(c): continue
			c.show_card(str(marks[i])); c.squash = -0.25
			if i == judged % bench.size() and not says.is_empty(): c.say(says.pick_random())
		var sfx := get_node_or_null("/root/Sfx"); if sfx and not bench.is_empty(): sfx.play("pop", bench[0].global_position, -6.0, 1.3)

	## A second in the air is three marks or so. From the very top it's a nine.
	func judge(p: Node3D, secs: float, _at: Vector3) -> void:
		var s := clampf(1.2 + secs * 3.0, 0.5, 9.9); var marks := []; for i in 3: marks.append("%.1f" % clampf(s + [0.0, 0.4, -0.5][i], 0.0, 9.9))
		if s < 3.0: marks[2] = "HA"
		_tell(marks, ["Loud. I like loud.", "Points off for flailing.", "Did he wave? I think he waved.", "Next!"] if s < 6.0 else ["LOOK at that. Look at the TIME on that.", "Height! Drama! Screaming!", "That's going on the board."] if s < 8.8 else ["NINE! Somebody write it down!"])
		if s > best and best > 0.0 and s > 5.0 and is_instance_valid(bench[1]): bench[1].say("New record!")
		best = maxf(best, s)
		if s >= 8.8: _pay(p, 3)

	func _tens(p: Node3D) -> void: _tell(["10", "10", "10"], ["He LANDED on it!", "Nobody lands on that!", "Ten! Ten from everybody! Even the lunch card!"]); _pay(p, 1)

	func _pay(p: Node3D, much: int) -> void:
		var game := get_node_or_null("/root/Game"); var slot: int = game.wallet_owner(p) if game else 0; var day := int(Time.get_ticks_msec() / 420000)
		if slot < 1 or paid.get(slot, -1) == day: return
		paid[slot] = day; game.add_gold(much, slot); load(ANIME).emote(p, "sparkle", 1.4)


# ------------------------------------------------------------------------------------------- the rat

class Stuck extends "res://scripts/mountain_locals.gd".Resident:
	var ice := Vector3.ZERO; var stuck := true; var freed := 0; var _tongue: MeshInstance3D; var _t := 0.0; var _run := Vector3.INF

	func _think(dt: float) -> Vector3:
		if stuck:
			state = "idle"; velocity = Vector3.ZERO; var d := ice - global_position; facing = atan2(d.x, d.z); extra["at_stop"] = true
			_occupant_scan -= dt; if _occupant_scan <= 0.0: _occupant_scan = 0.16; _local_conversation(); facing = atan2(d.x, d.z)
			return Vector3.ZERO
		_t -= dt; var to := (_run if _t > 0.0 else home) - global_position; to.y = 0.0
		if to.length() > 0.3: state = "walk"; return to.normalized() * (3.4 if _t > 8.0 else 1.1)
		state = "idle"
		if _t <= 0.0: stuck = true; say(["...Jutht checking.", "Yep. Thtill cold.", "I THWEAR I TATHTED HONEY."].pick_random()); load(ANIME).emote(self, "sweat", 1.4); _sound("plop_1", 1.2)
		elif _t < 3.0 and _t + dt >= 3.0: say(["...It did taste of something, though.", "One more lick. For science."].pick_random())
		return Vector3.ZERO

	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void:
		if not stuck: super(dir, force, by); return
		stuck = false; freed += 1; hits += 1; _t = 13.0; squash = -0.35; flinch = 0.5; _run = home + Vector3(2.6, 0, 1.4); _sound("pop_1", 0.8); load(ANIME).emote(self, "shock", 1.0)
		say(["FREE! Ow. Thank you. OW.", "My TONGUE! My lovely tongue!", "I could've done that myself. I was building up to it."][(freed - 1) % 3])

	func _sound(what: String, pitch: float) -> void: var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play(what, global_position + Vector3.UP * 0.7, -4.0, pitch)

	func _process(_dt: float) -> void:
		if _tongue == null:
			_tongue = MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 0.028; m.bottom_radius = 0.040; m.height = 1.0; m.radial_segments = 8; m.rings = 1; var c := StandardMaterial3D.new(); c.albedo_color = Color(0.86, 0.36, 0.40); c.roughness = 0.25; m.material = c; _tongue.mesh = m; _tongue.visibility_range_end = 26.0; add_child(_tongue)
		_tongue.visible = stuck and has_visual(); if not _tongue.visible: return
		var from := global_position + Vector3.UP * height * 0.70 + Basis(Vector3.UP, facing) * Vector3(0, 0, height * 0.24); var way := ice - from; var long := maxf(way.length(), 0.02); var y := way / long; var x := y.cross(Vector3.FORWARD).normalized() if absf(y.z) < 0.9 else Vector3.RIGHT
		_tongue.global_transform = Transform3D(Basis(x, y * long, x.cross(y)), from + way * 0.5)


# ------------------------------------------------------------------------------------------- the thief

## In mid-stride, in the ice, looking back over his shoulder for somebody who gave up years ago.
class Thief extends "res://scripts/mountain_locals.gd".Resident:
	const WAY := [Vector2(3.2, -83.6), Vector2(4.2, -78.0), Vector2(1.6, -72.0), Vector2(-3.0, -64.0), Vector2(-9.0, -55.0), Vector2(-11.6, -47.0), Vector2(-15.4, -45.0), Vector2(-19.2, -39.0)]
	var frozen := true; var gone := false; var _leg := 0; var _t := 0.0

	func wait_for(block) -> void:
		on_visual_ready(func(_m): _pose())
		if block == null or not is_instance_valid(block): gone = true; frozen = false; hide(); return
		block.smashed.connect(_thaw)

	func _pose() -> void: if frozen and anim: anim.play("run" if anim.has_animation("run") else "walk"); anim.seek(0.18, true); anim.pause()

	func _thaw() -> void:
		if not frozen: return
		frozen = false; _t = 0.0; if anim: anim.play()
		load(ANIME).emote(self, "shock", 1.1); say("HA! NOBODY WILL EVER KNOW IT WAS... what year is it?")

	func _physics_process(dt: float) -> void:
		if puppet: super(dt); return
		if gone: return
		if frozen:
			clock += dt; velocity = Vector3.ZERO; facing = routine[0][3]; model_root.rotation.y = facing
			if anim and anim.is_playing(): _pose()
			return
		super(dt)
		_t += dt; if _t > 3.0 and not folk.pets().any(func(p): return p.global_position.distance_to(global_position) < 27.0): _away()      # (nobody's looking any more)

	func _think(dt: float) -> Vector3:
		if _t < 1.5: state = "idle"; return Vector3.ZERO
		if _leg >= WAY.size(): _away(); return Vector3.ZERO
		var to := Vector3(WAY[_leg].x - global_position.x, 0, WAY[_leg].y - global_position.z)
		if to.length() < 0.8:
			_leg += 1
			if _leg == 3: say("Which way's OUT?")
		if _t > 22.0: _away()
		state = "walk"; return to.normalized() * 6.4

	func _away() -> void: visible = false; gone = true; collision_layer = 0; collision_mask = 0

	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void: if not frozen and not gone: super(dir, force, by)
