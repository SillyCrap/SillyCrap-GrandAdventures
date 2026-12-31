extends RefCounted
## What goes on in Three Lantern City whether you're there or not (docs/three-lantern-city.md). None of them has a name yet, so they go by what they do (docs/NAMES.md).
##
## The regulars, at the honey-brew fountain: one cup each. They're on it. Whoever comes down the slide that isn't one gets a mark out of ten.
## The band, on a balcony over the square, and somebody across the way who's trying to sleep and has nearly run out of boots.
## The angler, on the roof of GOLDEN HONEY BUNS, with a honeycomb on a line and three cats who'll have it any moment now.
## The brawl, in THE TIPSY GOAT: you hear it before you see him. He's thrown out, he gets up, he goes back in. It's about nothing; it's been about nothing since spring.
## The barrel roller, on the hill: up it goes, and down it goes. Stop it for him, if you can.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const ANIME := "res://scripts/anime.gd"
const BITS := "res://scripts/effects/bits.gd"
const PLACE := TOWN.PLACE


static func build(folk, city: Node3D, add: Callable) -> void:
	_regulars(folk, city, add); _band(folk, city, add); _cats(folk, city, add); _barrel(folk, city, add); _washers(folk, city, add); _brawl(folk, city, add); _dancers(folk, city, add); _treader(folk, city, add)


## Something they own, that isn't a house.
static func _own(parent: Node3D, key: String, draw: Callable, far := 60.0, called := "") -> Node3D:
	var n := MAKER.own(key, {"style": "dock", "place": PLACE, "seed": 3}, draw, far); n.name = called if called != "" else key.to_pascal_case(); parent.add_child(n); return n


static func _noise(n: Node3D, sound: AudioStream, db := -8.0, pitch := 1.0, reach := 26.0) -> void:
	var sfx := n.get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, n.global_position + Vector3.UP, db, pitch, "SFX", reach, 4.0)


static func _sound(n: Node3D, called: String, db := -8.0, pitch := 1.0) -> void: var sfx := n.get_node_or_null("/root/Sfx"); if sfx: sfx.play(called, n.global_position + Vector3.UP * 0.6, db, pitch)


## Somebody who's where they are: on a roof, a balcony, a barrel. They turn to whoever talks to them, and that's all the walking they do.
class Fixed extends "res://scripts/mountain_locals.gd".Resident:
	var pose := "idle"; var _was := Vector3.ZERO; var pace := 0.0

	func _drive_anim(flat: float, dt: float) -> void:
		if pose == "idle" or anim == null or clock < act_until: super(flat, dt); return
		var want := pose if anim.has_animation(pose) else "crouch"; if not anim.has_animation(want): super(flat, dt); return
		if cur_anim != want or not anim.is_playing(): anim.play(want, 0.25); cur_anim = want; anim.speed_scale = 0.35

	func _physics_process(dt: float) -> void:
		if puppet: super(dt); return                                     # (somebody else's game says where they are)
		clock += dt; velocity = Vector3.ZERO; global_position = _where(dt); state = "idle"; extra["at_stop"] = true
		_occupant_scan -= dt; if _occupant_scan <= 0.0: _occupant_scan = 0.16; _local_conversation()
		var to := _look()
		if clock < _talk_until and is_instance_valid(_talking_to): var d := _talking_to.global_position - global_position; to = atan2(d.x, d.z)
		facing = lerp_angle(facing, to, minf(1.0, dt * 7.0)); model_root.rotation.y = facing; squash = lerpf(squash, 0.0, minf(1.0, dt * 8.0)); flinch = maxf(flinch - dt, 0.0)
		if _was == Vector3.ZERO: _was = model_root.scale
		model_root.scale = Vector3(1.0 - squash * 0.4, 1.0 + squash, 1.0 - squash * 0.4) * _was; _drive_anim(pace, dt)
		# Seated and perched residents own their placement and never call
		# Npc._animate or move_and_slide. Keep those scripted poses intact.
		if _town_reaction:
			_town_reaction.tick(self, pace, dt, true)

	func _where(_dt: float) -> Vector3: return routine[0][0]
	func _look() -> float: return float(routine[0][3])
	func get_hit(_dir: Vector3, force: float, _by: Node3D = null) -> void: hits += 1; squash = -0.30; flinch = 0.5; _yelp(force); load(ANIME).emote(self, "anger", 1.0)


# ------------------------------------------------------------------------------------------- one cup each

static func _regulars(folk, city: Node3D, add: Callable) -> void:
	var pair := []; var mid := TOWN.FOUNTAIN
	for q in [["The First Regular", "badger", 1.0, Vector2(4.1, 0.4), "gomez", 0.74, ["One cup each. This is my one cup. It's just a very long cup.", "I'm here for the turtle, really. The turtle understands.", "It's free. You can't walk away from free. I've tried. I got as far as there.", "You're standing in my light. I wasn't using it, but still."]],
			["The Second Regular", "ram", 1.10, Vector2(3.8, 2.0), "ram", 0.68, ["I had my one cup in spring. I'm still having it.", "Is it day? Don't tell me. I'll have it either way.", "My wife thinks I'm at work. This IS work. You should see him by noon.", "You two are twins, are you? ...There's one of you? Then never mind."]]]:
		var p: Vector2 = mid + q[3]; var w = add.call(folk, Judge.new(), q[0], q[1], q[2], Vector3(p.x, LAND.ground_y(p.x, p.y) + 0.03, p.y), q[4], q[5], atan2(mid.x - p.x, mid.y - p.y), q[6]); pair.append(w)
		var cup := _own(w.model_root, "one cup", _cup, 30.0); cup.position = Vector3(0, w.height * 0.52, 0.34)
	pair[1].other = pair[0]; pair[0].other = pair[1]; pair[0].flume = city.made.get("HoneyFlume"); pair[0].first = true


static func _cup(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.turned(PackedVector2Array([Vector2(0, -0.10), Vector2(0.07, -0.10), Vector2(0.088, 0.08), Vector2(0.076, 0.08), Vector2(0.068, 0.03)]), Vector3.ZERO, "wood", 12); s.turned(PackedVector2Array([Vector2(0.074, 0.045), Vector2(0, 0.05)]), Vector3.ZERO, "honey", 12)
	for y in [-0.06, 0.03]: s.turned(PackedVector2Array([Vector2(0.079 + y * 0.06, y), Vector2(0.086 + y * 0.06, y + 0.008), Vector2(0.079 + y * 0.06, y + 0.018)]), Vector3.ZERO, "bronze", 12)


class Judge extends Fixed:
	const MARKS := ["Six. Bent knees.", "Four. That's a FLUME. You're not honey.", "Seven! ...No, I was looking at the bird. Six.", "Nine. I'd have said ten, but you got it on me.", "Is it raining goats, or is it me?", "The sign says NOT A SLIDE. Nobody reads the sign.", "Two. For effort. The effort was the flume's."]
	const BACK := ["He gave ME a four.", "That was in my cup. That's extra. That's two cups. They're counting.", "Again! He blinked!", "I'm not drinking that now. ...I'm drinking that now."]
	var other; var flume; var first := false; var seen := 0; var _later := -1.0; var _sip := 4.0; var judged := 0

	func _physics_process(dt: float) -> void:
		super(dt); if puppet: return
		if _later > 0.0: _later -= dt; if _later <= 0.0: say(BACK[spoken % BACK.size()]); spoken += 1; squash = 0.2
		_sip -= dt; if _sip <= 0.0: _sip = randf_range(5.0, 11.0); play_act()
		if first and is_instance_valid(flume) and flume.slid > seen:
			seen = flume.slid; judged += 1; say(MARKS[judged % MARKS.size()]); squash = 0.3; load(ANIME).emote(self, ["shock", "sparkle", "sweat"][judged % 3], 1.3); if is_instance_valid(other): other._later = 2.7


# ------------------------------------------------------------------------------------------- the band, and who has to listen to it

## Two at the laundry steps, with the whole city's washing and the whole city's news.
static func _washers(folk, city: Node3D, add: Callable) -> void:
	var steps: Node3D = city.made.get("WashSteps"); if steps == null: return
	for q in [["The Washer", "ram", 1.04, Vector3(-1.35, -2.62, 5.05), "ram", 1.10, 0.0, ["The brewery's upstream. Everything I wash comes out golden. And chewy.", "There are FIVE socks here. Who's got five feet and no shame?", "Going over the falls, are you? Take this sock. Its friend's down at Two Falls Camp.", "I know everything about this city. It's all in the pockets."]],
			["The Rinser", "badger", 0.92, Vector3(1.25, -2.62, 5.05), "gomez", 0.94, 0.0, ["I came down to rinse one cup. That was in spring.", "I've never said a word back. It's going very well.", "If it's sticky it's clean. If it's not sticky it's new."]]]:
		add.call(folk, Fixed.new(), q[0], q[1], q[2], steps.global_transform * (q[3] as Vector3), q[4], q[5], steps.rotation.y + q[6], q[7]).pose = "act"


static func _band(folk, city: Node3D, add: Callable) -> void:
	var up: Node3D = city.made.get("WarmWool"); var over: Node3D = city.made.get("TipsyGoat"); if up == null or over == null: return
	var band := Band.new(); band.name = "BalconyBand"; band.folk = folk; city.add_child(band); city.made["BalconyBand"] = band
	for q in [["The Balcony Strings", "goat", 1.04, -1.9, "ram", 1.12, ["We know one song. We know it very well.", "It's not out of tune. It's early.", "Requests? ...No."]], ["The Balcony Drum", "badger", 0.92, 0.1, "gomez", 0.82, ["I count us in. One. Two. That's as far as I go.", "He said play it by ear. I've tried. It hurts."]],
			["The Balcony Singer", "llama", 1.36, 2.0, "ram", 1.24, ["I don't sing words. Words are for people with nothing to say.", "They throw boots. In the Spires they throw flowers. We get more use out of the boots."]]]:
		band.who.append(add.call(folk, Fixed.new(), q[0], q[1], q[2], up.global_transform * Vector3(q[3], 4.33, 2.62), q[4], q[5], up.rotation.y, q[6]))
	var fiddle = load("res://assets/shared/world_detail/bog_props/yueqin.glb"); band.house = up
	if fiddle: var f: Node3D = fiddle.instantiate(); band.who[0].add_child(f); f.name = "Yueqin"; band.held = f
	var drum := MAKER.piece("street", "drum", Vector3(0.7, 0.8, 0.7), {"style": "shop", "seed": 2, "place": PLACE}, 60.0); drum.name = "BandDrum"; up.add_child(drum); drum.position = Vector3(0.72, 4.32, 2.62)
	band.sleeper = add.call(folk, Fixed.new(), "The Light Sleeper", "cat_frantic", 0.86, over.global_transform * Vector3(1.5, 4.62, 2.72), "rat", 1.06, over.rotation.y, ["I've got work in the morning. I've had work in the morning since they moved in.", "Do you know how many boots I had? I had EIGHT.", "I don't hate music. I hate THAT."])


static func boot(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; s.turned(PackedVector2Array([Vector2(0, 0.0), Vector2(0.085, 0.0), Vector2(0.080, 0.12), Vector2(0.098, 0.30), Vector2(0.082, 0.30), Vector2(0.066, 0.16)]), Vector3(0, 0.02, 0), "door", 12)
	s.egg(Vector3(0, 0.065, 0.11), Vector3(0.080, 0.065, 0.15), "door", Basis(), 12, 8); s.box(Vector3(0.15, 0.028, 0.30), Vector3(0, 0.004, 0.075), "bark"); s.turned(PackedVector2Array([Vector2(0.086, 0.27), Vector2(0.118, 0.29), Vector2(0.118, 0.33), Vector2(0.084, 0.345)]), Vector3(0, 0.02, 0), "fur", 12)


class Band extends Node3D:
	const TUNE := [0, 2, 4, 2, 5, 4, 2, 0, 1, 2, 4, 5, 4, 2, 1, -1]
	const SHOUTS := ["SOME of us are trying to SLEEP!", "It's the SAME SONG! It's ALWAYS the same song!", "I know where you LIVE! I can SEE where you live!", "Every night! EVERY night! And it's not even night!", "Learn ANOTHER one!"]
	const THANKS := ["That's another left one.", "He's thrown us a boot! He loves it!", "Two more and we open a shop.", "Has anybody got a size nine? I'm a size nine now.", "Encore, then."]
	var folk; var who := []; var sleeper; var house: Node3D; var held: Node3D; var boots := 0; var played := 0
	var _t := 3.0; var _beat := 0; var _left := 40; var _boot: Node3D; var _from := Vector3.ZERO; var _to := Vector3.ZERO; var _fly := -1.0; var _hush := 0.0; var _kept := []; var _hit := {}

	func _physics_process(dt: float) -> void:
		if folk == null or folk.main == null or who.size() < 3 or not is_instance_valid(sleeper): return
		if is_instance_valid(held): held.position = Vector3(sin(who[0].facing), 0, cos(who[0].facing)) * 0.26 + Vector3(0, 0.52, 0); held.rotation = Vector3(0, who[0].facing, 0.95)
		if _fly >= 0.0: _flying(dt)
		if _hush > 0.0: _hush -= dt; return
		if not folk.pets().any(func(p): return p.global_position.distance_to(global_position if house == null else house.global_position) < 38.0): return
		_t -= dt; if _t > 0.0: return
		_t += 0.27; _beat += 1; _left -= 1; played += 1; var step: int = TUNE[_beat % TUNE.size()]; var off := 0.94 if _beat % 23 == 11 else 1.0
		if step >= 0: _play(who[0], Synth.pluck(Synth.note(293.7, step), 0.9), -7.0, off); if _beat % 2 == 0: who[0].squash = 0.10
		if _beat % 4 == 0: _play(who[1], Synth.marimba(98.0, 0.5), -4.0, off); who[1].play_act(); who[1].squash = -0.12
		if _beat % 16 in [0, 6]: _play(who[2], Synth.whistle(Synth.note(587.3, TUNE[_beat % 8]), 0.55), -14.0, off); who[2].squash = 0.22
		if off < 1.0: load(ANIME).emote(who[0], "sweat", 1.0)
		if who[0].puppet: if _left <= 0: _left = 56
		if who[0].puppet: return                                         # (the boots are thrown in the game they live in)
		if _left == 9: sleeper.say(SHOUTS[boots % SHOUTS.size()]); load(ANIME).emote(sleeper, "anger", 1.6); sleeper.squash = 0.3
		if _left <= 0: _left = 56; throw()

	func _play(n: Node3D, sound: AudioStream, db: float, pitch: float) -> void: var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, n.global_position + Vector3.UP, db, pitch, "SFX", 40.0, 6.0)

	## Across the square. If you're on that balcony too, that's bad luck.
	func throw() -> void:
		if _fly >= 0.0: return
		boots += 1; sleeper.play_act(); _from = sleeper.global_position + Vector3.UP * 0.9; _to = who[boots % 3].global_position + Vector3.UP * 0.8; _fly = 0.0; _hit = {}
		var life = load("res://scripts/world/city_life.gd"); _boot = life._own(self, "a boot", life.boot, 60.0); _boot.global_position = _from; _play(sleeper, Synth.whistle(620.0, 0.5), -12.0, 0.8)

	func _flying(dt: float) -> void:
		_fly += dt / 1.25; var t := minf(_fly, 1.0); if not is_instance_valid(_boot): _fly = -1.0; return
		_boot.global_position = _from.lerp(_to, t) + Vector3.UP * 7.0 * t * (1.0 - t); _boot.rotation += Vector3(9.0, 3.0, 0.0) * dt
		for p in folk.pets():
			if not _hit.has(p) and p.global_position.distance_to(_boot.global_position) < 0.9 and p.has_method("swatted"): _hit[p] = true; p.swatted((_to - _from).normalized(), 4.6)
		if t < 1.0: return
		_fly = -1.0; _hush = 6.5; var struck = who[boots % 3]; struck.squash = -0.42; struck.flinch = 0.6; load(ANIME).emote(struck, "dizzy", 1.8); _play(struck, Synth.twang(110.0, 0.8), -5.0, 0.8); struck.say(THANKS[boots % THANKS.size()])
		var k := (boots - 1) % 7; if _kept.size() > k and is_instance_valid(_kept[k]): _kept[k].queue_free()                  # (they put them in a row. It's a good row)
		_boot.reparent(house); _boot.transform = Transform3D(Basis(Vector3.UP, 0.2 + k * 0.13), Vector3(-2.75 + 0.27 * k if k < 2 else -1.45 + 0.27 * (k - 2), 4.35, 2.86)); if _kept.size() > k: _kept[k] = _boot
		else: _kept.append(_boot)
		_boot = null


# ------------------------------------------------------------------------------------------- fishing for cats

static func _cats(folk, city: Node3D, add: Callable) -> void:
	var roof: Node3D = city.made.get("HoneyBuns"); if roof == null: return
	var top := 9.64; var a := Angler.new(); a.roof = roof; a.top = top
	add.call(folk, a, "The Angler", "rat", 0.86, roof.global_transform * Vector3(0, top, 0), "rat", 0.98, roof.rotation.y, ["Shh. They're biting.", "No, I'm not going to give it to them. That'd be the end of the fishing.", "Caught one last year. Didn't know what to do with it. It had a key."])
	a.extra["perch"] = true; a.rod = _own(a, "angler's rod", _rod, 90.0, "Rod"); a.comb = _own(a, "a honeycomb", _comb, 90.0, "Honeycomb"); city.made["Angler"] = a
	for i in 3:
		var c := RoofCat.new(); c.angler = a; c.i = i; add.call(folk, c, ["The First Roof Cat", "The Second Roof Cat", "The Third Roof Cat"][i], ["cat_honey", "cat_frantic", "cat_honey"][i], [0.72, 0.66, 0.60][i], roof.global_transform * Vector3(-1.0 - i * 0.7, top, 0), "rat", 1.3 + i * 0.1, 0.0, ["Mine.", "MINE.", "It's going to be mine."]); c.extra["perch"] = true; a.cats.append(c)


static func _rod(s, _r, _look, _p) -> void: s.floor_y = -60.0; s.storey = 100.0; s.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.9, 0.0), Vector3(0.03, 1.9, 0), Vector3(0.12, 2.7, 0)]), 0.022, "bamboo", 7); for y in [0.2, 0.75, 1.3, 1.8, 2.25]: s.egg(Vector3(0.012 * y, y, 0), Vector3(0.028, 0.012, 0.028), "bamboo", Basis(), 8, 4)


## Seven cells and a drip.
static func _comb(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for k in 7:
		var at := Vector3.ZERO if k == 0 else Vector3(cos(TAU * (k + 0.5) / 6.0), sin(TAU * (k + 0.5) / 6.0), 0) * 0.150; var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
		s.prism(6, 0.086, -0.055, 0.055, "gold"); s.prism(6, 0.060, -0.062, 0.062, "honey"); s.at = was
	s.egg(Vector3(0.02, -0.27, 0), Vector3(0.028, 0.06, 0.028), "honey", Basis(), 8, 6); s.tube(PackedVector3Array([Vector3(0, 0.22, 0), Vector3(0, 0.34, 0)]), 0.008, "rope", 5)


class Angler extends Fixed:
	var roof: Node3D; var top := 9.6; var rod: Node3D; var comb: Node3D; var cats := []; var side := 1.0; var lean := 0.0; var swings := 0; var _t := 2.0; var _line: MeshInstance3D; var _im: ImmediateMesh; var _sway := 0.0; var _floors := {}

	## The roof under a spot on it, in the house's own measures.
	func floor_(x: float, z: float) -> float:
		var key := Vector2i(roundi(x * 5.0), roundi(z * 5.0))
		if not _floors.has(key):
			var from: Vector3 = roof.global_transform * Vector3(key.x / 5.0, top + 1.5, key.y / 5.0); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 7.0, 1))
			_floors[key] = roof.to_local(h.position).y + 0.12 if not h.is_empty() else top - absf(z) * 0.6
		return lerpf(top, _floors[key], smoothstep(0.12, 0.45, absf(z)))                    # (the crest of the roof isn't in the way of anybody, so it's not in what the ray finds)

	func _where(_dt: float) -> Vector3: return roof.global_transform * Vector3(0, floor_(0.0, 0.0) + 0.02, 0)
	func _look() -> float: return roof.rotation.y + PI * 0.5 * (1.0 if lean > 0.0 else -1.0) * 0.6

	func _physics_process(dt: float) -> void:
		super(dt); _t -= dt
		if _t <= 0.0: _t = randf_range(3.4, 5.6); side = -side; swings += 1; squash = 0.2; load("res://scripts/world/city_life.gd")._sound(self, "whoosh", -17.0, 1.5)
		var was := lean; lean = lerpf(lean, side * 1.02, 1.0 - exp(-dt * 3.4)); _sway = lerpf(_sway, (was - lean) / maxf(dt, 0.001) * 0.16, minf(1.0, dt * 3.0))
		if rod == null or comb == null: return
		var jig := sin(clock * 5.2) * 0.05; var along := roof.global_basis.x.normalized(); var hands := Vector3.UP * height * 0.62; rod.global_transform = Transform3D(roof.global_basis.orthonormalized() * Basis(Vector3.BACK, -(lean + jig)), global_position + hands)
		var tip: Vector3 = rod.global_transform * Vector3(0.12, 2.7, 0); var end := tip + Vector3.DOWN * 1.25 + along * _sway * 1.6; comb.global_transform = Transform3D(roof.global_basis.orthonormalized() * Basis(Vector3.BACK, -_sway) * Basis(Vector3.UP, clock * 0.7), end + Vector3.DOWN * 0.3)
		if _line == null: _im = ImmediateMesh.new(); _line = MeshInstance3D.new(); _line.name = "Line"; _line.mesh = _im; _line.top_level = true; _line.visibility_range_end = 45.0; _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := StandardMaterial3D.new(); m.albedo_color = Color("e8dcc0"); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _line.material_override = m; add_child(_line); _line.global_transform = Transform3D.IDENTITY
		_im.clear_surfaces(); _im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 6: var t := k / 5.0; var q := tip.lerp(end, t) + along * sin(PI * t) * _sway * 0.3; _im.surface_add_vertex(q - along * 0.007); _im.surface_add_vertex(q + along * 0.007)
		_im.surface_end()

	## How far along the ridge the honeycomb hangs.
	func bait() -> float: return roof.to_local(comb.global_position).x if comb else 0.0


## Any moment now. One of them slips every so often: down the snow to the eaves, and all the way up again.
class RoofCat extends Fixed:
	const NEAR := ["MINE!", "Nearly!", "Mrow!", "I touched it! I TOUCHED it!"]
	var angler; var i := 0; var x := 0.0; var z := 0.0; var up := 0.0; var gone := 0.0; var _hop := 1.0; var _slip := 9.0; var slips := 0; var _going := 1.0

	func _where(dt: float) -> Vector3:
		if not is_instance_valid(angler): return routine[0][0]
		var want: float = clampf(angler.bait() + (i - 1) * 0.62 * angler.side, -3.5, 3.5); var d := want - x; pace = 0.0
		if _slip < 0.0:                                                  # (on the way down, or on the way back up)
			z = move_toward(z, 3.4, dt * (1.2 + z * 1.4)) if gone < 1.0 else move_toward(z, 0.0, dt * 1.1); pace = 2.4
			if z >= 3.35: gone += dt * 0.7; pace = 0.0
			elif z <= 0.02 and gone >= 1.0: _slip = randf_range(16.0, 34.0) + i * 7.0; gone = 0.0
		else:
			if absf(d) > 0.12: x += clampf(d, -1.0, 1.0) * minf(absf(d), dt * (4.4 - i * 0.5)); pace = 3.6; _going = signf(d)
			var beside: float = 0.34 * [1.0, -1.0, 1.0][i] * clampf(1.4 - absf(x) * 1.1, 0.0, 1.0); z = move_toward(z, beside, dt * 1.4); _slip -= dt * (1.0 if pace > 0.0 else 0.25); _hop -= dt
			if _slip < 0.0: slips += 1; gone = 0.0; say(["Whoa whoa whoa whoa", "Not again!", "Eeeeeeee"][slips % 3]); load(BITS).of(self).burst(global_position, "snow", Color.WHITE, 14)
			elif _hop <= 0.0 and absf(d) < 0.5: _hop = randf_range(0.9, 2.2); up = 0.001; squash = 0.3; if randf() < 0.18 and not speech.speaking(): say(NEAR[randi() % NEAR.size()])
		if up > 0.0: up += dt * 2.1; if up >= 1.0: up = 0.0; squash = -0.2
		return angler.roof.global_transform * Vector3(x, angler.floor_(x, z) + 0.02 + 2.6 * up * (1.0 - up), z)

	func _look() -> float: return angler.roof.rotation.y + ((PI * 0.5 * _going) if _slip >= 0.0 else (0.0 if gone < 1.0 else PI)) if is_instance_valid(angler) else 0.0


# ------------------------------------------------------------------------------------------- out!

static func _brawl(folk, city: Node3D, add: Callable) -> void:
	var inn: Node3D = city.made.get("TipsyGoat"); if inn == null: return
	var so: Dictionary = inn.get_meta("sockets"); var door: Vector3 = so.door
	var out := Brawler.new(); out.inn = inn; out.door = door; out.down = Vector3(door.x + 1.9, 0.0, so.steps.z + 1.5); var w: Vector3 = inn.global_transform * out.down; out.down.y = inn.to_local(Vector3(w.x, LAND.ground_y(w.x, w.z), w.z)).y
	add.call(folk, out, "The One They Threw Out", "badger", 1.10, inn.global_transform * (door + Vector3(-1.2, 0.02, -2.0)), "gomez", 0.88, inn.rotation.y, ["I'm not drunk. The street is drunk. Look at it.", "He said my honey was runny. MY honey.", "You two want to come in with me? There's three of us, there's one of him. ...I count four of him.", "I've been thrown out of better places than this. This is the best of them, though."])
	out.host = add.call(folk, Fixed.new(), "The Landlord", "ram", 1.22, inn.global_transform * (door + Vector3(1.5, 0.02, -2.2)), "ram", 0.70, inn.rotation.y - 0.5, ["We don't allow fighting. That's why I do it myself.", "He'll be back. He's left his hat. He leaves it on purpose.", "Chairs are extra.", "You break it, you've bought it. You buy it, he'll break it."]); city.made["Brawler"] = out


## In there: a while, and it gets louder. Then out through the door, over the steps, face down in the snow. Up again, a word about it, and back in.
class Brawler extends Fixed:
	enum { INSIDE, FLYING, DOWN, UP, BACK }
	const NOISES := ["SAY that again!", "That's MY stool!", "Runny? RUNNY?", "Hold my cup!", "Not the good jug!", "You and whose goat?"]
	const OUT := ["And STAY out!", "OUT! And wipe your feet!", "That's you done till supper!", "Mind the step!"]
	const AFTER := ["...I was leaving anyway.", "And STAY in there!", "Did you see that? He's getting better at it.", "I slipped.", "That's nine. That's nine today.", "Ow. ...Worth it."]
	const AGAIN := ["Right. RIGHT.", "Forgot my hat.", "And another thing!", "I live here. I think I live here."]
	var inn: Node3D; var host; var door := Vector3.ZERO; var down := Vector3.ZERO; var part := INSIDE; var thrown := 0; var bowled := 0; var _t := 6.0; var _bang := 1.0; var _at := Vector3.INF; var _hit := {}; var _way := 0.0; var _tip := 0.0

	func _spot() -> Vector3: return door + Vector3(-1.2, 0.02, -2.0)

	func _where(dt: float) -> Vector3:
		if _at == Vector3.INF: _at = _spot()
		var life = load("res://scripts/world/city_life.gd"); _t -= dt; pace = 0.0; var tip := 0.0
		match part:
			INSIDE:
				_at = _spot() + Vector3(sin(clock * 5.1) * 0.10, 0, sin(clock * 3.7) * 0.08); _bang -= dt
				if _bang <= 0.0:
					_bang = randf_range(0.5, 1.3) if _t < 4.0 else randf_range(1.6, 3.6); squash = 0.2; host.squash = -0.2; life._sound(self, ["thud", "punch", "ice_shatter", "pop"].pick_random(), -9.0, randf_range(0.8, 1.2))
					if randf() < 0.45 and not speech.speaking(): say(NOISES.pick_random()); load(ANIME).emote(self, "anger", 1.0)
				if _t <= 0.0:
					part = FLYING; _t = 0.0; thrown += 1; _hit = {}; host.say(OUT[thrown % OUT.size()]); host.play_act(); life._sound(self, "whoosh", -6.0, 0.8); life._sound(self, "ice_shatter", -8.0, 1.2); load(BITS).of(self).burst(inn.global_transform * (door + Vector3(0, 1.2, 0.5)), "glass", Color("7a9a5a"), 14, inn.global_basis.z); load(ANIME).emote(self, "shock", 1.0)
			FLYING:
				var u := clampf(-_t / 0.95, 0.0, 1.0); var from := door + Vector3(0, 0.15, -0.3); _at = from.lerp(down, u) + Vector3.UP * 5.4 * u * (1.0 - u); tip = lerpf(0.4, 1.45, u); _bowl()
				if u >= 1.0: part = DOWN; _t = 1.9; squash = -0.4; life._sound(self, "snow_step", 0.0, 0.7); life._sound(self, "thud", -5.0, 0.9); load(BITS).of(self).burst(global_position + Vector3.UP * 0.2, "snow", Color.WHITE, 30); load(ANIME).emote(self, "dizzy", 1.8)
			DOWN: _at = down; tip = 1.45; if _t <= 0.0: part = UP; _t = 4.2; squash = 0.25; say(AFTER[thrown % AFTER.size()]); load(BITS).of(self).burst(global_position + Vector3.UP * 0.8, "snow", Color.WHITE, 12)
			UP: _at = down; if _t <= 0.0 and clock >= _talk_until: part = BACK; if not speech.speaking(): say(AGAIN[thrown % AGAIN.size()])
			BACK:                                                        # (up the steps and in at the door, as anybody would)
				var steps := door + Vector3(0, 0, 3.4); steps.y = 0.0; var to := steps if _at.z > steps.z + 0.05 else door if _at.z > door.z + 0.05 else _spot(); if _t < -30.0: _at = _spot()
				var d := to - _at; pace = 1.7; var go := minf(d.length(), 1.7 * dt); if d.length() > 0.001: _at += d.normalized() * go; _way = atan2(d.x, d.z)
				if _at.distance_to(_spot()) < 0.06: part = INSIDE; _t = randf_range(15.0, 26.0); _bang = 1.5
		_tip = lerpf(_tip, tip, minf(1.0, dt * (12.0 if part == FLYING else 6.0))); model_root.rotation.x = _tip
		var at: Vector3 = _at; if part in [DOWN, UP]: at.y += 0.10 * (1.0 - _tip) + 0.18 * _tip
		return inn.global_transform * at

	func _look() -> float:
		if part == INSIDE: var d: Vector3 = host.global_position - global_position; return atan2(d.x, d.z)
		return inn.rotation.y + (_way if part == BACK else 0.0 if part != UP else PI)

	func _bowl() -> void:
		for p in _folk_pets():
			var d: Vector3 = p.global_position + Vector3.UP * 0.6 - global_position - Vector3.UP * 0.5; if _hit.has(p) or d.length() > 1.25: continue
			_hit[p] = true; bowled += 1; p.swatted((inn.global_basis.z + d.slide(Vector3.UP).normalized() * 0.6).normalized(), 5.0); load("res://scripts/world/city_life.gd")._sound(self, "punch", -4.0, 0.9)

	func _folk_pets() -> Array: return get_tree().get_nodes_in_group("pet")
	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void: super(dir, force, by); if part == UP: part = DOWN; _t = 1.4; say(["Oh, you as well?", "Get in the queue!", "From BEHIND?"].pick_random())


# ------------------------------------------------------------------------------------------- the barrel

static func _barrel(folk, city: Node3D, add: Callable) -> void:
	var b := BarrelHill.new(); b.name = "BarrelHill"; b.folk = folk; var line: Array = LAND.MAIN.slice(12, 20); var way := []
	for k in line.size():                                                                      # (along the right-hand side of the street, so there's always a way past)
		var q: Vector3 = line[k]; var d: Vector3 = (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).slide(Vector3.UP).normalized(); var p := q + Vector3(-d.z, 0, d.x) * 1.35; way.append(Vector3(p.x, LAND.ground_y(p.x, p.z), p.z))
	b.lay(way); city.add_child(b); city.made["BarrelHill"] = b
	b.man = add.call(folk, Roller.new(), "The Barrel Roller", "badger", 1.04, b.at(0.0), "gomez", 0.80, 0.0, ["Up the hill. That's all I have to do. Up the hill.", "Eleven hundred and six times. I'm getting faster at the down bit.", "They said put it on a cart. I said it's ROUND.", "Don't help. ...You could help a bit."])
	b.barrel = _own(b, "the barrel", _tun, 90.0, "Barrel")


static func _tun(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	s.turned(PackedVector2Array([Vector2(0, -0.46), Vector2(0.33, -0.46), Vector2(0.35, -0.50), Vector2(0.38, -0.50), Vector2(0.44, -0.2), Vector2(0.455, 0.0), Vector2(0.44, 0.2), Vector2(0.38, 0.50), Vector2(0.35, 0.50), Vector2(0.33, 0.46), Vector2(0, 0.46)]), Vector3.ZERO, "wood", 18)
	for y in [-0.42, -0.18, 0.18, 0.42]: var w: float = 0.459 - 0.24 * y * y - 0.02 * absf(y); s.turned(PackedVector2Array([Vector2(w - 0.02, y - 0.03), Vector2(w + 0.008, y - 0.028), Vector2(w + 0.008, y + 0.028), Vector2(w - 0.02, y + 0.03)]), Vector3.ZERO, "bronze", 18)
	s.egg(Vector3(0.45, 0.02, 0), Vector3(0.03, 0.05, 0.05), "honey", Basis(), 8, 6); s.at = was


class Roller extends "res://scripts/mountain_locals.gd".Resident:
	var to := Vector3.INF; var fast := 1.0; var spot := Vector3.ZERO

	func _think(dt: float) -> Vector3:
		if to == Vector3.INF: return super(dt)
		var d := to - global_position; d.y = 0.0; state = "walk" if d.length() > 0.25 else "idle"; extra["at_stop"] = false
		return d.normalized() * minf(fast, d.length() * 3.0) if d.length() > 0.12 else Vector3.ZERO


## Up: slowly. A breather at the top: always. Down: by itself. Stand in its way near the top and it stays there, and then what does he do?
class BarrelHill extends Node3D:
	const TOP := ["There. Now I'll just wipe my...", "Done it! DONE IT! I'll just let go and...", "Up. See? You put your back into it, and then you take your back OUT of it and...", "And now, a little rest."]
	const NO := ["NO NO NO NO NO", "MIND YOUR BACKS!", "BARREL! ...BARREL!", "Every time! EVERY time!", "It's FINE! It's meant to do that!"]
	const DOWN := ["...Right.", "Eleven hundred and seven.", "It's lighter now. That's something. It's leaking.", "Good. Good. Warmed up now."]
	const KEPT := ["You... stopped it. Nobody's ever stopped it.", "What do I do now? I never thought past this bit.", "...It says here it was meant to go DOWN the hill."]
	const R := 0.455
	var folk; var man; var barrel: Node3D; var line: PackedVector3Array; var far: PackedFloat32Array; var long := 0.0
	var d := 1.2; var v := 0.0; var phase := 0; var rounds := 0; var saved := 0; var bowled := 0; var _t := 1.0; var _said := 0; var _turn := 0.0; var _hit := {}; var _paid := {}; var _rumble := 0.0

	func lay(way: Array) -> void:
		line = PackedVector3Array(way); far = PackedFloat32Array([0.0])
		for i in range(1, line.size()): far.append(far[i - 1] + line[i].distance_to(line[i - 1]))
		long = far[far.size() - 1]

	func at(s: float) -> Vector3:
		s = clampf(s, 0.0, long); var i := 1
		while i < far.size() - 1 and far[i] < s: i += 1
		return line[i - 1].lerp(line[i], (s - far[i - 1]) / maxf(far[i] - far[i - 1], 0.01))

	func _physics_process(dt: float) -> void:
		if folk == null or folk.main == null or not is_instance_valid(man) or barrel == null: return
		if man.puppet: _put(man.global_position + Vector3(sin(man.facing), 0, cos(man.facing)) * 0.95, dt, man.velocity.slide(Vector3.UP).length()); return
		if not folk.pets().any(func(p): return p.global_position.distance_to(barrel.global_position) < 60.0 or p.global_position.distance_to(man.global_position) < 60.0): man.to = man.global_position; return
		_t -= dt; var busy: bool = man.clock < man._talk_until
		match phase:
			0:                                                          # up
				man.fast = 1.15; var behind := at(d - 0.98); man.to = behind if d > 1.0 else at(0.0); var close: float = (man.global_position - behind).slide(Vector3.UP).length()
				v = move_toward(v, 0.0 if busy or close > 0.75 else 0.95, dt * 2.0); d += v * dt
				if _t <= 0.0: _t = randf_range(9.0, 16.0); man.squash = -0.18; if not man.speech.speaking(): man.say(["Hnnnngh.", "Nearly. Nearly nearly.", "One. More. Step.", "Who built this hill?"].pick_random())
				if d >= long - 0.6: phase = 1; _t = 2.6; v = 0.0; rounds += 1; man.say(TOP[rounds % TOP.size()]); load(ANIME).emote(man, "sweat", 2.0)
			1: man.to = man.global_position; if _t <= 0.0: phase = 2; _hit = {}; _t = 0.5; load("res://scripts/world/city_life.gd")._noise(self if barrel == null else barrel, Synth.creak(), -6.0, 0.8)
			2:                                                          # down
				var steep: float = clampf((at(d + 0.4).y - at(d - 0.4).y) / 0.8, 0.04, 0.4); v = minf(v + steep * 6.5 * dt, 7.5); d -= v * dt; man.fast = 3.6; man.to = at(d + 1.6)
				if _t <= 0.0 and _t > -1.0: _t = -1.0; man.say(NO[rounds % NO.size()]); load(ANIME).emote(man, "shock", 1.6)
				_rumble -= dt * v; if _rumble <= 0.0: _rumble = 1.9; load("res://scripts/world/city_life.gd")._sound(barrel, "thud", -19.0 + v, 1.2 + v * 0.05)
				_bowl(); if phase == 2 and d <= 1.0: d = 1.0; phase = 3; _t = 1.0; v = 0.0; load("res://scripts/world/city_life.gd")._sound(barrel, "thud", -5.0, 0.8); load(BITS).of(self).burst(barrel.global_position, "snow", Color.WHITE, 18)
			3:                                                          # he gets there too, in the end
				man.fast = 2.4; man.to = at(0.0); if (man.global_position - at(0.0)).slide(Vector3.UP).length() < 0.6 and _t <= 0.0: phase = 0; _t = 4.0; man.say(DOWN[rounds % DOWN.size()])
			4:                                                          # it stayed up. This has never come up before
				man.fast = 2.6; man.to = at(d + 1.3)
				if _t <= 0.0: _t = 3.0; _said += 1; if _said <= KEPT.size(): man.say(KEPT[_said - 1])
				if _said > KEPT.size(): phase = 2; _hit = {}; _t = 0.5; v = 1.4
		_put(at(d), dt, v * (1.0 if phase == 0 else -1.0 if phase == 2 else 0.0))

	## Whoever's in the way. Near the top it hasn't any speed yet: that's when you can hold it.
	func _bowl() -> void:
		for p in folk.pets():
			var to: Vector3 = p.global_position - barrel.global_position; if absf(to.y) > 1.4 or to.slide(Vector3.UP).length() > 0.95 or _hit.has(p): continue
			var way := (at(d - 0.5) - at(d + 0.5)).slide(Vector3.UP).normalized(); if to.dot(way) < 0.0: continue
			_hit[p] = true
			if v < 3.2 and _said == 0: phase = 4; v = 0.0; _t = 0.8; saved += 1; load(ANIME).emote(man, "sparkle", 2.0); _pay(p); load("res://scripts/world/city_life.gd")._sound(barrel, "thud", -8.0, 1.1); return
			bowled += 1; p.swatted(way + Vector3(-way.z, 0, way.x) * 0.5, 3.6 + v * 0.45); load("res://scripts/world/city_life.gd")._sound(barrel, "thud", -7.0, 1.0)

	func _pay(p: Node3D) -> void:
		var game := get_node_or_null("/root/Game"); var slot: int = game.wallet_owner(p) if game else 0; var day := int(Time.get_ticks_msec() / 420000)
		if slot < 1 or _paid.get(slot, -1) == day: return
		_paid[slot] = day; game.add_gold(3, slot)

	func _put(p: Vector3, dt: float, speed: float) -> void:
		if phase == 0 and v > 0.0: _said = 0
		var way := (at(d + 0.4) - at(d - 0.4)).normalized() if not man.puppet else Vector3(sin(man.facing), 0, cos(man.facing)); _turn += speed / R * dt; var across := Vector3.UP.cross(way).normalized()
		barrel.global_transform = Transform3D(Basis(across, way.cross(across).normalized(), way) * Basis(Vector3.RIGHT, _turn), p + Vector3.UP * (R + 0.03))


# ------------------------------------------------------------------------------------------- no dancing on the bridge

## Three of them on the rope bridge over the square, to whatever the balcony band's playing. They press themselves to the ropes to let you by. And whoever they've let by is leading.
static func _dancers(folk, city: Node3D, add: Callable) -> void:
	var bridge = city.made.get("DancingBridge"); if bridge == null: return
	var mates := []; var long: float = Vector2(bridge.b.x - bridge.a.x, bridge.b.z - bridge.a.z).length(); city.made["Dancers"] = mates
	for q in [["The First Dancer", "ram", 1.08, "ram", 0.90, ["It says NO dancing. Singular. We're doing three.", "It's a perfectly safe bridge. It's the dancing that isn't safe.", "Left, right, left, hop. If you can't hop, fall. It's the same step."]],
			["The Second Dancer", "goat", 1.02, "ram", 1.20, ["I don't know the dance. I don't know these two either.", "Don't look down. ...I looked down. Why did I say it.", "We've been on our way home since Tuesday."]],
			["The Third Dancer", "badger", 1.00, "gomez", 0.94, ["I only came up to tell them to stop.", "You've got four legs! You'd be GOOD at this!", "If the band stops, we have to talk to each other. Pray for the band."]]]:
		var d := Dancer.new(); d.bridge = bridge; d.long = long; d.place = long * (0.34 + 0.16 * mates.size()); d.at = d.place; d.mates = mates; d.beat = mates.size() * 0.7; d.band = city.made.get("BalconyBand")
		add.call(folk, d, q[0], q[1], q[2], d.spot(), q[3], q[4], 0.0, q[5]); mates.append(d)
		var mug := _own(d.model_root, "one cup", _cup, 30.0); mug.position = Vector3(0.16, d.height * 0.60, 0.30)


class Dancer extends Fixed:
	const LEAD := ["New leader! Follow the behind!", "They're leading! Where are we going? Don't care!", "Hold on to the one in front! No, not THERE.", "This is a conga now. You did this."]
	const DONE := ["...That's as far as it goes. It's a bridge.", "Best one yet. Same again?", "They always leave at the good part."]
	const HUSH := ["Who stopped? Who STOPPED?", "Is that it? Was that the end? You can never tell.", "Now I can hear my knees."]
	const SQUEEZE := ["Mind the edge. It's mostly edge.", "Breathe in!", "Room for one more! There isn't, but come on!"]
	var bridge; var band; var mates := []; var long := 20.0; var place := 10.0; var at := 10.0; var side := 0.0; var beat := 0.0; var led: Node3D = null; var led_times := 0
	var _way := 1.0; var _gap := {}; var _quiet := false; var _on := []; var _scan := 0.0; var _hop := 0.0; var _told := {}

	func spot() -> Vector3:
		var way := Vector3(bridge.b.x - bridge.a.x, 0, bridge.b.z - bridge.a.z) / long; var p: Vector3 = bridge.to_global(bridge.point(clampf(at / long, 0.0, 1.0))); return p + Vector3(way.z, 0, -way.x) * side + Vector3.UP * (_hop - 0.05)

	## Where on it somebody is: how far along, and how far off the middle. (INF, 0) if they aren't.
	func _where_on(p: Node3D) -> Vector2:
		var q: Vector3 = bridge.to_local(p.global_position) - bridge.a; var way := Vector2(bridge.b.x - bridge.a.x, bridge.b.z - bridge.a.z) / long; var s := Vector2(q.x, q.z).dot(way); var x := Vector2(q.x, q.z).dot(Vector2(way.y, -way.x))
		if s < 0.2 or s > long - 0.2 or absf(x) > 1.2 or absf(p.global_position.y - bridge.to_global(bridge.point(s / long)).y) > 1.8: return Vector2(INF, 0.0)
		return Vector2(s, x)

	func _tell(some: Array, wait := 9.0) -> void:
		if clock < _told.get(some[0], 0.0) or speech.speaking(): return
		_told[some[0]] = clock + wait; say(some.pick_random())

	func _where(dt: float) -> Vector3:
		_scan -= dt; if _scan <= 0.0: _scan = 0.1; _on = get_tree().get_nodes_in_group("pet").filter(func(p): return _where_on(p).x != INF)
		var hush: bool = band != null and is_instance_valid(band) and band._hush > 0.0; if hush != _quiet: _quiet = hush; if hush and self == mates[0]: _tell(HUSH, 30.0); load(ANIME).emote(self, "sweat", 1.4)
		var near := INF; var by := 0.0; var gone := led != null and not _on.has(led)
		for p in _on:
			if not is_instance_valid(p): continue
			var q := _where_on(p); if q.x == INF: continue
			var gap := q.x - at; if absf(gap) < absf(near): near = gap; by = q.y
			if _gap.has(p) and led == null and signf(gap) != signf(_gap[p]) and absf(gap) < 1.6: led = p; _way = signf(gap); led_times += 1; if self == mates[0] or mates.all(func(m): return m == self or m.led == null): _tell(LEAD)
			_gap[p] = gap
			if led == p and gap * _way < 0.45: led = null
		if gone or led != null and not is_instance_valid(led): led = null; _gap.clear(); if self == mates[1]: _tell(DONE, 14.0)
		var to := place; var fast := 1.7
		if led != null:
			var s := _where_on(led).x; var ahead := 0; for m in mates: if m != self and m.led == led and absf(s - m.at) < absf(s - at): ahead += 1
			to = clampf(s - _way * (1.25 + 1.1 * ahead), 0.9, long - 0.9); fast = 7.0
		var was := at; at = move_toward(at, to, fast * dt); var going := absf(at - was) / maxf(dt, 0.0001)
		beat += dt * (3.7 if not _quiet else 0.0); var swing := sin(beat * PI * 0.5) * 0.26
		if absf(near) < 2.4 and led == null: swing = (-signf(by) if absf(by) > 0.12 else (1.0 if side >= 0.0 else -1.0)) * 0.70; _tell(SQUEEZE)
		side = move_toward(side, swing, dt * (3.4 if absf(swing) > 0.5 else 1.4)); _hop = absf(sin(beat * PI)) * 0.15 if not _quiet else 0.0; pace = maxf(going, 0.9 if not _quiet else 0.0)
		if not _quiet and led == null and fmod(beat, 8.0) < dt * 3.7: squash = 0.24; if clock > act_until: play_act()
		return spot()

	func _look() -> float:
		var along: float = atan2(bridge.b.x - bridge.a.x, bridge.b.z - bridge.a.z)
		if led != null: return along if _way > 0.0 else along + PI
		return along + PI * 0.5 + sin(beat * PI * 0.25) * 1.3 + (PI if mates.find(self) % 2 else 0.0)


# ------------------------------------------------------------------------------------------- what makes the barrels go round

static func _treader(folk, city: Node3D, add: Callable) -> void:
	var chain = city.made.get("BarrelChain"); if chain == null: return
	var t := Treader.new(); t.chain = chain; city.made["Treader"] = t
	add.call(folk, t, "The Other Half of the Machine", "rat", 0.94, chain.wheel_floor(), "rat", 1.02, PI * 0.5, ["I've walked to the coast and back in this. That's what they tell me.", "Barrels don't thank you. Barrels don't talk either. I like barrels.", "They said there'd be cheese. There's a PICTURE of cheese.", "I could stop whenever I like. I stop every seven metres. Doctor's orders."])


class Treader extends Fixed:
	const RIDERS := ["That's no barrel! ...That's no barrel, is it?", "Oh good. A heavy one.", "GET OUT AT THE TOP! Nobody gets out at the top.", "I felt that. What do you EAT?"]
	const TIPPED := ["There they go.", "And that's why there's a sign.", "I heard a splat. Was there a splat?"]
	const STUCK := ["Get out from under there! That's a MACHINE!", "I'm not lifting it while you're standing in it. Again."]
	var chain; var _was_going := false; var _flung := 0; var _told := 0.0; var _held := false

	func _tell(some: Array, wait := 8.0) -> void: if clock >= _told and not speech.speaking(): _told = clock + wait; say(some.pick_random())

	func _where(_dt: float) -> Vector3:
		if chain.going != _was_going:
			_was_going = chain.going; if not chain.going: load(ANIME).emote(self, "sweat", 1.6); squash = -0.14
			elif chain._near.any(func(p): return is_instance_valid(p) and chain.tubs.any(func(t): return chain._aboard(t[0], p))): _tell(RIDERS)
		if chain.flung != _flung: _flung = chain.flung; _tell(TIPPED, 4.0)
		if chain.held != _held: _held = chain.held; if _held: _tell(STUCK); load(ANIME).emote(self, "anger", 1.2)
		pace = chain.fast * 2.6 if chain.going and not chain.held else 0.0; pose = "idle" if pace > 0.1 else "crouch"
		return chain.wheel_floor() + Vector3.UP * 0.02

	func _look() -> float: return PI * 0.5 + chain.global_rotation.y
