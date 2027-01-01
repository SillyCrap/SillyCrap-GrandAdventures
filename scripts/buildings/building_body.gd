extends StaticBody3D
## What you bump into, and what happens when you do. Panes crack, then shatter; pots, jars and crates break; lanterns come
## down; snow on the roof dents where you tread, cracks loose where you land and slides off the eaves on to whoever's
## there. In time (and with nobody looking) it's all swept up, mended, or snowed on again.
##
##   smash_at(charged, where, normal) -> did anything give?       landed(where, how fast, how heavy)       trod(where)
##
## What can break is listed when the building's made (shape.gd: loosen/fixed, patch). It's all one mesh still: each loose
## thing has a number, and the shader's told which have gone, so nothing's rebuilt. A building nobody's touched shares
## its material with the rest; it gets its own the first time something gives.

const STIR := preload("res://scripts/buildings/stir.gd")
const MEND := 140.0                       # seconds
const SNOWS_OVER := 170.0                 # seconds for bare tiles to whiten right over, in ordinary snow
const DEEPEST := -0.3                     # and it'll go on piling up, to this much more than it started with
const FAR_ENOUGH := 24.0                  # (nobody nearer than this when things mend)

var near: MeshInstance3D
@export_storage var packed_near_path := NodePath("")
var hides: OccluderInstance3D
@export_storage var packed_hides_path := NodePath("")                # what tells the renderer not to draw what's behind the house: not while there's a window out
@export_storage var loose: Array = []                     # see shape.gd
var state := PackedFloat32Array()         # each one's: 0 whole .. 1 gone
var dents: Array[Vector4] = []
var blows: Array[Vector4] = []            # where the panes were hit
@export_storage var springs := []                         # beds, hay: what throws you back up (shape.gd, springy)
@export_storage var packed_pane_paths := {}
var panes := {}                           # a window's number -> what stops you going through it, till it's out
var rung := 0
var broken := 0                           # (tests)
var slides := 0

var _mat: ShaderMaterial
var _ware: ShaderMaterial                    # (jars and bottles)
var _glass: ShaderMaterial                   # (the see-through panes, if it's got any)
var _moving: Array[Dictionary] = []       # on their way: {id, from, to, t, over, wait, then}
var _mends := {}                          # id -> seconds to go
var _filling := {}                        # patches with room for more: id -> it
var _since := 0.0
var _dented := false
var _next_dent := 0
var _next_blow := 0
var _bushes := false
var bells := []                           # its bells and chimes, for stir.gd to ring
var _last := Vector3.INF
var _changed := false


# Native scene authoring records NodePaths, not process-local collision
# object handles. Ordinary generated buildings still keep their live map.
func prepare_native_scene_storage() -> void:
	packed_near_path = get_path_to(near) if near != null else NodePath("")
	packed_hides_path = get_path_to(hides) if hides != null else NodePath("")
	packed_pane_paths.clear()
	for id in panes:
		packed_pane_paths[id] = get_path_to(panes[id])


func _ready() -> void:
	if near == null and not packed_near_path.is_empty():near = get_node_or_null(packed_near_path) as MeshInstance3D
	if hides == null and not packed_hides_path.is_empty():hides = get_node_or_null(packed_hides_path) as OccluderInstance3D
	if panes.is_empty():
		for id in packed_pane_paths:
			var shape := get_node_or_null(packed_pane_paths[id]) as CollisionShape3D
			if shape != null: panes[id] = shape
	set_process(false)
	if not loose.is_empty():
		add_to_group("breakable_building"); STIR.wake(get_tree())
		for q in loose:
			_bushes = _bushes or (q.has("bush") and not q.get("drift", false))
			if q.has("rings"): bells.append(q)


func _exit_tree() -> void:
	STIR.materials.erase(_mat)


func _own() -> void:
	if _mat != null or near == null:
		return
	for i in near.mesh.get_surface_count():
		var m := near.mesh.surface_get_material(i) as ShaderMaterial
		if m and m.shader.resource_path.ends_with("building.gdshader"):
			_mat = m.duplicate(); _mat.shader = load("res://shaders/building_hurt.gdshader"); near.set_surface_override_material(i, _mat); STIR.materials.append(_mat)
		elif m and m.shader.resource_path.ends_with("building_glass.gdshader"):
			_glass = m.duplicate(); _glass.shader = load("res://shaders/building_glass_hurt.gdshader"); near.set_surface_override_material(i, _glass)
		elif m and m.has_meta("hurts"):
			_ware = m.duplicate(); _ware.set_shader_parameter("hurt", true); near.set_surface_override_material(i, _ware)
	loose = loose.duplicate(true)                                        # (it was everybody's, the ones like this)
	state.resize(512); dents.resize(12); blows.resize(12)
	for i in 12: dents[i] = Vector4.ZERO; blows[i] = Vector4.ZERO


# ------------------------------------------------------------------------------------------------- hit

## (What the pets look for. They call smash_at.)
func smash(_charged := false) -> bool:
	return false


func smash_at(charged: bool, where: Vector3, normal: Vector3) -> bool:
	if loose.is_empty():
		return false
	var here := to_local(where) if where.is_finite() else Vector3.INF
	if not here.is_finite():
		return false
	_own(); STIR.poke(where, -normal * (0.9 if charged else 0.45))
	var reach := 1.25 if charged else 0.8; var found := []
	for q in loose:
		if q.kind == "snow" or state[q.id] > 0.9: continue
		var b: AABB = q.box; var d := here.distance_to(here.clamp(b.position, b.end))
		if d < reach: found.append([d, q])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var gave := 0; var most := 9 if charged else 3
	for f in found:
		if gave >= most: break
		if _hit(f[1], charged, basis_out(normal), here): gave += 1
	if charged:
		for q in loose:                                                   # and the snow over it comes down
			if q.kind == "snow" and not q.has("bush") and load_on(q) > 0.06 and Vector2(q.eave.x - here.x, q.eave.z - here.z).length() < 2.2 and randf() < 0.7:
				slide(q, randf_range(0.15, 0.45))
	return gave > 0


## Somebody's jumped at a window, at a run. Is there one there? Then it's out, and so are its bars.
func dive_at(where: Vector3, _normal: Vector3) -> bool:
	if panes.is_empty(): return false
	var here := to_local(where)
	for id in panes:
		var c: CollisionShape3D = panes[id]; var q := c.transform.affine_inverse() * here; var half: Vector3 = c.shape.size * 0.5
		if c.disabled or absf(q.x) > half.x or absf(q.y) > half.y + 0.5 or absf(q.z) > half.z + 0.3: continue
		_own(); var way := (global_transform.basis * c.transform.basis * Vector3(0, 0, -signf(q.z))).normalized()
		for z in loose:
			if z.id == id or z.id == loose[id - 1].get("pane", 0): blows[_next_blow] = Vector4(here.x, here.y, here.z, z.id); _next_blow = (_next_blow + 1) % 12; shatter(z, way)
		c.disabled = true; STIR.poke(where, way * 0.9)
		return true
	return false


## In the air and heading for a window that's out (or going fast enough to put it out)? A little lift, or a little less, so
## they go through the hole and not into the sill: nobody can judge that to the centimetre. (stir.gd asks, every frame.)
func help_through(p: CharacterBody3D, tall: float, dt: float) -> void:
	var v := p.velocity; var flat := Vector2(v.x, v.z).length()
	if flat < 1.5 or panes.is_empty(): return
	for id in panes:
		var c: CollisionShape3D = panes[id]
		if not c.disabled and flat < 6.0: continue
		var frame := c.global_transform; var q := frame.affine_inverse() * p.global_position; var go := frame.basis.inverse() * v; var half: Vector3 = c.shape.size * 0.5
		if absf(q.z) > 3.2 or absf(q.x) > half.x + 1.5 or q.y < -half.y - 2.6 or q.y > half.y: continue
		var inside := absf(q.z) < half.z + 0.55; var t := maxf(0.0, absf(q.z) - 0.5) / maxf(absf(go.z), 0.1)
		if not inside and (go.z * q.z > 0.0 or t > 0.42): continue
		if absf(q.x + go.x * t) > half.x + 0.15: continue
		var low := -half.y + 0.05; var top := maxf(low + 0.02, half.y - tall - 0.05)
		if inside:
			if q.y < low + 0.12 and v.y < 0.6: p.velocity.y = maxf(v.y, (low + 0.06 - q.y) * 9.0)
		else:
			var will := q.y + v.y * t - 15.0 * t * t; var want := clampf(will, low + 0.06, top)
			if absf(want - will) > 1.6: continue
			if absf(want - will) > 0.01: p.velocity.y += clampf((want - will) / maxf(t, 0.05), -26.0 * dt * 4.0, 26.0 * dt * 4.0)
		var room := maxf(0.04, half.x - 0.60); var aside := clampf(q.x + go.x * t, -room, room) - (q.x + go.x * t)
		if absf(aside) > 0.02:
			var over := frame.basis.x.normalized(); p.velocity += over * (clampf(aside / maxf(t, 0.05), -4.5, 4.5) - v.dot(over))
		return


## A door's banged: whatever's loose near it jumps.
func rattled(where: Vector3, how: float) -> void:
	if global_position.distance_to(where) > 14.0: return
	STIR.poke(where, Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)) * how)
	for q in loose:
		if q.kind == "snow" and not q.has("bush") and load_on(q) > 0.10 and to_global(q.eave).distance_to(where) < 2.6 and randf() < how * 0.5: slide(q, randf_range(0.1, 0.4))


func basis_out(normal: Vector3) -> Vector3:
	return (normal + Vector3.UP * 0.4).normalized() if normal.length_squared() > 0.1 else Vector3.UP


func _hit(q: Dictionary, charged: bool, out: Vector3, here := Vector3.INF) -> bool:
	match String(q.kind):
		"glass":                                                           # a crack, a worse one, and then it's out
			var b: AABB = q.box; var at := here.clamp(b.position, b.end) if here.is_finite() else b.get_center()
			if at.y < b.position.y + 0.12: at.y = b.position.y + randf_range(0.25, 0.6) * b.size.y      # (they're shorter than the sill: say it was a horn)
			if state[q.id] < 0.9 and not blows.any(func(z): return int(z.w) == q.id and Vector3(z.x, z.y, z.z).distance_to(at) < 0.3): blows[_next_blow] = Vector4(at.x, at.y, at.z, q.id); _next_blow = (_next_blow + 1) % 12
			if not charged and state[q.id] < 0.6:
				state[q.id] = 0.4 if state[q.id] < 0.1 else 0.7; _changed = true; set_process(true); _mends[q.id] = MEND
				Bits.of(self).burst(to_global(at), "glass", Color("cfe4ee"), 3 if state[q.id] < 0.5 else 6, out, Vector3.ONE * 0.05, 1.6, true)
				return true
		"bars":                                                            # nobody gets at those till the pane's gone
			if not charged:
				if q.pane > 0 and state[q.pane] < 0.9: return false
				state[q.id] += 0.5; _mends[q.id] = MEND; set_process(true)
				if state[q.id] < 0.9:
					Bits.of(self).noise(to_global(q.box.get_center()), "wood", 4.0)
					return true
		"bush":                                                            # it shakes itself, and there it still is
			Bits.of(self).burst(to_global(q.box.get_center()), "leaf", Color("5f8a40"), 7, Vector3.UP, q.box.size * 0.35, 1.8); brushed(q.box.get_center(), 1.4)
			return true
		"wood":
			if not charged:
				state[q.id] += 0.36; _mends[q.id] = MEND; set_process(true)
				if state[q.id] < 0.7: return false
		"lantern":                                                         # it swings, hard; a proper wallop has it down
			if q.has("rings"): STIR.ring(self, q, 1.0 if charged else 0.7)
			if not charged or q.has("rings"):
				STIR.poke(to_global(q.box.get_center()), -out * Vector3(1, 0, 1) * 1.1); Bits.of(self).noise(to_global(q.box.get_center()), "wood", 12.0)
				return true
	shatter(q, out)
	return true


## Break it, whatever it is.
func shatter(q: Dictionary, out := Vector3.UP) -> void:
	_own()
	if state[q.id] > 0.9:
		return
	state[q.id] = 1.0; broken += 1; _changed = true; _mends[q.id] = MEND * randf_range(0.8, 1.3); set_process(true)
	var b: AABB = q.box; var mid := to_global(b.get_center()); var size := b.size; var tint: Color = q.tint; var kind: String = "wood" if q.kind == "bars" else q.kind
	var many := clampi(int(6.0 + (size.x * size.y + size.y * size.z + size.x * size.z) * 9.0), 6, 22)
	if q.kind == "glass": tint = Color("cfe4ee")
	elif q.kind == "bars": many = 8
	Bits.of(self).burst(mid, kind, tint, many, out, (global_basis * size).abs() * 0.42, 2.8)
	if panes.has(q.id): panes[q.id].set_deferred("disabled", true)          # (and now you can go through)
	if q.kind == "clay":                                                   # (what was lying on it goes with it)
		for z in loose:
			if z.get("on", 0) == q.id: state[z.id] = 1.0; _mends[z.id] = _mends[q.id]
	if q.kind == "clay" and size.y > 0.5: Bits.of(self).burst(mid + Vector3.UP * size.y * 0.3, "leaf", Color("5f8a40"), 7, Vector3.UP, size * 0.3, 1.6)


## Somebody pushing past a bush, or knocking one: what snow's on it comes off. (scripts/buildings/stir.gd)
func brushed(here: Vector3, reach := 0.75) -> bool:
	var any := false
	for q in loose:
		if not q.has("bush") or q.get("drift", false) or q.deep < 0.02 or here.distance_to(q.at) > reach + q.size.x * 0.5: continue
		if not state.is_empty() and state[q.id] > 0.5: continue
		_own(); state[q.id] = 1.0; q["bare"] = randf_range(10.0, 30.0); _filling[q.id] = q; _changed = true; any = true; set_process(true)
		var fx := get_tree().get_first_node_in_group("snowfx"); var at := to_global(q.at)
		if fx: fx.puff(at, 0.5)
		for i in 5: Bits.of(self).throw(at + Vector3(randf_range(-0.5, 0.5) * q.size.x, 0.05, randf_range(-0.5, 0.5) * q.size.y), Vector3(randf_range(-0.7, 0.7), randf_range(0.2, 1.0), randf_range(-0.7, 0.7)), Vector3.ONE * randf_range(0.06, 0.13), Color(0.93, 0.955, 0.99), "snow", 7.0)
	if any:
		var sfx = get_tree().root.get_node_or_null("Sfx")
		if sfx: sfx.play("snow_step", to_global(here), -9.0, 1.3)
	return any


## Wind off a dolphin's wings, [from] out there somewhere: the drifts thin out, the near ones first. (scripts/buildings/downdraft.gd)
func blown(from: Vector3, hard: float, dt: float) -> void:
	if loose.is_empty(): return
	_own(); var here := to_local(from)
	for q in loose:
		if not q.get("drift", false) or state[q.id] >= 1.0: continue
		state[q.id] = minf(1.0, state[q.id] + dt * hard * (0.25 + 9.0 / maxf(here.distance_to(q.at), 10.0))); q["bare"] = randf_range(6.0, 16.0); _filling[q.id] = q; _changed = true; set_process(true)


## How much there is lying on everything else.
func dusted(snow: float) -> void:
	_own()
	if _mat: _mat.set_shader_parameter("snow", snow)


# ------------------------------------------------------------------------------------------------- the roof

## Somebody's feet, on the snow.
func trod(where: Vector3, deep := 0.8) -> void:
	if loose.is_empty() or where.distance_squared_to(_last) < 0.10:
		return
	_last = where; _own()
	var here := to_local(where)
	for q in loose:
		if q.kind == "snow" and (not q.has("bush") or q.get("drift", false)) and state[q.id] < 0.7 and absf(here.y - q.at.y) < 1.8 and Vector2(here.x - q.at.x, here.z - q.at.z).length() < 1.6:
			dents[_next_dent] = Vector4(here.x, here.y, here.z, deep); _next_dent = (_next_dent + 1) % 12; _changed = true; _dented = true; set_process(true)
			if not q.get("going", false) and state[q.id] > DEEPEST and not _filling.has(q.id): q["bare"] = 0.0; _filling[q.id] = q
			if q.get("drift", false): return
			q["loosened"] = q.get("loosened", 0.0) + 0.05
			if q.loosened > 0.5 and randf() < 0.25: slide(q)                # (tread on it enough and it goes from under you)
			return


## Somebody's come down on it at [fast] m/s: how fast do they go up again? 0: it's not that sort of floor.
func bounced(where: Vector3, fast: float, heavy := 1.0) -> float:
	for q in springs:
		var here: Vector3 = (global_transform * (q[0] as Transform3D)).affine_inverse() * where; var half: Vector3 = q[1]
		if absf(here.x) > half.x or absf(here.y) > half.y or absf(here.z) > half.z: continue
		STIR.poke(where, Vector3.DOWN * clampf(fast * 0.075 * sqrt(heavy), 0.15, 1.1))
		if fast < 2.2: return 0.0
		var bits := Bits.of(self); var many := int(clampf(fast * 1.3, 3.0, 16.0))
		if q[3] == "hay":
			for k in many: bits.throw(where + Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5)), Vector3(randf_range(-1.6, 1.6), randf_range(1.0, 1.0 + fast * 0.25), randf_range(-1.6, 1.6)), Vector3(0.012, 0.006, randf_range(0.10, 0.26)), q[4] * Color(1, 1, 1) * randf_range(0.75, 1.15), "leaf")
		elif q[3] == "feather" and fast > 7.0:
			for k in many / 4: bits.throw(where + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.4, 0.4)), Vector3(randf_range(-0.9, 0.9), randf_range(1.2, 2.6), randf_range(-0.9, 0.9)), Vector3(0.025, 0.005, 0.07), q[4], "leaf")
		var sfx = get_tree().root.get_node_or_null("Sfx")
		if sfx:
			if q[3] == "hay": sfx.play("snow_step", where, -9.0, 1.5)
			else: sfx.play("squish", where, -10.0, 0.62)
		return fast * float(q[2])
	return 0.0


## Somebody landing on it. [heavy]: 1 for a goat, 4 for a giant.
func landed(where: Vector3, fast: float, heavy := 1.0) -> void:
	if loose.is_empty():
		return
	_own(); STIR.poke(where, Vector3.DOWN * 0.3 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.25)
	_last = Vector3.INF; trod(where, clampf(0.7 + fast * 0.03, 0.7, 0.97))
	var hard := fast * sqrt(heavy); var here := to_local(where); var under := {}; var least := 2.2
	for q in loose:
		if q.kind == "snow" and not q.has("bush") and load_on(q) > 0.05 and absf(here.y - q.at.y) < 2.2:
			var d := Vector2(here.x - q.at.x, here.z - q.at.z).length()
			if d < least: least = d; under = q
	if under.is_empty() or hard < 3.5:
		return
	under["loosened"] = under.get("loosened", 0.0) + hard * (0.04 + 0.12 * load_on(under))       # (the deeper, the readier to go)
	if under.loosened < 0.45:                                              # it's cracked, but it's holding. Just.
		return
	slide(under)
	for q in loose:                                                        # what's below it goes with it, what's above may follow, and a real thump clears the lot
		if q.kind != "snow" or q.has("bush") or q.id == under.id or load_on(q) < 0.04 or (q.down.dot(under.down) < 0.9 and not q.has("ridge")): continue
		var gap: Vector3 = q.at - under.at; var along: float = gap.dot(under.down); var across: float = (gap - under.down * along).length()
		if absf(along) > 4.0 or across > 8.0: continue
		var beside: bool = across > under.size.x * 0.5; var chance: float = 1.0 if not beside and along > 0.0 else 0.6 if not beside else clampf((hard - 5.0) * 0.11 - across * 0.07, 0.0, 0.95)
		if randf() < chance: slide(q, 0.08 + across * 0.09 + (0.22 if along < 0.0 else 0.0))


## Let one patch go.
func slide(q: Dictionary, wait := 0.0) -> void:
	_own()
	if q.get("going", false) or load_on(q) < 0.03:
		return
	q["going"] = true; q["loosened"] = 0.0
	_moving.append({"q": q, "id": q.id, "from": state[q.id], "to": 1.0, "t": 0.0, "over": 0.38, "wait": wait}); set_process(true)


## How much snow there is on that patch now, metres.
func load_on(q: Dictionary) -> float:
	return q.deep * (1.0 - (state[q.id] if not state.is_empty() else 0.0))


## The patch readiest to go by itself: the deepest one over the eaves. {} if there's nothing much up there.
func ready_to_go() -> Dictionary:
	var best := {}; var most := 0.14
	for q in loose:
		if q.kind == "snow" and q.row == 0 and not q.get("going", false) and load_on(q) * randf_range(0.7, 1.0) > most: best = q; most = load_on(q)
	return best


func _slab(q: Dictionary) -> void:
	slides += 1; var deep := load_on(q)
	var bits := Bits.of(self); var turn := global_basis; var down: Vector3 = (turn * q.down).normalized(); var side := down.cross(Vector3.UP).normalized(); var up := side.cross(down); var mid := to_global(q.at)
	var many := clampi(int(q.size.x * q.size.y * (2.2 + deep * 9.0)), 5, 15); var white := Color(0.93, 0.955, 0.99)
	for i in many:
		var big: float = randf_range(0.20, 0.42) * (0.6 + deep)
		bits.throw(mid + side * randf_range(-0.5, 0.5) * q.size.x + down * randf_range(-0.5, 0.5) * q.size.y + up * (0.10 + big * 0.4), down * randf_range(0.8, 2.6) + up * randf_range(0.0, 0.7), Vector3(big * randf_range(1.0, 1.5), big * randf_range(0.6, 0.85), big * randf_range(0.9, 1.3)), white * randf_range(0.94, 1.0), "snow")
	var fx := get_tree().get_first_node_in_group("snowfx"); var sfx = get_tree().root.get_node_or_null("Sfx")
	if fx: fx.puff(mid + up * 0.2, 0.7 + deep * 2.0, down)
	if sfx: sfx.play("snow_step", mid, -2.0, randf_range(0.45, 0.6)); sfx.play("whoosh", mid, -14.0, 0.5)
	if q.has("ice"):
		for z in loose:
			if z.id == q.ice: shatter(z, Vector3.DOWN)
	if q.get("row", 1) == 0 and q.has("eave"):                              # and it lies in a heap under the eaves
		var where := to_global(q.eave) + Vector3(down.x, 0, down.z) * 0.5; var much: float = q.size.x * q.size.y * deep * 0.45
		get_tree().create_timer(0.75).timeout.connect(func(): if is_instance_valid(self) and is_inside_tree(): Snow.fall(self, where, much))


# ------------------------------------------------------------------------------------------------- and in time

func _process(dt: float) -> void:
	var i := 0
	while i < _moving.size():
		var m := _moving[i]
		if m.wait > 0.0:
			m.wait -= dt; i += 1
			continue
		if m.t == 0.0: _slab(m.q)
		m.t = minf(1.0, m.t + dt / m.over); state[m.id] = lerpf(m.from, m.to, smoothstep(0.0, 1.0, m.t)); _changed = true
		if m.t >= 1.0:
			m.q["going"] = false; m.q["bare"] = randf_range(5.0, 20.0); _filling[m.id] = m.q; _moving.remove_at(i)
			continue
		i += 1
	if not _mends.is_empty():
		var watched := -1
		for id in _mends.keys():
			_mends[id] -= dt
			if _mends[id] <= 0.0:
				if watched < 0: watched = 1 if _somebody_near() else 0
				if watched == 0: 
					state[id] = 0.0; _mends.erase(id); _changed = true
					if panes.has(id): panes[id].disabled = false
					for k in 12:
						if int(blows[k].w) == id: blows[k] = Vector4.ZERO
				else: _mends[id] = 10.0
	_since += dt
	if _since > 0.2:
		_settle(_since); _since = 0.0
	if _changed and hides: hides.visible = not panes.keys().any(func(id): return state[id] > 0.0)
	if _changed and _mat:
		_changed = false
		var four := PackedVector4Array(); four.resize(128)
		for k in 128: four[k] = Vector4(state[k * 4], state[k * 4 + 1], state[k * 4 + 2], state[k * 4 + 3])
		for m in [_mat, _glass, _ware]:
			if m: m.set_shader_parameter("state", four); m.set_shader_parameter("dents", PackedVector4Array(dents)); m.set_shader_parameter("blows", PackedVector4Array(blows))
	if _moving.is_empty() and _mends.is_empty() and _filling.is_empty() and not _changed and not _dented:
		set_process(false)


## It snows. It settles: on bare tiles, in the footprints, and on top of what's there already. Quicker in a blizzard or a
## fresh fall, hardly at all under clear skies. (Deep enough, and it'll go again by itself.)
func _settle(dt: float) -> void:
	var fall := falling()
	for id in _filling.keys():
		var q: Dictionary = _filling[id]
		if q.get("going", false):
			_filling.erase(id)
			continue
		if q.bare > 0.0:
			q.bare -= dt * fall
			continue
		state[id] -= dt * fall / SNOWS_OVER * (0.7 + 0.6 * fposmod(id * 0.618, 1.0)) * (1.0 if state[id] > 0.0 else 0.25); _changed = true
		if state[id] <= DEEPEST: state[id] = DEEPEST; _filling.erase(id)
	if _dented:
		_dented = false; _changed = true
		for k in 12:
			dents[k].w = maxf(0.0, dents[k].w - dt * fall / 75.0); _dented = _dented or dents[k].w > 0.0


## How hard it's snowing: 1 is ordinary.
func falling() -> float:
	var g = get_tree().get_first_node_in_group("snowground")
	return clampf(0.35 + g.fill / 0.0015 * 0.65, 0.35, 5.0) if g else 1.0


func _somebody_near() -> bool:
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D and p.global_position.distance_to(global_position) < FAR_ENOUGH: return true
	return false
