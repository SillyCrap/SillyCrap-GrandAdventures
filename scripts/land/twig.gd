extends RigidBody3D
## A twig that's come off a tree somebody hit. It tumbles down, lies about, gets kicked along by whoever walks into it, snaps if it's hit hard,
## and is gone after a while. Twig.off(near, where, going) breaks one off; there are never more than MOST.

const P := preload("res://scripts/land/plants.gd")
const MOST := 12
static var _meshes := {}
static var _paint: ShaderMaterial
var _old := 0.0
var _was := Vector3.ZERO
var _heard := 0.0


static func off(near: Node3D, where: Vector3, going: Vector3, big := 1.0) -> RigidBody3D:
	if not near.is_inside_tree(): return null
	var all := near.get_tree().get_nodes_in_group("twig"); if all.size() >= MOST: all[0].remove_from_group("twig"); all[0].queue_free()
	var world: Node = near.get_viewport() if near.get_tree().current_scene == null else near.get_tree().current_scene
	var t = load("res://scripts/land/twig.gd").new(); t.make(randi() % 6, big); world.add_child(t); t.global_transform = Transform3D(Basis(Vector3(randf() - 0.5, 1, randf() - 0.5).normalized(), randf() * TAU), where); t.linear_velocity = going; t.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6))
	for p in near.get_tree().get_nodes_in_group("pet") + near.get_tree().get_nodes_in_group("folk"): if p is CharacterBody3D: p.add_collision_exception_with(t); t.add_collision_exception_with(p)      # (nobody trips over a twig)
	return t


func make(which: int, big := 1.0) -> void:
	name = "Twig"; mass = 0.5 * big; collision_layer = 1; collision_mask = 1; angular_damp = 1.6; linear_damp = 0.5; continuous_cd = true; contact_monitor = true; max_contacts_reported = 2; add_to_group("twig"); add_to_group("falls_in"); set_meta(&"size", 0.12 * big)
	if not _meshes.has(which): _meshes[which] = P.twig(which)
	if _paint == null: _paint = P.paint_one()
	var m := MeshInstance3D.new(); m.mesh = _meshes[which]; m.material_override = _paint; m.scale = Vector3.ONE * big; m.name = "Mesh"; add_child(m); var box: AABB = m.mesh.get_aabb()
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(box.size.x * 0.8, 0.07, box.size.z * 0.45) * big; c.shape = b; add_child(c)
	var stuff := PhysicsMaterial.new(); stuff.friction = 0.8; stuff.bounce = 0.15; physics_material_override = stuff


func _physics_process(dt: float) -> void:
	_old += dt; _heard -= dt; var v := linear_velocity; var at := global_position
	if (_was - v).length() > 2.0 and get_contact_count() > 0 and _heard <= 0.0:
		_heard = 0.4; var sfx := get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", at, -10.0, randf_range(1.5, 1.9))
	_was = v
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):                # kicked along by whoever walks into it
		if not p is CharacterBody3D: continue
		var d: Vector3 = at - p.global_position; if absf(d.y - 0.1) > 0.7: continue
		d.y = 0.0; if d.length() > 0.75: continue
		var way := d.normalized() if d.length() > 0.05 else Vector3.RIGHT; var closing: float = (p.velocity - v).dot(way)
		if closing > 0.8: apply_impulse((way * minf(closing, 7.0) * 0.55 + Vector3.UP * minf(closing, 7.0) * 0.22) * mass, Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))); sleeping = false; _old = minf(_old, 30.0)
	if _old > 45.0: $Mesh.scale = $Mesh.scale.move_toward(Vector3.ONE * 0.001, dt * 0.6)
	if _old > 47.0 or at.y < -400.0: queue_free()


func get_hit(dir: Vector3, hard := 1.0, _who: Node = null) -> void:
	if hard > 1.1: snap()
	else: apply_impulse((Vector3(dir.x, 0, dir.z).normalized() * 6.5 + Vector3.UP * 3.2) * mass * clampf(hard, 0.4, 1.2), Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))); sleeping = false; _old = minf(_old, 30.0)


func snap() -> void:
	if is_queued_for_deletion(): return
	load("res://scripts/effects/bits.gd").of(self).burst(global_position, "leaf", Color("3f5f3c"), 12, Vector3.UP, Vector3.ONE * 0.25, 2.4)
	var sfx := get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", global_position, -6.0, 2.0)
	queue_free()
