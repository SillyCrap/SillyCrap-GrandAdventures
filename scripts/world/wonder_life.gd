extends RefCounted
## What moves in Wonderland, and who's about (docs/wonderland.md): the guests at a table that's the wrong way up, lanterns on strings, whatever's come loose and drifts, mushrooms you bounce on,
## a gate that's shut with lightning, and five doors that answer when you knock. Everything goes by its own clock on every machine; only what a player does counts for that player.

const THINGS := preload("res://scripts/world/wonder_things.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const ANIME := "res://scripts/anime.gd"
const GLOWS := {"orange": Color("ff9330"), "red": Color("ff3a34"), "purple": Color("9a48ff"), "pink": Color("ff4fc0"), "green": Color("63ff52")}


static func sfx(n: Node3D, called: String, db := -8.0, pitch := 1.0, up := 0.0) -> void: var s := n.get_node_or_null("/root/Sfx"); if s: s.play(called, n.global_position + Vector3.UP * up, db, pitch)
static func pets(n: Node) -> Array: return n.get_tree().get_nodes_in_group("pet") if n.is_inside_tree() else []


static func build(w: Node3D) -> void:
	for q in [Lanterns, Adrift, Gate, Guests, Leaves]: var n: Node3D = q.new(); w.add_child(n); n.setup(w)
	mushrooms(w); crystals(w); smoke(w)


# --------------------------------------------------------------------------------------------- lanterns on strings

class Lanterns extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	## From, to, how much it hangs, and what's on it.
	const STRINGS := [[Vector3(-14.0, 47.5, 27.5), Vector3(-7.5, 48.5, 7.0), 2.0, ["orange", "red", "pink"]], [Vector3(-7.5, 48.5, -7.0), Vector3(-12.0, 48.0, -27.0), 2.2, ["red", "purple", "pink"]], [Vector3(6.0, 46.0, 28.0), Vector3(3.0, 51.0, 9.5), 2.6, ["pink", "orange", "purple"]],
		[Vector3(3.0, 51.0, -9.5), Vector3(8.0, 45.0, -28.0), 2.4, ["purple", "orange", "red"]], [Vector3(-26.0, 46.0, 26.0), Vector3(-25.0, 47.0, -26.0), 6.0, ["orange", "pink", "red", "purple", "orange", "pink", "red"]], [Vector3(20.0, 40.0, 26.5), Vector3(21.0, 42.0, -27.0), 6.5, ["purple", "red", "orange", "pink", "purple", "orange"]]]
	var hung := []; var _t := 0.0
	func setup(_w) -> void:
		name = "Lanterns"; var T = LIFE.THINGS; var r := RandomNumberGenerator.new(); r.seed = 5; var lamps := 0
		for i in STRINGS.size():
			var q: Array = STRINGS[i]; var a: Vector3 = q[0]; var b: Vector3 = q[1]; var at := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, q[2] * 4.0 * t * (1.0 - t), 0)
			T.own(self, "string %d" % i, func(s, _r, _l, _p): T._deep(s); var p := PackedVector3Array(); for k in 25: p.append(at.call(k / 24.0) - a); s.tube(p, 0.030, "rope", 5), a, 0.0, 90.0, {"rope": Color("5e4a32")}, "String")
			var n: int = q[3].size()
			for k in n:
				var big: float = [0.62, 0.80, 0.54][(k + i) % 3] * (1.35 if k == n / 2 and i % 2 else 1.0); var tint: Color = LIFE.GLOWS[q[3][k]]; var l: Node3D = T.own(self, "lantern %.2f" % big, T.lantern.bind(big), at.call((k + 0.65 + r.randf_range(-0.12, 0.12)) / (n + 0.3)) - Vector3(0, 0.42, 0), r.randf() * TAU, 120.0, {"glow": tint, "banner": tint.darkened(0.35), "dark": Color("2a1a14")}, "Lantern")
				hung.append([l, l.position, r.randf() * TAU, r.randf_range(0.8, 1.25), null, true])
				var out: Node3D = T.own(l, "lantern %.2f" % big, T.lantern.bind(big), Vector3.ZERO, 0.0, 120.0, {"glow": Color(tint.darkened(0.55), 1.0).lerp(Color("241c1a"), 0.6), "banner": tint.darkened(0.6), "dark": Color("2a1a14")}, "Out"); out.visible = false
				if (k + i) % (3 if FINE.lite else 2) == 0 and lamps < (5 if FINE.lite else 12): lamps += 1; var o := OmniLight3D.new(); o.light_color = tint.lerp(Color.WHITE, 0.15); o.omni_range = 11.0; o.light_energy = 2.4; o.omni_attenuation = 1.3; o.position = Vector3(0, -big, 0); o.distance_fade_enabled = true; o.distance_fade_begin = 60.0; o.distance_fade_length = 15.0; l.add_child(o); hung[-1][4] = o
	func lit(i: int) -> bool: return hung[i][5]
	func light(i: int, yes: bool) -> void:
		var q: Array = hung[i]; if q[5] == yes: return
		q[5] = yes; for c in q[0].get_children(): if c is OmniLight3D or c.name == "Near" or c.name == "Far": c.visible = yes
		q[0].get_node("Out").visible = not yes
	func _process(dt: float) -> void:
		_t += dt
		for q in hung: q[0].rotation.x = 0.07 * sin(_t * q[3] + q[2]); q[0].rotation.z = 0.06 * sin(_t * q[3] * 0.83 + q[2] * 2.0)


# ------------------------------------------------------------------------------------------- what's come loose

class Adrift extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var all := []; var _t := 0.0
	func setup(_w) -> void:
		name = "Adrift"; var T = LIFE.THINGS; var r := RandomNumberGenerator.new(); r.seed = 23
		for k in 16: var at: Vector3 = [Vector3(5, 26, 8), Vector3(9, 33, -5), Vector3(-14, 27, 10), Vector3(2, 52, 3), Vector3(-2.5, 63, 2.5), Vector3(3, 72, -2)][k % 6] + Vector3(r.randf_range(-3, 3), r.randf_range(-3, 3), r.randf_range(-3, 3)) * (1.0 if k % 6 < 3 else 0.5); var green := k % 3 == 0; _put(T.own(self, "loose cup %s" % green, func(s, _r, _l, _p): T._deep(s); T.cup(s, Vector3(0, -0.12, 0), 2.1, "cream", "glow2" if green else "glow"), at, 0.0, 45.0, T.TEA, "Cup"), r, 0.8)
		for k in 14: var at := Vector3(r.randf_range(-14, 10), r.randf_range(33, 46), r.randf_range(-15, 15)) if k < 8 else Vector3(r.randf_range(-3.4, 3.4), r.randf_range(50, 84), r.randf_range(-3.4, 3.4)); var suit := k % 4; _put(T.own(self, "card %d" % suit, T.card.bind(suit), at, 0.0, 45.0, {"cream": Color("eee3c8"), "red_paint": Color("b3231f"), "dark": Color("1b1512")}, "Card"), r, 1.0)
		for k in 7: var at := Vector3(r.randf_range(-12, 9), r.randf_range(34, 44), r.randf_range(-13, 13)) if k < 4 else Vector3(r.randf_range(-3.2, 3.2), r.randf_range(54, 86), r.randf_range(-3.2, 3.2)); _put(T.own(self, "book %d" % (k % 3), T.book, at, 0.0, 45.0, {"cloth": [Color("6a2430"), Color("2f4a5c"), Color("5d4a22")][k % 3]}, "Book"), r, 0.9)
		for q in [[Vector3(-2.2, 74.0, 3.0), 0.9], [Vector3(3.6, 61.0, -1.0), 0.7]]: var w: Node3D = T.own(self, "watch", T.watch, q[0], r.randf() * TAU, 90.0, {"gold": Color("c99a3c")}, "Watch"); w.scale = Vector3.ONE * float(q[1]); _put(w, r, 0.5)
	func _put(n: Node3D, r: RandomNumberGenerator, lively: float) -> void: all.append([n, n.position, r.randf() * TAU, r.randf_range(0.10, 0.24) * lively, Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.5, 1.1), n.scale])
	func _process(dt: float) -> void:
		_t += dt
		for q in all: q[0].position = q[1] + Vector3(sin(_t * q[3] + q[2]), sin(_t * q[3] * 1.7 + q[2] * 3.0), cos(_t * q[3] * 0.9 + q[2])) * q[5]; q[0].basis = Basis(q[4], q[2] + _t * q[3]).scaled(q[6])


# ------------------------------------------------------------------------------------------------ mushrooms, stones

## They give, and then they give back. Hold jump and it's more, every time.
class Bouncy extends StaticBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var high := 1.0; var wide := 1.0; var _sag := 0.0; var _fast := 0.0; var bounces := 0
	var sends := 9.5                                                         # (how fast, at least)
	const boing := Vector2(1.55, 1.75)
	func setup(tall: float, broad: float, key: String, hue: Color) -> Node3D:
		high = tall; wide = broad; name = "Mushroom"; var T = LIFE.THINGS; T.own(self, "mushroom " + key, T.mushroom.bind(tall, broad), Vector3.ZERO, 0.0, 80.0, {"flower": hue, "glow": hue.lerp(Color("ff7af0"), 0.35), "petal": Color("cdb7cf"), "cream": Color("f0dcf5")}, "Look")
		var c := CollisionShape3D.new(); var o := CylinderShape3D.new(); o.radius = broad * 0.86; o.height = broad * 0.55; c.shape = o; c.position = Vector3(0, tall + broad * 0.10, 0); add_child(c); var f := CollisionShape3D.new(); var i := CylinderShape3D.new(); i.radius = broad * 0.20; i.height = tall; f.shape = i; f.position = Vector3(0, tall * 0.5, 0); add_child(f); return self
	func bounced(_where: Vector3, fast: float, _heavy: float) -> float: bounces += 1; _fast = -clampf(fast * 0.5, 2.0, 7.0); LIFE.sfx(self, "squish", -6.0, 1.3 / clampf(wide, 0.6, 2.0), high); return maxf(fast * 0.8, sends)
	func smash_at(_charged: bool, _at: Vector3, _normal: Vector3) -> bool: _fast = -4.0; LIFE.sfx(self, "squish", -8.0, 1.5, high); return true
	func _process(dt: float) -> void:
		if absf(_sag) + absf(_fast) < 0.002: return
		_fast += (-_sag * 190.0 - _fast * 7.0) * dt; _sag += _fast * dt; var n := get_node_or_null("Look") as Node3D; if n: n.scale = Vector3(1.0 - _sag * 0.35, 1.0 + clampf(_sag, -0.5, 0.4), 1.0 - _sag * 0.35)


static func mushrooms(w: Node3D) -> void:
	var purple := Color("8f3fd6"); var pink := Color("d8459c"); var blue := Color("4b5fe0")
	for q in [["a", Vector3(4.6, 30.9, 4.8), 1.5, 1.25, purple], ["b", Vector3(-12.4, 30.7, 4.2), 1.1, 1.0, pink], ["c", Vector3(-3.0, 17.0, -9.0), 2.0, 1.7, purple], ["d", Vector3(6.0, 9.6, 8.5), 2.4, 1.9, blue], ["e", Vector3(-15.0, 9.6, -8.5), 2.2, 1.8, pink], ["a", Vector3(24.0, 17.0, 15.6), 1.5, 1.25, purple], ["b", Vector3(-30.0, 19.0, -18.4), 1.1, 1.0, pink]]:
		var n: Node3D = Bouncy.new().setup(q[2], q[3], q[0], q[4]); n.position = w.on(q[1]); w.add_child(n, true)
	var r := RandomNumberGenerator.new(); r.seed = 3                      # little ones, in families, too small to do anything but glow
	for q in [[Vector3(-6.4, 42.0, -20.4), 5], [Vector3(-3.6, 41.6, -22.0), 3], [Vector3(13.0, 23.4, -17.4), 4], [Vector3(-10.5, 39.0, 22.0), 4], [Vector3(-1.0, 28.0, 21.4), 3], [Vector3(-8.0, 31.0, -6.6), 4], [Vector3(5.6, 31.0, -3.4), 3]]:
		for k in q[1]: var p: Vector3 = w.on(q[0] + Vector3(r.randf_range(-0.9, 0.9), 0, r.randf_range(-0.9, 0.9))); THINGS.own(w, "small mushroom %d" % (k % 3), THINGS.mushroom.bind([0.5, 0.34, 0.7][k % 3], [0.30, 0.22, 0.36][k % 3]), p, r.randf() * TAU, 45.0, {"flower": purple, "glow": Color("e07aff"), "petal": Color("d6bfe0"), "cream": Color("f0dcf5")}, "SmallMushroom")


static func crystals(w: Node3D) -> void:
	var blue := {"ice": Color("48c8ff"), "glow": Color("6adcff")}; var pink := {"ice": Color("ff5ad2"), "glow": Color("ff8ae6")}
	for q in [[Vector3(-5.2, 28.0, 13.4), 1.5, blue, Vector3.UP, 0], [Vector3(-0.4, 28.0, 21.0), 1.25, pink, Vector3(0.2, 1, 0.1), 1], [Vector3(-6.6, 28.0, 20.4), 0.8, blue, Vector3(-0.3, 1, 0.2), 2], [Vector3(1.6, 24.6, 16.0), 1.0, pink, Vector3(0.9, -0.5, -0.2), 1], [Vector3(-3.6, 23.6, 12.6), 1.1, blue, Vector3(0.0, -0.45, -1.0), 0], [Vector3(-34.0, 44.0, 17.0), 1.6, pink, Vector3(0.3, 1, -0.4), 0], [Vector3(-32.0, 19.0, -23.0), 1.7, blue, Vector3(0.2, 1, 0.4), 1], [Vector3(26.0, 17.0, 20.0), 1.5, pink, Vector3(-0.1, 1, -0.4), 2]]:
		var up: Vector3 = (q[3] as Vector3).normalized(); var n: Node3D = THINGS.own(w, "crystal %d" % q[4], THINGS.crystal, w.on(q[0]) if up.y > 0.4 else w.stuck(q[0], up), 0.0, 90.0, q[2], "Crystal"); n.basis = Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * q[1])
		if not FINE.lite or q[4] == 0: var o := OmniLight3D.new(); o.light_color = q[2].glow; o.light_energy = 1.8; o.omni_range = 6.5; o.position = Vector3(0, 0.7, 0); n.add_child(o)


static func smoke(w: Node3D) -> void:
	var P = load("res://scripts/props/smoke_plume.gd")
	P.KINDS["wonder"] = {"from": 0.30, "up": 0.9, "hot": 0.42, "cool": 0.16, "grow": 0.13, "mix": 0.10, "stir": 1.25, "life": 7.5, "many": 40, "thick": 0.34, "thin": 0.72, "wisp": 1.15, "seen": 95.0, "glow": 0.0, "self": 0.12, "tint": Color("8a3cff")}
	P.KINDS["wonder cup"] = {"from": 0.05, "up": 0.40, "hot": 0.42, "cool": 0.18, "grow": 0.055, "mix": 0.08, "stir": 0.8, "life": 4.2, "many": 34, "thick": 0.40, "thin": 0.72, "wisp": 1.1, "seen": 60.0, "glow": 0.0, "self": 0.12, "tint": Color("8a3cff")}
	var jaw: Array = w.plan().jaw; var at := Vector3(jaw[0], jaw[1], jaw[2]); var t: Vector3 = THINGS.TABLE
	var mouth := true
	for q in [["wonder", at + Vector3(0, -0.6, 2.2), Vector3(PI * 0.42, 0.3, 0), Color("8a3cff")], ["wonder", Vector3(9.0, 10.0, -9.0), Vector3.ZERO, Color("4dff3a")], ["wonder", Vector3(12.5, 17.0, -13.5), Vector3.ZERO, Color("4dff3a")], ["wonder cup", t + Vector3(0.6, -2.3, -3.9), Vector3.ZERO, Color("9a48ff")], ["wonder cup", t + Vector3(-0.5, -2.3, 3.9), Vector3.ZERO, Color("4dff3a")]]:
		var n: Node3D = P.new().build(q[1], q[0]); n.rotation = q[2]; n.tint = q[3]; n.name = "Mouth" if mouth else "Smoke"; mouth = false; w.add_child(n, true)


# ------------------------------------------------------------------------------------------------ the gate and its lightning

class Gate extends Node3D:
	const PULL = preload("res://scripts/dungeons/portal_pull.gd")
	var arcs: MultiMesh; var hit := 0.0; var strikes := 0; var out := 0.0          # (out: 1 when it's been put out)
	var _paint: ShaderMaterial; var _next := 0.4; var _r := RandomNumberGenerator.new(); var _lamp: OmniLight3D
	func setup(w: Node3D) -> void:
		name = "LightningGate"; var a: Array = w.plan().isles.arch; position = Vector3(a[0], a[1] - 0.3, a[2]); _r.seed = 11
		_paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/dungeons/portal_bolt.gdshader"); _paint.set_shader_parameter("halo", Color(1.0, 0.16, 0.72)); _paint.set_shader_parameter("halo_jade", Color(0.72, 0.24, 1.0)); _paint.set_shader_parameter("rate", 2.6)
		arcs = MultiMesh.new(); arcs.transform_format = MultiMesh.TRANSFORM_3D; arcs.use_colors = true; arcs.use_custom_data = true; arcs.mesh = PULL._strip(18 if FINE.lite else 30); arcs.instance_count = 7 if FINE.lite else 12
		var m := MultiMeshInstance3D.new(); m.name = "Bolts"; m.multimesh = arcs; m.material_override = _paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-4, -1, -6), Vector3(8, 12, 12)); add_child(m); _lay()
		_lamp = OmniLight3D.new(); _lamp.position = Vector3(0.9, 2.6, 0); _lamp.light_color = Color(1.0, 0.36, 0.86); _lamp.omni_range = 11.0; _lamp.light_energy = 2.0; add_child(_lamp)
	func rim(t: float) -> Vector3:                                        # (round the inside of the arch, from one foot to the other)
		var long := 3.1 * 2.0 + PI * 2.05; var s := t * long; if s < 3.1: return Vector3(0, s, -2.05)
		if s > long - 3.1: return Vector3(0, long - s, 2.05)
		var a := (s - 3.1) / 2.05; return Vector3(0, 3.1 + sin(a) * 2.05, -cos(a) * 2.05)
	func _lay() -> void:
		for i in arcs.instance_count:
			var t := _r.randf(); var a := rim(t); var b := rim(fposmod(t + _r.randf_range(0.3, 0.7), 1.0)); if i == 0: a = Vector3(0, 5.1, 0.2); b = Vector3(0, 0.3, _r.randf_range(-1.2, 1.2))
			if i == 1: a = rim(0.72); b = Vector3(_r.randf_range(-0.6, 0.6), _r.randf_range(5.6, 7.4), _r.randf_range(2.6, 4.4))
			a.x += _r.randf_range(-0.35, 0.35); b.x += _r.randf_range(-0.35, 0.35); var way := b - a; arcs.set_instance_transform(i, Transform3D(Basis(way, Vector3.UP, Vector3.BACK), a)); arcs.set_instance_color(i, Color.WHITE); arcs.set_instance_custom_data(i, Color(_r.randf(), 0.8 if i < 2 else 0.5, 0.42 if i < 2 else 0.15, 0.20))
	func _process(dt: float) -> void:
		visible = out < 1.0; if not visible: return
		arcs.visible_instance_count = int(arcs.instance_count * (1.0 - out)); _next -= dt; hit = maxf(hit - dt * 3.0, 0.0); if _next <= 0.0: _next = _r.randf_range(0.25, 0.9); _lay(); hit = 1.0; strikes += 1; if strikes % 3 == 0: _crackle()
		_lamp.light_energy = (1.3 + 3.2 * hit) * (1.0 - out)
	func _crackle() -> void: var s := get_node_or_null("/root/Sfx"); var path := "res://assets/sfx/ambient/portal_dimensional_crackle_%02d.ogg" % (1 + strikes % 2); if s and ResourceLoader.exists(path): s.play_stream(load(path), global_position + Vector3.UP * 3.0, -12.0, 0.9 + 0.3 * _r.randf(), "Ambience", 24.0, 4.0)


# ---------------------------------------------------------------------------------------------------- who came to tea

## They've been here since the war, whichever one that was. It's always their turn to pour. (No names: nobody's asked.)
class Guests extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const LINES := {"badger": ["You're upside down, dear. ...No? One of us is.", "It's always four o'clock. I've asked it to stop.", "No room! NO ROOM! ...Except that one, and nobody's to sit in it.", "I've had the same cup since I was a cub. Same tea, too.", "There were eleven of us when we sat down.", "They fell in as well. They stopped screaming around the second pot.", "Don't knock on the doors. They knock back.", "Whose chair is that? It wasn't there when you came in.", "I've had stiffer tea. I've had stiffer company.", "Have the soft cushion, love. Mind the spring. Everybody minds the spring."],
		"rat": ["More tea? You haven't had any? Then you can't have LESS.", "Mind your head. It's where your feet should be.", "The rabbit's late. The rabbit's been late for eleven years.", "I only came down to read the meter.", "Somebody eat the cake. It's started looking at me.", "If a door asks your name, give it somebody else's.", "When the lanterns go out, we don't say anything. We just count the cups again.", "You smell of outside. ...It's been such a long time.", "It's not the size of the pot, it's how long you let it steep.", "She asked for one lump or two. I've not been able to look at sugar since."]}
	const AFTER := [["badger", "...as I was saying."], ["rat", "...no. It's not them."], ["badger", "...pour the tea. Don't look at it."], ["rat", "...it's grown."]]
	const CUPS := ["Whoops.", "INCOMING.", "Finished with that.", "Clean cup! Move down!", "It slipped. On purpose."]
	var who := {}; var monkey: Node3D; var cups := 0; var _t := 0.0; var _next := 7.0; var _say := 3.0; var _turn := 0; var _r := RandomNumberGenerator.new(); var _falling := []; var hush := 0.0; var hushed := 0; var _gone := 99.0; var place: Node3D
	func setup(w: Node3D) -> void:
		name = "Guests"; place = w; var T = LIFE.THINGS; _r.seed = 71; var tea: Node3D = w.get_node("Tea")
		for q in w.SEATS:
			if q[2] == "rabbit": continue
			var seat := Node3D.new(); seat.name = "Guest_" + q[2]; tea.add_child(seat); seat.position = q[0] + Basis(Vector3.UP, q[1]) * Vector3(0, 0.90, 0.02); seat.rotation.y = q[1]
			if q[2] == "monkey": monkey = LIFE.Monkey.new(); seat.add_child(monkey); monkey.setup(); continue
			var tall: float = {"badger": 1.28, "rat": 1.38}[q[2]]; var m: Node3D = (load("res://assets/models/folk/%s.glb" % q[2]) as PackedScene).instantiate(); m.scale = Vector3.ONE * tall; load(LIFE.ANIME).toonify(m); seat.add_child(m); var found := m.find_children("*", "AnimationPlayer", true, false); var anim: AnimationPlayer = found[0] if found.size() > 0 else null
			for clip in ["sit", "idle"]:
				if anim and anim.has_animation(clip): anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR; anim.play(clip); anim.seek(_r.randf() * 2.0); break
			var talk = load("res://scripts/speech.gd").new().setup(tall, load("res://scripts/folk.gd").voice({"badger": "gomez", "rat": "rat"}[q[2]]), {"badger": 0.66, "rat": 0.80}[q[2]]); talk.whole = true; add_child(talk); who[q[2]] = {"seat": seat, "model": m, "anim": anim, "talk": talk, "said": _r.randi() % 6, "wobble": 0.0, "stare": LIFE.Stare.on(m)}
	func _under(reach: float) -> Node3D:                                  # (somebody down there, near enough to have a word with)
		var best: Node3D = null; var near := reach
		for p in LIFE.pets(self):
			var d: Vector3 = p.global_position - global_position - LIFE.THINGS.TABLE; if d.y < 1.0 and d.y > -20.0 and Vector2(d.x, d.z).length() < near: near = Vector2(d.x, d.z).length(); best = p
		return best
	func say(which: String, line: String) -> void: var g: Dictionary = who[which]; g.talk.global_position = g.seat.global_position - Vector3.UP * 3.4; if not g.talk.speaking(): g.talk.say(line, true)
	func _process(dt: float) -> void:
		_t += dt; _say -= dt; _next -= dt
		for k in who: var g: Dictionary = who[k]; g.wobble = maxf(g.wobble - dt, 0.0); if hush <= 0.0: g.seat.rotation.z = 0.05 * sin(_t * 0.8 + g.said) + 0.25 * g.wobble * sin(_t * 22.0)
		_drop(dt); var p := _under(17.0); _hush(dt, p); if hush > 0.0 or place.dread and place.dread.dark >= 0.0: _say = maxf(_say, 2.0); _next = maxf(_next, 5.0); return
		if _say > 0.0 and _next > 0.0: return
		if p == null: _say = maxf(_say, 0.5); _next = maxf(_next, 1.0); return
		if _say <= 0.0: var k: String = ["badger", "rat"][_turn % 2]; _turn += 1; _say = 9.0 + 4.0 * _r.randf(); var g: Dictionary = who[k]; say(k, LINES[k][g.said % LINES[k].size()]); g.said += 1
		if _next <= 0.0: _next = 11.0 + 7.0 * _r.randf(); toss(p)
	## Somebody new comes in under the table, and everything stops: the talk, the cups, the music, the monkey with its cymbals apart. They all look. And then it goes on, as if nobody had been there.
	func _hush(dt: float, p: Node3D) -> void:
		var here := p != null and Vector2(p.global_position.x - place.HERE.x - LIFE.THINGS.TABLE.x, p.global_position.z - place.HERE.z - LIFE.THINGS.TABLE.z).length() < 10.5; _gone = 0.0 if here else _gone + dt
		if here and hush <= 0.0 and _was_gone > 20.0: hush = 6.5; hushed += 1; if place.dread: place.dread.quiet = 6.5
		_was_gone = _gone; var was := hush; hush = maxf(hush - dt, 0.0); if was > 0.0 and hush <= 0.0: var q: Array = AFTER[(hushed - 1) % AFTER.size()]; say(q[0], q[1]); _say = 9.0
		for k in who:
			var g: Dictionary = who[k]; if g.stare and p: g.stare.to = p.global_position + Vector3.UP * 0.7
			if g.stare: g.stare.much = move_toward(g.stare.much, 1.0 if hush > 0.6 else 0.0, dt * (0.9 if hush > 0.6 else 0.6))
			if g.anim: g.anim.speed_scale = 0.0 if hush > 0.0 else 0.6
		monkey.still = hush > 0.0; if p: monkey.to = p.global_position + Vector3.UP * 0.7
	var _was_gone := 99.0
	## One of them's finished with their cup. It falls down, which to them is up.
	func toss(p: Node3D) -> void:
		var k: String = ["rat", "badger"][cups % 2]; cups += 1; var T = LIFE.THINGS; var c: Node3D = T.own(self, "loose cup true", func(s, _r2, _l, _p): T._deep(s); T.cup(s, Vector3(0, -0.12, 0), 2.1, "cream", "glow2"), who[k].seat.global_position - global_position - Vector3.UP * 2.6, 0.0, 60.0, T.TEA, "Falling"); c.get_node("Near").layers = 1 << 2; c.get_node("Far").layers = 1 << 2
		var to: Vector3 = p.global_position - c.global_position; _falling.append([c, Vector3(to.x, 0, to.z).limit_length(7.0) / 1.7 + Vector3(0, 0.6, 0), Vector3(_r.randf_range(-4, 4), 1, _r.randf_range(-4, 4)), 0.0]); who[k].wobble = 0.5; if cups % 2: say(k, CUPS[cups % CUPS.size()])
	func _drop(dt: float) -> void:
		for q in _falling.duplicate():
			var c: Node3D = q[0]; q[3] += dt; q[1].y = maxf(q[1].y - 7.0 * dt, -9.0); var was := c.global_position; c.global_position += q[1] * dt; c.rotate(q[2].normalized(), 4.0 * dt); var on: Node3D = null
			for p in LIFE.pets(self): if p.global_position.distance_to(c.global_position) < 0.9 or p.global_position.distance_to(c.global_position - Vector3.UP * 0.8) < 0.7: on = p
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(was, c.global_position - Vector3.UP * 0.15, 1)) if on == null else {}
			if on == null and hit.is_empty() and q[3] < 6.0: continue
			_falling.erase(q); LIFE.sfx(c, "ice_shatter", -10.0, 1.7); var bits = load("res://scripts/effects/bits.gd").of(self); if bits: bits.burst(c.global_position, "clay", Color("efe6d4"), 9, Vector3.UP, Vector3(0.1, 0.1, 0.1), 3.0, true)
			load("res://scripts/props/smoke_plume.gd").burst_at(self, c.global_position, Vector3.UP, "fart"); if on and not on.get("puppet"): on.squash = -0.4; load(LIFE.ANIME).emote(on, "dizzy", 1.6)
			c.queue_free()


## Turns a head towards something, a good deal further than a head goes.
class Stare extends SkeletonModifier3D:
	var bone := -1; var to := Vector3.ZERO; var much := 0.0; const FAR := 1.75
	static func on(model: Node3D) -> SkeletonModifier3D:
		for sk: Skeleton3D in model.find_children("*", "Skeleton3D", true, false): if sk.find_bone("head") >= 0: var m := Stare.new(); m.name = "Stare"; m.bone = sk.find_bone("head"); sk.add_child(m); return m
		return null
	func _process_modification() -> void:
		var sk := get_skeleton(); if sk == null or much < 0.002: return
		var pose := sk.get_bone_global_pose(bone); var way := sk.global_transform.affine_inverse() * to - pose.origin; if way.length() < 0.01: return
		var front := (pose.basis.orthonormalized() * sk.get_bone_global_rest(bone).basis.orthonormalized().inverse()) * Vector3.BACK; var axis := front.cross(way.normalized()); if axis.length() < 0.001: return
		sk.set_bone_global_pose(bone, Transform3D(Basis(axis.normalized(), minf(front.angle_to(way.normalized()), FAR) * smoothstep(0.0, 1.0, much)) * pose.basis, pose.origin))


## It's clockwork. Somebody wound it up once and nobody's found where it stops.
class Monkey extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	var arms := []; var head: Node3D; var key: Node3D; var tail: Node3D; var claps := 0; var still := false; var to := Vector3.ZERO; var _look := 0.0; var _t := 0.0; var _was := 1.0
	func setup() -> void:
		name = "Monkey"; var T = LIFE.THINGS; var c := {"blue_paint": Color("2c55b8"), "wood": Color("3a2f6e"), "gold": Color("d9a63a"), "bronze": Color("8c6a34"), "glow": Color("ffd84a"), "banner": Color("7a2f9a"), "copper": Color("b06a3a"), "cream": Color("e8dcc4"), "dark": Color("120e14")}
		T.own(self, "monkey body", T.monkey_body, Vector3.ZERO, 0.0, 60.0, c, "Body"); head = T.own(self, "monkey head", T.monkey_head, Vector3(0, 0.74, 0.02), 0.0, 60.0, c, "Head"); key = T.own(self, "monkey key", T.monkey_key, Vector3(0, 0.44, -0.20), 0.0, 60.0, c, "Key"); tail = T.own(self, "monkey tail", T.monkey_tail, Vector3(0, 0.10, -0.18), 0.0, 60.0, c, "Tail")
		for x: float in [-1.0, 1.0]: arms.append(T.own(self, "monkey arm %d" % int(x), T.monkey_arm.bind(x), Vector3(x * 0.225, 0.60, 0.03), 0.0, 60.0, c, "Arm"))
	func _process(dt: float) -> void:
		_look = move_toward(_look, 1.0 if still else 0.0, dt * (0.7 if still else 1.5))
		if still:                                                         # (it stops where it was, and only its head goes on: all the way round, in jerks)
			var way := global_transform.affine_inverse() * to - head.position; var turn := atan2(way.x, way.z); var up := atan2(way.y, Vector2(way.x, way.z).length()); var k := snappedf(_look, 0.125); head.rotation = Vector3(-clampf(up, -1.0, 1.1) * k, turn * k, 0.0); return
		_t += dt; var wound := 0.55 + 0.45 * sin(_t * 0.23); var beat := fposmod(_t * (0.6 + 1.5 * wound), 1.0); var open := pow(sin(PI * beat), 0.6)         # (it runs down, and somebody must wind it, because it never does stop)
		for i in 2: arms[i].rotation = Vector3(-0.35, (1.0 if i else -1.0) * (0.10 + 0.95 * open), 0.0)
		if open < 0.35 and _was >= 0.35:
			claps += 1; var near := LIFE.pets(self).any(func(p): return p.global_position.distance_to(global_position) < 24.0)
			if near: LIFE.sfx(self, "bell", -19.0, 2.3 + 0.2 * wound)
		_was = open; key.rotation.z = _t * 1.6; head.rotation = Vector3(0.10 * sin(_t * 0.9), snappedf(0.7 * sin(_t * 0.37), 0.18), 0.06 * sin(_t * 11.0) * wound); tail.rotation.y = 0.3 * sin(_t * 1.1)


# --------------------------------------------------------------------------------------------------------- leaves

## Maple leaves, down the hollow after you and never quite landing.
class Leaves extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	func setup(_w) -> void:
		name = "Leaves"; var T = LIFE.THINGS; var one: Node3D = T.own(self, "one leaf", T.maple, Vector3.ZERO, 0.0, 60.0, {"leaf": Color("d8621e")}); var mesh: Mesh = (one.get_node("Near") as MeshInstance3D).mesh; one.queue_free()
		for q in [["Down", Vector3(0, 60, 0), Vector3(5, 22, 5), 26, Vector3(0, -1, 0), 1.2], ["About", Vector3(-4, 38, 0), Vector3(18, 10, 17), 40, Vector3(0.5, -0.6, 0.2), 0.7]]:
			var p := CPUParticles3D.new(); p.name = q[0]; p.mesh = mesh; p.amount = FINE.swap(q[3], q[3] / 2) as int; p.lifetime = 13.0; p.preprocess = 13.0; p.position = q[1]; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = q[2]; p.direction = q[4]; p.spread = 50.0; p.gravity = Vector3(0, -0.05, 0); p.initial_velocity_min = 0.4 * q[5]; p.initial_velocity_max = q[5]
			p.particle_flag_rotate_y = false; p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -50.0; p.angular_velocity_max = 50.0; p.scale_amount_min = 0.7; p.scale_amount_max = 1.4; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p)
