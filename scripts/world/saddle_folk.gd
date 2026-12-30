extends RefCounted
## Who's about on the saddle (docs/lantern-pass.md, docs/WIND_BELL_COW_FOLK.md). The six of Lantern Pass and the ten of Wind-Bell have had their names a long time; whoever's new goes by what they
## do (docs/NAMES.md).
##
## The Pass: the Wish Clerk, who's at lunch; the Front of the Queue, who's been there since he was a cub; the Tea Keeper, who went up with the tea house; the Wish Critic, by the posts; two who
## slide down the brook, and go back up it; and a guard on the gate, who's to keep out anybody who isn't coming in.
## The fort: everybody in it's as deaf as a post, and nobody's told them. Ring the great bell and see (_deaf).

const LAND := preload("res://scripts/world/saddle_land.gd")
const TOWN := preload("res://scripts/world/lantern_pass.gd")
const FORT := preload("res://scripts/world/wind_bell.gd")
const YARD := preload("res://scripts/world/pass_yard.gd")
const FINISH := preload("res://scripts/visual/wind_bell_cow_finish.gd")
const ANIME := "res://scripts/anime.gd"

## The six who've always lived here: where they go in the day, and what they say about it. (folk.gd makes them, in its own order: the network counts on that.) [x, z, what they do there, how long, facing]
const PASS := {
	"Innkeeper Bo": [[[-100.4, -597.4, "smoke", 7.0, 10.0], [-95.6, -597.0, "chat", 5.0, 30.0], [-92.4, -597.2, "work", 5.0, 200.0]], ["One bed left. It's the one outside.", "Warm, dry, quiet. Pick one.", "Last warm bed before the Spires. The penguins say otherwise. The penguins are liars."]],
	"Lantern Seller Mei": [[[-108.6, -557.2, "chat", 8.0, 10.0], [-104.8, -556.8, "work", 6.0, 40.0]], ["Lanterns! One for you, one for your friend, one for the pile.", "I've sold nine thousand. Look up. That's my retirement.", "Buy one, wish for two. I don't make the rules. I do, actually."]],
	"Old Wen": [[[-97.6, -581.8, "work", 8.0, 185.0], [-101.6, -581.4, "chat", 6.0, 0.0]], ["Eleven hats on that board, and not one of them mine.", "The wind took it. The wind knows what it did.", "My ears are cold. They've got a lot to say about it."]],
	"Ping Ping": [[[-112.6, -601.6, "walk", 0.3, 0.0], [-115.4, -599.6, "walk", 0.3, 0.0], [-116.8, -601.4, "chat", 2.0, 90.0], [-113.8, -603.2, "walk", 0.3, 0.0]], ["I'm not allowed on the ice! ...I'm not ON it, I'm sliding.", "I wished for a dolphin. I got a lantern.", "Your llama smells. Can I ride him?"]],
	"Peddler Tso": [[[INF, INF, "work", 9.0, 0.0], [INF, INF, "smoke", 8.0, 0.0]], ["Smoke signals. This one says hello. This one says it slower.", "It isn't for warmth. It just feels like it.", "I used to walk the whole mountain with this lot. Then I tried it."]],
	"Auntie Lu": [[[-115.7, -580.8, "sit", 9.0, 270.0], [-116.2, -578.9, "chat", 5.0, 190.0], [-121.9, -580.2, "work", 6.0, 20.0], [-116.2, -578.9, "walk", 0.2, 90.0]], ["I've been winning this game since the thaw. Nobody else has sat down.", "You're letting the cold in. We're outside. You're STILL letting it in.", "Wipe your feet. All eight."]],
}
## name, job, how tall, pitch, where [x, z, what, how long, facing], what they say (the first's what they've always said), how high over the ground there
const COWS := [
	["Bellkeeper Baozi", "bellkeeper", 1.57, 0.81, [[-107.5, -522.0, "view", 9.0, 260.0]], ["We ring the big bell for fog. The little ones are just for gossip.", "WHAT?", "It's a VERY quiet bell. I can hardly hear it."], 3.6],
	["Auntie Buttercup", "dairy farmer", 1.42, 1.10, [[-93.4, -517.6, "cow_feed", 6.0, 82.0], [-94.4, -519.0, "view", 3.0, 0.0]], ["Wide ramps, warm hay, and no stairs before breakfast.", "Did you say HAY?", "Speak up, dear. No, up. UP."]],
	["Moss Hoof", "upper miller", 1.68, 0.74, [[-103.2, -519.0, "cow_mill", 6.0, 300.0], [-101.6, -520.6, "view", 3.0, 90.0]], ["I sent the first batch of cloud butter down to Lantern Town.", "It's all in the wrist. We haven't got wrists.", "WINDY? No, it's Thursday."]],
	["Copper Nose", "ridge trader", 1.46, 0.95, [[INF, INF, "sell", 22.0, 0.0, "market_bells"]], ["The little path is steep, but at least it isn’t stairs.", "Bells! You'll never lose each other again. You'll want to."]],
	["Flour Sack Bo", "courtyard miller", 1.61, 0.83, [[-101.4, -526.8, "cow_mill", 5.0, 250.0], [-102.6, -524.8, "view", 3.0, 0.0]], ["A wind from the south means extra flour and a very dusty snout.", "FLOUR. I said FLOUR. Who's got a sour what?"]],
	["Juniper Turnip", "mill apprentice", 1.24, 1.26, [[-104.6, -523.2, "cow_mill", 4.0, 200.0], [-103.0, -522.2, "view", 2.0, 100.0]], ["I oil the cogs, not the sail. Learned that the hard way.", "They all shout at me. I'm the only one who can hear them."]],
	["Poppy Haybale", "feed farmer", 1.38, 1.14, [[-101.6, -522.6, "cow_feed", 6.0, 250.0], [-96.4, -522.4, "view", 2.0, 90.0]], ["We store the dry feed high, and keep the freshest hay for the calves.", "A GOAT? Where? ...Oh."]],
	["Cloud Cream Mei", "milk trader", 1.48, 1.03, [[-96.0, -520.8, "view", 9.0, 20.0], [-98.6, -521.0, "view", 4.0, 340.0]], ["Fresh milk and cloud butter from our dairy. Copper Nose has the counter.", "It's called cloud butter because it's up here. That's the whole recipe.", "PARDON?"]],
	["Rough Oats Rui", "quiet terrace gardener", 1.44, 0.91, [[-103.6, -494.8, "cow_feed", 7.0, 160.0], [-100.4, -496.4, "view", 5.0, 0.0]], ["The snowmelt waters these winter roots. Little gardens, big mountains.", "Shhh. Listen. ...No, that was the bells.", "It's the quietest place in the whole fort. It's outside it."]],
	["Slatehorn Tala", "dairy porter", 1.70, 0.72, [], ["Dairy crates need a steady hoof. There's no rushing a mountain.", "Overtake if you like. On the outside.", "Up in the morning, down in the evening. I've forgotten which this is."]],
]
## What they say when somebody rings it.
const DEAF := ["WHAT?", "COME IN!", "WHO'S THERE?", "I SAID IT'S VERY PEACEFUL!", "NO THANK YOU, WE'VE EATEN!", "IS IT FOGGY?", "BLESS YOU!", "IT'S OPEN!"]


static func _on(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, LAND.ground_y(x, z) + 0.05 + up, z)

## Behind a stall: where he stands, and which way he looks.
static func _behind(q: Vector3) -> Array: var turn := deg_to_rad(q.y); var p := Vector2(q.x, q.z) - Vector2(sin(turn), cos(turn)) * 0.95; return [_on(p.x, p.y), turn]


## Where one of the six starts out. (folk.gd)
static func home(who: String) -> Vector3: return _round(PASS[who][0], YARD.STAND)[0][0]

static func _round(stops: Array, stall: Vector3, up := 0.0) -> Array:
	var out := []
	for q in stops:
		var at := Vector3.ZERO; var turn := deg_to_rad(q[4])
		if q[0] == INF: var b := _behind(stall); at = b[0]; turn = b[1]
		else: at = _on(q[0], q[1], up)
		var stop := [at, q[2], q[3], turn]; if q.size() > 5: stop.append(q[5])
		out.append(stop)
	return out


static func build(folk, place: Node3D) -> Array:
	var all := []; var made: Dictionary = place.made
	for who: String in PASS:
		var n = folk.by_name.get(who); if n == null: continue
		n.routine = _round(PASS[who][0], YARD.STAND); n.collision_layer = 0; n.facing = n.routine[0][3]; n.extra["routine_reach"] = 0.46; n.extra["heckles"] = PASS[who][1]
	# the Wish Office
	var desk: Node3D = made["WishDesk"]; var turn := desk.rotation.y
	var clerk = _add(folk, Clerk.new(), "The Wish Clerk", "rat", 0.98, _flat(desk.transform * Vector3(-0.1, 0, -0.62)), "rat", 0.94, turn, ["I'm at lunch.", "I've been at lunch since spring. It's soup.", "That's form eleven. You want form twelve. We're out of form twelve.", "Next! ...Not you. You haven't been waiting long enough to be next.", "'More lanterns.' 'More lanterns.' 'More lanterns.' 'A pony.' There's always one."]); all.append(clerk)
	var first := YARD.before(made, "Wishes", -2.05, 2.35)
	all.append(_add(folk, null, "The Front of the Queue", "badger", 1.10, _on(first.x, first.z), "gomez", 0.82, turn + PI, ["I've been here since I was a cub. I'm next.", "Don't push. DON'T push. There's a system.", "I've forgotten what it was I wanted. I'm not losing my place, though.", "You can stand behind me. Somebody did, once. He's a tree now."]))
	# up there
	var float_: Node3D = made["TeaHouse"]; var tea = _add(folk, Aboard.new(), "The Tea Keeper", "ram", 1.08, float_.deck.global_transform * Vector3(0.55, 0.03, 1.12), "ram", 1.06, PI + 0.5, ["Mind the step. There didn't use to be one.", "We asked for a nicer view. We should've said how nice.", "It goes up a bit every year. I've stopped buying anything heavy.", "Sit down. Sit DOWN. You're making it lean.", "Tea? Hold on to it. No, with both."]); tea.deck = float_.deck; tea.spot = Vector3(0.55, 0.03, 1.12); all.append(tea)
	# by the posts
	var critic = _add(folk, Critic.new(), "The Wish Critic", "walter", 0.82, _on(-92.2, -551.2), "walter", 0.98, deg_to_rad(250.0), ["Go on, then. Send one up. I'll wait.", "I've seen them all. Every single one. 'Lanterns.'", "Mine came true. I wished to be right about people.", "It's not the wish. It's the spelling."]); all.append(critic)
	for i in 5: if made.has("WishPost%d" % i): made["WishPost%d" % i].wished.connect(critic.heard)
	# on the ice
	for i in 2: var s = _add(folk, Sledger.new(), ["The First Slider", "The Second Slider"][i], ["ratkid", "chick"][i], [0.60, 0.52][i], _on(-112.7, -586.0), ["rat", "chick"][i], [1.42, 1.2][i], PI, [["Again! AGAIN!", "Get off the ice, it's OURS.", "Race you! ...You're standing in the finish."], ["I went backwards. On purpose.", "My bum's frozen. It's great.", "Again! ...Wait. AGAIN!"]][i]); s.after = i * 0.47; all.append(s)
	# and at the gate
	all.append(_add(folk, Guard.new(), "The Gate Guard", "badger_patrol", 1.22, _on(-125.4, -543.6), "gomez", 0.90, deg_to_rad(300.0), ["Halt! ...Thank you. Nobody ever does that. Carry on.", "Nobody gets in without a lantern. Except everybody. They're very quick.", "I'm guarding it from the outside. The inside's somebody else's job.", "Business or pleasure? It's a pass. You pass."]))
	_cows(folk, place, all); return all


## On a floor there's no ground under.
static func _flat(p: Vector3) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.z) + 0.05, p.z)
static func _add(folk, n, title: String, model: String, height: float, at: Vector3, voice: String, pitch: float, face: float, says: Array): return load("res://scripts/world/canyon_folk.gd")._add(folk, n, title, model, height, at, voice, pitch, face, says)


# ------------------------------------------------------------------------------------------- the fort

static func _cows(folk, place: Node3D, all: Array) -> void:
	var herd := []
	for look in COWS.size():
		var q: Array = COWS[look]; if folk.by_name.has(q[0]): continue
		var up: float = q[6] if q.size() > 6 else 0.0; var stops := _round(q[4], FORT.STAND, up)
		if stops.is_empty(): stops = _ramp()                                     # (the porter: all the way down, and all the way up)
		var n = load("res://scripts/mountain_locals.gd").Resident.new(); n.setup({"name": q[0], "role": "cowfolk", "model": "carl", "height": q[2], "at": stops[0][0], "voice": "carl", "pitch": q[3], "roam": 0.0, "speed": 0.95 + 0.14 * float(look % 3), "vary": false}, folk)
		n.lines.assign(q[5]); n.routine = stops; n.collision_layer = 0; n.facing = stops[0][3]; n.next_line = INF; n.extra["routine_reach"] = 0.46; n.extra["windbell_job"] = q[1]; n.extra["windbell_line"] = q[5][0]; n.extra["heckles"] = q[5]; n.set_meta("windbell_cow", true)
		folk.add_child(n); folk.all.append(n); folk.by_name[q[0]] = n; herd.append(n); all.append(n)
		n.on_visual_ready(func(m):
			FINISH.apply(m, look)
			FINISH.attach_job_wear(m, q[1], look))
	var bell = place.made["Fort"].bell; var deaf := Deaf.new(); deaf.name = "Deaf"; deaf.herd = herd; place.add_child(deaf); place.made["Deaf"] = deaf; if bell: bell.rung.connect(deaf.heard)


static func _ramp() -> Array:
	var out := []; var line: Array = LAND.HOOF.slice(2, 11).map(func(p): return Vector2(p.x, p.z)); for i in line.size(): out.append([_on(line[i].x, line[i].y), "view" if i == 0 or i == line.size() - 1 else "walk", 6.0 if i == 0 or i == line.size() - 1 else 0.2, 0.0])
	for i in range(line.size() - 2, 0, -1): out.append([out[i][0], "walk", 0.2, 0.0])
	return out


## Somebody's rung it. They all answer, one after the other, and none of them what was asked.
class Deaf extends Node:
	var herd := []; var said := 0; var _queue := []; var _t := 0.0; var _quiet := 0.0
	func heard(hard: float, _by: Node) -> void:
		if hard < 0.12 or _quiet > 0.0: return
		_quiet = 9.0; for k in mini(6, herd.size()): _queue.append([0.9 + 0.55 * k, (said + k * 3) % herd.size(), DEAF[(said + k) % DEAF.size()]])
		said += 1; _t = 0.0
	func _process(dt: float) -> void:
		_quiet = maxf(0.0, _quiet - dt); if _queue.is_empty(): return
		_t += dt
		while not _queue.is_empty() and _queue[0][0] < _t:
			var q: Array = _queue.pop_front(); var n = herd[q[1]]; if is_instance_valid(n) and n.has_visual() and not n.speech.speaking(): n.say(q[2]); load(ANIME).emote(n, "shock", 0.9)


# ------------------------------------------------------------------------------------------- the pass

## At lunch. Bump the desk, or him, and he stamps something.
class Clerk extends "res://scripts/mountain_locals.gd".Resident:
	const STAMPED := ["DENIED.", "Pending.", "Lost. Congratulations.", "Approved! ...No. Wrong stamp.", "Filed. Under F. For filed."]
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); if not speech.speaking(): say(STAMPED[hits % STAMPED.size()])


## Goes where the floor goes. (On something that floats, there's no standing still.)
class Aboard extends "res://scripts/world/city_life.gd".Fixed:
	var deck: Node3D; var spot := Vector3.ZERO
	func _where(_dt: float) -> Vector3: return deck.global_transform * spot if is_instance_valid(deck) else routine[0][0]


## Every wish that goes up goes past him.
class Critic extends "res://scripts/mountain_locals.gd".Resident:
	const SAID := ["'%s.' Bold.", "'%s.' That's the ninth today.", "'%s.' You'll get it. You'll be sorry.", "'%s.' Two out of ten. One's for the paper.", "'%s'? In THIS weather?", "'%s.' Your mother must be so proud.", "'%s.' Ah. A classic."]
	var heard_ := 0; var last := ""
	func heard(text: String) -> void:
		if not has_visual() or _nearest_pet(16.0) == null: return
		last = SAID[heard_ % SAID.size()] % text; heard_ += 1; say(last)
		var to := Vector3(-97.0, 0, -551.0) - global_position; facing = atan2(to.x, to.z)


## Down the brook on whatever they sit on, and back up it on foot. It never gets old.
class Sledger extends "res://scripts/world/city_life.gd".Fixed:
	func mount_visual(bundle: PackedScene) -> void:
		super(bundle)
		if is_instance_valid(anim) and _visual_def.get("model") == "chick":
			preload("res://scripts/visual/chick_slide.gd").install(anim, _find_skeleton(model))

	const DOWN := [Vector2(-112.7, -586.4), Vector2(-112.8, -581.4), Vector2(-113.3, -576.9)]; const LONG := 9.6; const FAST := 4.6; const SLOW := 1.35
	var after := 0.0; var _t := -1.0; var down := true
	func _spot(d: float) -> Vector3: var u := clampf(d / LONG, 0.0, 1.0); var p: Vector2 = DOWN[0].lerp(DOWN[1], u * 2.0) if u < 0.5 else DOWN[1].lerp(DOWN[2], u * 2.0 - 1.0); var side := (0.55 if down else -0.55) * sin(PI * u) + (after - 0.2) * 0.8; return Vector3(p.x + side, load("res://scripts/world/saddle_land.gd").ground_y(p.x + side, p.y) + 0.03, p.y)
	func _where(dt: float) -> Vector3:
		var first := LONG / FAST + 1.1; var whole := first + LONG / SLOW + 0.9; if _t < 0.0: _t = after * whole
		_t = fmod(_t + dt, whole); down = _t < first; pose = "crouch" if down and _t < LONG / FAST else "idle"; pace = 0.0 if down or _t > whole - 0.9 else SLOW
		return _spot(_t * FAST) if down else _spot(LONG - (_t - first) * SLOW)
	func _look() -> float: return 0.12 if down else PI


## Nobody gets past him. Everybody does.
class Guard extends "res://scripts/mountain_locals.gd".Resident:
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void:
		hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); load("res://scripts/anime.gd").emote(self, "anger", 1.0); if not speech.speaking(): say(["That's assault on a gate!", "I'll write that down. ...Have you got a pencil?", "Right. You're barred. In. You're barred IN."][hits % 3])
