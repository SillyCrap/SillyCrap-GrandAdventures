extends Node3D
## Lantern Town (docs/WORLD_ROUTE.md, stop 4; docs/lantern-town.md): puts it all into the game, and answers for it.
## What's where: lantern_land.gd (the ground, the river, the falls and the mill stream), lantern_town.gd (the houses, the streets and the bridges),
## lantern_tavern.gd (Casey's corner), lantern_yard.gd (the market, the pagoda's court, the lookout and everything that stands about).
##
## The land's set into the old one: terrain.gd leaves a hole where lantern_land.covers() says.

const LAND := preload("res://scripts/world/lantern_land.gd")
const TOWN := preload("res://scripts/world/lantern_town.gd")
const YARD := preload("res://scripts/world/lantern_yard.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const POND := preload("res://scripts/lantern_frozen_pond.gd")
## Things to smash: what, where.
const POTS := [["pot", Vector2(-7.0, 12.4)], ["vase", Vector2(-3.3, -11.3)], ["vase", Vector2(10.4, 11.6)], ["pot", Vector2(-10.6, 11.8)], ["pot", Vector2(12.0, 1.0)], ["pot", Vector2(-9.4, -7.8)], ["pot", Vector2(8.8, 30.8)], ["pot", Vector2(8.6, 36.2)],
	["pot", Vector2(9.0, 45.6)], ["pot", Vector2(-6.2, 40.4)], ["pot", Vector2(-13.6, 33.0)], ["vase", Vector2(-13.4, 37.2)], ["pot", Vector2(-12.9, 41.6)], ["pot", Vector2(-24.4, 33.6)], ["pot", Vector2(-6.2, 54.4)], ["pot", Vector2(22.0, 9.6)], ["vase", Vector2(9.2, 46.4)], ["vase", Vector2(-7.0, 57.6)]]

var land: Node3D
var made := {}                       # what lantern_town.gd and the others built, by name
# The old (-5.4,49.6) position was inside the soup stall. Keep the
# same prop and its three children on the adjacent tested snowy verge.
const SNOWMAN_AT := Vector2(-2.9,52.7)
var snowman: Snowman
var sky: SkyLanterns
var flock: Flock
var pots: Array = []
var statues: Array = []


func build(level,stream_options:Dictionary={}) -> Node3D:
	name = "LanternTown"
	land = LAND.land().build(); land.name = "LanternLand"; add_child(land)
	made = TOWN.build(self, LAND.ground_y,stream_options)
	var pond := POND.build(on(Vector2(-31.4, 58.6), 0.0), Vector2(4.1, 3.3)); pond.rotation.y = 0.3; add_child(pond)
	snowman = Snowman.new().build(on(SNOWMAN_AT)); add_child(snowman)
	for p in POTS: var s := Smashable.new().build(on(p[1]), p[0], 1.0 + 0.2 * sin(p[1].x * 3.1)); add_child(s); pots.append(s)
	_statue("gomez", Vector2(-11.3, -1.5), 262.0, 1.6); _statue("gomez", Vector2(-10.9, 4.1), 282.0, 1.6); _statue("belton", Vector2(2.7, -4.3), 20.0, 2.2, "OUR HERO")
	sky = SkyLanterns.new().build(Vector3(0, 0, 2)).with_near_spill(); add_child(sky)
	if not preload("res://scripts/visual/how_fine.gd").lite:                    # (snow smoking off the big roofs when it gusts)
		for n in houses(): var big: Vector3 = n.get_meta("size", Vector3.ZERO); if big.y > 6.5 and big.x > 5.0: n.add_child(WindFx.ridge(Vector3(-big.x * 0.28, big.y, 0), Vector3(big.x * 0.28, big.y, 0)))
	var hit := []                                                               # (what a stray bird might fly into)
	for n in houses(): var top: float = (n.get_meta("size", Vector3(6, 6, 5)) as Vector3).y; for w in [Vector3(-1.6, 2.4, 2.8), Vector3(1.4, 3.4, 2.8), Vector3(0, top * 0.8, 1.0)]: hit.append(n.transform * w)
	var ground_query:Callable=level.terrain.ground_y if level and is_instance_valid(level.terrain) else LAND.ground_y
	var roof_floor:=Flock.safe_floor(ground_query,made.values())
	flock = Flock.new().build(Vector3(0, 0, 0), hit,roof_floor); add_child(flock)
	return self


## The houses round the town, and the pagoda.
func houses() -> Array:
	var out := []; for h in TOWN.HOUSES + [TOWN.PAGODA]: if made.has(h[0]): out.append(made[h[0]])
	return out


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)


## One of the townsfolk in stone, on a plinth.
func _statue(who: String, at: Vector2, turn: float, tall: float, plaque := "") -> void:
	var b := MAKER.own("statue plinth %s" % (plaque != ""), {"style": "temple", "seed": 3, "place": TOWN.CLEARED}, _plinth.bind(plaque != ""), 70.0); b.name = "Statue_" + who; b.position = on(at, 0.0); b.rotation.y = deg_to_rad(turn); add_child(b); statues.append(b)
	var m := (load("res://assets/models/folk/%s.glb" % who) as PackedScene).instantiate() as Node3D; m.scale = Vector3.ONE * tall; m.position.y = 0.74; b.add_child(m)
	var stone := _statue_material()
	for mi in m.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = stone
	for ap in m.find_children("*", "AnimationPlayer", true, false): ap.stop()
	if plaque != "": var l := Label3D.new(); l.text = plaque; l.font_size = 48; l.pixel_size = 0.0032; l.outline_size = 0; l.modulate = Color("2a2320"); l.position = Vector3(0, 0.40, 0.665); l.visibility_range_end = 22.0; b.add_child(l)
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.36 * tall * 0.5 + 0.1; sh.height = tall; cs.shape = sh; cs.position.y = 0.74 + tall * 0.5; body.add_child(cs); b.add_child(body)


## The two Gomez and the Hero Belton are sculpted stone, not live actors.
## Use the current natural stone atlas, not the older striped rock tile.
## One private material across all three, projected in actual world metres.
static var _carved_statue_stone: StandardMaterial3D
static func _statue_material() -> StandardMaterial3D:
	if _carved_statue_stone==null:
		var stone:=StandardMaterial3D.new()
		stone.albedo_texture=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
		stone.albedo_color=Color("#e3e4e9")
		stone.roughness=.94
		stone.metallic_specular=.24
		stone.normal_enabled=true
		stone.normal_texture=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
		stone.normal_scale=.56
		stone.uv1_triplanar=true
		stone.uv1_world_triplanar=true
		stone.uv1_scale=Vector3.ONE*2.3
		stone.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_carved_statue_stone=stone
	return _carved_statue_stone


static func _plinth(s, _r: RandomNumberGenerator, _look, _p, plaque: bool) -> void:
	s.stand(Vector3(1.50, 0.34, 1.50), Vector3(0, -0.20, 0), "quoin"); s.another(); s.stand(Vector3(1.24, 0.46, 1.24), Vector3(0, 0.14, 0), "quoin"); s.another(); s.stand(Vector3(1.40, 0.14, 1.40), Vector3(0, 0.60, 0), "quoin"); s.solid(Vector3(1.42, 0.94, 1.42), Vector3(0, 0.27, 0))
	if plaque: s.box(Vector3(0.92, 0.26, 0.05), Vector3(0, 0.40, 0.635), "bronze")
