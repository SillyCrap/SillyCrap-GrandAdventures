extends Node3D
## The saddle: puts Lantern Pass (docs/lantern-pass.md) and Wind-Bell Fortress into the game, on their own piece of ground (saddle_land.gd). high_mountain.gd puts this up.
## What's where: lantern_pass.gd (the town), wind_bell.gd (the fort), pass_lights.gd (the lanterns, the ferry, the tea house that went up).

const LAND := preload("res://scripts/world/saddle_land.gd")
const ROCK := "res://assets/models/saddle/"
const PARTS := ["res://scripts/world/lantern_pass.gd", "res://scripts/world/wind_bell.gd", "res://scripts/world/pass_lights.gd", "res://scripts/world/pass_yard.gd"]
var land: Node3D
var made := {}


## [whole]: with the ground. [high]: the mountain it's on, for what's been left behind lower down.
func build(_level, whole := true, high = null) -> Node3D:
	name = "Saddle"
	if whole: land = LAND.put_up(); add_child(land); load("res://scripts/land_cover.gd").beneath(land)
	_crag()
	for path in PARTS: for q in load(path).steps(self, LAND.ground_y, made): q[1].call()
	if high: made["MovedUp"] = load(PARTS[3]).moved(self, Vector3(-73.4, high.land_face_y(-73.4, -406.6), -406.6), 1.35)
	return self


## What the fort stands on (tools/land/sculpt_saddle.py): the same stone as the ground, and part of it.
func _crag() -> void:
	var fine = load("res://scripts/visual/how_fine.gd"); var stone: ShaderMaterial = load("res://scripts/land/skin.gd").material(LAND.HOW, "", false, {"climate": true}); load("res://scripts/land/tread.gd").tell(stone)
	var body := StaticBody3D.new(); body.name = "Ground_crag"; body.add_to_group("land"); add_child(body); made["Crag"] = body; var c := CollisionShape3D.new(); c.shape = load(ROCK + "crag_solid.res"); body.add_child(c)
	for light: bool in ([true] if fine.lite else [false, true]):
		for q in load(ROCK + ("crag_light.res" if light else "crag.res")).get_meta("blocks"):
			var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = stone; body.add_child(m)
			if fine.lite: continue
			if light: m.visibility_range_begin = 110.0
			else: m.visibility_range_end = 110.0


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
