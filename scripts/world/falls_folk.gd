extends RefCounted
## Who's about at Two Falls Camp (docs/two-falls-camp.md). None of them has a name yet, so they go by what they do (docs/NAMES.md).
##
## The fall watchers: two of them on a bench over the gorge, who've been waiting eleven years for the frozen fall to do something. Anything else that goes over the edge gets counted.
## The expedition: about to leave for the summit. Every so often it does. It gets six metres.
## The two forts: at war, and glad of anything that walks in between.
## The third in line: behind the running fall, at Medusa's, waiting behind two who aren't going to move.

const LAND := preload("res://scripts/world/falls_land.gd")
const CAMP := preload("res://scripts/world/falls_camp.gd")
const ANIME := "res://scripts/anime.gd"


static func build(folk, place: Node3D) -> Array:
	var all := []; var D := func(a: float) -> float: return deg_to_rad(a)
	var on := func(x: float, z: float) -> Vector3: return Vector3(x, LAND.ground_y(x, z), z)
	# the bench. It looks out at +x: whoever's on it sits a bit towards the frozen one
	var seat := CAMP.LOOKOUT + Vector3(0.28, 0.64, 0.0); var pair := []
	for q in [["First Fall Watcher", "ram", 1.10, seat + Vector3(0, 0, 0.72), 0.78, ["Shh. It's thinking about it.", "Eleven years. You don't walk away from eleven years.", "The other one? Falls all day. No sense of occasion.", "You're in the way of the ice, dear."]],
			["Second Fall Watcher", "badger", 0.98, seat + Vector3(0, 0, -0.72), 0.70, ["It twitched in the spring of the third year. I'll never forget it.", "I went for lunch once. ONCE. He says I missed nothing. He says.", "If you fall off, do it on the left. We can see it better.", "Don't clap. You'll put it off."]]]:
		var w = _add(folk, Watcher.new(), q[0], q[1], q[2], q[3], q[1] if q[1] == "ram" else "gomez", q[4], D.call(112.0), q[5]); pair.append(w); all.append(w)
	var count := Count.new(); count.name = "FallCount"; count.folk = folk; count.pair = pair; count.place = place; place.add_child(count); place.made["FallCount"] = count
	# the expedition
	var party := []
	for q in [["The Expedition Leader", "ram", 1.24, on.call(-3.4, -186.0), 0.66, 40.0, ["Day two hundred and fourteen. Morale: excellent. Progress: pending.", "The summit isn't going anywhere. Neither are we. It's a siege.", "We've lost nobody. Nobody's gone anywhere.", "One does not simply LEAVE. One must have the right socks."]],
			["The Expedition Porter", "yak", 1.62, on.call(-8.9, -186.6), 0.50, 70.0, ["I carried the bath up here. Nobody's said thank you. Nobody's had a bath.", "He says I can put it down when we get there. I put it down.", "Is it lunch? It feels like lunch."]],
			["The Expedition Cook", "rat", 0.92, on.call(-3.0, -190.2), 1.12, 20.0, ["We've had lunch six times today. It's thin air. You burn it off.", "I packed for the summit. It's all soup. I don't know how you carry soup.", "You're not on the list. I'm not on the list. There's no list."]]]:
		var c = _add(folk, Climber.new(), q[0], q[1], q[2], q[3], "ram" if q[1] != "rat" else "rat", q[4], D.call(q[5]), q[6]); c.spot = q[3]; party.append(c); all.append(c)
	var lead := Lead.new(); lead.name = "Expedition"; lead.folk = folk; lead.party = party; place.add_child(lead); place.made["Expedition"] = lead
	# something hot
	all.append(_add(folk, null, "The Cocoa Goat", "goat", 1.05, place.made.Cocoa.global_transform * Vector3(0, 0.02, -0.95) if place.made.has("Cocoa") else on.call(14.9, -176.3), "ram", 1.18, D.call(-72.0), ["Cocoa. It says warm on the sign. It doesn't say when.", "The big ones over there? On the house. They've been leaving since spring.", "Up's that way. Everybody says they're going up. I sell a lot of second cups.", "Mind the children. They've got an arsenal."]))
	# and the war
	for i in 2:
		var f: Array = CAMP.FORTS[i]; var at: Vector3 = f[0] + Basis(Vector3.UP, deg_to_rad(f[1])) * Vector3(0.1, 0.02, 0.35)
		var k = _add(folk, Gunner.new(), ["Left Fort", "Right Fort"][i], ["ratkid", "chick"][i], [0.66, 0.60][i], at, ["rat", "chick"][i], [1.32, 1.18][i], D.call(f[1]), [["Password! ...It's 'password'. Don't tell the other fort.", "This is OUR hill! It's flat, but it's ours!", "We've been winning since breakfast."], ["Name, rank and favourite pudding!", "You can't stand there, that's Nobody's Land. Nobody gets cross.", "I left Cheeks's camp for this. The hours are better."]][i])
		k.other = CAMP.FORTS[1 - i][0]; all.append(k)
	# and at Medusa's, behind the water
	var HOL = load("res://scripts/medusa_hollow.gd"); var q3 = _add(folk, Queuer.new(), "The Third in Line", "badger", 1.02, HOL.QUEUE[2], "gomez", 0.98, PI, ["There's a queue, you know. You're looking at it.", "Slow today, isn't it.", "I said good morning to him. Not a word. Manners.", "Lovely quiet queue, this. Nobody pushes.", "I've only come for a bit of drizzle.", "He's been next since Tuesday. I don't like to say anything."]); all.append(q3)
	if place.made.has("Chimes"): place.made.Chimes.tune.connect(func(who: Node3D) -> void: if who: count.pay(who, 2, "tune"); load(ANIME).emote(who, "sparkle", 1.4))
	return all


static func _add(folk, n, title: String, model: String, height: float, at: Vector3, voice: String, pitch: float, face: float, says: Array): return load("res://scripts/world/canyon_folk.gd")._add(folk, n, title, model, height, at, voice, pitch, face, says)


# ------------------------------------------------------------------------------------------- the watchers

## On a bench, and not getting up. They look at the frozen fall, and round at whoever's talking.
class Watcher extends "res://scripts/mountain_locals.gd".Resident:
	func _drive_anim(flat: float, dt: float) -> void:
		if anim == null or clock < act_until or state in ["flung", "down"]: super(flat, dt); return
		var want := "sit" if anim.has_animation("sit") else "crouch"; if not anim.has_animation(want): super(flat, dt); return
		if cur_anim != want or not anim.is_playing(): anim.play(want, 0.25); cur_anim = want; anim.speed_scale = 0.35

	func _physics_process(dt: float) -> void:
		if puppet or state in ["flung", "down"]: super(dt); return
		clock += dt; velocity = Vector3.ZERO; global_position = routine[0][0]; state = "idle"; extra["at_stop"] = true
		_occupant_scan -= dt; if _occupant_scan <= 0.0: _occupant_scan = 0.16; _local_conversation()
		var to := float(routine[0][3]); if clock < _talk_until and is_instance_valid(_talking_to): var d := _talking_to.global_position - global_position; to = float(routine[0][3]) + clampf(wrapf(atan2(d.x, d.z) - float(routine[0][3]), -PI, PI), -0.9, 0.9)
		facing = lerp_angle(facing, to, minf(1.0, dt * 4.0)); model_root.rotation.y = facing; squash = lerpf(squash, 0.0, minf(1.0, dt * 8.0)); flinch = maxf(flinch - dt, 0.0); model_root.scale = Vector3(1.0 - squash * 0.4, 1.0 + squash, 1.0 - squash * 0.4) * _size(); _drive_anim(0.0, dt)

	var _was := Vector3.ZERO
	func _size() -> Vector3:
		if _was == Vector3.ZERO: _was = model_root.scale
		return _was

	## You can't shift them. You can annoy them.
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.30; flinch = 0.5; _yelp(force); load(ANIME).emote(self, "anger", 1.2); if not speech.speaking(): say(["Do you MIND?", "I'm WATCHING this!", "Eleven years! And you butt me NOW!"].pick_random())


## What's fallen, and who saw it. The running one's been at it since before anybody counted.
class Count extends Node3D:
	const TALK := [["It moved.", "It did not."], ["That drip wasn't there yesterday.", "That's your nose."], ["Shall we get the good chair out?", "When it falls. Not before."], ["What'll we do when it's fallen?", "...Don't."], ["The other one's showing off again.", "Don't look at it. It only encourages it."], ["Did you see that?", "I blinked. WHAT? What was it?"], ["My nephew says ice can't fall. It's ice.", "Your nephew's barred from the bench."], ["I dreamt it fell.", "Was I there?", "You were asleep."]]
	const CHEER := [["SOMETHING FELL! SOMETHING FELL!", "That was a tourist.", "It COUNTS!"], ["There goes another one!", "Lovely arms on that."], ["Did it splash? I didn't hear a splash.", "Give it a moment."], ["Put it on the board!", "It's on the board. It's always on the board."]]
	var folk; var pair := []; var place: Node3D
	var water := 4015221; var others := 0; var said := 0; var paid := {}
	var _next := 6.0; var _tick := 0.0; var _down := {}; var _say := []; var _say_t := 0.0

	func _physics_process(dt: float) -> void:
		if folk == null or folk.main == null: return
		var near := false
		for p in folk.pets():
			var at: Vector3 = p.global_position; var id: int = p.get_instance_id(); near = near or at.distance_to(CAMP.LOOKOUT) < 24.0
			if absf(at.x - 41.0) > 70.0 or at.z > -160.0 or at.z < -306.0: _down.erase(id); continue
			if _down.has(id):
				if p.is_on_floor() and at.y > 11.0: _down.erase(id)
			elif LAND.lost(at): _down[id] = true; fell()
		_tick -= dt; if near and _tick <= 0.0: _tick = 1.7; water += 1; _show(0, water)
		_say_t -= dt
		if not _say.is_empty() and _say_t <= 0.0:
			var who = pair[(said + _say[0]) % 2]; _say_t = 2.6
			if is_instance_valid(who): who.say(_say[1][_say[0]])
			_say[0] += 1
			if _say[0] >= _say[1].size(): _say = []; said += 1
		_next -= dt * (1.0 if near else 0.0)
		if _next <= 0.0 and _say.is_empty(): _next = randf_range(14.0, 24.0); _say = [0, TALK.pick_random()]; _say_t = 0.0

	## Best thing that's happened all week.
	func fell() -> void:
		others += 1; _show(2, others); _say = [0, CHEER[others % CHEER.size()]]; _say_t = 0.5; _next = 16.0
		for w in pair: if is_instance_valid(w): load(ANIME).emote(w, "sparkle", 1.6); w.squash = 0.35
		var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("pop", CAMP.LOOKOUT + Vector3.UP * 2.0, -5.0, 1.2)

	func _show(i: int, much: int) -> void:
		var l = place.made.get("Count%d" % i); if not is_instance_valid(l): return
		var t := str(much); var out := ""
		for k in t.length(): out += t[k] + ("," if (t.length() - k - 1) % 3 == 0 and k < t.length() - 1 else "")
		l.text = out

	## Once a day, for each player.
	func pay(p: Node3D, much: int, what: String) -> void:
		var game := get_node_or_null("/root/Game"); var slot: int = game.wallet_owner(p) if game else 0; var day := int(Time.get_ticks_msec() / 420000); var key := "%s %d" % [what, slot]
		if slot < 1 or paid.get(key, -1) == day: return
		paid[key] = day; game.add_gold(much, slot)


## Third, behind two who aren't going anywhere. Hasn't noticed. Has noticed you, though.
class Queuer extends "res://scripts/mountain_locals.gd".Resident:
	const PUSHED := ["There is a QUEUE!", "Excuse me. EXCUSE me. We're all waiting.", "Oh, just walk up, why don't you.", "He's before you. And he's before you. And I'M before you."]
	const SERVED := ["...He only got here!", "That's my drizzle! That was going to be my drizzle!", "Unbelievable. Is nobody else going to say anything?", "I shall be writing a letter."]
	var casts := -1; var pushed := 0; var grumbles := 0; var _quiet := 0.0

	func _think(dt: float) -> Vector3:
		_quiet = maxf(_quiet - dt, 0.0); var med = folk.by_name.get("Medusa") if folk else null
		if is_instance_valid(med):
			var n: int = med.extra.get("casts", 0)
			if casts < 0: casts = n
			if n > casts and not speech.speaking(): casts = n; grumbles += 1; _quiet = 9.0; say(SERVED[grumbles % SERVED.size()]); load(ANIME).emote(self, "anger", 1.6)      # (if he's in the middle of something, he'll finish that first)
			if _quiet <= 0.0 and not speech.speaking():
				for p in folk.pets():
					if p.global_position.distance_to(med.global_position) < 3.5: _quiet = 24.0; say(PUSHED[pushed % PUSHED.size()]); pushed += 1; load(ANIME).emote(self, "sweat", 1.2); break
		return super(dt)


# ------------------------------------------------------------------------------------------- the expedition

class Climber extends "res://scripts/mountain_locals.gd".Resident:
	var spot := Vector3.ZERO; var to := Vector3.INF

	func _think(dt: float) -> Vector3:
		if to == Vector3.INF: return super(dt)
		var d := to - global_position; d.y = 0.0; state = "walk" if d.length() > 0.35 else "idle"; extra["at_stop"] = false
		if d.length() <= 0.35: return Vector3.ZERO
		return d.normalized() * minf(1.25, d.length() * 2.0)


## Off they go. And back.
class Lead extends Node3D:
	const ORDERS := ["RIGHT! Everybody up! We leave NOW!", "This is it! For the summit! Best hoof forward!", "The weather's turned! We go! GO GO GO!", "Today is the day! It says so on the board! Somebody change the board!"]
	const BACK := [["...Socks. Did anybody pack the socks?", "Back! BACK! It's the socks!"], ["Who's got the map?", "I thought it was up.", "Nobody move. Except back."], ["Is it Tuesday? One doesn't climb on a Tuesday.", "It's always Tuesday."], ["...Did we lock the tent?", "It's a TENT."], ["What's that smell? Is that SOUP?", "It's lunch.", "Well, we can't go on an empty stomach."]]
	const AHEAD := [Vector2(3.0, -190.4), Vector2(1.4, -188.4), Vector2(1.6, -191.6)]
	var folk; var party := []; var marches := 0; var phase := 0
	var _t := 18.0; var _said := 0; var _words := []

	func _physics_process(dt: float) -> void:
		if folk == null or folk.main == null or party.is_empty() or party[0].puppet: return
		_t -= dt; if phase == 0 and _t > 0.0: return
		match phase:
			0:
				if not folk.pets().any(func(p): return p.global_position.distance_to(party[0].spot) < 26.0): _t = 4.0; return
				phase = 1; _t = 7.0; marches += 1; party[0].say(ORDERS[marches % ORDERS.size()]); _sound()
				for i in party.size(): var c = party[i]; if is_instance_valid(c): c.squash = 0.3; c.to = Vector3(AHEAD[i].x, LAND.ground_y(AHEAD[i].x, AHEAD[i].y), AHEAD[i].y)
			1: if _t <= 0.0: phase = 2; _words = BACK[marches % BACK.size()]; _said = 0
			2:
				if _t > 0.0: return
				if _said < _words.size():
					var c = party[[0, 2, 0][_said]]
					if is_instance_valid(c): c.say(_words[_said])
					if _said == 0: load(ANIME).emote(c, "sweat", 1.4)
				_said += 1; _t = 2.8
				if _said > _words.size(): phase = 3; _t = 11.0; for c in party: if is_instance_valid(c): c.to = c.spot
			3: if _t <= 0.0: phase = 0; _t = randf_range(38.0, 60.0); for c in party: if is_instance_valid(c): c.to = Vector3.INF

	func _sound() -> void: var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(Synth.whistle(1900.0, 0.7), party[0].global_position + Vector3.UP * 1.4, -9.0, 1.0)


# ------------------------------------------------------------------------------------------- the forts

## Throws at whoever comes in range; at the other fort when nobody does. The other fort's never been hit yet.
class Gunner extends "res://scripts/mountain_locals.gd".Resident:
	const HIT := ["GOT YOU!", "Right in the beard!", "Reload! RELOAD!", "That's a tactical snowball!", "Ha! You're dead! You're allowed to be dead for ten!"]
	var other := Vector3.ZERO; var thrown := 0; var _load := 3.0

	func _think(dt: float) -> Vector3:
		_load -= dt; var p := _nearest_pet(15.0) as Pet
		if p:
			var d := p.global_position - global_position; facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 6.0))
			if _load <= 0.0 and d.length() > 2.6 and absf(d.y) < 3.0:
				_load = randf_range(2.6, 4.4); _throw(p.global_position + Vector3.UP * 0.8 + p.velocity * 0.45)
				if randf() < 0.4 and not speech.speaking(): say(HIT.pick_random())
		if p == null and _load <= 0.0 and _nearest_pet(34.0): _load = randf_range(4.0, 8.0); _throw(other + Vector3(randf_range(-1.6, 1.6), 0.3, randf_range(-1.6, 1.6)))
		return super(dt) if p == null or p.global_position.distance_to(global_position) < 5.0 else Vector3.ZERO

	## Lobbed so it comes down there.
	func _throw(at: Vector3) -> void:
		thrown += 1; var from := global_position + Vector3.UP * (height + 0.75); var d := at - from; var flat := Vector3(d.x, 0, d.z); var t := clampf(flat.length() / 11.0, 0.35, 1.1); var g: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
		get_parent().add_child(load("res://scripts/snow/snow.gd").ball(from, 0.13, flat / t + Vector3.UP * (d.y / t + 0.5 * g * t))); squash = 0.25; play_act()
		var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("whoosh", from, -14.0, 1.7)
