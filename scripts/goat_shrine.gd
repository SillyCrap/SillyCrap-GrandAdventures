extends Node3D
class_name GoatShrine
## Stiffles' secret shrine: on top of a rock pillar in the hills just west of town, where the goats come to
## worship her. You can see the pillar from town but not how to get up it: round the back, behind the pines,
## an old rope lift goes up and down all on its own. At the top, a gold-roofed shrine over an offering altar, candles,
## honey offerings (take them; she'd want you to), incense and prayer flags,
## and goats kneeling all round, chanting.

const TOP := Vector3(-31.0, 30.0, -32.0)     # the pillar's flat top (x, height, z)
const R := 6.0
const KNEEL := [Vector2(4.,1.28), Vector2(3.63,2.72), Vector2(2.97,4.08)]
const BASE := Vector3(-31.0, 1.0, -19.5)     # the little clearing at the foot, where the lift comes down
const BASE_R := 3.6
const LIFT := Vector3(-31.0, 0.0, -23.0)     # the lift's column (x, -, z)

var lift: Mover
var statue: Node3D                  # legacy worshipper-facing anchor: now the offering altar
var offerings: Array = []


## The land: the pillar raised, its top flat, its sides sheer; a flat spot at its foot for the lift.
static func shape(x: float, z: float, h: float) -> float:
	var p := Vector2(x, z)
	var d := p.distance_to(Vector2(TOP.x, TOP.z))
	if d < R * 1.25:
		h = lerpf(TOP.y, h, smoothstep(R, R * 1.25, d))
	var db := p.distance_to(Vector2(BASE.x, BASE.z))
	if db < BASE_R * 1.6:
		h = lerpf(BASE.y, h, smoothstep(BASE_R, BASE_R * 1.6, db))
	return h


static func clear(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return p.distance_to(Vector2(TOP.x, TOP.z)) < R + 1.0 or p.distance_to(Vector2(BASE.x, BASE.z)) < BASE_R


func build(level) -> GoatShrine:
	name = "GoatShrine"
	var t := TOP
	# the lift: up and down, all day, on its own
	lift = Mover.new().build(Vector3(LIFT.x, BASE.y - 0.25, LIFT.z), Vector3(3.0, 0.5, 3.0), Vector3(LIFT.x, TOP.y - 0.25, LIFT.z), true, Color(0.5, 0.36, 0.2))
	lift.ride = 9.0; lift.wait = 3.0
	add_child(lift)
	preload("res://scripts/after_build.gd").do(lift.start)
	var wood := Mats.dark_wood()
	for x in [-1.8, 1.8]:                                               # its frame, up the rock
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.25, TOP.y - BASE.y + 4.0, 0.25); pm.material = wood
		post.mesh = pm; post.position = Vector3(LIFT.x + x, (TOP.y + BASE.y) * 0.5 + 1.5, LIFT.z + 1.6)
		add_child(post)
	var beam := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4.0, 0.35, 0.35); bm.material = wood
	beam.mesh = bm; beam.position = Vector3(LIFT.x, TOP.y + 3.5, LIFT.z + 1.6); add_child(beam)
	var stage: Node3D = load("res://scripts/buildings/building_maker.gd").own("goat shrine landing", {"style": "stilt", "seed": 5, "place": "mountainside", "snow": 0.35, "age": 0.7}, _landing, 70.0)
	stage.name = "Landing"; stage.position = Vector3(LIFT.x, TOP.y, LIFT.z - 3.0); add_child(stage)
	var wheel := MeshInstance3D.new(); var wm := CylinderMesh.new(); wm.top_radius = 0.6; wm.bottom_radius = 0.6; wm.height = 0.2
	wm.material = wood; wheel.mesh = wm; wheel.position = beam.position + Vector3(0, -0.5, 0); wheel.rotation.z = PI * 0.5
	add_child(wheel)
	for k in 3:                                                         # pines screening the foot from town
		var at := BASE + Vector3(-4.5 + k * 4.5, 0, 5.5 + (k % 2) * 1.5)
		# This verge slopes well below the lift pad. Use the same grove without its
		# broad molded snow bed, and bury the roots in the real terrain.
		at.y = level.terrain.ground_y(at.x, at.z) - 0.24
		Kit.place(self, "pines", at, k * 1.7, 5.0 + k)
	# the shrine on top
	statue = Node3D.new(); statue.name = "Statue"; statue.position = t + Vector3(0, 0, -1.6)
	add_child(statue)
	var plinth := MeshInstance3D.new(); var pl := CylinderMesh.new(); pl.top_radius = 1.4; pl.bottom_radius = 1.6; pl.height = 0.8
	pl.material = Mats.gold(); plinth.mesh = pl; plinth.position.y = 0.4; statue.add_child(plinth)
	# The sole meditating Stiffles model has moved to Frostbite Monastery.
	# Keep the shrine's historical visible gold pedestal and the exact
	# anchor used by worshippers/checkpoint layout. It is now an offering
	# altar: a shallow dark stone tray with a gilt lip, not a new pickup.
	var tray:=MeshInstance3D.new();tray.name="OfferingAltarTray"
	var dish:=CylinderMesh.new();dish.top_radius=1.04;dish.bottom_radius=.94;dish.height=.16
	dish.material=Mats.stone();tray.mesh=dish;tray.position.y=.88;statue.add_child(tray)
	var rim:=MeshInstance3D.new();rim.name="OfferingAltarRim"
	var edge:=TorusMesh.new();edge.inner_radius=.91;edge.outer_radius=1.048
	edge.material=Mats.gold();rim.mesh=edge;rim.position.y=.96;statue.add_child(rim)
	# Collision is precisely the existing visible frustum plus the shallow
	# tray, no four-metre invisible statue volume over the empty altar.
	var body:=StaticBody3D.new();body.name="OfferingAltarCollision";statue.add_child(body)
	var base_shape:=CollisionShape3D.new();base_shape.shape=pl.create_convex_shape(true,true);base_shape.position.y=plinth.position.y;body.add_child(base_shape)
	var dish_shape:=CollisionShape3D.new();var cap:=CylinderShape3D.new();cap.radius=1.048;cap.height=.23
	dish_shape.shape=cap;dish_shape.position.y=.915;body.add_child(dish_shape)
	for x in [-2.6, 2.6]:                                              # the pavilion over her
		for z in [-2.6, 2.6]:
			var p := MeshInstance3D.new(); var ppm := BoxMesh.new(); ppm.size = Vector3(0.3, 5.2, 0.3); ppm.material = Mats.lacquer()
			p.mesh = ppm; p.position = statue.position + Vector3(x, 2.6, z); add_child(p)
	var roof := Architecture.roof(6.4, 6.4, 1.6, 0.8, 0.6, Mats.roof("gold"))
	roof.position = statue.position + Vector3(0, 5.2, 0); add_child(roof)
	var sign := Label3D.new(); sign.text = "~ OUR LADY OF THE HOOF ~"; sign.font_size = 48; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.85, 0.4); sign.outline_size = 10; sign.position = statue.position + Vector3(0, 4.4, 2.75)
	add_child(sign)
	for k in 9:                                                         # candles
		var a := PI * 0.15 + k * PI * 0.7 / 8.0
		_candle(statue.position + Vector3(cos(a) * 2.0, 0, sin(a) * 2.0))
	for k in 3:                                                         # honey offerings
		var hp := HoneyPot.new().build(statue.position + Vector3(-1.2 + k * 1.2, 0.5, 1.9))
		add_child(hp)
		offerings.append(hp)
	add_child(Smoke.new().build(statue.position + Vector3(1.9, 0.3, 1.4), "incense"))
	add_child(Smoke.new().build(statue.position + Vector3(-1.9, 0.3, 1.4), "incense"))
	# Fly the bunting off the eaves to four anchored poles. The central
	# view from the lift stays clear, including a low shoulder camera.
	var art := preload("res://scripts/dock_harbor_art.gd").new()
	art.name = "PrayerCourt"
	add_child(art)
	var gold := Mats.gold()
	var vermilion := Mats.lacquer()
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var stake := t+Vector3(x*4.08,0,z*3.84)
			var eave := statue.position+Vector3(x*2.61,5.32,z*2.48)
			art.box(stake+Vector3.UP*1.52,Vector3(.13,3.14,.13),vermilion)
			art.round_piece(stake+Vector3.UP*.14,.24,.35,Mats.stone(),.72)
			art.round_piece(stake+Vector3.UP*3.15,.15,.21,gold,.15)
			Decor.flags(self,eave,stake+Vector3.UP*2.99)
			if z>0.:
				var arm := stake+Vector3(-.43*x,2.82,0)
				art.strut(arm,stake+Vector3(.16*x,2.82,0),Vector2(.1,.1),wood)
				add_child(HangingLantern.new().build(arm,.36))
		for seat: Vector2 in KNEEL:
			var mat := statue.position+Vector3(seat.x*x,.015,seat.y)
			art.round_piece(mat,.49,.041,gold)
			art.round_piece(mat+Vector3.UP*.022,.447,.033,vermilion)
	art.flush("PrayerMatsAndFinials")
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.8, 0.4); glow.light_energy = 1.8; glow.omni_range = 10.0
	glow.position = statue.position + Vector3(0, 3.0, 2.0); add_child(glow)
	return self


func _candle(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.07; cm.height = 0.3
	var wax := StandardMaterial3D.new(); wax.albedo_color = Color(0.95, 0.9, 0.8); cm.material = wax
	m.mesh = cm; m.position = at + Vector3(0, 0.15, 0); add_child(m)
	var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.04; fm.height = 0.1
	var fl := StandardMaterial3D.new(); fl.albedo_color = Color(1.0, 0.8, 0.3); fl.emission_enabled = true; fl.emission = Color(1.0, 0.7, 0.2)
	fl.emission_energy_multiplier = 3.0; fl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.material = fl; f.mesh = fm; f.position = at + Vector3(0, 0.34, 0); add_child(f)


## Where you step off the lift: a stout stage on struts, from the court's edge out to the lift. (Its middle is 3 m short of the lift's; -z is the court.)
static func _landing(s, r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary) -> void:
	var back := -2.15; var front := 1.44; var wide := 4.4; var n := 13
	for k in n:                                                          # (planks, none quite like the next)
		s.another(); var z: float = lerpf(back, front, (k + 0.5) / n); var out: float = r.randf_range(-0.05, 0.07)
		s.box(Vector3(wide + out, 0.09, (front - back) / n - 0.025), Vector3(out * 0.4, -0.032 + r.randf_range(0, 0.012), z), "floor", Basis(Vector3.UP, r.randf_range(-0.01, 0.01)))
	s.solid(Vector3(wide, 0.5, front - back), Vector3(0, -0.25, (front + back) * 0.5))
	for x: float in [-1.75, 0.0, 1.75]:
		s.another(); s.beam(Vector3(x, -0.21, back), Vector3(x, -0.21, front + 0.1), 0.2, 0.26, "bark")
		s.another(); s.beam(Vector3(x, -4.6, -1.7), Vector3(x, -0.34, front - 0.35), 0.2, 0.22, "bark")
	s.another(); s.beam(Vector3(-2.15, -0.44, front - 0.42), Vector3(2.15, -0.44, front - 0.42), 0.2, 0.24, "bark")
	for x: float in [-2.08, 2.08]:
		var tops := []
		for z: float in [-1.05, front - 0.12]:
			s.another(); s.post(Vector3(x, -0.5, z), 1.62, 0.075, "bark", 8); s.solid(Vector3(0.18, 1.1, 0.18), Vector3(x, 0.55, z)); tops.append(Vector3(x, 0.98, z))
			s.egg(Vector3(x, 1.15, z), Vector3(0.1, 0.08, 0.1), "gold")
		for low: float in [0.0, 0.42]:                                   # (rope from post to post)
			var line := PackedVector3Array(); for k in 9: var t := k / 8.0; line.append(tops[0].lerp(tops[1], t) - Vector3(0, low + sin(t * PI) * 0.13, 0))
			s.tube(line, 0.03, "rope", 6)
