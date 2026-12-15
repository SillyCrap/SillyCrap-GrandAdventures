extends Node3D
class_name Folk
## Everybody else on the mountain: who they are, where they live and what they say, plus the things that
## happen between them (Alf's guitar stopping everyone nearby, Cheeks' squad, Belton coming to help).

const GUITAR_REACH := 14.0
var main
var all: Array = []                 # every Npc
var by_name := {}
var guitar_player: Npc = null
var pecks := 0
var heard_guitar := 0

## [name, role, model, height, where, extras]
const CAST := [
	{"name": "Carl", "role": "carl", "model": "carl", "height": 1.35, "at": Vector3(4, 0, 2), "voice": "larry", "pitch": 1.25, "speed": 1.6},
	{"name": "Belton", "role": "belton", "model": "belton", "height": 1.55, "at": Vector3(-5, 0, -4), "voice": "stiffles", "pitch": 0.6, "speed": 1.5},
	{"name": "Alf", "role": "alf", "model": "alf", "height": 1.45, "at": Vector3(6, 0, -3), "voice": "larry", "pitch": 0.85, "speed": 1.1},
	{"name": "Casey", "role": "casey", "model": "casey", "height": 1.75, "at": Vector3(-8, 0, 5), "voice": "larry", "pitch": 0.7, "gait": "stagger", "roam": 6.0},
	{"name": "Cheeks", "role": "cheeks", "model": "cheeks", "height": 1.05, "at": Vector3(-2, 0, -6), "voice": "stiffles", "pitch": 1.6, "gait": "waddle", "roam": 6.0, "speed": 1.3},
	{"name": "Gomez", "role": "gomez", "model": "gomez", "height": 1.25, "at": Vector3(-9.0, 0, -10.6), "voice": "larry", "pitch": 0.75},
	{"name": "Walter", "role": "walter", "model": "walter", "height": 0.85, "at": Vector3(8, 0, 9), "voice": "stiffles", "pitch": 1.4, "gait": "waddle", "roam": 4.0, "speed": 0.9},
	{"name": "Granny Ram", "role": "ram", "model": "ram", "height": 1.15, "at": Vector3(4, 0, -9), "voice": "stiffles", "pitch": 0.8, "roam": 4.0, "speed": 0.7},
	{"name": "Rusty", "role": "rat", "model": "rat", "height": 0.95, "at": Vector3(10.5, 0, 6.5), "voice": "larry", "pitch": 1.3, "speed": 1.3},
	{"name": "Pip", "role": "ratkid", "model": "ratkid", "height": 0.55, "at": Vector3(-4, 0, 9), "voice": "stiffles", "pitch": 2.0, "gait": "hop"},
	{"name": "Squeak", "role": "ratkid", "model": "ratkid", "height": 0.52, "at": Vector3(-5.6, 0, 9), "voice": "stiffles", "pitch": 2.2},
	{"name": "Nib", "role": "ratkid", "model": "ratkid", "height": 0.5, "at": Vector3(-2.4, 0, 9), "voice": "stiffles", "pitch": 2.1},
	{"name": "The Bear", "role": "bear", "model": "bear", "height": 3.0, "at": Vector3(4.5, 13.0, -182.0), "voice": "larry", "pitch": 0.45, "state": "sleep", "turn": 0.0},
	{"name": "Queen Bee", "role": "queenbee", "model": "queenbee", "height": 0.38, "at": Vector3(-2.0, 13.0, -176.0), "voice": "stiffles", "pitch": 2.4, "gait": "hover", "roam": 1.5, "speed": 0.8},
]

const LINES := {
	"carl": ["*flips hair*", "Is it hot up here or is it just me?", "I moisturise. Daily."],
	"belton": ["Anybody bothering you, you tell Belton.", "Hrmph.", "I punch things. For good."],
	"alf": ["*whistles*", "Duuude. The snow is, like, breathing.", "Found some good... herbs. On the farm.", "Everything's connected, man."],
	"casey": ["Anybody got a drink? *hic*", "I'm not drunk, the mountain's wobbly.", "Booooze. Where's the booze.", "Whose hooves are these?"],
	"cheeks": ["This is MY plaza.", "Nobody walks here without paying the Cheeks tax.", "Chicks! Formation!"],
	"chick": ["Peep!", "PEEP PEEP!", "Yes boss!"],
	"gomez": ["Spare a nugget, pal?", "This barrel's got the best fire in town.", "I used to be a sled dog. Don't ask.", "*warms paws*"],
	"walter": ["I can fly, you know. I just don't want to.", "*waddle waddle*", "Penguins are birds. Look it up."],
	"ram": ["Listen... the chimes.", "When I was a lamb, the snow was deeper.", "Slow down, dearie. The mountain isn't going anywhere."],
	"rat": ["Crates don't carry themselves.", "Break's in five. Five hours.", "*grunts*", "Union says I get a cheese break."],
	"ratkid": ["Cinderella, dressed in yella!", "You stepped on it!", "My turn, my turn!", "One... two... three... FOUR!", "Ha, you're out!"],
	"bear": ["Zzzz...", "*snoooore*", "Mmmf... honey..."],
	"queenbee": ["My honey... my poor honey.", "That bear took everything!", "Will someone PLEASE help?", "*sniff*"],
}
const CARL_FLIRT := ["Hey {who}, nice horns. I mean hooves. I mean... hi.", "{who}! Fancy seeing you here. Again. *wink*",
	"Did it get warmer, or did {who} just walk in?", "Oh {who}, you've got snow on your... no, leave it, it's cute.",
	"*sighs dreamily at {who}*", "{who}, wanna split a honey pot? Two straws?"]
const CARL_SHUN := ["Not now. I'm busy being fabulous.", "Talk to the tail.", "Ew. Shoo.", "*turns away*", "Did someone say something? No."]
const BELTON_PUNCH := ["Back off, nugget!", "Leave 'em ALONE.", "Belton SMASH. Politely.", "Pick on someone your size."]
const ALF_PLAY := ["Hang on... I feel a song.", "This one's called 'Snow'.", "*flips the guitar upside down*", "Lemme play you something, man."]
const ALF_AFTER := ["...thank you. Thank you.", "Whoa. Where am I?", "I've been playing it backwards this whole time?"]
const CHEEKS_ORDER := ["CHICKS! Get {who}!", "Peck 'em, babies!", "Look who's on MY turf. {who}! Get 'em!", "Formation! TARGET: {who}!"]
const CHEEKS_RECALL := ["Alright, fall back!", "Good work, chicks.", "That'll teach 'em."]
const CHICK_FLUNG := ["PEEEEP!", "Wheeee-ow!", "Boss, help!"]
const RAM_CHIME := ["Oh, listen to that.", "Ting... ting...", "The wind's singing today."]
const PECKED := ["Ow! Quit it!", "Get off me, you little nuggets!", "OW. My ankles!", "Belton! BELTON!", "Not the face!"]


static func pick(arr: Array) -> String:
	return arr[randi() % arr.size()]


static func line(role: String) -> String:
	var arr: Array = LINES.get(role, ["..."])
	return pick(arr)


func setup(main_) -> Folk:
	main = main_
	name = "Folk"
	return self


func _ready() -> void:
	for def in CAST:
		_add(def)
	# Cheeks' squad: four chicks that follow him in a little V
	for k in 4:
		var c := _add({"name": "Chick %d" % (k + 1), "role": "chick", "model": "chick", "height": 0.42,
			"at": by_name["Cheeks"].home + Vector3(k - 1.5, 0, 1.5), "voice": "stiffles", "pitch": 2.4,
			"gait": "waddle", "speed": 1.6})
		c.leader = by_name["Cheeks"]
		c.extra["slot"] = k * TAU / 4.0
		c.extra["row"] = 0.5 * (k / 2)
		c.extra["side"] = (k % 2 - 0.5) * 1.0
	# Rusty's round: crates from the woodpile to the cart
	var rusty: Npc = by_name["Rusty"]
	rusty.extra["spots"] = [Vector3(10.5, 0, 7.5), Vector3(10.5, 0, -1.0)]
	_crates(Vector3(11.3, 0, 7.8))
	_crates(Vector3(11.3, 0, -1.4))
	# a second rat, working the other side of the plaza
	var mo := _add({"name": "Mo", "role": "rat", "model": "rat", "height": 0.9, "at": Vector3(-10.5, 0, -2), "voice": "larry", "pitch": 1.4})
	mo.extra["spots"] = [Vector3(-10.5, 0, -3.0), Vector3(-10.5, 0, 6.0)]
	_crates(Vector3(-11.4, 0, -3.4))
	# the rat kids: two turning the rope, one jumping
	var rope := JumpRope.new().build(by_name["Squeak"].home + Vector3(0, 0.32, 0), by_name["Nib"].home + Vector3(0, 0.32, 0))
	add_child(rope)
	by_name["Pip"].extra["job"] = "jump"; by_name["Pip"].extra["rope"] = rope
	by_name["Squeak"].extra["job"] = "turn"; by_name["Squeak"].extra["face"] = PI * 0.5
	by_name["Nib"].extra["job"] = "turn"; by_name["Nib"].extra["face"] = -PI * 0.5
	# Gomez's barrel fire
	_barrel_fire(by_name["Gomez"].home + Vector3(0.9, 0, 0.5))
	# the bear's cave mouth (closed until the map is found) and the bee queen's hive
	_cave(by_name["The Bear"].home + Vector3(0, 0, -2.5))


func _add(def: Dictionary) -> Npc:
	var n := Npc.new().setup(def, self)
	add_child(n)
	all.append(n)
	by_name[def.name] = n
	return n


func pets() -> Array:
	if main == null:
		return []
	return main.all_pets().filter(func(p): return is_instance_valid(p) and not p.fainted and p.visible)


## A heavy foot comes down: a thud you can feel (the controllers of anyone near give a little buzz).
var steps := 0
func footstep(n: Npc) -> void:
	steps += 1
	var weight := clampf((n.height - 1.1) / 1.9, 0.1, 1.0)             # Carl a tap .. the bear a WHUMP
	Sfx.play("thud", n.global_position, -16.0 + weight * 12.0, 1.25 - weight * 0.5, weight * 0.35)
	if main and main.has_method("feel"):
		main.feel(n.global_position, weight)


## A chick bothering somebody near [at] (for Belton to deal with).
func chick_bothering(at: Vector3, radius: float) -> Npc:
	for n in all:
		if n.role == "chick" and n.state == "harass" and n.global_position.distance_to(at) < radius:
			return n
	return null


func pecked(who: Node3D) -> void:
	pecks += 1
	if main and main.banter and who.get("speech") and randf() < 0.35:
		main.banter.say(who, pick(PECKED))


## Alf's playing: everyone in earshot stops what they're doing to listen (the chicks forget all about you).
func guitar_started(alf: Npc) -> void:
	guitar_player = alf
	heard_guitar += 1
	for n in all:
		if n != alf and n.global_position.distance_to(alf.global_position) < GUITAR_REACH:
			n.listening_to = alf
			if n.role == "cheeks":
				n.victim = null
	if main and main.has_method("folk_note"):
		main.folk_note("Alf's playing... everybody stops to listen.")


func guitar_stopped(alf: Npc) -> void:
	if guitar_player == alf:
		guitar_player = null
	for n in all:
		if n.listening_to == alf:
			n.listening_to = null


## While Alf plays, is [at] somewhere the music reaches? (For sneaking past.)
func music_at(at: Vector3) -> bool:
	return guitar_player != null and guitar_player.global_position.distance_to(at) < GUITAR_REACH


## A player has become (or stopped being) Carl, Belton or Alf: their wandering self steps aside.
func set_played(char_name: String, on: bool) -> void:
	if by_name.has(char_name):
		by_name[char_name].set_played(on)


func _crates(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	for k in 3:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.4, 0.45); bm.material = Mats.wood()
		m.mesh = bm; m.position = Vector3((k % 2) * 0.1 - 0.05, 0.2 + 0.4 * k, 0); m.rotation.y = k * 0.4
		b.add_child(m)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.6, 1.2, 0.6)
	cs.shape = sh; cs.position.y = 0.6
	b.add_child(cs)
	add_child(b)


func _barrel_fire(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.32; cm.bottom_radius = 0.3; cm.height = 0.85
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.3, 0.2, 0.15); mat.metallic = 0.6; mat.roughness = 0.6
	cm.material = mat; m.mesh = cm; m.position.y = 0.42
	b.add_child(m)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.34; sh.height = 0.9
	cs.shape = sh; cs.position.y = 0.45
	b.add_child(cs)
	b.add_child(Smoke.new().build(Vector3(0, 0.85, 0), "embers"))
	var f := CPUParticles3D.new()
	f.amount = 24; f.lifetime = 0.6; f.direction = Vector3.UP; f.spread = 12
	f.initial_velocity_min = 0.8; f.initial_velocity_max = 1.6; f.gravity = Vector3(0, 1, 0)
	f.scale_amount_min = 0.15; f.scale_amount_max = 0.3
	var q := QuadMesh.new(); q.size = Vector2(0.4, 0.4)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1.0, 0.55, 0.15); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = fm; f.mesh = q; f.position.y = 0.85
	b.add_child(f)
	var lt := OmniLight3D.new(); lt.light_color = Color(1, 0.55, 0.25); lt.light_energy = 1.4; lt.omni_range = 5.0
	lt.position.y = 1.3
	b.add_child(lt)
	add_child(b)
	Sfx.loop_at("fire_loop", b, -14.0)


func _cave(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var rock := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 4.0; sm.height = 6.0
	sm.material = Mats.stone(); rock.mesh = sm; rock.position = Vector3(0, 1.5, -2.5)
	b.add_child(rock)
	var mouth := MeshInstance3D.new(); var mm := SphereMesh.new(); mm.radius = 1.6; mm.height = 3.4
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.03, 0.02, 0.03); mm.material = dark
	mouth.mesh = mm; mouth.position = Vector3(0, 1.0, 1.1); mouth.scale = Vector3(1, 1, 0.3)
	b.add_child(mouth)
	var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 3.6
	cs.shape = sh; cs.position = Vector3(0, 1.0, -2.6)
	b.add_child(cs)
	add_child(b)


static var _heart: Texture2D

static func heart_texture() -> Texture2D:
	if _heart == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := (x - n * 0.5) / (n * 0.42); var v := -(y - n * 0.45) / (n * 0.42)
				var f := pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v
				img.set_pixel(x, y, Color(1.0, 0.35, 0.55, 1.0) if f <= 0.0 else Color(0, 0, 0, 0))
		_heart = ImageTexture.create_from_image(img)
	return _heart
