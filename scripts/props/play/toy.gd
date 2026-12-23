extends AnimatableBody3D
## What the playground's moving things have in common: who's on them, whether anybody's near enough to care, and their noises.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const SYNTH := preload("res://scripts/synth.gd")

var home := Transform3D.IDENTITY
var near := []                     # whoever's within [reach]
var reach := 4.0
var _look := 0.0
var _t := 0.0


func _init() -> void: sync_to_physics = false


## Anybody about? Looks every now and then; false when there's nothing to do.
func awake(dt: float, still: bool) -> bool:
	_t += dt; _look -= dt
	if _look < 0.0:
		var cam := get_viewport().get_camera_3d(); var far := cam.global_position.distance_to(home.origin) if cam else 0.0; _look = 0.2 if far < 50.0 else 1.5; near = []
		if far < 50.0: for g in [&"pet", &"folk"]: for p in get_tree().get_nodes_in_group(g): if p.global_position.distance_squared_to(home.origin) < reach * reach: near.append(p)
	near = near.filter(func(p): return is_instance_valid(p))
	return not still or not near.is_empty()


static func weight(p: Node3D) -> float: var h: Variant = p.get("body_h") if p.get("body_h") != null else p.get("height"); return clampf(float(h) if h != null else 1.0, 0.4, 2.2)
static func grounded(p: Node3D) -> bool: return p is CharacterBody3D and (p as CharacterBody3D).is_on_floor()


func noise(sound: AudioStream, db: float, pitch := 1.0) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, global_position + Vector3(0, 0.5, 0), db, pitch, "SFX", 24.0, 4.0)


func shape(size: Vector3, mid: Vector3, turn := Basis.IDENTITY) -> void:
	var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = size; c.transform = Transform3D(turn, mid); add_child(c)
