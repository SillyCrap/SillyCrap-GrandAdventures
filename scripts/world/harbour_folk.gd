extends Node3D
## Who's about on Cloud Dock's floating harbour, and what they get up to (docs/cloud-dock.md). They're children of the island, so they go up and down with it; like the bog's frogs
## (frogs.gd) they're only for show: every machine has its own, nobody's stopped by them, and nothing in the story needs them.
##
##   The Flightless Club: penguins who can fly, any day now. They run up the ramp and jump off the island. The wind throws them back. It does the same for you.
##   The queue: it's for nothing, and it goes round in a circle. Everybody's waiting for the one in front.
##   Freight: a rat with a crate. It goes there. Then it goes back.
##   The left luggage: one of the bags snores. Hit it and it gets up and moves somewhere quieter.
##   When a dolphin goes over, they all stop and look up. Nobody's rude about dolphins.

const LOCAL := preload("res://scripts/mountain_locals.gd")
const PLACE := preload("res://scripts/world/harbour_place.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const NEAR := 95.0                                                       # somebody this close, and they're awake
const LAND_AT := Vector3(224.4, 34.60, -51.2)                            # where the wind puts you down
const GUST := Vector3(243.0, 0.0, -47.6)                                 # the middle of the updraft, out past the end of the ramp
const HOP := ["This is the one.", "I can FEEL it today.", "Tell my wife I flew.", "Flaps down. Or up. One of those.", "For Walter!", "Watch this. Watch. Are you watching?"]
const BACK := ["I flew! Down counts!", "Did you see that? I was IN it!", "...Same time tomorrow?", "Nearly had it. Ran out of up.", "The landing's the hard part. And the flying.", "Again!"]
const QUEUE := ["There's a queue, you know.", "Excuse me. The back's behind them.", "Been here since Tuesday. Moving well, though.", "What's it for? No idea. Lovely queue.", "If I leave now I'll lose my place.", "Are you the front? Somebody must be the front.", "No pushing in.", "My mother stood in this queue."]
const FREIGHT := ["It goes there. Then it goes back. That's freight.", "I don't know what's in it. It's lighter than it was.", "Union rules. One box. All day.", "Mind your tail."]
const DOLPHIN := ["Ooh.", "Look at that.", "...Never gets old.", "Shh. Here she comes.", "Bless her."]
const BAG := ["Mmf. FRAGILE. Can't you read?", "I'm a suitcase. Go away.", "Five more stops.", "Do you MIND? I'm in transit.", "That's my handle!"]

var harbour: Node3D
var folk
var hands: Array = []
var awake := true
var _to_make: Array = []
var _look := 0.0
var _caught := {}                                                        # pets on their way back up: pet -> [from, how far through]
var flying := 0.0                                                        # (whoever carries somebody has this: the camera asks. Never a long ride, so never the wide view)
var caught := 0                                                          # (tests)
var beast: Node3D                                                 # the dolphin that's going over


static func on(harbour_: Node3D) -> Node3D: var me = new(); me.name = "HarbourFolk"; me.harbour = harbour_; harbour_.island.add_child(me); return me


# ------------------------------------------------------------------------------------------- one of them

class Hand extends LOCAL.Resident:
	var all
	var day := []                                                         # [what, seconds, where (on the island), which way]: round and round
	var step := 0
	var t := 0.0
	var began := Vector3.ZERO
	var ring := -1                                                        # their place in the queue
	var cheer := []                                                       # what they say before they jump, and after
	var jumps := 0
	var _scan := 0.0
	var _gawp := 0.0

	func now() -> Array: return day[step]

	func _physics_process(dt: float) -> void:
		clock += dt; velocity = Vector3.ZERO; state = "idle"; var lean := 0.0; var roll := 0.0; var up := 0.0; extra["at_stop"] = true
		if ring >= 0: _queue(dt)
		elif day.is_empty(): return
		else:
			t += dt; var s := now(); var to: Vector3 = s[2]; var k := clampf(t / maxf(s[1], 0.01), 0.0, 1.0); extra["at_stop"] = s[0] in ["stand", "work"]
			match s[0]:
				"walk", "run":
					position = began.lerp(to, k); velocity = (to - began) / maxf(s[1], 0.01); state = "walk"; facing = lerp_angle(facing, atan2(velocity.x, velocity.z), minf(1.0, dt * 7.0))
				"ramp":
					var u := k * k * (1.8 - 0.8 * k); position = PLACE.ramp_at(u); var d: Vector3 = PLACE.RUNWAY[1] - PLACE.RUNWAY[0]; velocity = Vector3(d.x, 0, d.z).normalized() * lerpf(1.5, 6.5, k); facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 9.0)); lean = 0.22 * k
				"fly":                                                          # a moment of it. Then the rest of it
					var d: Vector3 = PLACE.RUNWAY[1] - PLACE.RUNWAY[0]; d.y = 0.0; var out := d.normalized(); position = began + out * (6.4 * t - 0.9 * t * t) + Vector3.UP * (3.4 * t - 5.6 * t * t * smoothstep(0.35, 1.1, t)); lean = lerpf(-0.35, 1.5, smoothstep(0.5, 1.5, t)); roll = TAU * 1.5 * smoothstep(1.2, 2.6, t)
				"blown":
					position = _arc(began, to, k, 7.5); roll = TAU * 2.0 * k; lean = 1.2 * sin(PI * k)
				"slide":
					position = began.lerp(to, 1.0 - (1.0 - k) * (1.0 - k)); lean = 1.35 * (1.0 - smoothstep(0.75, 1.0, k)); up = 0.16 * height * (1.0 - smoothstep(0.75, 1.0, k))
				_:
					position = to; if s.size() > 3 and not _looking(dt): facing = lerp_angle(facing, s[3], minf(1.0, dt * 4.0))
			if k >= 1.0: _next()
		_animate(dt); model_root.rotation.x += lean; model_root.rotation.z += roll; model_root.position.y += up; _about(dt)

	## [high] metres up over the higher end.
	static func _arc(a: Vector3, b: Vector3, k: float, high: float) -> Vector3:
		var top := maxf(a.y, b.y) + high; var u := sqrt(top - a.y); var d := sqrt(top - b.y); var s := k * (u + d) - u; return Vector3(lerpf(a.x, b.x, k), top - s * s, lerpf(a.z, b.z, k))

	func _next() -> void:
		var was: String = now()[0]; step = (step + 1) % day.size(); t = 0.0; began = position; var s := now()
		if s[0] == "work": play_act(); if not cheer.is_empty(): say(cheer[0].pick_random())
		elif s[0] == "fly": jumps += 1; Sfx.play_near("whoosh", global_position, 30.0, -8.0, 1.4)
		elif was == "fly": all.puff(global_position)
		elif s[0] == "blown": position = Vector3(GUST.x, LAND_AT.y - 13.0, GUST.z); began = position; reset_physics_interpolation()
		elif s[0] == "slide": squash = -0.3; all.thump(global_position)
		elif was == "slide" and not cheer.is_empty(): say(cheer[1].pick_random()); load("res://scripts/anime.gd").emote(self, "dizzy", 1.8)
		if s.size() > 4: say(s[4])

	## One place on every few seconds. All of them. There isn't a front.
	func _queue(dt: float) -> void:
		var n: int = all.ringed; var at: Vector3 = RING; var beat := clock_of() / 5.5 - ring * 0.045; var on_ := floorf(beat) + smoothstep(0.78, 1.0, beat - floorf(beat)); var a := TAU * (float(ring) / n - on_ / (n * 2.0))
		var was := position; position = PLACE.on(Vector2(at.x + cos(a) * RING_WIDE, at.z + sin(a) * RING_WIDE), 0.07); velocity = (position - was) / maxf(dt, 0.001) if was.distance_to(position) < 0.5 else Vector3.ZERO; extra["at_stop"] = velocity.length() < 0.1
		if not _looking(dt): facing = lerp_angle(facing, atan2(sin(a), -cos(a)), minf(1.0, dt * 5.0))
	func clock_of() -> float: return all.time

	## When a dolphin goes over, you look.
	func _looking(dt: float) -> bool:
		if not is_instance_valid(all.beast): _gawp = 0.0; return false
		var d: Vector3 = all.beast.global_position - global_position; if Vector2(d.x, d.z).length() < 5.0: return false
		if _gawp <= 0.0 and randf() < 0.3 and not speech.speaking() and all.somebody(global_position, 14.0): say(DOLPHIN.pick_random())
		_gawp += dt; facing = lerp_angle(facing, atan2(d.x, d.z), minf(1.0, dt * 3.0)); return true

	func _drive_anim(flat: float, dt: float) -> void:
		if day.is_empty() or anim == null or clock < act_until: super(flat, dt); return
		var want: String = {"ramp": "run", "run": "run", "fly": "flap", "blown": "air", "slide": "air"}.get(now()[0], ""); if want == "": super(flat, dt); return
		if not anim.has_animation(want): want = "air" if anim.has_animation("air") else "run"
		if cur_anim != want or not anim.is_playing(): anim.play(want, 0.15); cur_anim = want
		anim.speed_scale = 3.0 if want == "flap" else 1.0

	## Who's near: talked to, bumped into, or run over.
	func _about(dt: float) -> void:
		_scan -= dt
		if _scan > 0.0: return
		_scan = 0.12; if extra["at_stop"]: _local_conversation()
		var p := _nearest_pet(3.0) as Pet; if p == null or absf(p.global_position.y - global_position.y) > 1.6: return
		var gap := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length(); var fast := Vector2(p.velocity.x, p.velocity.z).length()
		if gap < 0.8 + 0.3 * height and (fast > 6.0 or p.butt > 0.0 or p.charging > 0.0) and clock > extra.get("next_hit", 0.0): extra["next_hit"] = clock + 1.2; get_hit(p.facing, 1.4 if p.charging > 0.0 else 0.8, p)

	## Knocked: they spin round, and have something to say about it. (They don't leave the island; they've got a place in the queue to think of.)
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void:
		hits += 1; squash = -0.35; flinch = 0.6; _yelp(force); Sfx.play("punch", global_position + Vector3.UP * height * 0.6, -6.0 + force * 4.0, 1.0, 0.2 * force); load("res://scripts/anime.gd").emote(self, "anger" if hits % 2 else "dizzy", 1.4)


const RING := Vector3(297.0, 37.31, -66.2)
const RING_WIDE := 2.9
var ringed := 0
var time := 0.0


# ------------------------------------------------------------------------------------------- the bag that snores

class Bag extends StaticBody3D:
	const LONG := 3.4
	const SPOTS := [Vector3(196.4, 0, -66.4), Vector3(194.2, 0, -63.4), Vector3(197.6, 0, -69.2), Vector3(187.2, 0, -64.2)]
	var all; var look: Node3D; var speech; var spot := 0; var woken := 0
	var _t := 0.0; var _voice: AudioStreamPlayer3D; var _from := Vector3.ZERO; var _go := -1.0; var _calm := 0.0

	func _ready() -> void:
		_voice = AudioStreamPlayer3D.new(); _voice.stream = load("res://assets/audio/farm/snore.ogg"); _voice.bus = &"SFX"; _voice.unit_size = 3.5; _voice.max_distance = 18.0; _voice.volume_db = -5.0; _voice.pitch_scale = 1.15; add_child(_voice); position = PLACE.on(Vector2(SPOTS[0].x, SPOTS[0].z), 0.0)
	func smash(_charged := false) -> bool: wake(); return false
	func smash_at(_charged: bool, _where: Vector3, _normal: Vector3) -> bool: wake(); return false
	func bounced(_where: Vector3, _fast: float, _heavy: float) -> float: wake(); return 6.0
	## Up on its corners, and off, in three cross little hops.
	func wake() -> void:
		if _go >= 0.0 or _calm > 0.0: return
		woken += 1; _voice.stop(); _from = position; spot = (spot + 1) % SPOTS.size(); _go = 0.0; if speech: speech.say(BAG[woken % BAG.size()])
		var a := load("res://scripts/anime.gd"); a.emote(self, "anger", 1.3); Sfx.play_near("pop", global_position, 30.0, -4.0, 0.7)
	func _physics_process(dt: float) -> void:
		if _calm > 0.0: _calm -= dt
		if _go >= 0.0:
			var was := _go; _go += dt / 1.7; var to: Vector3 = PLACE.on(Vector2(SPOTS[spot].x, SPOTS[spot].z), 0.0); var k := minf(_go, 1.0); var h := fmod(k * 4.0, 1.0); position = _from.lerp(to, k) + Vector3.UP * 1.7 * h * (1.0 - h); look.rotation = Vector3(0.0, look.rotation.y + dt * 4.0, 0.25 * sin(k * TAU * 4.0)); look.scale = Vector3(1.0, 1.0 + 0.22 * sin(h * TAU), 1.0)
			if int(was * 4.0) != int(k * 4.0): Sfx.play_near("thud", global_position, 30.0, -10.0, 1.6)
			if _go >= 1.0: _go = -1.0; _calm = 4.0; look.rotation.z = 0.0; position = to; _t = 0.0
			return
		if _calm > 0.0 or not all.somebody(global_position, 45.0): return
		var was_ := _t; _t = fmod(_t + dt, LONG); if _t < was_: _voice.play()
		var b := sin(PI * minf(_t / 1.7, 1.0)) if _t < 1.7 else -0.3 * sin(PI * (_t - 1.7) / 1.7); look.scale = Vector3(1.0 + 0.07 * b, 1.0 + 0.13 * b, 1.0 + 0.09 * b)


# ------------------------------------------------------------------------------------------- putting them there

func _ready() -> void: _to_make = _who()


## Everybody: [name, which model, how tall, how low they talk, their day, what else]. The first ones are the ones a phone gets.
func _who() -> Array:
	var out := []; var few: bool = FINE.lite; var y := 37.60; var club := [["Captain Flaps", 0.92, 0.95], ["Icarus Jr.", 0.70, 1.25], ["Auntie Updraft", 0.86, 1.10], ["Low Altitude Lou", 1.02, 0.80]]; if few: club = club.slice(0, 2)
	var there := Vector3(219.4, y, -41.9); var back := [Vector3(220.6, 34.62, -53.9), Vector3(216.6, 34.70, -54.0), Vector3(216.6, y, -48.6), Vector3(216.8, y, -44.6), there]; var long: float = PLACE.RUNWAY[0].distance_to(PLACE.RUNWAY[1]); var way: float = atan2(PLACE.RUNWAY[1].x - PLACE.RUNWAY[0].x, PLACE.RUNWAY[1].z - PLACE.RUNWAY[0].z)
	for i in club.size():
		var day := [["stand", 2.4, there, way], ["work", 1.8, there, way], ["ramp", long / 4.2, PLACE.RUNWAY[1]], ["fly", 2.7, Vector3.ZERO], ["gone", 1.3, Vector3(GUST.x, 8.0, GUST.z)], ["blown", 2.1, LAND_AT], ["slide", 1.0, LAND_AT + Vector3(-1.9, 0.0, -0.6)], ["stand", 3.4, LAND_AT + Vector3(-1.9, 0.0, -0.6), 2.2]]; var from: Vector3 = day[-1][2]
		for p: Vector3 in back: day.append(["walk", from.distance_to(p) / 1.15, p]); from = p
		var whole := 0.0; for s in day: whole += s[1]
		out.append([club[i][0], "walter", club[i][1], club[i][2], day, {"late": whole * i / club.size(), "cheer": [HOP, BACK], "says": HOP}])
	var line := [["rat", 0.92, 1.0], ["ram", 1.05, 0.95], ["gomez", 1.15, 0.85], ["ratkid", 0.60, 1.4], ["walter", 0.90, 1.0], ["cat_honey", 0.95, 1.1], ["badger", 0.90, 0.8]]; if few: line = line.slice(0, 5)
	ringed = line.size(); for i in ringed: out.append(["Queuer %d" % (i + 1), line[i][0], line[i][1], line[i][2], [], {"ring": i, "says": [QUEUE[i % QUEUE.size()], QUEUE[(i + 3) % QUEUE.size()]]}])
	var a := Vector3(203.4, 34.70, -79.6); var b := Vector3(207.6, 34.70, -70.2); var c := Vector3(216.2, 34.62, -66.4)
	out.append(["Lugsworth", "rat", 0.95, 0.85, [["stand", 2.6, a, PI, "Right. This one goes to the shed."], ["walk", a.distance_to(b) / 1.1, b], ["walk", b.distance_to(c) / 1.1, c], ["stand", 2.8, c, PI * 0.5, "Shed says it's not theirs."], ["walk", b.distance_to(c) / 1.1, b], ["walk", a.distance_to(b) / 1.1, a]], {"box": true, "says": FREIGHT}])
	out.append(["Skimp", "rat", 1.02, 0.75, [["stand", 9.0, Vector3(210.0, 34.70, -74.2), 0.6], ["work", 2.0, Vector3(210.0, 34.70, -74.2), 1.9]], {"says": ["Nobody signs for that one. It hums.", "Bear's Peak, it says. Bear says he never ordered it. Then he laughs.", "Lick it? No. The last lad who licked it can see Thursday.", "It was here when I started. It's been a different size since."]}])
	out.append(["Stub", "cat_frantic", 0.92, 1.15, [["stand", 11.0, Vector3(282.7, 37.40, -66.6), PI * 0.5], ["work", 2.0, Vector3(282.7, 37.40, -66.6), PI * 0.5]], {"says": ["Single or return? Nobody's ever returned to say.", "The late one's early. The early one's cancelled. The cancelled one's lovely this time of year.", "*hic* All tickets are final. So's the drink.", "I can sell you a seat, or I can sell you a very good chair."]}])
	out.append(["Handles", "ratkid", 0.66, 1.3, [["stand", 8.0, Vector3(192.6, 34.72, -64.9), 0.0], ["work", 2.0, Vector3(192.6, 34.72, -64.9), 0.4]], {"says": ["If it snores, it's extra.", "We don't ask what's in them. We ask them to keep it down.", "Lost luggage, found luggage, and luggage that went for a walk.", "That one ate the one next to it."]}])
	if few: return out
	out.append(["Old Tailwind", "walter", 1.0, 0.72, [["stand", 99.0, Vector3(221.4, 37.86, -36.4), PI]], {"sleeps": true, "says": ["*hic* I flew once. It was a Tuesday.", "Is the tub moving, or is it the mountain?", "Wake me when I land."]}])
	out.append(["Keeper Lowtide", "ram", 1.10, 0.9, [["stand", 14.0, Vector3(290.8, 37.40, -70.4), 3.9], ["work", 2.4, Vector3(290.8, 37.40, -70.4), 3.9]], {"says": ["The turtle was here before the island was. I don't know how. I bring it honey.", "They were the first ones, the old turtles. Everything else is just standing on them.", "Don't climb on it, dear. ...Well. Ask first."]}])
	return out


func _make(w: Array) -> void:
	var o: Dictionary = w[5]; var at: Vector3 = w[4][0][2] if not w[4].is_empty() else RING; var n := Hand.new(); n.all = self
	n.setup({"name": w[0], "role": LOCAL.RESIDENT_ROLE, "model": w[1], "height": w[2], "at": at, "voice": {"cat_honey": "cat", "cat_frantic": "cat", "ratkid": "rat"}.get(w[1], w[1]), "pitch": w[3], "gait": "waddle" if w[1] == "walter" else "walk", "roam": 0.0, "speed": 1.1, "vary": true}, folk)
	n.name = String(w[0]).validate_node_name().replace(" ", ""); n.remove_from_group("folk"); n.collision_layer = 0; n.collision_mask = 0; n.lines.assign(o.get("says", QUEUE)); n.day = w[4]; n.ring = o.get("ring", -1); n.cheer = o.get("cheer", []); n.clock = 3.0
	add_child(n); n.position = at; n.began = at; var late: float = o.get("late", 0.0)
	while late > 0.0 and not n.day.is_empty():                                  # (they don't all start at the same end of it)
		if late < n.now()[1]: n.t = late; break
		late -= n.now()[1]; n.began = n.now()[2] if n.now()[0] != "fly" else n.began; n.step = (n.step + 1) % n.day.size()
	if o.has("box"): var b := MAKER.own("carried crate", {"style": "dock", "seed": 2, "place": PLACE.PLACE}, func(s, r, _look, _p): load("res://scripts/buildings/harbour.gd")._box(s, Vector3(0, 0.26, 0), Vector3(0.62, 0.50, 0.50), r), 40.0); b.position = Vector3(0, 0.36, 0.40); n.model_root.add_child(b); for c in b.find_children("*", "CollisionObject3D", true, false): c.free()
	if o.has("sleeps"): var z := Timer.new(); z.wait_time = 3.6; z.autostart = true; n.add_child(z); z.timeout.connect(func(): if n.visible and not n.speech.speaking(): load("res://scripts/anime.gd").emote(n, "zzz", 1.8))
	for m: MeshInstance3D in n.model.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = FINE.reach(110.0); if FINE.lite: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feet.call_deferred(n); hands.append(n); _sleep(n, not awake)


## Wherever their day has them standing: down onto what's really there, planks or snow.
func _feet(n: Hand) -> void:
	await get_tree().physics_frame
	if not is_instance_valid(n) or not is_inside_tree() or n.day.is_empty(): return
	var space := get_world_3d().direct_space_state
	for s in n.day:
		if not s[0] in ["stand", "work", "walk", "slide"]: continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(s[2] + Vector3.UP * 0.8), to_global(s[2] + Vector3.DOWN * 0.8), 1)); if not hit.is_empty(): s[2] = Vector3(s[2].x, to_local(hit.position).y, s[2].z)
	if n.now()[0] in ["stand", "work"]: n.position.y = n.now()[2].y


## A heap of luggage, and the one that isn't.
func _luggage() -> void:
	var o := {"style": "dock", "seed": 4, "place": {"wind": 0.4}}; var pile := MAKER.own("left luggage", o, _bags, 45.0); pile.position = PLACE.on(Vector2(195.6, -64.4), 0.0); pile.rotation.y = -0.5; add_child(pile)
	var b := Bag.new(); b.name = "SnoringBag"; b.all = self; b.look = MAKER.own("the bag that snores", o, _carpet_bag, 45.0); b.add_child(b.look); add_child(b); b.add_to_group("land"); bag = b
	for c in b.look.find_children("*", "CollisionObject3D", true, false): c.free()
	var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.1, 0.8, 0.7); s.shape = x; s.position.y = 0.4; b.add_child(s); b.speech = load("res://scripts/speech.gd").new().setup(0.9, load("res://scripts/folk.gd").voice("gomez"), 0.8); b.add_child(b.speech)
var bag: Bag


static func _case(s, at: Vector3, size: Vector3, turn: float, finish: String, band: String) -> void:
	var b := Basis(Vector3.UP, turn); s.another(); s.box(size, at + Vector3.UP * size.y * 0.5, finish, b)
	for x in [-0.30, 0.30]: s.box(Vector3(0.055, size.y + 0.02, size.z + 0.02), at + b * Vector3(x * size.x, 0, 0) + Vector3.UP * size.y * 0.5, band, b)
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: for y in [0.045, size.y - 0.045]: s.box(Vector3(0.10, 0.10, 0.10), at + b * Vector3(x * (size.x * 0.5 - 0.035), 0, z * (size.z * 0.5 - 0.035)) + Vector3.UP * y, "bronze", b)
	var h := PackedVector3Array(); for i in 7: var a := PI * i / 6.0; h.append(at + b * Vector3(cos(a) * 0.13, 0, size.z * 0.5 + 0.02 + sin(a) * 0.075) + Vector3.UP * size.y * 0.5)
	s.tube(h, 0.020, band, 7); s.box(Vector3(0.09, 0.07, 0.03), at + b * Vector3(0.24 * size.x * 0.5, 0, size.z * 0.5 + 0.012) + Vector3.UP * size.y * 0.62, "gold", b)


static func _bags(s, _r, _look, _p) -> void:
	_case(s, Vector3(0, 0, 0), Vector3(1.10, 0.44, 0.66), 0.08, "door", "bark"); _case(s, Vector3(0.06, 0.45, 0.02), Vector3(0.92, 0.34, 0.58), -0.16, "blue_paint", "bark"); _case(s, Vector3(-0.08, 0.80, 0.0), Vector3(0.70, 0.26, 0.48), 0.34, "red_paint", "dark")
	_case(s, Vector3(1.06, 0, 0.12), Vector3(0.74, 0.56, 0.44), 1.35, "cloth_green", "bark"); _case(s, Vector3(-1.02, 0, 0.10), Vector3(0.86, 0.36, 0.56), 0.5, "wood", "dark"); _case(s, Vector3(-1.0, 0.37, 0.08), Vector3(0.60, 0.30, 0.42), 0.2, "cloth", "bark"); s.solid(Vector3(3.0, 1.0, 0.9), Vector3(0, 0.5, 0.05))
	for q in [[Vector3(1.05, 0.58, 0.10), 0.23, 0.24, "cream", "red_paint"], [Vector3(-0.06, 1.07, 0), 0.19, 0.17, "pink_paint", "gold"]]: s.another(); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(q[1], 0), Vector2(q[1], q[2]), Vector2(q[1] + 0.02, q[2]), Vector2(q[1] + 0.02, q[2] + 0.06), Vector2(0, q[2] + 0.075)]), q[0], q[3], 20)
	s.another(); s.beam(Vector3(1.6, 0.0, 0.5), Vector3(1.38, 1.05, 0.22), 0.05, 0.05, "bark"); s.tube(PackedVector3Array([Vector3(1.38, 1.05, 0.22), Vector3(1.36, 1.14, 0.20), Vector3(1.28, 1.16, 0.18), Vector3(1.24, 1.08, 0.19)]), 0.026, "bark", 7)          # (and an umbrella, for the hat it goes with)


## A fat old carpet bag with a clasp for a mouth.
static func _carpet_bag(s, _r, _look, _p) -> void:
	s.another(); var rows := []
	for i in 11:
		var t := i / 10.0; var y := t * 0.66; var fat := sin(PI * (0.18 + 0.72 * t)); var row := PackedVector3Array()
		for k in 21: var a := TAU * k / 20.0; var c := cos(a); var d := sin(a); row.append(Vector3(signf(c) * pow(absf(c), 0.62) * lerpf(0.52, 0.42, t) * (0.90 + 0.16 * fat), y, signf(d) * pow(absf(d), 0.62) * lerpf(0.30, 0.055, t * t) * (0.80 + 0.36 * fat)))
		rows.append(row)
	s.sheet(rows, "cloth", true); s.box(Vector3(0.92, 0.05, 0.58), Vector3(0, 0.02, 0), "bark"); for e in [-1.0, 1.0]: s.box(Vector3(0.88, 0.055, 0.035), Vector3(0, 0.67, e * 0.035), "bronze"); s.tube(PackedVector3Array([Vector3(-0.17, 0.68, e * 0.05), Vector3(-0.15, 0.86, e * 0.09), Vector3(0.15, 0.86, e * 0.09), Vector3(0.17, 0.68, e * 0.05)]), 0.022, "bark", 7)
	s.egg(Vector3(-0.03, 0.735, 0), Vector3(0.036, 0.036, 0.036), "gold", Basis.IDENTITY, 9, 7); s.egg(Vector3(0.03, 0.735, 0), Vector3(0.036, 0.036, 0.036), "gold", Basis.IDENTITY, 9, 7)
	for q in [Vector3(0.26, 0.36, 0.33), Vector3(-0.22, 0.24, 0.345)]: s.box(Vector3(0.20, 0.17, 0.02), q, "banner" if q.x > 0.0 else "cloth_blue", Basis(Vector3.BACK, 0.2 * signf(q.x)) * Basis(Vector3.RIGHT, -0.08))          # patches


# ------------------------------------------------------------------------------------------- all of them

func _process(dt: float) -> void:
	time += dt
	if folk == null:
		var main = get_tree().get_first_node_in_group(&"stiffles_graphics_host"); folk = main.folk if main and main.get("folk") else null
		if folk == null: return
		_luggage()
	if not _to_make.is_empty() and Engine.get_process_frames() % 3 == 0: _make(_to_make.pop_front())
	_look -= dt
	if _look > 0.0: return
	_look = 0.4; var near := false; beast = null
	for e in _eyes(): if e.distance_to(Vector3(clampf(e.x, 180.0, 330.0), 36.0, -58.0)) < (NEAR + 10.0 if awake else NEAR): near = true; break
	if near != awake: awake = near; for n in hands: _sleep(n, not near)
	if near: for d in get_tree().get_nodes_in_group("dolphin"): if d.get("flying") != null and d.flying >= 0.0 and d.global_position.distance_to(Vector3(270.0, 40.0, -80.0)) < 120.0: beast = d


func _physics_process(dt: float) -> void: if folk: _updraft(dt)


## Jump off the end of the ramp and the wind has you: down a bit, and then back, higher than you went.
func _updraft(dt: float) -> void:
	for p in folk.pets():
		if not is_instance_valid(p) or _caught.has(p) or p.frozen: continue
		var at: Vector3 = to_local(p.global_position)
		if Vector2(at.x - GUST.x, at.z - GUST.z).length() < 9.0 and at.y < LAND_AT.y - 4.0 and at.y > LAND_AT.y - 24.0 and (p.velocity.y < -4.0 or (p.rig and p.rig.ragdolling)):
			if p.rig: p.rig.stop_now()                                           # (they've gone limp by now: on their feet again)
			_caught[p] = [at, 0.0]; p.set_meta("dolphin_ride", self); p.frozen = true; caught += 1; puff(p.global_position); Sfx.play_near("whoosh", p.global_position, 30.0, 0.0, 0.8)
			if folk.main and folk.main.get("narrator"): folk.main.narrator.beat("flightless", p)
	for p in _caught.keys():
		if not is_instance_valid(p) or p.get_meta("dolphin_ride", null) != self: _caught.erase(p); continue
		var q: Array = _caught[p]; q[1] += dt / 2.2; p.global_position = to_global(Hand._arc(q[0], LAND_AT + Vector3.UP * 0.2, minf(q[1], 1.0), 7.0)); p.velocity = Vector3.ZERO; p.rotation.y += dt * 9.0
		if q[1] >= 1.0: _caught.erase(p); p.remove_meta("dolphin_ride"); p.frozen = false; p.velocity = Vector3(-3.0, 2.0, -1.0); thump(p.global_position)


func puff(at: Vector3) -> void: load("res://scripts/effects/bits.gd").of(self).burst(at, "dust", Color(0.93, 0.96, 1.0), 16)
func thump(at: Vector3) -> void: Sfx.play_near("thud", at, 30.0, -6.0, 1.1); load("res://scripts/effects/bits.gd").of(self).burst(at + Vector3.UP * 0.1, "snow", Color(0.95, 0.97, 1.0), 14)
func _eyes() -> Array:
	var out := []; var cam := get_viewport().get_camera_3d(); if cam: out.append(cam.global_position)
	if folk: for p in folk.pets(): if is_instance_valid(p): out.append(p.global_position)
	return out
static func _sleep(n: Node3D, yes: bool) -> void: n.visible = not yes; n.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT
func somebody(at: Vector3, near: float) -> bool: return _eyes().any(func(e): return e.distance_to(at) < near)
