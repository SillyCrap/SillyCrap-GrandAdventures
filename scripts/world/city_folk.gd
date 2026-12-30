extends Node
## Who lives in Three Lantern City (docs/three-lantern-city.md). Nobody here has a name of their own yet but the monks (they had theirs before the city was rebuilt), so they go by what
## they do (docs/NAMES.md). The shops' names, and what's sold where, are still snow_city_locals.gd's: saved games go by them.
##
## Keepers behind their counters; people up and down the streets, in the way; the doorman of a club that's moved away; the lantern counter, who never gets to the end;
## five monks on their way to the forest and back, and four sitting by the spring. The ones who are up to something are in city_life.gd. When nobody's near they all sleep (_set_awake).

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const YARD := preload("res://scripts/world/city_yard.gd")
const OLD := preload("res://scripts/snow_city_locals.gd")
const RETAIL := preload("res://scripts/shop_site_registry.gd")
const FOREST := preload("res://scripts/snow_city_plan.gd")
const HUB := Vector2(45.0, -355.0)

## [house, whose shop, who, how tall, voice, pitch, what they say]
const KEEPERS := [
	["PaperInk", "Mountain Paper & Ink", "rat", 0.96, "rat", 1.06, ["Maps! Slightly folded. Fairly accurate. No refunds if you fall off the edge of one.", "North's at the top. It's always at the top. I don't know who decided that.", "You're standing on the bit I drew this morning."]],
	["HoneyBuns", "Golden Honey Buns", "cat_honey", 0.88, "rat", 0.92, ["Buns! Honey in them, honey on them, honey under them. Mind your sleeve.", "The secret's honey. That's the whole secret.", "You two look like you've been licking the counter. ...Have you?"]],
	["Snowdrop", "Snowdrop Noodles", "ram", 1.12, "ram", 0.96, ["Long noodles for a long life. Short noodles are half price. Draw your own conclusions.", "Slurp louder. The cook's insecure.", "The soup's been going since my grandmother. She's in the kitchen. She's fine. She's also been going since then."]],
	["WarmWool", "Warm Wool & Boots", "yak", 1.62, "ram", 0.62, ["All my own wool. Every scarf. I'm bald under this.", "Boots come in fours here. You want two? Then two of you share.", "That's Uncle, that jumper. He sheds beautifully."]],
	["Clover", "Clover Dumplings", "chick", 0.56, "chick", 1.16, ["Dumplings! Don't ask what's in them. I'm new.", "Eight for three. Nine if you can catch one.", "No chicken. We've NEVER done chicken. Why would you ASK that."]],
	["BellShop", "Bell Chime Traders", "cat_frantic", 0.92, "rat", 1.20, ["DON'T TOUCH THAT ONE. ...You touched it. Now we all have to wait.", "Bells! Loud ones, quiet ones, and the one that says my name.", "What? WHAT? I sell BELLS. You'll have to SPEAK UP."]],
	["Pottery", "Little Paw Pottery", "badger", 1.08, "gomez", 1.04, ["You break it, you've improved it. Half of these are awful.", "That's a bowl. That's also a bowl. That was going to be a horse.", "Careful of the shelf. And the floor. And yourself."]],
	["Lanterns", "Lantern Maker", "gomez", 1.24, "gomez", 0.88, ["Four thousand, they say. I've made nine thousand. Somebody's eating them.", "Orange is a lantern. Purple's a different sort of evening.", "It's called Three Lantern City. Nobody ever calls it Nine Thousand. Ungrateful."]],
	["Silk", "Jade Thread & Silk", "walter", 0.80, "walter", 1.0, ["Silk, sir? It does nothing for the cold and everything for the ego.", "I'd measure you, but I've only the one tape.", "Black and white never goes out. Trust me on that."]],
	["Ginger", "Ginger Steam Tea", "ram", 1.10, "ram", 1.10, ["Ginger tea. It clears the nose, the head and the room.", "One cup and you'll see colours. Two and they'll see you.", "Honey's in the pot. Tea's in there somewhere too."]],
	["Cocoa", "Amber Hot Chocolate", "ralph", 0.90, "ralph", 1.0, ["Hot chocolate. Drink it or wear it. I've no opinion.", "What are YOU looking at. ...Oh. A customer. What are you looking at, SIR.", "It's amber because of the honey. It's lumpy because of me."]],
	["Pies", "Lucky Pie Cart", "rat", 0.96, "rat", 0.90, ["Lucky pies! One in twelve's got a coin in it. One in twelve's got the coin I lost.", "There was a cart. It went down the hill. It was a very lucky cart. For the hill.", "Bite down slowly. Trust me."]],
]
## The shops that lost their houses when the city moved, in Barrel Alley: [stall (city_yard.gd), whose, who, how tall, voice, pitch, what they say]
const ALLEY := [
	["Mooncake", "Mooncake Bakery", "chick", 0.58, "chick", 1.06, ["We had a shop. It had a door. I miss the door.", "Mooncakes! Round as the moon, heavy as the moon. Lift with your knees."]],
	["Finch", "Snow Finch Apothecary", "ralph", 0.92, "ralph", 0.94, ["Something for the nerves? Something for the opposite of nerves?", "It's medicinal. Everything's medicinal if you frown while you do it."]],
	["Rice", "Honey Rice Kitchen", "badger", 1.06, "gomez", 1.08, ["Rice in honey. Honey in rice. I've written a book about it. It's short.", "Sit down. ...There's nowhere to sit. Stand down."]],
	["Cedar", "Red Cedar Gifts", "ram", 1.12, "ram", 1.02, ["Souvenirs. That one says THREE LANTERN CITY. That one says THREE LANTERN CITTY. That one's cheaper.", "Buy your friend something. He's looking at it. He's licking it. He's bought it."]],
	["Mugs", "Mountain Mugs", "gomez", 1.22, "gomez", 0.94, ["Mugs. They're for the fountain. One mug, one cup. Bigger mug, bigger cup. You follow.", "The handle's on the left. If you're left-handed, turn round."]],
	["Wraps", "Tea & Trail Wraps", "rat", 0.94, "rat", 1.02, ["It's a wrap. It's what's left, in what's left. Lovely.", "Take one up the mountain. Take one down the mountain. Nobody's ever taken one along the mountain."]],
	["Nuts", "Heavenly Candied Nuts", "rat", 0.94, "rat", 1.12, ["Nuts! Candied! Don't bite, SUCK. My uncle bit.", "Go on, ask me what sort of nuts. Everybody does. They all think they're the first."]],
	["Warming", "Lucky Warming House", "yak", 1.60, "ram", 0.70, ["It's a house. It's just got no walls. Or roof. It's a warm idea.", "Come in and get warm. You're in. That's it. That's the service."]],
]
## What you hear in the streets: [who's about there, their beat, what they say]
const WORDS := {
	"Market": ["Mind out! ...No, I'll wait. I'm not in a hurry. I'm in the WAY.", "You're walking on the wrong side. There isn't a right one. It's a whole thing.", "Have you tried the fountain? Have you tried getting AWAY from the fountain?", "New here? You've got that look. The upright one.",
		"I came out for milk. That was Tuesday.", "Oi, goat. Your llama's leaking.", "That's a lovely chin on you. Shame about the rest of the street.", "If you see a cat with a honeycomb, you didn't.", "Somebody pushed me in the barrel. Somebody was very kind."],
	"Artisan": ["Everything on this street's made by hand. Mostly the prices.", "Don't lean on that wall. It's leaning on us.", "I'm not lost. I live here. Which one's mine?", "They say the club's moved. The queue hasn't.", "Sniff that. That's either lamp oil or lunch.", "You'd make a nice rug. That's a compliment, on this street."],
	"Temple": ["The monks say breathe in. They never say when to stop.", "Four hundred steps, and I've left my keys at the bottom.", "Best view in the city. You're standing in it.", "Shh. The opera's rehearsing. ...It's always that loud.", "I used to be able to see my house from here. Then they built yours."],
	"Heights": ["The river comes out of the rock. Nobody knows what it was doing in there.", "Don't drink from the spring. The fish are drunk enough.", "It never freezes. Neither did my uncle. Same reason.", "They sit by that water all day. I tried it. I fell in.", "Quiet up here, isn't it? I'll fix that."],
	"Bridge": ["Look down. That's where hats go.", "This bridge has stood for four hundred years. It's having a rest from it on Sundays.", "Brewers that way. Bed the other. I keep getting it backwards.", "No jumping off. It's not forbidden, it's just been done."]}
const MODELS := [["rat", 0.95, "rat"], ["cat_honey", 0.88, "rat"], ["badger", 1.18, "gomez"], ["walter", 0.77, "walter"], ["ram", 1.15, "ram"], ["ralph", 0.90, "ralph"], ["chick", 0.53, "chick"], ["ratkid", 0.58, "rat"], ["cat_frantic", 0.92, "rat"], ["yak", 1.66, "ram"], ["gomez", 1.26, "gomez"]]

var host: Node
var residents: Array = []
var vendors: Array = []
var meditators: Array = []
var awake := false
var poll := 0.0


func build(folk: Node, city: Node, terrain: Node) -> Node:
	name = "ThreeLanternCityLocals"; host = folk.main
	for k in KEEPERS:
		var house: Node3D = city.made.get(k[0]); if house == null: continue
		var s: Dictionary = house.get_meta("sockets"); var at: Vector3 = house.global_transform * (s.counter + Vector3(0, 0.02, -1.15) if s.has("counter") else s.door + Vector3(1.0, 0.02, 0.75)); var face: float = house.rotation.y
		var who: String = k[1] + " Keeper"; var sells: bool = who == RETAIL.CITY_ACTIVE; var n = _add(folk, null, who, k[2], k[3], at, k[4], k[5], face, k[6])
		if sells: n.routine = [[at, "sell", 25.0, face, "market_map"]]
		else: n.set_meta("retail_scenic", true)
		vendors.append(n); city.vendor_spots.append([k[1], at, rad_to_deg(face)])
	for k in ALLEY:
		if not city.made.has("Stall_" + k[0]): continue
		var where: Array = YARD.seller(k[0]); var n = _add(folk, null, k[1] + " Keeper", k[2], k[3], where[0], k[4], k[5], where[1], k[6]); n.set_meta("retail_scenic", true); vendors.append(n); city.vendor_spots.append([k[1], where[0], rad_to_deg(where[1])])
	var door: Node3D = city.made.get("BootsPants")
	if door != null: _add(folk, Doorman.new(), "The Doorman", "yak", 1.72, door.global_transform * (door.get_meta("sockets").door + Vector3(0.0, 0.02, 0.62)), "ram", 0.56, door.rotation.y, Doorman.SAYS)
	var guild: Node3D = city.made.get("Guild")
	if guild != null: _add(folk, Counter.new(), "The Lantern Counter", "walter", 0.82, _on(107.4, -409.0), "walter", 0.94, 2.5, [])
	# up and down the streets
	var beats := {"Market": _way(LAND.MAIN.slice(1, 7)) + [_on(74.0, -350.6), _on(83.4, -350.8), _on(93.4, -349.4), _on(94.6, -342.0)], "Artisan": _way(LAND.PAPER.slice(1, 9)), "Temple": _way(LAND.LANE) + _way(LAND.UPPER.slice(1)), "Heights": _way(LAND.SPRING.slice(1, 5)),
		"Bridge": _way(LAND.MAIN.slice(5, 8)) + _over() + _way(LAND.MAIN.slice(10, 15))}
	var i := 0
	for street: String in beats:
		var way: Array = beats[street]; var round_ := way.duplicate()
		for k in range(way.size() - 2, 0, -1): round_.append(way[k])
		for j in {"Market": 7, "Artisan": 5, "Temple": 5, "Heights": 3, "Bridge": 5}[street]:
			var m: Array = ["rat", 0.90 + 0.02 * (i % 5), "rat"] if i % 5 in [1, 3] else MODELS[(i * 7 + 3) % MODELS.size()]; var stops := []; var side := (float((i * 5) % 7) / 6.0 - 0.5) * (1.9 if street != "Bridge" else 1.4); var from: int = (j * 3) % round_.size()
			for k in round_.size():
				var a: Vector3 = round_[(from + k) % round_.size()]; var b: Vector3 = round_[(from + k + 1) % round_.size()]; var out := Vector3(b.z - a.z, 0, a.x - b.x).normalized() * side; var p := a + out
				if absf(a.y - LAND.ground_y(a.x, a.z)) < 0.4: p.y = LAND.ground_y(p.x, p.z) + 0.02
				stops.append([p, "shop" if (k + j) % 6 == 0 and street != "Bridge" else "chat" if (k + j) % 5 == 0 else "walk", 0.3 + float((j + k) % 3) * 0.15])
			var says := []; var bag: Array = WORDS[street]
			for k in 3: says.append(bag[(j * 2 + k) % bag.size()])
			var n = _add(folk, null, "Lantern %s Walker %02d" % [street, j + 1], m[0], m[1], stops[0][0], m[2], 0.9 + float((i * 3) % 5) * 0.07, 0.0, says); n.routine = stops; i += 1
	# the monks: out to the forest, round it, and home again
	for j in 5:
		var stops := []; var way: Array = FOREST.FOREST_ROUTE
		for k in way.size(): var q: Vector3 = way[(k + j) % way.size()]; stops.append([Vector3(q.x, terrain.land_face_y(q.x, q.z), q.z), "view" if k % 3 == 0 else "walk", 3.6 if k % 3 == 0 else 0.3])
		var n = _add(folk, null, ["Brother Jun", "Brother Pine", "Sister Mei", "Brother Moss", "Novice Cloud"][j], "goat" if j % 2 == 0 else "ram", 1.04 + float(j % 3) * 0.06, stops[0][0], "ram", 0.92 + j * 0.05, 0.0,
			[["We walk the forest once a day. The forest has never walked us."], ["Breathe in the pine. Breathe out the... that wasn't pine."], ["Peace, friends. And mind the root."], ["I took a vow of silence. I'm not very good at it."], ["Are we there? ...I know. There is no there. But are we?"]][j]); n.routine = stops
	# and round the spring
	for j in city.meditation_spots.size():
		var at: Vector3 = city.meditation_spots[j]; var away := atan2(61.0 - at.x, -408.0 - at.z)
		var n = _add(folk, Sitter.new(), ["Brother Cedar", "Brother Frost", "Sister Willow", "Novice Plum"][j], "goat" if j % 2 == 0 else "llama", 1.06 if j % 2 == 0 else 1.38, at, "ram", 0.86 + j * 0.08, away, []); n.extra["quiet_meditation"] = true; meditators.append(n)
	load("res://scripts/world/city_life.gd").build(folk, city, _add)
	_set_awake(false); return self


func _add(folk, n, title: String, model: String, height: float, at: Vector3, voice: String, pitch: float, face: float, says: Array):
	var who = load("res://scripts/world/canyon_folk.gd")._add(folk, n, title, model, height, at, voice, pitch, face, says); residents.append(who)
	who.on_visual_ready(func(m): for q: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return who


static func _on(x: float, z: float) -> Vector3: return Vector3(x, LAND.ground_y(x, z) + 0.02, z)
static func _way(line: Array) -> Array: return line.map(func(q): return _on(q.x, q.z))
static func _over() -> Array: return TOWN.STONE_BRIDGE.map(func(q): return q + Vector3(0, 0.05, 0))


func _process(dt: float) -> void:
	poll -= dt
	if poll > 0.0: return
	poll = 0.45; var close := false
	if is_instance_valid(host) and host.is_playing():
		for p in host.players:
			if p and not p.leaving and is_instance_valid(p.pet) and not p.pet.roster_dormant and Vector2(p.pet.global_position.x, p.pet.global_position.z).distance_to(HUB) < (175.0 if awake else 150.0): close = true; break
	if close != awake: _set_awake(close)


func _set_awake(active: bool) -> void:
	awake = active
	for n in residents:
		n.visible = active and (not is_instance_valid(host) or not host.get("guest") or (n.lan_snapshot_seen and n.lan_snapshot_visible))
		n.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		if n.anim: n.anim.active = active


# ------------------------------------------------------------------------------------------- the ones who only do one thing

## The club's gone up to the Spires. The door hasn't, and neither has he. (He's never been in. He's a yak: he doesn't fit.)
class Doorman extends "res://scripts/mountain_locals.gd".Resident:
	const SAYS := ["Not on the list.", "Boots. And pants. You've got neither, between you.", "The club moved up to the Spires. Nobody's told the door. So: not on the list.", "It's very exclusive tonight. There's nobody in there at all.", "I've never been in. I don't fit. That's how good it is.", "You can wait. That's the queue. You're the queue."]
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void:
		hits += 1; squash = -0.22; flinch = 0.4; _yelp(force); load("res://scripts/anime.gd").emote(self, "anger", 1.1)
		if not speech.speaking(): say(["That's you off the list. You weren't on it. Now you're OFF it.", "Hit me again. That's the most anybody's done here in years.", "Still not on the list."][hits % 3])


## He's counting the lanterns. He's been at it a long time. Whoever comes near makes him lose his place.
class Counter extends "res://scripts/mountain_locals.gd".Resident:
	const LOST := ["...and six. SIX, and... What? No. No no no. ...One.", "Don't talk to me don't talk to me don't... One.", "I had TWO THOUSAND of them. ...One.", "You BREATHED. I heard it. ...One.", "Was that the red one or the round one? They're all the red one. ...One."]
	var count := 3987
	var next := 0.0
	var upset := 0.0
	func _think(dt: float) -> Vector3:
		var pet := _nearest_pet(16.0); state = "idle"; extra["at_stop"] = true
		if pet == null: return Vector3.ZERO
		var d: Vector3 = pet.global_position - global_position; var far := d.length()
		if clock < upset: facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 8.0)); return Vector3.ZERO
		facing = lerp_angle(facing, float(routine[0][3]) + sin(clock * 0.31) * 0.8, minf(1.0, dt * 2.0))
		if far < 3.4 and count > 4: lose()
		elif clock > next and not speech.speaking(): next = clock + 2.6; count += 1; say("%s." % spelled(count))
		return Vector3.ZERO
	func lose() -> void: count = 1; upset = clock + 4.5; next = clock + 6.0; say(LOST[spoken % LOST.size()]); spoken += 1; load("res://scripts/anime.gd").emote(self, "shock", 1.4)
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); lose()
	static func spelled(n: int) -> String:
		const ONES := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]; const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
		var out := ""
		if n >= 1000: out += ONES[n / 1000] + " thousand "; n %= 1000
		if n >= 100: out += ONES[n / 100] + " hundred "; n %= 100
		if out != "" and n > 0: out += "and "
		out += ONES[n] if n < 20 else TENS[n / 10] + ("-" + ONES[n % 10] if n % 10 else ""); out = out.strip_edges(); return out.left(1).to_upper() + out.substr(1)


## Sitting by the water, thinking of nothing. It takes a good deal to stop them.
class Sitter extends "res://scripts/mountain_locals.gd".Resident:
	func _drive_anim(flat: float, dt: float) -> void:
		if anim == null or clock < act_until or state in ["flung", "down"]: super(flat, dt); return
		var want := "sit" if anim.has_animation("sit") else "crouch"
		if not anim.has_animation(want): super(flat, dt); return
		if cur_anim != want or not anim.is_playing(): anim.play(want, 0.25); cur_anim = want; anim.speed_scale = 0.25
	func _think(_dt: float) -> Vector3: state = "idle"; extra["at_stop"] = true; return Vector3.ZERO
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.25; flinch = 0.4; _yelp(force); if hits % 3 == 0 and not speech.speaking(): say(["Ommm... ow.", "I forgive you. I'm writing it down, but I forgive you.", "There is no butt. There is only the moment of the butt."][hits / 3 % 3])
