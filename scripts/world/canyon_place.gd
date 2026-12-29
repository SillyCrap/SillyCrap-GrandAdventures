extends Node3D
## The Ice Canyon and the Chasm Settlements (docs/ice-canyon.md): what stands on canyon_land.gd. The sculpted ice and rock come from tools/land/sculpt_canyon.py;
## canyon_folk.gd says who's about. Everything's in the world's metres.

const LAND := preload("res://scripts/world/canyon_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const AT := "res://assets/models/ice_canyon/"
const PLACE := {"rock": 0.6, "snow": 0.8, "cold": 0.9, "wind": 0.6, "green": 0.1}

static var _rock: ShaderMaterial
static var _ice: ShaderMaterial
var made := {}


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
static func ground(x: float, z: float) -> float: return LAND.ground_y(x, z)


static func rock() -> ShaderMaterial:
	if _rock == null: _rock = load("res://scripts/land/skin.gd").material(load("res://scripts/buildings/places.gd").of(PLACE), "", false, {}); _rock.set_shader_parameter("snowy", 0.7)
	return _rock


static func ice() -> ShaderMaterial:
	if _ice == null: _ice = ShaderMaterial.new(); _ice.shader = load("res://shaders/glacier.gdshader"); _ice.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png")); _ice.set_shader_parameter("plain", 1.0 if FINE.lite else 0.0)
	return _ice


func build(level: Node, live := true) -> Node3D:
	name = "IceCanyon"; var folk = level.folk if level and "folk" in level else null
	if live: var earth: Node3D = LAND.land().build(); earth.name = "CanyonLand"; add_child(earth)
	_sculpted()
	return self


## The ice and the rocks that stand on their own.
func _sculpted() -> void:
	for name_ in ["ice", "falls", "jam", "cave_a", "cave_b", "needle", "pillar"]:
		var cold: bool = name_ in ["ice", "falls"]; var body := StaticBody3D.new(); body.name = "Ground_" + name_; body.add_to_group("land"); add_child(body); made[name_] = body
		var c := CollisionShape3D.new(); c.shape = load(AT + name_ + "_solid.res"); body.add_child(c)
		for light in [false, true]:
			if FINE.lite and not light: continue
			for q in load(AT + name_ + ("_light" if light else "") + ".res").get_meta("blocks"):
				var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = ice() if cold else rock(); body.add_child(m)
				if FINE.lite: continue
				if light: m.visibility_range_begin = 46.0
				else: m.visibility_range_end = 46.0
