extends Node3D
class_name GoatShrine
## Stiffles' secret shrine: on top of a rock pillar in the hills just west of town, where the goats come to
## worship her. You can see the pillar from town but not how to get up it: round the back, behind the pines,
## an old rope lift goes up and down all on its own. At the top, a gold-roofed shrine over a great statue of
## Stiffles in meditation, candles, honey offerings (take them; she'd want you to), incense and prayer flags,
## and goats kneeling all round, chanting.

const TOP := Vector3(-31.0, 30.0, -32.0)     # the pillar's flat top (x, height, z)
const R := 6.0
const BASE := Vector3(-31.0, 1.0, -19.5)     # the little clearing at the foot, where the lift comes down
const BASE_R := 3.6
const LIFT := Vector3(-31.0, 0.0, -23.0)     # the lift's column (x, -, z)

var lift: Mover
var statue: Node3D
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
	lift.start.call_deferred()
	var wood := Mats.dark_wood()
	for x in [-1.8, 1.8]:                                               # its frame, up the rock
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.25, TOP.y - BASE.y + 4.0, 0.25); pm.material = wood
		post.mesh = pm; post.position = Vector3(LIFT.x + x, (TOP.y + BASE.y) * 0.5 + 1.5, LIFT.z + 1.6)
		add_child(post)
	var beam := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4.0, 0.35, 0.35); bm.material = wood
	beam.mesh = bm; beam.position = Vector3(LIFT.x, TOP.y + 3.5, LIFT.z + 1.6); add_child(beam)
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
	var path := "res://assets/models/props/stiffles_guru.glb"
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate()
		m.scale = Vector3.ONE * 3.2; m.position.y = 0.8
		Anime.toonify(m)
		statue.add_child(m)
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 1.5; cyl.height = 4.0
	cs.shape = cyl; cs.position.y = 2.0; body.add_child(cs); statue.add_child(body)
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
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		Decor.flags(self, statue.position + Vector3(0, 6.6, 0), t + Vector3(cos(a), 0, sin(a)) * (R - 0.4) + Vector3(0, 1.6, 0))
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
