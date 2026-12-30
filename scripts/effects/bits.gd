extends Node3D
class_name Bits
## Loose bits with some weight to them: glass, splinters, broken clay, leaves, clumps of snow. They fall, bounce, slide
## down whatever they land on, come to rest and melt away. However many there are they're two draws, and nothing's
## worked out while there are none. For anything in the game that breaks or comes loose:
##
##     Bits.of(self).burst(at, "clay", Color.SADDLE_BROWN, 12)
##     Bits.of(self).throw(at, velocity, Vector3(.3, .25, .3), Color.WHITE, "snow", 12.0)
##
## A new kind of stuff is a line in STUFF.

## (shard: flat and sharp-cornered, not a lump.) What it's like: bounce, grip (how fast it stops sliding), how long it lies there, sizes of the bits (from, to), how quickly it tumbles, the noise it makes
const STUFF := {
	"glass": {"bounce": 0.25, "grip": 3.0, "stay": 7.0, "from": Vector3(0.05, 0.012, 0.05), "to": Vector3(0.24, 0.016, 0.20), "spin": 12.0, "shard": true, "sound": ["ice_shatter", -7.0, 1.55]},
	"ice": {"bounce": 0.3, "grip": 1.2, "stay": 6.0, "from": Vector3(0.03, 0.03, 0.08), "to": Vector3(0.06, 0.06, 0.24), "spin": 10.0, "sound": ["ice_shatter", -12.0, 1.9]},
	"clay": {"bounce": 0.22, "grip": 4.0, "stay": 9.0, "from": Vector3(0.05, 0.02, 0.05), "to": Vector3(0.17, 0.035, 0.15), "spin": 9.0, "shard": true, "sound": ["ice_shatter", -8.0, 0.8]},
	"wood": {"bounce": 0.2, "grip": 4.0, "stay": 10.0, "from": Vector3(0.03, 0.025, 0.12), "to": Vector3(0.07, 0.04, 0.42), "spin": 8.0, "sound": ["punch", -6.0, 0.75]},
	"lantern": {"bounce": 0.1, "grip": 5.0, "stay": 6.0, "from": Vector3(0.05, 0.01, 0.06), "to": Vector3(0.20, 0.012, 0.18), "spin": 6.0, "shard": true, "sound": ["pop", -6.0, 0.8]},
	"leaf": {"bounce": 0.0, "grip": 8.0, "stay": 6.0, "from": Vector3(0.03, 0.006, 0.05), "to": Vector3(0.05, 0.008, 0.12), "spin": 5.0, "drag": 2.6},
	"mud": {"bounce": 0.0, "grip": 14.0, "stay": 7.0, "from": Vector3(0.03, 0.025, 0.03), "to": Vector3(0.08, 0.05, 0.08), "spin": 2.0},
	"snow": {"bounce": 0.0, "grip": 0.7, "stay": 26.0, "from": Vector3(0.10, 0.09, 0.10), "to": Vector3(0.24, 0.20, 0.24), "spin": 3.0},
}
const MATERIAL_AUDIO := preload("res://scripts/ambient/material_break_audio.gd")
const MOST := 240
const DROP := 14.0                       # (a bit less than the pets fall at: it reads better)

class Bit:
	var was := Vector3.INF                    # where it was when it last looked
	var at: Vector3
	var going: Vector3
	var turn := Basis.IDENTITY
	var spin: Vector3
	var size: Vector3
	var tint: Color
	var like: Dictionary
	var snow := false
	var lying := false                   # come to rest
	var on := Vector3.ZERO               # the slope it's sliding down, if it's touching one
	var on_at := Vector3.ZERO
	var left := 5.0                      # seconds till it's gone
	var age := 0.0
	var look := 0                        # when to look where it's going again

static var _all := {}                    # world -> the one that looks after it
var bits: Array[Bit] = []
var mesh: MultiMesh
var shards: MultiMesh
var clods: MultiMesh                     # snow: rounder, and it looks like the snow it lands on
var landed_on := {}                      # (who's just had snow on their head)
var _turn := 0
var _quiet := 0.0
var _audio_tree:SceneTree # first material event may precede deferred viewport parenting


## The one for whatever world [near] is in.
static func of(near: Node3D) -> Bits:
	var world := near.get_world_3d()
	if not is_instance_valid(_all.get(world)):
		var b := Bits.new(); b.name = "Bits"; b._audio_tree=near.get_tree(); _all[world] = b
		var top: Node = near.get_viewport()
		top.add_child.call_deferred(b)
	return _all[world]


func _init() -> void:
	mesh = _many(_lump()); shards = _many(_shard()); clods = _many(_clod()); top_level = true
	if not preload("res://scripts/visual/how_fine.gd").lite: get_child(2).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _many(of_: Mesh) -> MultiMesh:
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.mesh = of_; many.instance_count = MOST; many.visible_instance_count = 0
	var m := MultiMeshInstance3D.new(); m.multimesh = many; m.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	return many


func _ready() -> void:
	set_physics_process(not bits.is_empty())


func _exit_tree() -> void:
	for w in _all.keys():
		if _all[w] == self: _all.erase(w)


## A knobbly lump, a metre across, to be squashed into whatever shape's wanted.
static func _lump() -> ArrayMesh:
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 6; s.rings = 2
	var a := s.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in order: 
		var p := v[i]; st.add_vertex(p * (0.92 + 0.16 * sin(p.x * 9.0 + p.y * 5.0 + p.z * 7.0)))
	st.generate_normals(); var m := st.commit()
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 0.85; m.surface_set_material(0, mat)
	return m


## A clump of snow, a metre across: a few soft lumps grown together, crumbled at the edges.
static func _clod() -> ArrayMesh:
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 16; s.rings = 9
	var a := s.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var n := FastNoiseLite.new(); n.seed = 23; n.frequency = 1.0
	for i in a[Mesh.ARRAY_INDEX]:
		var p := v[i]; var far := 0.78 + 0.34 * n.get_noise_3dv(p * 2.6)
		for q in [[Vector3(0.30, -0.05, 0.12), 0.27], [Vector3(-0.24, 0.10, -0.20), 0.30], [Vector3(-0.06, 0.16, 0.28), 0.24], [Vector3(0.10, -0.12, -0.32), 0.22]]:
			far = maxf(far, 2.0 * _out_of(p.normalized(), q[0], q[1]))
		st.add_vertex(p * far)
	st.index(); st.generate_normals(); var m := st.commit(); m.surface_set_material(0, load("res://scripts/snow/snow.gd").paint()); return m


## How far from the middle a line that way leaves a ball [r] big at [at]; nought if it never meets it.
static func _out_of(way: Vector3, at: Vector3, r: float) -> float:
	var along := way.dot(at); var off := at.length_squared() - along * along
	return along + sqrt(r * r - off) if off < r * r and along > 0.0 else 0.0


## A sliver with corners, a metre across and a metre thick, to be squashed flat.
static func _shard() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p := [Vector2(-0.5, -0.32), Vector2(0.18, -0.5), Vector2(0.5, 0.42), Vector2(-0.12, 0.30)]
	for i in range(1, 3):
		for q in [[p[0], p[i], p[i + 1], 0.5], [p[0], p[i + 1], p[i], -0.5]]:
			for k in 3: st.add_vertex(Vector3(q[k].x, q[3], q[k].y))
	for i in 4:
		var a := Vector3(p[i].x, 0, p[i].y); var b := Vector3(p[(i + 1) % 4].x, 0, p[(i + 1) % 4].y); var up := Vector3(0, 0.5, 0)
		for v in [a - up, b + up, b - up, a - up, a + up, b + up]: st.add_vertex(v)
	st.generate_normals(); var m := st.commit()
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 0.35; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(0, mat)
	return m


## [many] bits of [kind] flying from [at], mostly along [out].
func burst(at: Vector3, kind: String, tint: Color, many := 10, out := Vector3.UP, spread := Vector3(0.15, 0.15, 0.15), force := 2.6, chip := false) -> void:
	var like: Dictionary = STUFF.get(kind, STUFF.clay)
	for i in many:
		var way := (out + Vector3(randf_range(-0.8, 0.8), randf_range(-0.2, 0.9), randf_range(-0.8, 0.8))).normalized()
		var size: Vector3 = like.from.lerp(like.to, pow(randf(), 1.6)); size.x *= randf_range(0.8, 1.2)
		throw(at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * spread, way * force * randf_range(0.5, 1.3), size, tint * Color(1, 1, 1) * randf_range(0.78, 1.12), kind)
	noise(at, kind, 0.0, chip)


func noise(at: Vector3, kind: String, softer := 0.0, chip := false) -> void:
	var how: Array = STUFF.get(kind, STUFF.clay).get("sound", [])
	var tree:=get_tree() if is_inside_tree() else _audio_tree if kind in ["glass","clay"] else null
	var sfx = tree.root.get_node_or_null("Sfx") if is_instance_valid(tree) else null
	if sfx and not how.is_empty():
		var pitch:float=how[2]*randf_range(0.92,1.08)
		if kind in ["glass","clay"]:
			MATERIAL_AUDIO.play(sfx,at,kind,how[1]-softer,pitch,0.0,chip,softer)
		else:sfx.play(how[0],at,how[1]-softer,pitch)


func throw(at: Vector3, going: Vector3, size: Vector3, tint: Color, kind: String, stay := -1.0) -> void:
	if bits.size() >= MOST:                                            # full: the one that's lain there longest goes
		var oldest := 0
		for i in bits.size():
			if bits[i].age > bits[oldest].age: oldest = i
		bits.remove_at(oldest)
	var b := Bit.new(); b.at = at; b.going = going; b.size = size; b.tint = tint; b.like = STUFF.get(kind, STUFF.clay); b.snow = kind == "snow"; b.left = (stay if stay > 0.0 else b.like.stay) * randf_range(0.8, 1.2)
	b.turn = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU); b.spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * b.like.spin; b.look = randi() % 3
	bits.append(b); set_physics_process(true)


func _physics_process(dt: float) -> void:
	var space := get_world_3d().direct_space_state; _turn += 1; _quiet = maxf(0.0, _quiet - dt)
	var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1 | 2
	var i := 0; var n := [0, 0, 0]
	while i < bits.size():
		var b := bits[i]; b.age += dt
		if b.lying:
			b.left -= dt
			if b.left <= 0.0:
				bits.remove_at(i)
				continue
		else:
			_move(b, dt, space, q)
			if b.age > 14.0: b.lying = true; b.left = minf(b.left, 1.0)
		var shown := clampf(b.left / 1.4, 0.05, 1.0)
		var sort := 2 if b.snow else 1 if b.like.has("shard") else 0; var one: MultiMesh = [mesh, shards, clods][sort]; var k: int = n[sort]; n[sort] += 1
		one.set_instance_transform(k, Transform3D(b.turn.scaled_local(b.size * shown), b.at)); one.set_instance_color(k, b.tint)
		i += 1
	mesh.visible_instance_count = n[0]; shards.visible_instance_count = n[1]; clods.visible_instance_count = n[2]
	if bits.is_empty():
		landed_on.clear(); set_physics_process(false)


func _move(b: Bit, dt: float, space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D) -> void:
	b.going.y -= DROP * dt
	if b.like.has("drag"): b.going *= 1.0 - minf(1.0, b.like.drag * dt)
	if b.on != Vector3.ZERO:                                              # sliding
		var into := b.going.dot(b.on)
		if into < 0.0: b.going -= b.on * into
		b.going *= 1.0 - minf(0.9, b.like.grip * (1.0 if b.on.y < 0.93 or not b.snow else 7.0) * dt)
		var over := b.on.cross(b.going); if b.going.length() > 0.2 and over.length() > 0.01: b.turn = Basis(over.normalized(), b.going.length() * dt / maxf(0.08, b.size.y)) * b.turn
		if b.going.length() < 0.28 and b.on.y > 0.55:
			b.lying = true
			if b.snow: b.size *= Vector3(1.3, 0.66, 1.3); b.turn = Basis(Quaternion(Vector3.UP, b.on)) * Basis(Vector3.UP, randf() * TAU); b.at -= b.on * b.size.y * 0.30       # (settled in, not set down)
			return
	else:
		b.turn = Basis.from_euler(b.spin * dt) * b.turn
	b.at += b.going * dt
	if (_turn + b.look) % 3 != 0:
		return
	if b.going.y < -0.6:                                                   # into the honey, or the river
		var wet := Liquid.under(b.at)
		if not wet.is_empty():
			b.at.y = wet[1] - b.size.y * 0.25; b.lying = true; b.left = minf(b.left, 1.8); b.turn = b.turn.slerp(Basis.IDENTITY, 0.6).orthonormalized()
			if b.size.length() > 0.10 and _quiet <= 0.0: _quiet = 0.07; Liquid.fell_in(b.at, wet, b.size.length(), -b.going.y)
			else: Liquid.ring(b.at, 0.02)
			return
	var low := minf(b.size.x, b.size.y) * 0.5; var ahead := b.going * dt * 3.0 + (-b.on if b.on != Vector3.ZERO else Vector3.ZERO) * (low + 0.16)
	q.from = b.at + (b.on * 0.12 if b.on != Vector3.ZERO else -ahead * 0.5); q.to = b.at + ahead + (ahead.normalized() * low if ahead.length() > 0.001 else Vector3.DOWN * low)
	var hit := {}
	if b.on != Vector3.ZERO and b.on.y < 0.93:                             # down a roof or a wall: mind what's at the bottom of it
		var side := q.to; q.to = q.from + b.going * dt * 3.0 + Vector3.DOWN * (low + 0.05); hit = space.intersect_ray(q); q.to = side
	if hit.is_empty(): hit = space.intersect_ray(q)
	if hit.is_empty() and b.was != Vector3.INF and b.was.distance_squared_to(b.at) > 0.0001: q.from = b.was; q.to = b.at; hit = space.intersect_ray(q)      # (and nothing it went right through)
	b.was = b.at
	if hit.is_empty():
		if b.on != Vector3.ZERO: b.on = Vector3.ZERO                       # over the edge
		return
	var n: Vector3 = hit.normal; var hard := -b.going.dot(n)
	if b.snow and hard > 2.0 and hit.collider is CharacterBody3D:
		_on_the_head(hit.collider, b)
		return
	b.at = hit.position + n * low; b.was = b.at
	if b.snow or hard < 1.2 or b.like.bounce <= 0.0:
		b.on = n
		b.going -= n * b.going.dot(n)
		if b.snow and hard > 3.5:                                          # splat: some of it stays put, some goes to powder
			b.going *= 0.35; b.size *= randf_range(0.7, 0.95)
			if _quiet <= 0.0: _quiet = 0.09; _thump(b.at, clampf(hard * 0.09, 0.3, 1.1))
			var ground := get_tree().get_first_node_in_group("snowground")          # and it's heaped up there after
			if ground and n.y > 0.85: ground.stamp(b.at, b.size.x * 1.1, 0.12, 0.75)
	else:
		b.going = (b.going - n * b.going.dot(n)) * 0.7 + n * hard * b.like.bounce
		b.spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * b.like.spin * clampf(hard * 0.2, 0.1, 1.0)


func _thump(at: Vector3, amount: float) -> void:
	var fx := get_tree().get_first_node_in_group("snowfx"); var sfx = get_tree().root.get_node_or_null("Sfx")
	if fx: fx.puff(at, amount)
	if sfx: sfx.play("snow_step", at, -10.0 + amount * 7.0, randf_range(0.55, 0.8))


## Somebody was standing under it.
func _on_the_head(who: Object, b: Bit) -> void:
	var out: Vector3 = b.at - who.global_position; out.y = 0.0
	b.going = out.normalized() * 1.2 + Vector3.UP * 0.8; b.at += b.going * 0.05; b.size *= 0.8
	var now := Time.get_ticks_msec()
	if now - int(landed_on.get(who.get_instance_id(), -9999)) < 700:
		return
	landed_on[who.get_instance_id()] = now
	_thump(b.at, 1.2)
	if "squash" in who: who.squash = maxf(who.squash, 0.4)
	if who.has_method("snowed_on"): who.snowed_on()
