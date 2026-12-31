extends Node3D
## Wonderland (docs/wonderland.md): what's under the hollow tree. A ravine that was never on any map, hanging together by roots, ropes and chains, with most of it the wrong way up.
## It really is down there: the shaft goes from the tree's hollow (dell_place.gd) straight down into the mountain, and this is where it comes out. Nobody's moved anywhere.
##
## Everything here is in metres from the middle of the hollow (HERE), y as high as it is in the world. +x is the way the tree looks. The rock and the roots are tools/land/sculpt_wonder.py's.
## It has light of its own (LAYER: the sun outside doesn't reach what's on it), and air of its own, a view at a time (air()).

const HERE := Vector3(-100, 0, -641)
const LAYER := 1 << 2
const AT := "res://assets/models/wonderland/"
const FINE := preload("res://scripts/visual/how_fine.gd")
const THINGS := preload("res://scripts/world/wonder_things.gd")
const LIFE := preload("res://scripts/world/wonder_life.gd")
const DREAD := preload("res://scripts/world/wonder_dread.gd")
const DOORS := preload("res://scripts/world/wonder_doors.gd")
## Round the table, the way up it's drawn: where, which way they look, who sits there. (The rabbit's late.)
const SEATS := [[Vector3(-4.35, 0, 0.0), PI / 2, "rabbit"], [Vector3(-1.4, 0, 1.67), PI, "monkey"], [Vector3(1.4, 0, 1.67), PI, "badger"], [Vector3(4.35, 0, 0.0), -PI / 2, "rat"]]
const PLACE := {"rock": 0.7, "green": 0.75, "wet": 0.5, "water": 0.2}

static var _plan := {}
static var _paint: Material
static var _bark: Material
static var _air: Environment


static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = load(AT + "plan.res").get_meta("plan")
	return _plan


## Is that down here? (The shaft counts from where it goes under the ground.)
static func inside(at: Vector3) -> bool:
	var p := at - HERE; return p.y > -4.0 and p.y < 103.0 and (p.y < 82.0 and p.x > -62.0 and p.x < 50.0 and absf(p.z) < 42.0 or Vector2(p.x, p.z).length() < 9.0)


## Has that fallen out of the bottom of it (or the side)? The court's a long way down, and so's the way to it: that isn't falling out.
func lost(at: Vector3) -> bool:
	var p := at - global_position; if not p.is_finite(): return true
	if doors and doors.where(at + Vector3.UP * 0.3) != "": return false
	return p.y > 105.0 or absf(p.x) > 120.0 or absf(p.z) > 145.0 or p.y < 1.5 and (p.y < -14.0 or Vector2(p.x + 4.5, p.z).length() > 4.7)


## Whose lamps light what's there: the ravine's, or one of the rooms'. (Neither shines into the other. Anybody going through a door has to change layers with it.)
func lit_by(at: Vector3) -> int: return load("res://scripts/world/wonder_room.gd").LAYER if doors and doors.where(at + Vector3.UP * 0.3) != "" else LAYER


## What the air's like down here: thick, and the green of something that's been left standing. You can see that there's a wall over there; you can't see what's on it.
const MIST := Color(0.255, 0.315, 0.275); const GLOOM := 0.46
static func air() -> Environment:
	if _air == null:
		var e := Environment.new(); _air = e; e.background_mode = Environment.BG_COLOR; e.background_color = MIST
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.60, 0.70, 0.66); e.ambient_light_energy = GLOOM; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = MIST; e.fog_light_energy = 1.0; e.fog_depth_begin = 7.0; e.fog_depth_end = 92.0; e.fog_depth_curve = 0.95; e.fog_density = 0.95; e.fog_sky_affect = 1.0
	return _air


## When the lanterns go out (wonder_dread.gd): 0 as it is, 1 as dark as it gets.
func dim(much: float) -> void:
	var e := air(); var c := MIST.lerp(Color(0.055, 0.080, 0.075), much); e.background_color = c; e.fog_light_color = c; e.ambient_light_energy = lerpf(GLOOM, 0.17, much); if _shaft: _shaft.set_shader_parameter("much", lerpf(SHINE, 0.02, much))


static func paint() -> Material:
	if _paint == null: _paint = load("res://scripts/land/skin.gd").material(load("res://scripts/buildings/places.gd").of(PLACE), "", false, {"stone": Color(0.86, 0.90, 0.88)}); _paint.set_shader_parameter("snowy", 0.0); _paint.set_shader_parameter("lush", 1.0)
	return _paint


static func bark() -> Material:
	if _bark == null: _bark = load("res://scripts/land/old_trees.gd").bark().duplicate(); _bark.set_shader_parameter("cold_band", Vector2(9000, 9001))          # (it never snows down here)
	return _bark


var dread: Node3D
var doors: Node3D                      # (wonder_doors.gd: who knocks, who answers, and what's behind them)
var _shaft: ShaderMaterial; const SHINE := 0.17


func build(_level = null) -> Node3D:
	name = "Wonderland"; position = HERE
	var body := StaticBody3D.new(); body.name = "Rock"; body.add_to_group("land"); add_child(body)
	for q in ["ravine", "slab", "arch", "stones", "shaft"]: _rock(body, q)
	for q in ["crown", "shaft_roots", "jaw"]: _rock(body, q, bark())
	_things(); LIFE.build(self); _lights(); dread = DREAD.new(); add_child(dread); dread.setup(self); doors = DOORS.new(); add_child(doors); doors.setup(self); _mine(self)
	return self


## What it looks like, block by block (a phone gets the plainer one, all of it: with some of each there'd be cracks where they meet); and what you bump into.
func _rock(body: Node3D, which: String, skin: Material = null) -> void:
	for q in load(AT + which + ("_light" if FINE.lite else "") + ".res").get_meta("blocks"):
		var m := MeshInstance3D.new(); m.name = "Look_" + which; m.mesh = q[0]; m.material_override = skin if skin else paint(); body.add_child(m, true)
	if ResourceLoader.exists(AT + which + "_solid.res"): var c := CollisionShape3D.new(); c.name = "Solid_" + which; c.shape = load(AT + which + "_solid.res"); body.add_child(c, true)


## From [from], that way, till there's rock: [where, which way it faces].
func struck(from: Vector3, way: Vector3) -> Array:
	var hit := _spot("to %.2f %.2f %.2f %s" % [from.x, from.y, from.z, way.snapped(Vector3.ONE * 0.01)], func() -> Vector3:
		var best := from + way * 24.0; var far := INF
		for t in _faces(): var q = (t[0] as TriangleMesh).intersect_ray(from, way); if not q.is_empty() and from.distance_to(q.position) < far: far = from.distance_to(q.position); best = q.position
		return best); return [hit, -way]


var _grids := []
## The same place, but on what's under it: the slab, one of the stones, or the ravine's floor. Looked for once (tools/land/settle_wonder.gd) and written down: there are a lot of triangles down here.
func on(at: Vector3, sunk := 0.04) -> Vector3:
	return _spot("on %.2f %.2f %.2f" % [at.x, at.y, at.z], func() -> Vector3:
		var best := -INF
		for t in _faces():
			if at.x < t[1].position.x or at.x > t[1].end.x or at.z < t[1].position.z or at.z > t[1].end.z: continue
			var hit = (t[0] as TriangleMesh).intersect_segment(Vector3(at.x, at.y + 2.6, at.z), Vector3(at.x, at.y - 7.0, at.z)); if not hit.is_empty(): best = maxf(best, hit.position.y)
		return Vector3(at.x, best, at.z) if best > -INF else at) - Vector3(0, sunk, 0)


## And stuck to the side of something: along [out], from a little way off, back to the rock.
func stuck(at: Vector3, out: Vector3) -> Vector3:
	return _spot("by %.2f %.2f %.2f %s" % [at.x, at.y, at.z, out.snapped(Vector3.ONE * 0.01)], func() -> Vector3:
		for t in _faces():
			var hit = (t[0] as TriangleMesh).intersect_segment(at + out * 5.0, at - out * 5.0); if not hit.is_empty(): return hit.position - out * 0.08
		return at)


static var spots := {}; static var looked := 0
func _spot(key: String, look: Callable) -> Vector3:
	if spots.is_empty() and ResourceLoader.exists(AT + "spots.res"): spots = load(AT + "spots.res").get_meta("spots").duplicate()
	if not spots.has(key): spots[key] = look.call(); looked += 1
	return spots[key]


func _faces() -> Array:
	if _grids.is_empty():
		for q in ["slab", "arch", "stones", "ravine", "jaw"]:
			var m := TriangleMesh.new(); var f: PackedVector3Array = load(AT + q + "_solid.res").get_faces(); m.create_from_faces(f); var b := AABB(f[0], Vector3.ZERO)
			for v in f: b = b.expand(v)
			_grids.append([m, b])
	return _grids


## Everything that's in the picture, and where. (What moves and who's about: wonder_life.gd)
func _things() -> void:
	var T = THINGS; var plan_ := plan(); var bone: Dictionary = T.BONE; var iron: Dictionary = T.IRON
	# tea, for whoever's floor is up there. Their up is our down: the lot's drawn standing, and turned over
	var tea := Node3D.new(); tea.name = "Tea"; tea.position = T.TABLE; tea.rotation = Vector3(PI, PI / 2, 0); tea.scale = Vector3.ONE * T.BIG; add_child(tea); T.own(tea, "hangs", T.hangs.bind(SEATS), Vector3.ZERO, 0.0, 130.0, {"bark": Color("5d4532")})
	T.own(tea, "table", T.table, Vector3.ZERO, 0.0, 120.0, {"wood": Color("5b3d28"), "trim": Color("46301f"), "cloth": Color("5a3f6e")}); T.own(tea, "service", T.service, Vector3.ZERO, 0.0, 70.0, T.TEA)
	for q in SEATS: T.own(tea, "chair", T.chair, q[0], q[1], 110.0, {"wood": Color("5e3f29"), "trim": Color("452e1e"), "banner": Color("6d2f4c")}, "Chair_" + q[2])
	T.own(tea, "coat", T.coat, SEATS[0][0], SEATS[0][1], 90.0, {"cloth": Color("5d2f86"), "gold": Color("d8a83c")})
	# (the cage under the slab's one of the doors: wonder_doors.gd)
	var slab: Array = plan_.isles.slab
	# the red door, up on its ledge, with everything round it that ought to tell you no
	var red: Array = plan_.ledges.red; var at := Vector3(red[0], red[3], red[1] + 2.5); var door := Node3D.new(); door.name = "RedOne"; door.position = at; door.rotation.y = PI; door.scale = Vector3.ONE * 1.6; add_child(door); T.own(door, "door red", T.red_door, Vector3.ZERO, 0.0, 110.0, {"hewn": Color("666a5e")}, "RedDoor"); T.own(door, "wire", T.wire.bind(1.95, 3.6), Vector3(0, 0, 0.35), 0.0, 60.0, iron, "Wire")
	for q in [[Vector3(2.0, 3.0, 0.25), 0.25], [Vector3(-2.0, 2.0, 0.25), -0.3]]: T.own(door, "skull %s" % q[1], func(s, _r, _l, _p): T._deep(s); T.skull(s, Transform3D(Basis(Vector3.BACK, q[1]).scaled(Vector3.ONE * 1.2), Vector3.ZERO)), q[0], 0.0, 90.0, bone, "Skull")
	T.own(self, "ladder door", T.ladder.bind(11.5, 0.9), Vector3(red[0] - 0.4, red[3] + 0.05, red[1] - red[2] - 0.35), 0.0, 90.0, {}, "DoorLadder"); var tag: Node3D = T.own(door, "tag", T.tag, Vector3(1.75, 0.95, 0.62), -0.1, 80.0, {"label": Color("c9a878")}, "TasteMe"); T.says(tag, "TASTE ME", Vector3(0.02, 0, 0.035), 0.0042); tag.rotation.z = -0.35
	# the one with the teeth
	var jaw: Array = plan_.jaw; T.own(self, "teeth", func(s, _r, _l, _p):
		T._deep(s); for q in plan_.teeth: T.tooth(s, Vector3(q[0][0] - jaw[0], q[0][1] - jaw[1], q[0][2] - jaw[2]), Vector3(q[1][0], q[1][1], q[1][2]).normalized(), q[2] * 1.25, q[3] * 1.35)
		, Vector3(jaw[0], jaw[1], jaw[2]), 0.0, 120.0, {"cream": Color("e0c684")}, "Teeth")
	T.own(self, "bones", T.bones, Vector3(jaw[0] + 0.3, jaw[1] - 3.2, jaw[2] - 4.6), PI / 2, 70.0, bone, "Bones"); var drink: Node3D = T.own(self, "tag", T.tag, Vector3(jaw[0] + 2.1, jaw[1] + 0.7, jaw[2] - 2.6), PI / 2 - 0.1, 80.0, {"label": Color("c9a878")}, "DrinkMe"); drink.scale = Vector3.ONE * 1.7; T.says(drink, "DRINK ME", Vector3(0.02, 0, 0.035), 0.0042); drink.rotation.z = 0.12
	# chains
	var arch: Array = plan_.isles.arch
	for q in [[Vector3(arch[0] + 4.6, arch[1] + 0.05, arch[2] - 2.6), Vector3(arch[0] + 16.0, 41.0, 28.0), 3.0], [Vector3(arch[0] - 4.4, arch[1] + 0.05, arch[2] + 2.4), Vector3(arch[0] - 14.0, 42.0, 29.0), 2.0], [Vector3(arch[0] + 1.2, arch[1] + 3.4, arch[2] - 3.2), Vector3(arch[0] + 5.0, arch[1] - 0.1, arch[2] - 3.4), 0.3], [Vector3(arch[0] - 0.6, arch[1] + 3.4, arch[2] + 3.2), Vector3(arch[0] - 3.4, arch[1] - 0.1, arch[2] + 4.2), 0.3],
			[Vector3(slab[0] + 9.0, slab[1] - 1.6, slab[2] + 5.4), Vector3(slab[0] + 20.0, 38.0, 29.0), 4.0], [Vector3(slab[0] + 8.0, slab[1] - 1.8, slab[2] - 6.0), Vector3(slab[0] + 19.0, 37.0, -29.0), 4.0], [Vector3(slab[0] - 10.0, slab[1] - 1.6, slab[2] + 4.0), Vector3(slab[0] - 21.0, 40.0, 29.0), 4.0], [Vector3(slab[0] - 9.0, slab[1] - 1.8, slab[2] - 5.0), Vector3(slab[0] - 20.0, 39.0, -29.0), 4.0]]:
		var a: Vector3 = q[0]; T.own(self, "chain %s" % a, func(s, _r, _l, _p): T._deep(s); T.chain(s, Vector3.ZERO, (q[1] as Vector3) - a, q[2], 0.30), a, 0.0, 110.0, iron, "Chain")
	var watch: Node3D = T.own(self, "watch", T.watch, Vector3(-4.2, 47.6, 7.4), PI / 2 + 0.2, 90.0, {"gold": Color("c99a3c")}, "Watch"); watch.scale = Vector3.ONE * 1.5


## Not much of it: what comes down the hollow, cold and from too far up, and something green from underneath, where no light ought to be coming from.
func _lights() -> void:
	for q in [["WonderDay", Vector3(-60, 62, 0), Color(0.86, 0.95, 0.88), 0.62, not FINE.lite], ["FromBelow", Vector3(52, -120, 0), Color(0.40, 0.70, 0.42), 0.24, false]]:
		var d := DirectionalLight3D.new(); d.name = q[0]; d.rotation_degrees = q[1]; d.light_color = q[2]; d.light_energy = q[3]; d.shadow_enabled = q[4]; d.directional_shadow_max_distance = 70.0; d.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(d)
	var cone := CylinderMesh.new(); cone.top_radius = 5.2; cone.bottom_radius = 11.0; cone.height = 58.0; cone.cap_top = false; cone.cap_bottom = false; cone.radial_segments = 40; cone.rings = 1; _shaft = ShaderMaterial.new(); _shaft.shader = load("res://shaders/wonder_shaft.gdshader"); _shaft.set_shader_parameter("much", SHINE)
	var n := FastNoiseLite.new(); n.seed = 4; n.frequency = 0.012; n.fractal_octaves = 3; var dust := NoiseTexture2D.new(); dust.width = 256; dust.height = 256; dust.seamless = true; dust.generate_mipmaps = true; dust.noise = n; _shaft.set_shader_parameter("dust", dust)
	for k in 2: var m := MeshInstance3D.new(); m.name = "Shaft"; m.mesh = cone; m.material_override = _shaft; m.position = Vector3(-2.0, 60.0, 0); m.scale = Vector3(1, 1, 1) if k == 0 else Vector3(0.55, 1.0, 0.55); m.rotation.y = k * 1.7; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m, true)


## Everything down here's on the light of its own.
static func _mine(root: Node) -> void:
	for v in root.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D: v.light_cull_mask = LAYER
		elif not v.has_meta("both"): v.layers = LAYER
