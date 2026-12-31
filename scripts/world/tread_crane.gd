extends Node3D
## Cloud Dock's crane (docs/cloud-dock.md): somebody runs in the wheel, and up comes whatever's on the hook. What's on the hook is Ballast, a rat, who's paid to be heavy and hates it.
##
## Get in and run, either way: the rope winds up whichever way the wheel goes. It's your weight that turns it, up the side you're running at, so two of you turn it better than one.
## Stop, and he's heavier than you look: the wheel goes backwards with you in it, and if you don't start running again it throws you out. All the way up, he pays whoever ran.
## His platform's a lift, too: one runs, the rest ride up from the rats' wharf to the boardwalk. Don't stand under it.
##
## Everything's in the world's metres. The wheel's a body that turns on the spot (constant_angular_velocity), so whoever's on it is carried by the ordinary rules for floors that move.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const HUB := Vector3(69.6, 34.24, -78.0)                                 # the middle of the wheel; you get in from the south (+z)
const DECK := 32.0
const INSIDE := 1.95                                                     # the wheel, from the middle to its boards,
const BROAD := 1.8                                                       # and how wide they are
const MAST := Vector3(72.3, 32.0, -78.5)
const TIP := Vector3(80.6, 37.9, -78.1)                                  # the end of the jib: the platform hangs under it
const LOW := 28.42                                                       # what it stands on when it's down
const HIGH := 32.02                                                      # and the boardwalk, which is what it's level with when it's up
const PLATE := 1.8
const TURNS := 20.0                                                      # how much wheel (radians) from bottom to top: forty metres of running
const PUSH := 30.0
const WEIGHT := 5.0
const DRAG := 2.0
const HOLD := 5.5                                                        # seconds he's let off the hook at the top
const FLUNG := 4.6                                                       # faster than this backwards (radians a second), and it throws you out
const WAGE := 3
const PAYDAY := 90.0

const IDLE := ["I'm ballast. It's a living. It isn't, but it's a job.", "Nobody ever asks the ballast how their day was.", "Up. Down. Up. Down. My mother wanted me to be a cheese.", "You want something lifted? I'm what gets lifted. That's all we lift.", "One-rat power, that wheel. The rat quit.", "If you're going to run, run. If you're not, don't touch the wheel."]
const UP := ["Oh no. Somebody's in the wheel.", "Steady! I've just had lunch!", "Here we go. Ballast going up. Nobody clap.", "Not again. I only just got down."]
const PAUSE := ["Why've we stopped? Don't stop. DON'T stop.", "Hello? Legs? LEGS?", "I can see your legs aren't moving."]
const FALL := ["WHO LET GOOOOO—", "NOT AGAIIIIN—", "TELL MY SONS I WAS HEEEAVY—", "I HATE THIS JOOOOB—"]
const LANDED := ["...Ow. The ballast is fine. Thanks for asking. Nobody asked.", "Four metres. New record. Same knees.", "I'd quit, but it's a long way down to the office.", "*wheeze* ...Any mail?"]
const TOP := ["Lovely view. Here's your wage. Now put me DOWN.", "There. That's me lifted. Take your gold and never do that again.", "Up. Wonderful. Here. Buy yourself some slower legs."]
const AGAIN := ["I paid you already. Do I look like a bank? I'm ballast.", "No wage. This one was for the love of it. Yours, not mine."]
const RIDER := ["Passengers stand on the left. There isn't a left.", "Lift's for ballast only. ...Fine. You look heavy enough.", "Don't rock it. Don't look down. Don't talk to the ballast."]
const SQUASHED := ["Soft landing, that. Who's that?", "Mind your heads. ...Too late.", "You're standing in my office."]

var turned := 0.0                                                        # how far the wheel's gone from where the rope's all out (+: they ran east)
var spin := 0.0
var held := 0.0
var trips := 0                                                           # (tests)
var paid := {}                                                           # whose purse: seat -> when
var tread: StaticBody3D
var wheel: Node3D
var plate: AnimatableBody3D
var rope: Node3D
var rat                                                                  # tread_crane_rat.gd
var ran := {}                                                            # who's put any work in this time up
var time := 0.0
var _click := 0
var _was := 0.0
var _falling := 0.0
var _under := {}


static func put(place: Node3D, folk = null) -> Node3D:
	var me = new(); me.name = "TreadCrane"; place.add_child(me); me._build(folk); return me


func height() -> float: return clampf(absf(turned) / TURNS, 0.0, 1.0)


# ------------------------------------------------------------------------------------------- what it looks like

const TOOK := {"style": "dock", "seed": 3, "place": {"rock": 0.5, "snow": 0.35, "cold": 0.5, "wind": 0.6}}

func _own(key: String, draw: Callable, at: Vector3, under: Node3D, far := 90.0, solid := false) -> Node3D:
	var n := MAKER.own("tread crane " + key, TOOK, draw, far); under.add_child(n); n.position = at
	if not solid: for b in n.find_children("*", "CollisionObject3D", true, false): b.free()
	return n


func _build(folk) -> void:
	_own("frame", _frame, Vector3(HUB.x, DECK, HUB.z), self, 110.0, true)
	wheel = Node3D.new(); wheel.name = "Wheel"; wheel.position = HUB; add_child(wheel); _own("wheel", _wheel, Vector3(0, -INSIDE - 0.17, 0), wheel, 100.0)
	tread = StaticBody3D.new(); tread.name = "Tread"; tread.collision_layer = 8; tread.collision_mask = 0; tread.position = HUB; add_child(tread)      # (8: people bump into it, cameras don't)
	var faces := PackedVector3Array(); var n := 40
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := Vector3(cos(a), sin(a), 0) * INSIDE; var q := Vector3(cos(b), sin(b), 0) * INSIDE; var z := Vector3(0, 0, BROAD * 0.5)
		faces.append_array(PackedVector3Array([p - z, q - z, q + z, p - z, q + z, p + z]))
	var ring := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.backface_collision = true; solid.set_faces(faces); ring.shape = solid; tread.add_child(ring)
	var back := CollisionShape3D.new(); var disc := CylinderShape3D.new(); disc.radius = INSIDE + 0.1; disc.height = 0.16; back.shape = disc; back.rotation.x = PI * 0.5; back.position.z = -BROAD * 0.5 - 0.06; tread.add_child(back)
	plate = AnimatableBody3D.new(); plate.name = "Platform"; plate.sync_to_physics = false; plate.position = Vector3(TIP.x, LOW, TIP.z); add_child(plate); _own("platform", _platform, Vector3.ZERO, plate, 80.0)
	var c := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(PLATE, 0.14, PLATE); c.shape = box; c.position.y = 0.07; plate.add_child(c)
	rope = _own("rope", _rope, Vector3.ZERO, self, 90.0); _hang()
	for q in [["NOW HIRING", Vector3(0, 0.12, 0), 48], ["GET IN. RUN.", Vector3(0, -0.13, 0), 40]]:
		var l := Label3D.new(); l.text = q[0]; l.font_size = q[2]; l.pixel_size = 0.0042; l.outline_size = 0; l.modulate = Color("f3e2bd"); l.position = Vector3(HUB.x, DECK + 4.98, HUB.z + 1.055) + q[1]; l.visibility_range_end = 40.0; add_child(l)
	if folk != null: _ballast(folk)                                             # (else as soon as there are any: the dock's built before the townsfolk. _physics_process)


func _ballast(folk) -> void:
	rat = load("res://scripts/world/tread_crane_rat.gd").new(); rat.crane = self
	rat.setup({"name": "Ballast", "role": rat.LOCAL.RESIDENT_ROLE, "model": "rat", "height": 1.0, "at": Vector3(0, 0.14, -0.35), "voice": "rat", "pitch": 0.74, "gait": "walk", "roam": 0.0, "speed": 1.0, "vary": true}, folk)
	rat.name = "Ballast"; rat.remove_from_group("folk"); rat.collision_layer = 0; rat.collision_mask = 0; rat.lines.assign(IDLE); rat.clock = 3.0; plate.add_child(rat); rat.position = Vector3(0, 0.14, -0.35)


## Two trestles at the back, the axle through them, the drum the rope winds round, the mast, and the jib. (0 is the deck under the wheel.)
static func _frame(s, _r, _look, p) -> void:
	var hub := HUB.y - DECK
	for z in [-1.22, -2.02]:
		for e in [-1.0, 1.0]: s.another(); s.beam(Vector3(e * 1.55, -0.05, z), Vector3(e * 0.10, hub + 0.46, z), 0.24, 0.22, "bark"); s.solid(Vector3(0.3, 1.0, 0.24), Vector3(e * 1.2, 0.5, z))
		s.another(); s.beam(Vector3(-0.98, 0.86, z + 0.02), Vector3(0.98, 0.86, z + 0.02), 0.16, 0.20, "bark"); s.box(Vector3(0.50, 0.42, 0.26), Vector3(0, hub, z), "bark"); s.box(Vector3(0.54, 0.07, 0.29), Vector3(0, hub + 0.15, z), "dark")
	for e in [-1.0, 1.0]: s.another(); s.beam(Vector3(e * 1.50, 0.06, -0.98), Vector3(e * 1.50, 0.06, -2.28), 0.26, 0.20, "bark"); for z in [-1.22, -2.02]: s.box(Vector3(0.34, 0.09, 0.30), Vector3(e * 1.52, 0.18, z), "dark")
	s.tube(PackedVector3Array([Vector3(0, hub, -0.98), Vector3(0, hub, -2.30)]), 0.115, "bark", 12); s.another()
	s.tube(PackedVector3Array([Vector3(0, hub, -1.40), Vector3(0, hub, -1.84)]), 0.25, "wood", 16)
	for z in [-1.38, -1.86]: s.tube(PackedVector3Array([Vector3(0, hub, z - 0.03), Vector3(0, hub, z + 0.03)]), 0.37, "bark", 18)
	for k in 6:
		var ring := PackedVector3Array(); for i in 17: var a := TAU * i / 16.0; ring.append(Vector3(cos(a) * 0.285, hub + sin(a) * 0.285, -1.44 - 0.07 * k - 0.07 * i / 16.0))
		s.tube(ring, 0.036, "rope", 6)
	# a gangboard up to it, and the signboard over the way in on two poles
	var edge := BROAD * 0.5 + 0.10; var lip := hub - INSIDE + 0.10; s.ramp(Vector3(0, -0.02, edge + 1.35), Vector3(0, lip, edge - 0.02), 2.0)
	for k in 7: s.another(); s.beam(Vector3((k - 3) * 0.285, -0.03, edge + 1.36), Vector3((k - 3) * 0.285, lip - 0.03, edge), 0.27, 0.05, "floor")
	for k in 4: s.box(Vector3(1.9, 0.03, 0.06), Vector3(0, lerpf(0.0, lip, 0.2 + 0.22 * k) + 0.012, edge + 1.35 * (0.8 - 0.22 * k)), "bark")
	for e in [-1.0, 1.0]: s.another(); s.post(Vector3(e * 2.34, -0.05, 0.98), 5.3, 0.085, "bark", 9); s.solid(Vector3(0.22, 5.2, 0.22), Vector3(e * 2.34, 2.6, 0.98))
	s.another(); s.beam(Vector3(-2.62, 5.36, 0.98), Vector3(2.62, 5.36, 0.98), 0.15, 0.17, "bark"); s.box(Vector3(1.72, 0.62, 0.06), Vector3(0, 4.96, 1.01), "door"); for y in [4.63, 5.29]: s.box(Vector3(1.84, 0.06, 0.10), Vector3(0, y, 1.01), "gold")
	for e in [-1.0, 1.0]: s.box(Vector3(0.06, 0.66, 0.10), Vector3(e * 0.89, 4.96, 1.01), "gold")
	if p.snow > 0.05: s.cushion(Vector2(5.0, 0.24), Vector3(0, 5.44, 0.98), 0.08)
	for e in [-1.0, 1.0]: s.socket("lantern", Vector3(e * 1.75, 5.26, 0.98))
	# the mast, its cap and its stays; the jib, held up from the top of it
	var foot := MAST - Vector3(HUB.x, DECK, HUB.z); var tip := TIP - Vector3(HUB.x, DECK, HUB.z); var top := foot + Vector3.UP * 6.6; var heel := foot + Vector3(0.24, 1.05, 0.02)
	s.another(); s.tube(PackedVector3Array([foot - Vector3.UP * 0.1, foot + Vector3.UP * 3.0, top]), PackedFloat32Array([0.21, 0.19, 0.15]), "bark", 12); s.solid(Vector3(0.42, 6.6, 0.42), foot + Vector3.UP * 3.3)
	for y in [0.18, 1.05, 6.25]: s.tube(PackedVector3Array([foot + Vector3.UP * (y - 0.06), foot + Vector3.UP * (y + 0.06)]), 0.235 - 0.008 * y, "dark", 12)
	s.box(Vector3(0.7, 0.2, 0.7), foot + Vector3.UP * 0.02, "bark"); s.turned(PackedVector2Array([Vector2(0.20, 0), Vector2(0.23, 0.05), Vector2(0.10, 0.14), Vector2(0.13, 0.22), Vector2(0.0, 0.34)]), top, "bronze", 12)
	for e in [-1.0, 1.0]: s.another(); s.beam(heel + Vector3(0, 0, e * 0.15), tip + Vector3(0, 0.06, e * 0.07), 0.17, 0.11, "bark")          # (two timbers, side by side, with the rope between)
	for k in 5: var q := heel.lerp(tip, 0.10 + 0.19 * k); s.box(Vector3(0.12, 0.16, lerpf(0.42, 0.26, k / 4.0)), q, "dark", Basis(Vector3.BACK, atan2(tip.y - heel.y, tip.x - heel.x)))
	s.tube(PackedVector3Array([tip + Vector3(0, -0.02, -0.10), tip + Vector3(0, -0.02, 0.10)]), 0.17, "bronze", 14)
	for q in [[top - Vector3.UP * 0.25, tip + Vector3(-0.25, 0.10, 0)], [top - Vector3.UP * 0.32, heel.lerp(tip, 0.55)], [top - Vector3.UP * 0.25, Vector3(2.9, 0.05, 4.4)], [top - Vector3.UP * 0.25, Vector3(-3.4, 0.05, -5.1)]]: s.another(); s.tube(PackedVector3Array([q[0], q[0].lerp(q[1], 0.5) - Vector3.UP * 0.10, q[1]]), 0.028, "rope", 6)
	for q in [Vector3(2.9, 0, 4.4), Vector3(-3.4, 0, -5.1)]: s.post(q + Vector3(0, -0.05, 0), 0.42, 0.10, "bark", 9); s.solid(Vector3(0.24, 0.45, 0.24), q + Vector3.UP * 0.22)
	s.another(); s.tube(PackedVector3Array([Vector3(0.28, hub + 0.05, -1.62), Vector3(1.5, hub + 0.7, -1.2), foot + Vector3(-0.24, 5.0, 0.0), foot + Vector3(0.0, 5.32, 0.05)]), 0.030, "rope", 6); s.tube(PackedVector3Array([foot + Vector3(0.0, 5.32, 0.05), tip + Vector3(-0.05, 0.15, 0)]), 0.030, "rope", 6)
	s.tube(PackedVector3Array([foot + Vector3(0, 5.2, -0.16), foot + Vector3(0, 5.2, 0.16)]), 0.16, "bronze", 14)
	if p.snow > 0.05: s.cushion(Vector2(1.6, 0.34), heel.lerp(tip, 0.82) + Vector3.UP * 0.10, 0.05, Basis(Vector3.BACK, atan2(tip.y - heel.y, tip.x - heel.x)))
	s.lamp(Vector3(0, 4.4, 1.2))
	for e in [-1.0, 1.0]: s.another(); var at := Vector3(e * 1.75, 5.24, 0.98); s.hang(at.y, 1.0, 0.0); s.tube(PackedVector3Array([at, at - Vector3.UP * 0.22]), 0.016, "rope", 5); s.egg(at - Vector3.UP * 0.46, Vector3(0.23, 0.24, 0.23), "red_lantern", Basis.IDENTITY, 14, 9); for y in [-0.24, -0.68]: s.tube(PackedVector3Array([at + Vector3.UP * (y - 0.02), at + Vector3.UP * (y + 0.02)]), 0.10, "gold", 10)
	s.unhang()


## The wheel: two rims in sixteen pieces, forty boards with a cleat on every other one, eight spokes at the back. (0 is its foot; the hub's INSIDE + 0.17 up.)
static func _wheel(s, r, _look, _p) -> void:
	var c := Vector3(0, INSIDE + 0.17, 0); var n := 40; var half := BROAD * 0.5
	for i in n:
		var a := TAU * (i + 0.5) / n; var out := Vector3(cos(a), sin(a), 0); var b := Basis(Vector3.BACK, a - PI * 0.5); s.another(); s.box(Vector3(TAU * INSIDE / n - 0.018, 0.05, BROAD - 0.02 * r.randf()), c + out * (INSIDE + 0.03), "floor" if i % 3 else "wood", b)
		if i % 2 == 0 and not s.low: s.box(Vector3(0.06, 0.035, BROAD - 0.24), c + out * (INSIDE - 0.008), "bark", b)
	for z in [-half - 0.02, half + 0.02]:
		for i in 16: var a := TAU * i / 16.0; var d := TAU * (i + 1) / 16.0; s.another(); s.beam(c + Vector3(cos(a), sin(a), 0) * (INSIDE + 0.055) + Vector3(0, 0, z), c + Vector3(cos(d), sin(d), 0) * (INSIDE + 0.055) + Vector3(0, 0, z), 0.10, 0.19, "bark"); s.box(Vector3(0.20, 0.22, 0.13), c + Vector3(cos(a), sin(a), 0) * (INSIDE + 0.06) + Vector3(0, 0, z), "dark", Basis(Vector3.BACK, a - PI * 0.5))
	for i in 4:
		var a := TAU * i / 8.0; var o := Vector3(cos(a), sin(a), 0); s.another(); s.beam(c - o * (INSIDE + 0.02) + Vector3(0, 0, -half - 0.05 - 0.02 * i), c + o * (INSIDE + 0.02) + Vector3(0, 0, -half - 0.05 - 0.02 * i), 0.15, 0.08, "wood")
	for i in 8: var a := TAU * (i + 0.5) / 8.0; var d := TAU * (i + 1.5) / 8.0; s.beam(c + Vector3(cos(a), sin(a), 0) * 1.12 + Vector3(0, 0, -half - 0.05), c + Vector3(cos(d), sin(d), 0) * 1.12 + Vector3(0, 0, -half - 0.05), 0.10, 0.07, "bark")
	s.tube(PackedVector3Array([c + Vector3(0, 0, -half - 0.16), c + Vector3(0, 0, -half + 0.10)]), 0.24, "bark", 14); s.egg(c + Vector3(0, 0, -half + 0.11), Vector3(0.13, 0.13, 0.05), "bronze", Basis.IDENTITY, 12, 7)


## What he stands on: boards, a crate, four ropes up to a hook.
static func _platform(s, r, _look, p) -> void:
	var h := PLATE * 0.5
	for k in 7: s.another(); s.box(Vector3(PLATE / 7.0 - 0.014, 0.06, PLATE), Vector3(-h + (k + 0.5) * PLATE / 7.0, 0.11, 0), "floor")
	for z in [-0.62, 0.62]: s.box(Vector3(PLATE, 0.08, 0.14), Vector3(0, 0.04, z), "bark")
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: s.another(); s.box(Vector3(0.10, 0.12, 0.10), Vector3(x * (h - 0.05), 0.16, z * (h - 0.05)), "dark"); s.tube(PackedVector3Array([Vector3(x * (h - 0.05), 0.20, z * (h - 0.05)), Vector3(x * 0.42, 1.55, z * 0.42), Vector3(0, 2.42, 0)]), 0.022, "rope", 6)
	s.tube(PackedVector3Array([Vector3(0, 2.36, 0), Vector3(0, 2.62, 0)]), 0.075, "dark", 9); var hook := PackedVector3Array(); for i in 9: var a := PI * 1.35 * i / 8.0; hook.append(Vector3(sin(a) * 0.10, 2.40 - 0.10 + cos(a) * 0.10, 0))
	s.tube(hook, 0.026, "dark", 7)
	load("res://scripts/buildings/harbour.gd")._box(s, Vector3(-0.52, 0.40, -0.54), Vector3(0.56, 0.52, 0.52), r)
	if p.snow > 0.05: s.cushion(Vector2(0.5, 0.46), Vector3(-0.52, 0.665, -0.54), 0.05)


## A metre of rope and a bit of slack in it, let out or taken in.
static func _rope(s, _r, _look, _p) -> void: s.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 1, 0)]), 0.030, "rope", 7)


func _hang() -> void:
	var from := plate.position + Vector3.UP * 2.60; rope.position = from; rope.scale = Vector3(1.0, maxf(TIP.y - 0.15 - from.y, 0.1), 1.0)


# ------------------------------------------------------------------------------------------- how it goes

func _physics_process(dt: float) -> void:
	if rat == null:
		var main = get_tree().get_first_node_in_group(&"stiffles_graphics_host"); if main and main.get("folk"): _ballast(main.folk)
	time += dt; var push := 0.0; var inside := []; var running := false
	for p in get_tree().get_nodes_in_group("pet"):
		if not p is CharacterBody3D or not p.visible: continue
		var at: Vector3 = p.global_position - HUB
		if absf(at.z) < BROAD * 0.5 and Vector2(at.x, at.y).length() < INSIDE + 0.15 and p.is_on_floor(): inside.append(p); var legs: bool = Vector2(p.velocity.x, p.velocity.z).length() > 0.8; running = running or legs; push += clampf(at.x / INSIDE, -0.8, 0.8) * (1.0 if legs else 0.1)      # (it's running that does it: whoever stands is only luggage)
	push = clampf(push, -1.4, 1.4); var way := signf(turned); var was := spin; var full := absf(turned) >= TURNS - 0.001
	var load_ := WEIGHT * way if absf(turned) > 0.001 else 0.0; var pull := PUSH * push - load_
	if absf(turned) <= 0.001 and absf(PUSH * push) < WEIGHT * 0.9: pull = 0.0; spin = 0.0                        # (standing still in it at the bottom: nothing happens)
	spin += (pull - (DRAG if running else 0.9) * spin) * dt; spin = clampf(spin, -7.0, 7.0)
	if held > 0.0: held -= dt; spin = 0.0
	var next := turned + spin * dt
	if way != 0.0 and signf(next) != way: next = 0.0; _down(absf(was)); spin = 0.0                                # it's all the way down
	if absf(next) >= TURNS: next = signf(next) * TURNS; spin = 0.0; if not full: _up()
	turned = next; tread.constant_angular_velocity = Vector3(0, 0, -(turned - _was) / dt); wheel.rotation.z = -turned; _was = turned
	var y := lerpf(LOW, HIGH, height()); var fast := (y - plate.position.y) / dt; _beneath(y, fast); plate.position.y = lerpf(LOW, HIGH, height()); plate.constant_linear_velocity = Vector3.UP * fast; _hang()
	for p in inside: if spin * turned > 0.0 and absf(push) > 0.1: ran[p] = ran.get(p, 0.0) + dt
	_fling(inside); _talk(fast, running or not inside.is_empty(), dt)
	var tooth := int(floorf(absf(turned) / 0.42))
	if tooth != _click: _click = tooth; if absf(spin) > 0.15: _sound("wood", HUB, -13.0 + minf(absf(spin), 4.0), 0.85 + 0.07 * absf(spin))


## Carried backwards faster than you can stand: out you go, the way you came in.
func _fling(inside: Array) -> void:
	if absf(spin) < FLUNG or spin * turned >= 0.0: return
	for p in inside:
		if p.has_method("knocked") and not (p.rig and p.rig.ragdolling): p.knocked(Vector3(-signf(spin) * 0.5, 0.2, 1.0)); load("res://scripts/anime.gd").emote(p, "dizzy", 1.8)


func _up() -> void:
	held = HOLD; trips += 1; _sound("bell", TIP, -6.0, 1.5); var game: Node = get_node_or_null("/root/Game"); var some := false; var refused := false
	for p in ran:
		if not is_instance_valid(p) or ran[p] < 1.0 or game == null: continue
		var slot: int = game.wallet_owner(p); if slot < 1: continue
		if time - paid.get(slot, -INF) < PAYDAY: refused = true; continue
		paid[slot] = time; game.add_gold(WAGE, slot); some = true; load("res://scripts/anime.gd").emote(p, "sparkle", 1.4)
	ran.clear(); if rat: rat.tell(TOP if some or not refused else AGAIN, true)


func _down(fast: float) -> void:
	ran.clear(); if fast < 1.5: return
	_sound("thud", plate.global_position, -2.0, 0.8); plate.position.y = LOW
	if is_inside_tree(): load("res://scripts/effects/bits.gd").of(self).burst(plate.global_position + Vector3.UP * 0.1, "snow", Color(0.95, 0.97, 1.0), 16, Vector3.UP, Vector3(0.8, 0.05, 0.8), 2.4)
	if rat: rat.squash = -0.45; load("res://scripts/anime.gd").emote(rat, "dizzy", 2.2); rat.tell(LANDED, true, 1.0)


## Somebody under it when it comes down is flattened, and it sits on them till they've moved.
func _beneath(y: float, fast: float) -> void:
	for p in _under.keys():
		if not is_instance_valid(p): _under.erase(p); continue
		var off: Vector3 = p.global_position - plate.global_position
		if maxf(absf(off.x), absf(off.z)) > PLATE * 0.5 + 0.75 or off.y > 0.10: plate.remove_collision_exception_with(p); p.remove_collision_exception_with(plate); _under.erase(p)
	if fast > -0.05: return
	for p in get_tree().get_nodes_in_group("pet"):
		if _under.has(p) or not p is CharacterBody3D: continue
		var off: Vector3 = p.global_position - Vector3(TIP.x, y, TIP.z); var tall: float = p.body_h if "body_h" in p else 1.2
		if maxf(absf(off.x), absf(off.z)) < PLATE * 0.5 + 0.25 and off.y < -0.12 and off.y + tall > 0.0:
			_under[p] = true; plate.add_collision_exception_with(p); p.add_collision_exception_with(plate); _sound("thud", p.global_position, -4.0, 1.3)
			if p.has_method("flattened"): p.flattened(1.8)
			if rat: rat.tell(SQUASHED, true)


func _talk(fast: float, busy: bool, dt: float) -> void:
	if rat == null: return
	rat.moving = fast; _falling = _falling + dt if fast < -0.9 else 0.0
	if height() > 0.03 and height() < 0.12 and fast > 0.1: rat.tell(UP)
	elif busy and height() > 0.25 and height() < 0.95 and absf(fast) < 0.10: rat.tell(PAUSE)
	elif _falling > 0.25 and height() > 0.3: rat.tell(FALL, true)
	elif fast > 0.05: for p in get_tree().get_nodes_in_group("pet"): if p is Node3D and (p.global_position - plate.global_position).length() < 1.3 and p.global_position.y > plate.global_position.y: rat.tell(RIDER)


func _sound(name_: String, at: Vector3, db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx"); if sfx == null: return
	if name_ == "wood": sfx.play_stream(_wood(), at, db, pitch, "SFX", 30.0)
	else: sfx.play_near(name_, at, 40.0, db, pitch)
static var _knock: AudioStream
static func _wood() -> AudioStream:
	if _knock == null: _knock = load("res://scripts/synth.gd").marimba(98.0, 0.22)
	return _knock
