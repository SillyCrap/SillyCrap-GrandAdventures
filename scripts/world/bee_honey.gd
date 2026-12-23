extends Node3D
## What the honey in Bee-lantis does to whoever's in it (what it looks like: bee_city.gd _honey). The basins are pools like any other (Liquid.pool).
##   The two streams across the square are sticky too, and they take you along, slowly, as far as the next little bridge.
##   The falls from basin to basin come down on whoever stands under them, and part round their shoulders.
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const PULL := 0.75                       # how fast a stream goes, m/s
const MOST := 3                          # how many one fall has room for (shaders/honey_fall.gdshader)
var level := 0.0; var way: Array[Vector2] = []; var wide := 0.85
var falls: Array = []                    # [its paint, its foot's middle, how high it comes from, half its width]
var _under := {}                         # who's been under one: how long yet till they've more of it on them


func build(p: Dictionary, falls_: Array) -> Node3D:
	name = "HoneyWays"; level = p.levels[0] - 0.13; wide = p.channel_wide; falls = falls_
	for q in p.channel: way.append(Vector2(q[0], q[1]))
	LIQUID.sea(self, top); return self


func _ready() -> void:
	var to := global_basis * Vector3(0, 0, 1); for f in falls: f[0].set_shader_parameter(&"front", Vector2(to.x, to.z).normalized())


## Which way it's going there, in our own metres, if [at] is over one of the two streams; nothing if it isn't.
func along(at: Vector3) -> Vector2:
	if at.y < level - 0.75 or at.y > level + 0.3 or at.z > -41.7: return Vector2.ZERO
	var q := Vector2(absf(at.x), at.z)
	for i in way.size() - 1:
		var a := way[i]; var b := way[i + 1]; var on := Geometry2D.get_closest_point_to_segment(q, a, b)
		if on.distance_to(q) < wide: var go := (b - a).normalized(); return Vector2(go.x * signf(at.x), go.y)
	return Vector2.ZERO


func top(at: Vector3) -> Array: return ["honey", to_global(Vector3(0, level, 0)).y] if along(to_local(at)) != Vector2.ZERO else []


func _physics_process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var them := get_tree().get_nodes_in_group("pet")
	for p in them:
		if not p is CharacterBody3D or p.frozen or p.get("puppet") == true: continue
		var go := along(to_local(p.global_position)); if go != Vector2.ZERO and p.is_on_floor(): p.move_and_collide(global_basis * Vector3(go.x, 0, go.y) * PULL * dt)
	for f in falls:
		var on: Array[Vector4] = []; var foot: Vector3 = f[1]
		for p in them:
			var at := to_local(p.global_position); if absf(at.x - foot.x) > f[3] + 0.6 or absf(at.z - foot.z) > 1.3 or at.y > f[2] or at.y < foot.y - 1.5: continue
			var tall: float = p.body_h; if on.size() < MOST: on.append(Vector4(p.global_position.x, p.global_position.y + tall, p.global_position.z, 0.30 + tall * 0.34))
			if absf(at.z - foot.z) < 0.7 and absf(at.x - foot.x) < f[3]:
				_under[p] = _under.get(p, 0.0) - dt
				if _under[p] <= 0.0: _under[p] = 0.7; LIQUID.smeared(p, 5.0); var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("squish", p.global_position, -9.0, randf_range(0.45, 0.6))
		var many := on.size(); if many == 0 and f.size() > 4 and f[4] == 0: continue
		while on.size() < MOST: on.append(Vector4.ZERO)
		if f.size() < 5: f.append(0)
		f[4] = many; f[0].set_shader_parameter(&"shoulders", on); f[0].set_shader_parameter(&"under", many)
	for p in _under.keys(): if not is_instance_valid(p): _under.erase(p)
