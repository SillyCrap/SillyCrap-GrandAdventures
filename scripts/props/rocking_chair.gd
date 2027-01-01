extends Node3D
## A rocking chair that rocks: when somebody runs into it, when they jump off it, a little in the wind, and by itself for as long as there's
## somebody sat in it.
##
##   load("res://scripts/props/rocking_chair.gd").put(parent, where_its_runners_stand)      (whoever sits in it looks along +Z)
##   chair.sitter = somebody     and they ride along: put them at chair.seat(), leaning by chair.lean()

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const SYNTH := preload("res://scripts/synth.gd")
const BEND := 1.15                                 # the runners are part of a circle this big round
const SIT := Vector3(0, 0.47, 0.15)                # the seat, with the chair standing still
const MOST := 0.34

var sitter: Node3D
var swing := 0.0                                   # radians; more than nothing is back
var speed := 0.0
var _chair: Node3D
var native_visual:PackedScene
var _look := 0.0
var _near := []
var _on := {}
var _went := 0.0
var _t := 0.0


static func put(parent: Node3D, at: Transform3D) -> Node3D:
	var me = new(); me.name = "RockingChair"; me.transform = at; parent.add_child(me); return me


# Author the exact original building-piece visual once. The selected Bog
# native package supplies this scene; all ordinary callers retain the old path.
static func make_visual()->Node3D:
	return MAKER.piece("yard", "ph_rocking_chair", Vector3(1.05,1.25,1.1), {"style":"frog","place":"marsh"},45.0)

func _ready() -> void:
	if native_visual!=null:
		var prepared:Node3D=native_visual.instantiate()
		if prepared!=null and prepared.name==&"Yard_ph_rocking_chair" and prepared.get_node_or_null("Near") is MeshInstance3D and prepared.get_node_or_null("Far") is MeshInstance3D:
			_chair=prepared;set_meta("native_rocking_visual",true)
			preload("res://scripts/buildings/stir.gd").register_native_scene(_chair)
		elif is_instance_valid(prepared):prepared.free()
	if _chair==null:_chair=make_visual()
	add_child(_chair)
	for b in _chair.find_children("*", "StaticBody3D", true, false): b.queue_free()                  # (it moves; what you bump into doesn't)
	var body := StaticBody3D.new(); add_child(body)
	for b in [[Vector3(0.62, 0.44, 0.60), Vector3(0, 0.22, 0.04)], [Vector3(0.58, 0.72, 0.10), Vector3(0, 0.76, -0.32)]]:
		var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = b[0]; c.position = b[1]; body.add_child(c)
	body.set_meta("rocks", self)


## Give it a push: [hard] 1 is somebody trotting into it. Which way is up to [way].
func shove(way: Vector3, hard := 1.0) -> void: speed -= clampf((global_basis.inverse() * way).z, -1.0, 1.0) * hard * 1.9


func _roll() -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -swing), Vector3(0, BEND, -swing * BEND)) * Transform3D(Basis.IDENTITY, Vector3(0, -BEND, 0))
func _creak(db: float, pitch: float) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(SYNTH.creak(), global_position + Vector3(0, 0.3, 0), db, pitch, "SFX", 18.0, 3.0)
func seat() -> Vector3: return global_transform * (_roll() * SIT)
func lean() -> float: return -swing


func _process(dt: float) -> void:
	dt = minf(dt, 0.05); _look -= dt; _t += dt
	if _look < 0.0:
		var cam := get_viewport().get_camera_3d(); var far := cam.global_position.distance_to(global_position) if cam else 0.0; _look = 0.25 if far < 40.0 else 1.5; _near = []
		if far < 40.0: _near = get_tree().get_nodes_in_group(&"pet").filter(func(p): return p.global_position.distance_to(global_position) < 3.0)
		elif absf(swing) < 0.002 and sitter == null: return
	if absf(swing) + absf(speed) < 0.001 and sitter == null and _near.is_empty() and randf() > dt * 0.05: return
	if sitter and sitter.is_visible_in_tree(): speed += sin(_t * 2.55) * 0.21 * dt        # a foot against the floor
	for p in _near:
		if not is_instance_valid(p): continue
		var q: Vector3 = global_transform.affine_inverse() * p.global_position; var v: Vector3 = p.velocity; var on := absf(q.x) < 0.5 and absf(q.z) < 0.55 and q.y > 0.3 and q.y < 1.6
		if on != _on.get(p, false): _on[p] = on; speed += (0.9 if on else -1.3) * signf(-q.z + 0.12) * clampf(absf(v.y) * 0.16 + 0.25, 0.3, 1.0)
		elif not on and Vector2(q.x, q.z).length() < 1.05 and q.y < 1.2:
			var into := v.dot((global_position - p.global_position).normalized())
			if into > 1.0 and _t > _went: _went = _t + 0.4; shove(v.normalized(), clampf(into / 5.0, 0.25, 1.3)); _creak(-8.0, randf_range(0.95, 1.1))
	speed += (-7.6 * swing - 0.34 * speed) * dt; var was := swing; swing += speed * dt
	if absf(swing) > MOST: swing = signf(swing) * MOST; speed *= -0.25
	if was * swing < 0.0 and absf(speed) > 0.25 and _look < 1.0 and not _near.is_empty(): _creak(-20.0 + absf(speed) * 6.0, 1.15 if speed > 0.0 else 0.98)
	_chair.transform = _roll()
