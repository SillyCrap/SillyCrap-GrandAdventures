extends Node3D
## Bee-lantis, as it stands at the top of the keepers' stair (scripts/bee_latis_road.gd puts it up). This file only puts the parts together and sees to who can look:
##   the city, its bridges and the way out of the mountain   scripts/world/bee_city.gd, bee_homes.gd (the rock: tools/land/sculpt_isles.py)
##   the little bees                                          scripts/world/bee_folk.gd
##   the three great bells                                    scripts/props/great_bell.gd
##   the clouds, the sky, the ring of peaks round it          scripts/world/fun_clouds.gd, scripts/bee_latis_cloud_wrap.gd, scripts/world/bee_bowl.gd
## Metres from the cave's mouth, -z into the city. (The old study of it, scenes/grand_bee_latis_overlook.tscn, is only that: a study.)
const FUN_CLOUDS := preload("res://scripts/world/fun_clouds.gd")
const BEE_VIEW := preload("res://scripts/bee_latis_view_access.gd")
const PATH := preload("res://scripts/bee_latis_path.gd")
const PLAZA := PATH.PLAZA
const BALCONIES := PATH.BALCONIES
## [where, its note]: the square, and the two bell courts
const BELLS := [[PLAZA + Vector3(0, 0, -1.95), 1.0], [BALCONIES[0] + Vector3(0, 0, -1.35), 1.25], [BALCONIES[1] + Vector3(0, 0, -1.35), 1.5]]
var bells: Array = []
var glow: DirectionalLight3D
var suns: Array = []             # the light on the cliffs round it
var notes := 0                   # which of the bells have been rung since you came
var tune := 0                    # and which since the clouds last danced: all three, and they do
var clouds: Node3D
var lit := {}                     # who's in here and has our light on them: how long till we look what they've put on since


func _ready() -> void:
	preload("res://scripts/bee_latis_stone_inscription.gd").install(self,Vector3(0,4.55,1.92))
	preload("res://scripts/world/bee_city.gd").build(self)
	for i in 3: _bell(i)
	_cloud_sea()
	# Cull the whole district by distance from each camera independently.
	for node in find_children("*","GeometryInstance3D",true,false):
		if node.visibility_range_end <= 0.0 or node.visibility_range_end > 154.0: node.visibility_range_end = 154.0; node.visibility_range_end_margin = 8.0

	add_to_group(BEE_VIEW.GROUP)
	var wrap := preload("res://scripts/bee_latis_cloud_wrap.gd").new()
	wrap.name = "HoneyCloudWrap"
	wrap.layers = BEE_VIEW.MASK
	add_child(wrap)
	clouds = FUN_CLOUDS.new().build(BEE_VIEW.MASK); add_child(clouds)
	add_child(preload("res://scripts/world/bee_bowl.gd").honey())
	_own_light()
	only_from_inside(self)
	var bowl := preload("res://scripts/world/bee_bowl.gd").inside()
	add_child(bowl)
	suns = bowl.find_children("*","DirectionalLight3D",true,false)


# ------------------------------------------------------------------ the bells

func _bell(i: int) -> void:
	var order: Dictionary = preload("res://scripts/world/bee_city.gd").LOOK.merged({"seed": 40 + i}, true); var bell: Node3D = preload("res://scripts/props/great_bell.gd").new().build(BELLS[i][0], {"name": ["SquareBell","WestBell","EastBell"][i], "note": BELLS[i][1], "order": order})
	add_child(bell); bells.append(bell); bell.rung.connect(_rung.bind(i))
	# Whoever comes up to one for the first time, a bee gives it a push for them.
	var near := Area3D.new(); near.name = "Near"; var shape := CollisionShape3D.new(); var ball := SphereShape3D.new(); ball.radius = 2.3; shape.shape = ball; near.add_child(shape); near.position = Vector3(0, 0.9, 1.1); bell.add_child(near)
	near.body_entered.connect(func(who: Node) -> void: if who.is_in_group("pet") and notes & (1 << i) == 0: bell.tug(bell.global_basis * Vector3(0.35, 0, -1.9), who))


func _rung(hard: float, who: Node, i: int) -> void:
	if not is_instance_valid(who) or not who.is_in_group("pet") or hard < 0.05 or clouds.show_.on >= 0.0: return
	notes |= 1 << i; tune |= 1 << i
	if tune != 7: return
	tune = 0; clouds.perform()
	var tune := create_tween(); var sound: AudioStream = load("res://assets/audio/bees/great_bell.ogg"); var at: Vector3 = bells[i].global_position + Vector3.UP * 2.0      # all three: and they say so
	for pitch: float in [1.0, 1.25, 1.5, 2.0]: tune.tween_interval(0.30); tune.tween_callback(func() -> void: var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, at, -6.0, pitch, "SFX", 90.0, 9.0))


## Honey light from the front left, on the city and nothing else: the sun it has is painted (shaders/bee_sky.gdshaderinc).
func _own_light() -> void:
	glow = DirectionalLight3D.new()
	glow.name = "HoneyLight"
	glow.light_color = Color(1.0,0.83,0.56)
	glow.light_energy = 0.9
	glow.light_specular = 0.25
	glow.shadow_enabled = false
	glow.light_cull_mask = BEE_VIEW.MASK
	glow.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	glow.look_at_from_position(Vector3(-0.66,0.52,0.54),Vector3.ZERO)
	add_child(glow)

## Nobody sees any of it from outside: it's all on the layer only the cameras of whoever came in by the gate have (bee_latis_view_access.gd).
## And while nobody's in, it isn't drawn at all: no shadows on the mountain, no lamplight, no work.
static func only_from_inside(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = BEE_VIEW.MASK
	for child in node.get_children():
		only_from_inside(child)

## The clouds it stands over, and the ones to bounce about on: scripts/world/fun_clouds.gd.
func _cloud_sea() -> void:
	var sea := FUN_CLOUDS.sea()
	sea.name = "CloudSea"
	add_child(sea)


## Our own light falls on whoever's in here as well (and only for as long as they are): without it they stand about in the grey of the mountain outside.
func _light_up(p: Node3D, inside: bool, dt: float) -> void:
	if not inside and not lit.has(p): return
	lit[p] = lit.get(p,0.0)-dt
	if inside and lit[p] > 0.0: return
	lit[p] = 1.0
	for g: GeometryInstance3D in p.find_children("*","GeometryInstance3D",true,false):
		if inside and g.layers & 1: g.layers |= BEE_VIEW.MASK
		elif not inside and g.layers & 1: g.layers &= ~BEE_VIEW.MASK
	if not inside: lit.erase(p)


func _process(dt: float) -> void:
	var who := get_tree().get_nodes_in_group("pet")
	var anybody := who.is_empty()
	for p in who:
		var inside := BEE_VIEW.came_in(self,p)
		anybody = inside or anybody
		_light_up(p,inside,dt)
	for p in lit.keys(): if not is_instance_valid(p): lit.erase(p)
	visible = anybody
	if is_instance_valid(glow):
		var game := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
		var dusk: float = game.day._last_glass if game != null and game.get("day") != null else 0.0
		glow.light_energy = lerpf(0.9,0.12,clampf(dusk,0.0,1.0))
		for l: Light3D in suns: l.light_energy = l.get_meta(&"day")*lerpf(1.0,0.14,clampf(dusk,0.0,1.0))
