class_name Snowball extends RigidBody3D
## A snowball. It picks snow up as it rolls and gets bigger, leaves a track, bowls people over, and goes to bits when it hits something hard enough.
## Push it by walking into it. Made with Snow.ball(at, size, going).

var size := 0.2
var _was := Vector3.ZERO
var _mesh: MeshInstance3D
var _ball: SphereShape3D
var _hit := {}
var _still := 0.0
var _grow_sound_wait := 0.0
var _grown_since_sound := 0.0
const BIGGEST := 1.15


func make(r: float) -> Snowball:
	size = r; mass = 1.0; collision_layer = 1; collision_mask = 1 | 2; continuous_cd = true; angular_damp = 0.4; linear_damp = 0.05; contact_monitor = true; max_contacts_reported = 4; add_to_group("snowball"); add_to_group("falls_in"); var c := CollisionShape3D.new(); _ball = SphereShape3D.new(); c.shape = _ball; add_child(c)
	_mesh = MeshInstance3D.new(); _mesh.mesh = load("res://scripts/snow/snow.gd").lump(int(r * 100.0) % 4); _mesh.material_override = load("res://scripts/snow/snow.gd").paint(); add_child(_mesh); _grow(r); var stuff := PhysicsMaterial.new(); stuff.friction = 0.9; stuff.bounce = 0.05; physics_material_override = stuff; return self


func _grow(r: float) -> void: size = minf(r, BIGGEST); _ball.radius = size; _mesh.scale = Vector3.ONE * size * 1.03; mass = clampf(260.0 * size * size * size, 0.4, 160.0)


func _physics_process(dt: float) -> void:
	var v := linear_velocity; var at := global_position; var lost := (_was - v).length(); _was = v
	if lost > lerpf(5.5, 8.5, size) and get_contact_count() > 0: smash(); return
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if not p is CharacterBody3D: continue
		var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var d: Vector3 = at - p.global_position; var flat := Vector3(d.x, 0, d.z); var reach := size + tall * 0.24
		if flat.length() > reach + 0.06 or d.y > tall + size or d.y < -size: continue
		var way := flat.normalized(); var closing: float = (p.velocity - v).dot(way)
		if closing > 0.1: apply_central_impulse(way * minf(closing, 6.0) * mass * 0.6 * clampf(tall * 60.0 / mass, 0.15, 1.0)); sleeping = false
		elif closing < -3.5 and size > tall * 0.28 and Time.get_ticks_msec() - int(_hit.get(p, -9999)) > 900:
			_hit[p] = Time.get_ticks_msec()
			if p.has_method("knocked"): p.knocked(-way, size > tall * 0.5)
			elif "squash" in p: p.squash = 0.4
			if size < tall * 0.35: smash(); return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * (size + 0.12), 1, [get_rid()])) if v.length() > 0.25 else {}
	_grow_sound_wait=maxf(0.0,_grow_sound_wait-dt)
	if not hit.is_empty():
		var snowy := _snow(hit.position, v, dt)
		if snowy > 0.2 and size < BIGGEST:
			var before:=size
			_grow(size + v.length() * dt * snowy * 0.030 * (1.0 - size / BIGGEST * 0.7))
			# Only audible when actual new snow is gathered, not per physics frame.
			_grown_since_sound+=size-before
			if _grown_since_sound>=.035 and _grow_sound_wait<=0.0:
				_grown_since_sound=0.0
				_grow_sound_wait=1.2
				var sfx:=get_node_or_null("/root/Sfx")
				if sfx and sfx.has_method("play_contact"):sfx.play_contact("snow",hit.position,-11.0,randf_range(.88,1.0))
	_still = _still + dt if v.length() < 0.15 else 0.0
	if _still > 90.0 or at.y < -400.0: queue_free()


## What it's rolling on: how snowy, and it leaves its mark.
func _snow(where: Vector3, v: Vector3, dt: float) -> float:
	for q in get_tree().get_nodes_in_group("snow_heap"):
		if q.inside(where) and q.depth(where) > 0.05: q.dig(where, size * 0.7, maxf(q.depth(where) - size * 0.35, 0.02), v, 0.8); return 1.0
	var u: Dictionary = load("res://scripts/land/life.gd").under(get_tree(), where)
	if not u.is_empty():
		if u.snow > 0.3: load("res://scripts/land/tread.gd").one().press(where, size * 0.55, 0.8, Vector2(v.x, v.z).limit_length(1.0))
		return u.snow
	var g := get_tree().get_first_node_in_group("snowground")
	if g and g.has_method("stamp"): g.stamp(where, size * 0.6, 0.5, 0.3); return 0.8
	return 0.0


func smash(_charged := false) -> bool:
	if is_queued_for_deletion(): return false
	var bits = load("res://scripts/effects/bits.gd").of(self); var many := clampi(int(8 + size * 24), 8, 34)
	for i in many: var way := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.1), randf_range(-1, 1)); bits.throw(global_position + way * size * 0.6, linear_velocity * 0.35 + way * (1.2 + size * 2.0), Vector3(1, 0.8, 1) * size * randf_range(0.16, 0.42), Color(0.75, 0.77, 0.81), "snow", 9.0)
	var fx := get_tree().get_first_node_in_group("snowfx"); var sfx := get_tree().root.get_node_or_null("Sfx")
	if fx: fx.puff(global_position, 0.6 + size)
	if sfx:
		if not sfx.has_method("play_contact") or not sfx.play_contact("snow",global_position,-11.0+size*4.0,lerpf(1.04,.82,size)):
			sfx.play("snow_step", global_position, -4.0 + size * 5.0, lerpf(0.9, 0.5, size))
	if size > 0.3: load("res://scripts/snow/snow.gd").fall(self, global_position, 4.2 * size * size * size * 0.6)
	queue_free(); return true


func get_hit(dir: Vector3, hard := 1.0, _who: Node = null) -> void:
	if hard > 0.7 and size < 0.5: smash()
	else: apply_central_impulse((dir + Vector3.UP * 0.2) * mass * 3.5 * hard)
