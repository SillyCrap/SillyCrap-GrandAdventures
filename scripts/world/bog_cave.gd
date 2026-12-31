extends Node3D
## The bee cave's mouth, at the head of the honey bog (docs/refs/honey_bog.jpg): a broken grey cliff with grass and pines on it, an arch you could
## get a dolphin's head in, and the whole inside of that grown over with comb. Honey comes out of the west wall and runs into the lake.
## The passage down to the Queen starts at the back of it (bee_cave_passage.gd). The rock and the comb are sculpted: tools/land/sculpt_cave.py.

const LIQUID := preload("res://scripts/liquid/liquid.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const HONEY := -32.35
const AT := "res://assets/models/bog/"
const PLACE := {"green": 1.0, "wet": 0.5}

const EYES:=preload("res://scripts/world/sky_point_interest.gd")
const LEAD:=115.
const FORCE:=100.
var _picture_pending:=false
var glow: OmniLight3D                 # in the mouth: it swells when the cave's about to sneeze

static func build(cold_picture:=false) -> Node3D:
	var me = new(); me.name = "HoneyCaveMouth"; me._picture_pending=cold_picture
	if cold_picture:me._solid();me._light()
	else:me._make()
	return me

func _ready()->void:set_process(_picture_pending)
func picture_pending()->bool:return _picture_pending
static func _near(at:Vector3,reach:float)->bool:
	return not at.is_finite() or Vector2(at.x,at.z).distance_to(Vector2(BeeCavePassage.MOUTH.x,BeeCavePassage.MOUTH.z))<=reach
func ensure_picture_arrival(at:Vector3)->void:
	if _picture_pending and _near(at,FORCE):_publish_picture()
func _process(_dt:float)->void:
	if not _picture_pending:set_process(false);return
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	if not FINE.lite or not FINE.plain_materials() or FINE.handheld!=1 or(is_instance_valid(host.net) and host.net.mode!=0):_publish_picture();return
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and _near(pet.global_position,LEAD):_publish_picture();return
	for cam in EYES.cameras(host):
		if _near(cam.global_position,LEAD):_publish_picture();return
func _publish_picture()->void:
	if not _picture_pending:return
	# Original render-only native payload builds detached. Its real native
	# Rock body and original sneeze-light have remained in the live world.
	var temp:Node3D=get_script().new()
	temp._rock_picture();temp._surface()
	var growth_start:int=temp.get_child_count();temp._grow()
	var nodes:=temp.get_children()
	for i in nodes.size():
		var n:Node=nodes[i];temp.remove_child(n);add_child(n)
		if i<2:move_child(n,i)
		elif i<growth_start:move_child(n,i+1)
	temp.free();_picture_pending=false;set_process(false)
	if not "--no-budget" in OS.get_cmdline_user_args():
		var host=get_tree().root.get_node_or_null("Main")
		var handheld:=bool(host._mobile_mode()) if is_instance_valid(host) and host.has_method("_mobile_mode") else FINE.lite
		load("res://scripts/world_budget.gd").tidy(self,handheld)


func _make() -> void:
	_rock_picture();_solid();_surface();_light();_grow()

func _rock_picture()->void:
	var skin: Material = load("res://scripts/land/skin.gd").material(PLACE, "", false, {})
	var near := _mesh("cave_rock", skin); var far := _mesh("cave_rock_far", skin); var room := FINE.swap(70.0, 26.0); near.visibility_range_end = room; far.visibility_range_begin = room; FINE.align_lod_bounds([near, far])

func _solid()->void:
	var body := StaticBody3D.new(); body.name = "Rock"; body.add_to_group("land"); var shape := CollisionShape3D.new(); shape.shape = load(AT + "cave_solid.res"); body.add_child(shape); add_child(body)

func _surface()->void:
	var wax := ShaderMaterial.new(); wax.shader = load("res://shaders/honeycomb.gdshader"); wax.set_shader_parameter("glow", 1.5); var comb := _mesh("cave_comb", wax); comb.visibility_range_end = 170.0
	_honey()


func _mesh(name_: String, paint: Material) -> MeshInstance3D: var m := MeshInstance3D.new(); m.name = name_.to_pascal_case(); m.mesh = load(AT + name_ + ".res"); m.material_override = paint; add_child(m); return m


## Honey: down the comb on the west side into the lake, a little on the other; and off the edge of it in icicles.
func _honey() -> void:
	var more: Resource = load(AT + "cave_spots.res"); var r := RandomNumberGenerator.new(); r.seed = 5; var n := 1; var tips := []
	var down := _mesh("cave_honey", LIQUID.running(2.6)); down.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; down.visibility_range_end = 120.0; LIQUID.feet(down, [Vector3(-190.2, HONEY, -128.6), Vector3(-189.4, HONEY, -130.4), Vector3(-188.6, HONEY, -132.2), Vector3(-187.8, HONEY, -133.6)])
	for at in more.get_meta("hung"):
		n += 1; var long := r.randf_range(0.7, 2.4); add_child(LIQUID.hang(at, long, r.randf_range(0.10, 0.2) * (0.7 + 0.3 * long), n)); if n % 2 == 0: tips.append(at + Vector3.DOWN * long)
		if n % 3 != 0: add_child(LIQUID.hang(at + Vector3(r.randf_range(0.25, 0.5), 0.1, r.randf_range(-0.3, 0.0)), long * r.randf_range(0.3, 0.7), 0.11, n + 40))
	add_child(LIQUID.drips(tips.filter(func(t): return t.x < -183.0), HONEY)); 
	for q in [[Vector3(-186.35, -23.8, -129.65), 0.15, 2.6], [Vector3(-188.1, -24.6, -131.6), 0.07, 1.2]]: add_child(LIQUID.pour(q[0], HONEY, q[1])); add_child(LIQUID.hang(q[0] + Vector3.UP * 0.9, q[2], q[1] * 2.3, int(q[1] * 100.0)))


func _light() -> void:
	for q in [[Vector3(-182.6, -26.0, -131.4), 2.8, 13.0], [Vector3(-186.6, -30.4, -130.0), 1.3, 7.0]]:
		var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.62, 0.20); o.light_energy = q[1]; o.omni_range = q[2]; o.omni_attenuation = 1.2; o.position = q[0]; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 70.0; o.distance_fade_length = 25.0; add_child(o); if glow == null: glow = o


## Grass, ferns, bushes and pines on every bit of it that's flat enough.
func _grow() -> void:
	var P = load("res://scripts/land/plants.gd"); var spots: PackedVector3Array = load(AT + "cave_spots.res").get_meta("spots"); var r := RandomNumberGenerator.new(); r.seed = 12; var paint: Material = P.paint(); var taken := []; var lots := {}
	var pick := func(kind: String, make: Callable, many: int, apart: float, sizes: Vector2, sink: float, reach: float, front: float) -> void:
		var got := []
		for s in spots:
			if got.size() >= many: break
			if s.z < front or taken.any(func(t): return Vector2(t[0].x - s.x, t[0].z - s.z).length() < maxf(apart, t[1])): continue
			taken.append([s, apart]); got.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(sizes.x, sizes.y)), s + Vector3.DOWN * sink))
		for v in 3: lots[kind + str(v)] = [make.call(v + 1), got.filter(func(t): return got.find(t) % 3 == v), reach]
	pick.call("pine", func(s): return P.tall_pine(s), 9, 3.4, Vector2(0.75, 1.25), 0.3, 220.0, -166.0); pick.call("leaner", func(s): return P.leaner(s), 4, 3.0, Vector2(0.7, 1.0), 0.3, 160.0, -141.0)
	pick.call("bush", func(s): return P.bush(s), 22, 1.4, Vector2(0.7, 1.4), 0.1, 90.0, -160.0); pick.call("fern", func(s): return P.fern(s), 60, 0.8, Vector2(0.8, 1.5), 0.05, 45.0, -152.0); pick.call("tuft", func(s): return P.tuft(s), 420, 0.0, Vector2(0.9, 1.8), 0.05, 40.0, -158.0)
	for k in lots:
		var q: Array = lots[k]; if q[1].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q[0]; mm.instance_count = q[1].size(); for i in q[1].size(): mm.set_instance_transform(i, q[1][i])
		var m := MultiMeshInstance3D.new(); m.name = "Grown_" + k; m.multimesh = mm; m.material_override = paint; m.visibility_range_end = q[2]; if q[2] < 60.0: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; 
		add_child(m)
