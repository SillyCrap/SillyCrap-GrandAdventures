class_name Liquid extends Node
## Honey and water that behave like it. Honey's fat, slow and sticky: it dents, holds on to your feet, pulls out in strings, drips on a
## thread and coils where it's poured. Water's quick: it rings, splashes, and drips with a plink. Make some and put it in the level:
##
##   add_child(Liquid.pool({"kind": "honey", "radius": 2.4, "at": Vector3(3, 0, 1)}))     or "outline": PackedVector2Array([...]); "deep" 0.5
##   add_child(Liquid.drips([Vector3(0, 3, 0), ...], 0.0, "honey"))                        from each of these down to that height
##   add_child(Liquid.ooze(a, b, 1.2, Vector3.BACK, 0.0))                                  come over the edge from a to b, hanging down in tongues
##   add_child(Liquid.pour(Vector3(0, 3, 0), 0.4))                                         a rope of honey, and the heap it makes
##   Liquid.splash(where, how hard 0..1, "water")                                          something's gone in (honey: a crown of it, honey_splash.gd)
##   Liquid.wade(who, how deep, "water", level, dt)                                        every tick, for somebody who's in it (pools do it for you)
##
## Anything drawn with liquid_rings.gdshaderinc shows the rings: Liquid.tell(material).

const MOST := 24
const STRINGS := 20
static var _me: Node
static var _paints := {}
# Ring subscriptions do not own streamed/retired surfaces or their textures.
static var _told: Array[WeakRef] = []
static var _told_mutex:=Mutex.new()
var rings := PackedVector4Array()
var now := 0.0
var _live: Array[Vector4] = []
var _count := 0                          # (how many there have been)
var seas := []                            # [node, func(at) -> [kind, how high its top is] or []]: honey and water the game already had
var _changed := false
var steps := {}                           # who -> [how far since the last step, which foot, was in the air, fell how fast, the last time]
var strings := []                         # [who, where on them, where it's stuck, how long since it snapped, how fat, how old, which way it last went; and if that end's a drop falling: how fast, down to where, and which way they were going]
var _strung: MultiMeshInstance3D
var _bursts := []
var _runs := {}                           # who's got honey running off them -> [how much longer, till the next drop, how tall]
var _tick := 0


static func one() -> Node:
	if not is_instance_valid(_me): _me = load("res://scripts/liquid/liquid.gd").new(); _me.name = "Liquid"; (Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	return _me


static func _sfx() -> Node: return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Sfx")


## Honey or water that's already there some other way: [where] is asked about everybody's feet, and says ["honey", how high its top is], or [].
static func sea(who: Node, where: Callable) -> void: one().seas.append([who, where])


static func tell(m: ShaderMaterial) -> void:
	if m==null:return
	one()
	_told_mutex.lock()
	var found:=false
	for i in range(_told.size()-1,-1,-1):
		var live:=_told[i].get_ref() as ShaderMaterial
		if live==null:_told.remove_at(i)
		elif live==m:found=true
	if not found:_told.append(weakref(m))
	_told_mutex.unlock()
	_me._changed=true

static func _live_told()->Array[ShaderMaterial]:
	var live:Array[ShaderMaterial]=[]
	_told_mutex.lock()
	for i in range(_told.size()-1,-1,-1):
		var mat:=_told[i].get_ref() as ShaderMaterial
		if mat==null:_told.remove_at(i)
		else:live.append(mat)
	_told_mutex.unlock()
	return live


func _init() -> void: rings.resize(MOST); process_priority = 5


## A ring in water, or a dent in honey, [hard] about 0.02 (a drop) to 0.3 (a yak).
static func ring(where: Vector3, hard: float) -> void:
	var me = one(); me._live.append(Vector4(where.x, where.z, me.now, hard)); me._count += 1; me._changed = true
	if me._live.size() > MOST: me._live.pop_front()


func _process(dt: float) -> void:
	now = fposmod(now + dt, 3600.0); RenderingServer.global_shader_parameter_set("liquid_now", now)
	while not _live.is_empty() and fposmod(now - _live[0].z, 3600.0) > 7.0: _live.pop_front(); _changed = true
	if _changed:
		_changed = false; var where := Vector4(INF, INF, -INF, -INF)
		for i in _live.size(): var q := _live[i]; rings[i] = q; where = Vector4(minf(where.x, q.x), minf(where.y, q.y), maxf(where.z, q.x), maxf(where.w, q.y))
		for m in _live_told():
			m.set_shader_parameter("wet_count", _live.size())
			if not _live.is_empty(): m.set_shader_parameter("wet_rings", rings); m.set_shader_parameter("wet_where", where)
	if not strings.is_empty(): _pull(dt)


## What there is at [at]: ["honey" or "water", how high its top is there], or [] if there's none, or [at] is over it.
static func under(at: Vector3) -> Array:
	if not is_instance_valid(_me) or not _me.is_inside_tree(): return []
	for pool in _me.get_tree().get_nodes_in_group("liquid_pool"):
		var p: Vector3 = pool.to_local(at)
		if p.y < pool.get_meta("level") + 0.02 and p.y > -2.5 and p.length() < pool.get_meta("reach") + 0.5 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), pool.get_meta("outline")): return [pool.get_meta("kind"), pool.to_global(Vector3(p.x, pool.get_meta("level"), p.z)).y]
	for s in _me.seas:
		if not is_instance_valid(s[0]): continue
		var q: Array = s[1].call(at)
		if not q.is_empty() and at.y < q[1] + 0.02: return q
	return []


## Somebody or something [size] across, going [speed], has gone into [q] (see under) at [at].
static func fell_in(at: Vector3, q: Array, size: float, speed: float) -> void: splash(Vector3(at.x, q[1], at.z), clampf(size * (0.25 + speed * 0.13), 0.05, 1.0), q[0])


## Loose things (group "falls_in"): they go in with a splash, and don't go far after that.
func _things() -> void:
	for b: RigidBody3D in get_tree().get_nodes_in_group("falls_in"):
		if b.sleeping: continue
		var q := under(b.global_position); var was: Array = b.get_meta(&"in_it", []); var fast := maxf(-b.linear_velocity.y, b.get_meta(&"fell", 0.0)); b.set_meta(&"fell", -b.linear_velocity.y)      # (it may have hit the bottom already)
		if q.is_empty():
			if not was.is_empty(): b.remove_meta(&"in_it"); b.linear_damp = was[0]; b.gravity_scale = was[1]
		elif was.is_empty():
			if fast > 0.8: fell_in(b.global_position, q, b.size * 2.0 if "size" in b else b.get_meta(&"size", 0.25), fast)
			var sticky: bool = q[0] == "honey"; b.set_meta(&"in_it", [b.linear_damp, b.gravity_scale]); b.linear_damp = 7.0 if sticky else 3.0; b.gravity_scale = 0.25 if sticky else 0.5; b.angular_velocity *= 0.3


func _physics_process(dt: float) -> void:
	var pools := get_tree().get_nodes_in_group("liquid_pool")
	seas = seas.filter(func(s): return is_instance_valid(s[0]))
	if not _runs.is_empty(): _run_off(dt)
	if pools.is_empty() and seas.is_empty(): return
	_tick += 1; if _tick % 3 == 0: _things()
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if not p is CharacterBody3D or not p.is_visible_in_tree(): continue
		if p.has_meta(&"afloat") and steps.has(p): _out(p)
		if p.has_meta(&"afloat"): continue                         # (on something that's lying on it: lily_pads.gd)
		var here := false
		for pool in pools:
			var at: Vector3 = pool.to_local(p.global_position)
			if absf(at.y) > 2.5 or at.length() > pool.get_meta("reach") + 0.5: continue
			var into: float = pool.get_meta("level") - at.y
			if into > -0.12 and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), pool.get_meta("outline")): here = true; wade(p, maxf(into, 0.06), pool.get_meta("kind"), pool.to_global(Vector3(at.x, pool.get_meta("level"), at.z)).y, dt,true,pool.is_visible_in_tree()); break
		if not here:
			for s in seas:
				var q: Array = s[1].call(p.global_position)
				if not q.is_empty() and q[1] - p.global_position.y > -0.12: here = true; wade(p, maxf(q[1] - p.global_position.y, 0.06), q[0], q[1], dt, false, s[0] is Node3D and s[0].is_visible_in_tree()); break
		if not here and steps.has(p) and now - steps[p][4] > 0.1: _out(p)


# ---------------------------------------------------------------- somebody in it

static func _tall(p: Node) -> float: return p.body_h if "body_h" in p else p.height if "height" in p else 1.2


static func wade(p: CharacterBody3D, deep: float, kind: String, level: float, dt: float, drags := true, wet_visual := true) -> void:
	# The wade solver clamps shallow contact for friction; keep the true
	# world-space depth as a visual-only receipt from the actual liquid.
	# It expires by physics frame after a real exit, even when a pool unloads.
	var actual_depth:=level-p.global_position.y
	var frame:=Engine.get_physics_frames()
	var previous:Variant=p.get_meta(&"water_shake_liquid_touch",[])
	if not (previous is Array and previous.size()==4 and previous[0]==frame and previous[1]!="water" and float(previous[2])>0.0):
		p.set_meta(&"water_shake_liquid_touch",[frame,kind,actual_depth,wet_visual])
	var me = one(); var tall := _tall(p)
	if not me.steps.has(p):
		me.steps[p]=[9.0,false,true,minf(p.velocity.y,0.0),me.now]
		# Re-entering water creates a fresh step record, not another retained closure.
		var cleanup:Callable=me._forget_wading_actor.bind(p)
		if not p.tree_exited.is_connected(cleanup):p.tree_exited.connect(cleanup,CONNECT_ONE_SHOT)
	var s: Array = me.steps[p]; var v := p.velocity; var flat := Vector2(v.x, v.z); var at := Vector3(p.global_position.x, level, p.global_position.z); var sticky := kind == "honey"; s[4] = me.now; p.set_meta(&"wading", 1.0 - (0.62 if sticky else 0.42) * smoothstep(0.0, tall * 0.45, deep + (0.10 if sticky else 0.0)) if drags else 1.0)
	if not p.is_on_floor() and v.y < -0.5: s[2] = true; s[3] = minf(s[3], v.y); return
	if s[2]:
		s[2] = false; var hard := clampf(-s[3] / 13.0, 0.0, 1.0); s[3] = 0.0
		if hard > 0.12: splash(at, hard * clampf(tall / 1.5, 0.35, 1.0), kind); if sticky: for i in 3: me._stick(p, at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * tall, tall)
	if v.y > 1.5 and sticky and s[0] > 0.2: s[0] = 0.0; splash(at, 0.16 * tall, kind); for i in 3: me._stick(p, at + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25)) * tall, tall)      # (jumping out of it)
	s[0] += flat.length() * dt
	if s[0] < tall * (0.40 if sticky else 0.30): return
	s[0] = 0.0; s[1] = not s[1]; var ahead := flat.normalized(); var foot := at + Vector3(ahead.y, 0, -ahead.x) * tall * (0.13 if s[1] else -0.13); ring(foot, clampf(0.05 * tall, 0.03, 0.12) * (1.6 if sticky else 0.6 + 0.12 * flat.length())); var sfx = _sfx()
	if sticky:
		me._stick(p, foot, tall); if sfx: sfx.play("squish", foot, -13.0, randf_range(0.5, 0.68))
		if flat.length() > 2.2: load("res://scripts/liquid/honey_splash.gd").up(foot + Vector3(ahead.x, 0, ahead.y) * tall * 0.2, clampf(0.05 + 0.030 * flat.length() * tall, 0.10, 0.30), flat.length() > 3.2, ahead)      # (kicked up in front of the foot)
		me._runs[p] = [maxf(me._runs.get(p, [0.0])[0], clampf(1.2 + 5.0 * deep, 1.2, 4.5)), 0.2, tall]
	else:
		if sfx: sfx.play("plop" if deep > 0.25 * tall else "drip", foot, -15.0 + minf(flat.length(), 6.0), randf_range(0.8, 1.15))
		if flat.length() > 3.0: me._burst(foot + Vector3(ahead.x, 0, ahead.y) * 0.2, 0.10 + 0.04 * flat.length(), kind)


func _forget_wading_actor(p:Node)->void:
	steps.erase(p)


func _out(p: Node) -> void:
	steps.erase(p); p.remove_meta(&"wading")
	var cleanup:=_forget_wading_actor.bind(p)
	if p.tree_exited.is_connected(cleanup):p.tree_exited.disconnect(cleanup)
	if _runs.has(p) and _runs[p][0] > 1.5: var sfx = _sfx(); if sfx: sfx.play_stream(load("res://assets/audio/bog/honey_squelch.ogg"), p.global_position, -9.0, randf_range(1.0, 1.25))


## Somebody's got it all over them without having been in it: it runs off them for [secs].
static func smeared(p: CharacterBody3D, secs := 4.0) -> void: var me = one(); me._runs[p] = [maxf(me._runs.get(p, [0.0])[0], secs), 0.05, me._tall(p)]


## Out of the honey, but the honey isn't off them: it comes off in long drops, fewer and fewer.
func _run_off(dt: float) -> void:
	for p in _runs.keys():
		var r: Array = _runs[p]
		if not is_instance_valid(p) or not p.is_inside_tree(): _runs.erase(p); continue
		if steps.has(p): continue
		r[0] -= dt; r[1] -= dt
		if r[0] <= 0.0: _runs.erase(p); continue
		if r[1] > 0.0 or strings.size() >= STRINGS: continue
		r[1] = randf_range(0.10, 0.22) + 0.35 / maxf(r[0], 0.4) * randf(); var tall: float = r[2]; var from: Vector3 = p.to_global(Vector3(randf_range(-0.20, 0.20), randf_range(0.26, 0.52), randf_range(-0.34, 0.34)) * tall)
		strings.append([p, p.to_local(from), from - Vector3.UP * 0.05, 0.0, clampf(0.034 * tall, 0.018, 0.060) * randf_range(0.7, 1.3), 0.0, Vector3.UP * 0.05, 0.12, p.global_position.y + 0.01, p.velocity * Vector3(0.85, 0, 0.85)])


# ---------------------------------------------------------------- strings

func _stick(p: Node3D, foot: Vector3, tall: float) -> void:
	if strings.size() >= STRINGS: strings.pop_front()
	strings.append([p, p.to_local(foot + Vector3.UP * 0.07) * Vector3(0.55, 1.0, 0.55), foot, 0.0, clampf(0.022 * tall, 0.012, 0.045) * randf_range(0.7, 1.2), 0.0, Vector3.UP * 0.05])


func _pull(dt: float) -> void:
	if _strung == null:
		_strung = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = tube(12, 6); m.instance_count = STRINGS; _strung.multimesh = m; _strung.top_level = true; _strung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _strung.custom_aabb = AABB(Vector3.ONE * -4000, Vector3.ONE * 8000); var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/honey_string.gdshader"); _strung.material_override = paint; add_child(_strung)
	var n := 0; var k := 0
	while k < strings.size():
		var s: Array = strings[k]; s[5] += dt
		if s.size() > 7: s[7] += (2.2 if s[3] <= 0.0 else 9.0) * dt; s[2] += (s[9] - Vector3.UP * s[7]) * dt; if s[2].y < s[8]: s[2].y = s[8]; s[9] = Vector3.ZERO; s[3] = maxf(s[3], 0.45)
		if s[3] > 0.0: s[3] += dt * 2.2
		elif not is_instance_valid(s[0]): s[3] = 0.01
		else: var to: Vector3 = s[0].to_global(s[1]); to.y = maxf(to.y, s[2].y + 0.02); s[6] = to - s[2]
		var way: Vector3 = s[6]; var long := way.length()
		if s[3] <= 0.0 and (long > (1.5 if s.size() < 8 else 0.34) or s[5] > 0.35 and long < 0.12): s[3] = 0.01 if long > 0.12 else 1.0      # (it's snapped, or never came to anything)
		if s[3] >= 1.0: strings.remove_at(k); continue
		var up := way / maxf(long, 0.001); var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized(); _strung.multimesh.set_instance_transform(n, Transform3D(Basis(side, up, side.cross(up)), s[2])); _strung.multimesh.set_instance_color(n, Color.WHITE); _strung.multimesh.set_instance_custom_data(n, Color(long, s[3], s[4], 0.0)); n += 1; k += 1
	_strung.multimesh.visible_instance_count = n


# ---------------------------------------------------------------- splashes

## Honey throws up a crown (honey_splash.gd). Something bursting in mid-air ([air]) only throws lumps.
static func splash(where: Vector3, hard: float, kind := "water", air := false) -> void:
	var me = one(); if not air: ring(where, 0.05 + 0.22 * hard)
	var sfx = _sfx()
	if air or kind != "honey" or hard < 0.12: me._burst(where, hard, kind)
	else: load("res://scripts/liquid/honey_splash.gd").up(where, hard)
	if kind == "honey":
		if sfx: sfx.play("squish", where, -7.0 + 5.0 * hard, 0.55); if hard > 0.3 and not air: sfx.play_stream(load("res://assets/audio/bog/honey_ploop.ogg"), where, -9.0 + 8.0 * hard, 1.45 - 0.55 * hard)
	else:
		(Engine.get_main_loop() as SceneTree).create_timer(0.16).timeout.connect(func(): ring(where, 0.04 + 0.10 * hard))      # (what it throws up comes down again)
		if sfx: sfx.play("plop", where, -8.0 + 8.0 * hard, 1.05 - 0.4 * hard)


## Drops thrown up in a crown: water high and quick, honey low, slow and in lumps.
func _burst(where: Vector3, hard: float, kind: String) -> void:
	if not is_inside_tree() or hard < 0.05: return
	var p: CPUParticles3D
	for q in _bursts: if q[1] == kind and not q[0].emitting: p = q[0]
	if p == null:
		if _bursts.size() >= 10: return
		var sticky := kind == "honey"; p = CPUParticles3D.new(); p.one_shot = true; p.emitting = false; p.explosiveness = 0.95; p.lifetime = 0.9; p.top_level = true; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis = Vector3.UP; p.emission_ring_height = 0.02; p.direction = Vector3.UP; p.gravity = Vector3.DOWN * (9.0 if sticky else 11.0); p.particle_flag_align_y = true; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var ball := SphereMesh.new(); ball.radius = 0.5; ball.height = 1.5; ball.radial_segments = 6; ball.rings = 4; ball.material = drop_paint(kind); p.mesh = ball; var small := Curve.new(); small.add_point(Vector2(0, 0.7)); small.add_point(Vector2(0.3, 1.0)); small.add_point(Vector2(1, 0.0)); p.scale_amount_curve = small; add_child(p); _bursts.append([p, kind])
	var honey := kind == "honey"; p.global_position = where + Vector3.UP * 0.03; p.amount = clampi(int((8 if honey else 14) + 26 * hard), 6, 40); p.emission_ring_radius = 0.10 + 0.45 * hard; p.emission_ring_inner_radius = p.emission_ring_radius * 0.7; p.spread = 24.0 if honey else 32.0; p.initial_velocity_min = (0.8 + 1.4 * hard) * (0.8 if honey else 1.2); p.initial_velocity_max = p.initial_velocity_min * 2.1; p.radial_accel_min = 1.0; p.radial_accel_max = 4.0; p.scale_amount_min = 0.03 if honey else 0.010; p.scale_amount_max = (0.06 if honey else 0.026) * (1.0 + hard); p.restart()


static func drop_paint(kind: String) -> Material:
	if not _paints.has("drop " + kind):
		var m := StandardMaterial3D.new(); m.roughness = 0.08; m.metallic_specular = 0.65; m.albedo_color = Color(0.66, 0.30, 0.05) if kind == "honey" else Color(0.62, 0.78, 0.86, 0.62); m.emission_enabled = kind == "honey"; m.emission = Color(0.4, 0.12, 0.015); m.emission_energy_multiplier = 0.15; m.backlight_enabled = true; m.backlight = Color(0.6, 0.3, 0.08) if kind == "honey" else Color(0.3, 0.35, 0.38)
		if kind != "honey": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paints["drop " + kind] = m
	return _paints["drop " + kind]


## The ripples, the foam: for anything whose shader has them (shaders/running_water.gdshader).
static func fill_in(m: ShaderMaterial) -> ShaderMaterial: m.set_shader_parameter("waves", load("res://assets/textures/liquid/waves.png")); m.set_shader_parameter("foam_tex", load("res://assets/textures/liquid/foam.png")); m.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png")); return m


## "honey", "honey lake" (younger, more gold: for a lot of it), "water".
static func paint(kind: String) -> ShaderMaterial:
	if not _paints.has(kind): var m := ShaderMaterial.new(); m.shader = load("res://shaders/honey_pool.gdshader" if kind.begins_with("honey") else "res://shaders/running_water.gdshader"); _paints[kind] = m; fill_in(m); tell(m); if kind == "honey lake": m.set_shader_parameter("lake", 1.0)
	return _paints[kind]


# ---------------------------------------------------------------- making some

## Lying in something, or (honey) in a fat puddle on the ground. Its top is [deep] over "at" for a puddle; for something that's full, "at" is the top.
static func pool(o := {}) -> Node3D:
	var kind: String = o.get("kind", "honey"); var honey := kind == "honey"; var line: PackedVector2Array = o.get("outline", PackedVector2Array()); var r := RandomNumberGenerator.new(); r.seed = o.get("seed", 1); var filled: bool = o.get("filled", not honey)
	if line.is_empty():
		var radius: float = o.get("radius", 2.0); var a := r.randf() * TAU; var b := r.randf() * TAU; var lumpy: float = o.get("ragged", 0.16)
		for i in 40: var t := TAU * i / 40.0; line.append(Vector2.from_angle(t) * radius * (1.0 + lumpy * (sin(t * 2.0 + a) * 0.6 + sin(t * 3.0 + b) * 0.5 + sin(t * 5.0 + a * 3.0) * 0.25)))
	var mid := Vector2.ZERO; for p in line: mid += p / line.size()
	var reach := 0.0; for p in line: reach = maxf(reach, p.length())
	var high: float = 0.0 if filled else o.get("deep", clampf(reach * 0.09, 0.10, 0.34)); var node := Node3D.new(); node.name = "Honey" if honey else "Water"; node.position = o.get("at", Vector3.ZERO); node.add_to_group("liquid_pool"); node.set_meta("kind", kind); node.set_meta("outline", line); node.set_meta("reach", reach); node.set_meta("level", high)
	# rings from the middle out; near the edge they're closer, and roll over it
	var n := line.size(); var many := clampi(int(reach / 0.32), 4, 16); var across := []; for k in many: across.append((k + 1.0) / (many + 1.0) * 0.90)
	across.append_array([0.94, 0.975, 1.0] if not filled else [0.95, 1.0]); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(t: float, i: int) -> void:
		var p := mid.lerp(line[i], t); var edge := 1.0 - t; var y := high; var n_ := Vector3.UP; var out := (line[i] - mid).normalized()
		if not filled: var lip := clampf(edge * (line[i] - mid).length() / maxf(high * 1.3, 0.01), 0.0, 1.0); y = high * sqrt(maxf(1.0 - pow(1.0 - lip, 2.0), 0.0)) - 0.015; n_ = Vector3(out.x * (1.0 - lip) * 1.2, 0.08 + lip, out.y * (1.0 - lip) * 1.2).normalized()
		st.set_color(Color(0.0, 0.0 if filled or not honey else 1.0, smoothstep(0.80, 1.0, t), 1.0 - t * t * 0.9)); st.set_uv(p); st.set_normal(n_); st.add_vertex(Vector3(p.x, y, p.y))
	put.call(0.0, 0); for t in across: for i in n: put.call(t, i)
	for i in n: st.add_index(0); st.add_index(1 + i if _turns(line) else 1 + (i + 1) % n); st.add_index(1 + (i + 1) % n if _turns(line) else 1 + i)
	for j in across.size() - 1:
		for i in n: var a := 1 + j * n + i; var b := 1 + j * n + (i + 1) % n; for k in ([a, b, a + n, b, b + n, a + n] if not _turns(line) else [b, a, a + n, b, a + n, b + n]): st.add_index(k)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = paint(kind); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 0.5; node.add_child(m); one(); return node


static func _turns(line: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(line)


## Honey that's come over an edge: from [a] to [b] along it, down at most [far], in tongues of different lengths, against whatever's
## behind (away from [out]). The longest ones drip, down to [ground] (leave it out if there's nothing below for it to land on).
static func ooze(a: Vector3, b: Vector3, far: float, out: Vector3, ground := INF, seed_ := 1, thick := 0.09) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var node := Node3D.new(); node.name = "HoneyOoze"; var long := a.distance_to(b); var along := (b - a) / maxf(long, 0.001); out = (out - along * out.dot(along)); out.y = 0.0; out = out.normalized(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tongues := []; var x := r.randf_range(0.0, 0.12)
	while x < long:
		var w := r.randf_range(0.07, 0.17) * (1.0 + 0.25 * far); var l := far * (0.12 + 0.6 * pow(r.randf(), 1.8))
		if r.randf() < 0.24: l = far * r.randf_range(0.85, 1.0)
		tongues.append([x + w * 0.6, w, l]); x += w * r.randf_range(1.1, 2.2)
	var inside := tongues.filter(func(t): return t[0] + t[1] < long)      # (one of them goes all the way)
	(inside if not inside.is_empty() else tongues)[r.randi() % maxi(inside.size(), 1)][2] = far
	var cols := clampi(int(long / 0.035), 8, 260); const LIP := 4; const ROWS := 18; var tall := PackedFloat32Array(); var full := PackedFloat32Array()      # (how far down each column goes, how full it is)
	for i in cols + 1:
		var u := long * i / cols; var l := 0.09 + 0.04 * sin(u * 7.0 + seed_); var f := 0.45
		for t in tongues:
			var q: float = absf(u - t[0]) / t[1]
			if q < 1.0: var c := sqrt(1.0 - q * q); l = maxf(l, t[2] * pow(c, 0.7)); f = maxf(f, 0.35 + 0.65 * c)
		tall.append(l * minf(1.0, sqrt(minf(u, long - u) / 0.12 + 0.03))); full.append(f)
	for k in 2:
		for i in range(1, cols): tall[i] = (tall[i - 1] + tall[i] * 2.0 + tall[i + 1]) / 4.0; full[i] = (full[i - 1] + full[i] * 2.0 + full[i + 1]) / 4.0
	var at := PackedVector3Array(); var bodies := PackedFloat32Array(); var wide := cols + 1
	for j in ROWS + 1:
		for i in wide:
			var u := long * i / cols; var t := maxf(j - LIP, 0.0) / (ROWS - LIP); var y := tall[i] * t; var low := smoothstep(0.02, 0.30, y); var ends := minf(1.0, sqrt(minf(u, long - u) / 0.06 + 0.02)); var body := thick * lerpf(0.55 + 0.25 * full[i], full[i], low) * ends * (1.0 + 0.7 * exp(-pow((tall[i] - y - thick * 1.1) / (thick * 1.2), 2.0)) * smoothstep(0.15, 0.4, tall[i])) * sqrt(maxf(1.0 - pow(maxf(t - 0.80, 0.0) / 0.20, 2.0), 0.0)); var p := a + along * u
			if j < LIP: p += [out * -0.24 + Vector3.DOWN * 0.01, out * -0.17 + Vector3.UP * body * 0.75, out * -0.05 + Vector3.UP * body, out * body * 0.6 + Vector3.UP * body * 0.72][j]
			else: p += out * body - Vector3.UP * y
			at.append(p); bodies.append(body)
	for j in ROWS + 1:
		for i in wide: var k := j * wide + i; var n := (at[k + 1 if i < cols else k] - at[k - 1 if i > 0 else k]).cross(at[k - wide if j > 0 else k] - at[k + wide if j < ROWS else k]).normalized(); st.set_uv(Vector2(long * i / cols, maxf(a.y - at[k].y, 0.0))); st.set_uv2(Vector2(float(j) / ROWS, 1.0 - full[i])); st.set_color(Color(1, 1, 1, bodies[k] / 0.09)); st.set_normal(n); st.set_tangent(Plane(along, 1.0)); st.add_vertex(at[k])
	for j in ROWS: for i in cols: var k := j * wide + i; for q in [k, k + wide, k + 1, k + 1, k + wide, k + wide + 1]: st.add_index(q)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _paints.has("ooze"): var paint_ := ShaderMaterial.new(); paint_.shader = load("res://shaders/honey_ooze.gdshader"); _paints["ooze"] = paint_
	m.material_override = _paints["ooze"]; m.visibility_range_end = 60.0; node.add_child(m)
	if ground != INF:
		var ends_ := []; for t in tongues: if t[2] > far * 0.55 and t[0] < long: ends_.append(a + along * t[0] + out * thick * 0.6 + Vector3.DOWN * (t[2] * 0.93 - 0.07))
		ends_ = ends_.filter(func(e): return e.y > ground + 0.2)
		if not ends_.is_empty(): node.add_child(drips(ends_, ground, "honey", seed_))
	one(); return node


## Honey that's really running, down a wall or over a ledge: along [points] (any number of them), [wide] metres of it, lying on whatever's behind (away from [out]).
## The last point is where it goes in: it spreads there.
static func run(points: Array, wide: float, out: Vector3, seed_ := 1, thick := 0.16) -> Node3D:
	var c := Curve3D.new(); for i in points.size(): var slope: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0; c.add_point(points[i], -slope, slope)
	var long := c.get_baked_length(); var rows := maxi(int(long / 0.13), 8); const COLS := 16; var lump := FastNoiseLite.new(); lump.seed = seed_; lump.frequency = 0.5; var at := PackedVector3Array(); var bodies := PackedFloat32Array(); var sides := PackedVector3Array(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows + 1:
		var s := long * j / rows; var p := c.sample_baked(s); var way := (c.sample_baked(minf(s + 0.05, long)) - c.sample_baked(maxf(s - 0.05, 0.0))).normalized(); var side := out.cross(way).normalized(); var up := way.cross(side).normalized(); if up.dot(out) < 0.0: up = -up
		var w := wide * 0.5 * (1.0 + 0.30 * lump.get_noise_1d(s * 1.6)) * pow(clampf(s / (wide * 1.9), 0.0, 1.0), 0.75) * lerpf(1.0, 0.66, smoothstep(0.2, 0.9, s / long)) * (1.0 + 0.9 * pow(maxf(1.0 - (long - s) / (wide * 0.45), 0.0), 2.0)); var fat := thick * lerpf(1.25, 0.85, s / long) * minf(1.0, s / 0.25 + 0.1)
		for i in COLS + 1:
			var k := 2.0 * i / COLS - 1.0; var body := fat * pow(maxf(1.0 - k * k, 0.0), 0.42) * (1.0 + 0.55 * lump.get_noise_2d(k * w * 5.0 + 30.0, s * 0.5)); at.append(p + side * w * k * (1.0 + 0.10 * lump.get_noise_1d(s * 4.0 + signf(k) * 40.0)) + up * (body - 0.03)); bodies.append(body); sides.append(side); st.set_uv(Vector2(k * w, s)); st.set_uv2(Vector2(clampf(s / long, 0.0, 1.0), absf(k))); st.set_color(Color(1, 1, 1, body / 0.09))
			st.set_normal(up); st.set_tangent(Plane(side, 1.0)); st.add_vertex(at[-1])
	for j in rows: for i in COLS: var k := j * (COLS + 1) + i; for q in [k, k + 1, k + COLS + 1, k + 1, k + COLS + 2, k + COLS + 1]: st.add_index(q)
	st.generate_normals(); var mesh := st.commit(); var node := Node3D.new(); node.name = "HoneyRun"; var m := MeshInstance3D.new(); m.mesh = mesh; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 120.0; node.add_child(m)
	m.material_override = running(); var foot: Vector3 = points[-1]; feet(node, [foot + out * wide * 0.35, foot + out * wide * 0.6])
	return node


## A dribble of honey down something: along [line], lying on it ([outs]: which way is off it, at every point), [fat] metres wide, with a drop hanging at its end.
static func dribble(line: PackedVector3Array, outs: PackedVector3Array, fat: float, seed_ := 1) -> MeshInstance3D:
	const COLS := 8; var many := line.size(); var far := PackedFloat32Array([0.0]); for i in range(1, many): far.append(far[-1] + line[i].distance_to(line[i - 1]))
	var long := far[-1]; var rows := maxi(int(long / (fat * 0.22)), 12); var lump := FastNoiseLite.new(); lump.seed = seed_; lump.frequency = 0.5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var bead := fat * 0.62; var k := 0
	for j in rows + 1:
		var s := long * j / rows; while k < many - 2 and far[k + 1] < s: k += 1
		var t := (s - far[k]) / maxf(far[k + 1] - far[k], 0.0001); var p := line[k].lerp(line[k + 1], t); var out := outs[k].lerp(outs[k + 1], t).normalized(); var side := out.cross(line[k + 1] - line[k]).normalized(); var below := long - s
		var w := fat * 0.5 * (0.62 + 0.75 * exp(-s / (fat * 0.8)) + 0.35 * lump.get_noise_1d(s / fat * 1.3)) * minf(1.0, s / (fat * 0.12) + 0.25); if below < bead * 2.0: w = maxf(w * smoothstep(0.0, bead * 1.5, below), bead * sqrt(maxf(1.0 - pow((below - bead) / bead, 2.0), 0.0)))
		var body := lerpf(0.26, 0.62, smoothstep(bead * 3.2, bead * 0.9, below))
		for i in COLS + 1:
			var x := 2.0 * i / COLS - 1.0; var up := w * body * pow(maxf(1.0 - x * x, 0.0), 0.55); st.set_uv(Vector2(x * w, s)); st.set_uv2(Vector2(s / long, absf(x))); st.set_color(Color(1, 1, 1, clampf(up / 0.09, 0.04, 1.0))); st.set_normal(out); st.set_tangent(Plane(side, 1.0)); st.add_vertex(p + side * x * w + out * (up + 0.004))
	for j in rows: for i in COLS: var q := j * (COLS + 1) + i; for v in [q, q + COLS + 1, q + 1, q + 1, q + COLS + 1, q + COLS + 2]: st.add_index(v)
	st.generate_normals(); var m := MeshInstance3D.new(); m.name = "Dribble"; m.mesh = st.commit(); m.material_override = running(2.2, 0.03, 0.4); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 45.0; return m


## What running honey's painted with. [fat]: how many times thicker it is than COLOR.a says (1 there is 9 cm).
## [backlit]: how much light there is behind it (little, in a cave).
static func running(fat := 1.0, backlit := 0.07, speed := 7.0, sags := 1.0) -> ShaderMaterial:
	var key := "run %.1f %.3f %.1f %.1f" % [fat, backlit, speed, sags]
	if not _paints.has(key):
		var p := ShaderMaterial.new(); p.shader = load("res://shaders/honey_ooze.gdshader"); _paints[key] = p
		var how := {"speed": speed, "fold": 2.0 if speed > 1.0 else 0.35, "drawn": 0.45, "broad": 2.4, "dense": 1.7 * fat, "backlit": backlit, "sags": sags}; for k in how: p.set_shader_parameter(k, how[k])
	return _paints[key]


## Where running honey goes in: rings keep coming off it there (only while somebody's near enough to see).
static func feet(node: Node3D, at: Array) -> void:
	one(); var ear := Timer.new(); ear.wait_time = 0.55 / at.size(); ear.autostart = true; node.add_child(ear)
	ear.timeout.connect(func():
		var cam := node.get_viewport().get_camera_3d(); var here: Vector3 = node.to_global(at[randi() % at.size()])
		if cam and cam.global_position.distance_to(here) < 45.0: ring(here + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), randf_range(0.05, 0.09)))


## An icicle of it, hanging: [long] metres down from [at], [fat] at the top, with a bead at the end that's about to go. It never quite does; put drips() under it for that.
static func hang(at: Vector3, long: float, fat: float, seed_ := 1) -> MeshInstance3D:
	var lump := FastNoiseLite.new(); lump.seed = seed_; lump.frequency = 0.9; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const SIDES := 10; var rows := maxi(int(long / 0.09), 10); var bead := fat * 0.42
	for j in rows + 1:
		var t := float(j) / rows; var y := t * long; var thin := fat * (0.16 + 0.84 * pow(1.0 - t, 2.2)) * (1.0 + 0.35 * lump.get_noise_1d(y * 2.2)); var below := (long - y) / bead
		if below < 2.6: thin = maxf(thin * minf(below, 1.0), bead * sqrt(maxf(1.0 - pow(clampf((below - 0.9) / (0.9 if below < 0.9 else 1.7), -1.0, 1.0), 2.0), 0.0)))
		var mid := Vector3(lump.get_noise_1d(y * 0.9 + 50.0), 0, lump.get_noise_1d(y * 0.9 + 90.0)) * 0.12 * t + Vector3.DOWN * y
		for i in SIDES + 1: var a := TAU * i / SIDES; var way := Vector3(cos(a), 0, sin(a)); st.set_normal(way); st.set_tangent(Plane(Vector3(-sin(a), 0, cos(a)), 1.0)); st.set_uv(Vector2(a * fat, y)); st.set_uv2(Vector2(t * 0.8, 0.0)); st.set_color(Color(1, 1, 1, thin / 0.09)); st.add_vertex(mid + way * thin)
	for j in rows: for i in SIDES: var k := j * (SIDES + 1) + i; for q in [k, k + 1, k + SIDES + 1, k + 1, k + SIDES + 2, k + SIDES + 1]: st.add_index(q)
	st.generate_normals(); var m := MeshInstance3D.new(); m.name = "HoneyIcicle"; m.mesh = st.commit(); m.material_override = running(); m.position = at; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 70.0; one(); return m


## Honey coming off a roof: over the edge from way[0] to way[1], down the slope from way[4] by way[3] and way[2] (the middle of it). A thick lip, strings hanging off that, and the longest ones drip, down to [ground].
static func eaves(way: Array, ground := INF, seed_ := 1) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var a: Vector3 = way[0]; var b: Vector3 = way[1]; var long := a.distance_to(b); var along := (b - a) / maxf(long, 0.01); var out := along.cross(Vector3.UP).normalized(); var mid := (a + b) * 0.5
	var node := ooze(a, b, 0.17, out, INF, seed_, 0.075); node.name = "HoneyEaves"; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ends := []; var x := r.randf_range(0.10, 0.22)
	while x < long - 0.08:                                                          # the strings
		var tall := 0.14 + 0.95 * pow(r.randf(), 2.0); var at := a + along * x + out * 0.045 + Vector3.DOWN * 0.03
		# hang() creates a real unparented node; SurfaceTool only borrows its mesh.
		var strand := hang(at, tall, r.randf_range(0.055, 0.10) * (0.8 + 0.4 * tall), seed_ + int(x * 90.0))
		st.append_from(strand.mesh, 0, Transform3D(Basis.IDENTITY, at))
		strand.free()
		if tall > 0.42: ends.append(at + Vector3.DOWN * (tall - 0.03))
		x += r.randf_range(0.13, 0.42)
	var m := MeshInstance3D.new(); m.name = "Strings"; m.mesh = st.commit(); m.material_override = running(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 60.0; node.add_child(m)
	var lite: bool = load("res://scripts/visual/how_fine.gd").lite
	for q in node.get_children(): if lite and q is GeometryInstance3D: q.visibility_range_end = 36.0
	for i in 0 if lite else maxi(1, roundi(long / 0.62)):                           # and what's on its way down the tiles
		var off := along * ((i + r.randf_range(0.25, 0.75)) / maxi(1, roundi(long / 0.62)) - 0.5) * long * 0.92; var sway := along * r.randf_range(-0.10, 0.10); var top := r.randf_range(0.35, 1.0); var line := PackedVector3Array(); var outs := PackedVector3Array()
		var pts := [mid.lerp(way[3], 0.0) + Vector3.UP * 0.03, way[2], way[3], way[4]]; var up: Vector3 = (pts[3] - pts[0]).cross(along).normalized(); if up.y < 0.0: up = -up
		for k in 7: var u := (1.0 - k / 6.0) * top * 2.999; var n := int(u); line.append((pts[n] as Vector3).lerp(pts[n + 1], u - n) + off + sway * sin(k * 1.3) + up * 0.015); outs.append(up)
		node.add_child(dribble(line, outs, r.randf_range(0.20, 0.42), seed_ + i))
	if ground != INF and not ends.is_empty(): node.add_child(drips(ends, ground, "honey", seed_))
	return node


## A lump of it: it wobbles and sags. [size] is its radius.
static func blob(size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radius = size; ball.height = size * 2.0; ball.radial_segments = 20; ball.rings = 12; m.mesh = ball
	if not _paints.has("blob"): var p := ShaderMaterial.new(); p.shader = load("res://shaders/honey_blob.gdshader"); _paints["blob"] = p
	m.material_override = _paints["blob"]; m.set_instance_shader_parameter("size", size); one(); return m


## Honey spilt on whatever's under [where]: it spreads, lies there being sticky for [lasts] seconds, and soaks away.
static func puddle(parent: Node3D, where: Vector3, radius := 0.7, lasts := 30.0, not_: Array[RID] = []) -> Node3D:
	if not parent.is_inside_tree(): return null
	var hit := parent.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.5, where + Vector3.DOWN * 4.0, 1, not_))
	if hit.is_empty() or hit.normal.y < 0.7: return null
	var old := parent.get_tree().get_nodes_in_group("honey_puddle"); if old.size() >= 6: old[0].remove_from_group("honey_puddle"); old[0].queue_free()
	var p := pool({"kind": "honey", "radius": radius, "deep": clampf(radius * 0.11, 0.04, 0.12), "ragged": 0.3, "seed": randi() % 1000}); p.add_to_group("honey_puddle"); parent.add_child(p); var up: Vector3 = hit.normal; var side := up.cross(Vector3.BACK).normalized(); var turned := Basis(side, up, side.cross(up)); p.global_transform = Transform3D(turned.scaled_local(Vector3(0.25, 1.4, 0.25)), hit.position); var t := p.create_tween()
	t.tween_property(p, "scale", Vector3.ONE, 1.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT); t.tween_interval(lasts); t.tween_property(p, "scale", Vector3(0.7, 0.05, 0.7), 5.0).set_trans(Tween.TRANS_SINE); t.tween_callback(p.queue_free); return p


## Honey that's been spilt, trodden about and left: [spots] of [where (on the floor), how far across it goes], all in one. It only lies there and shines; for some you can put
## your foot in: puddle().
static func spill(spots: Array, seed_ := 1, thick := 0.05) -> MeshInstance3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const N := 26; const ROWS := [0.0, 0.3, 0.55, 0.75, 0.88, 0.96, 1.0]; var first := 0
	for q in spots:
		var at: Vector3 = q[0]; var big: float = q[1]; var a0 := r.randf() * TAU; var a1 := r.randf() * TAU; var long := r.randf_range(1.0, 1.5); var turn := r.randf() * TAU; var fat := thick * clampf(big * 2.2, 0.4, 1.0); var p := PackedVector3Array(); var body := PackedFloat32Array()
		for j in ROWS.size(): for i in N:
			var a := TAU * i / N; var out: float = big * ROWS[j] * lerpf(1.0, 0.80 + 0.16 * sin(a * 2.0 + a0) + 0.13 * sin(a * 3.0 + a1) + 0.09 * sin(a * 7.0 + a0 + a1), ROWS[j]); var c := (Vector2.from_angle(a) * Vector2(long, 1.0 / long) * out).rotated(turn)
			var up: float = fat * pow(1.0 - pow(ROWS[j], 2.6), 0.55) * (0.85 + 0.25 * sin(c.x * 9.0 + a1) * sin(c.y * 8.0 + a0)); p.append(at + Vector3(c.x, up - 0.004, c.y)); body.append(up)
		for j in ROWS.size(): for i in N:
			var k := j * N + i; var n := Vector3.UP if j == 0 else (p[j * N + (i + 1) % N] - p[j * N + (i + N - 1) % N]).cross(p[mini(j + 1, ROWS.size() - 1) * N + i] - p[(j - 1) * N + i]).normalized(); if n.y < 0.0: n = -n
			st.set_normal(n); st.set_tangent(Plane(Vector3.RIGHT, 1.0)); st.set_uv(Vector2(p[k].x, p[k].z) * 0.6); st.set_uv2(Vector2.ZERO); st.set_color(Color(1, 1, 1, clampf(body[k] / 0.09, 0.03, 1.0))); st.add_vertex(p[k])
		for j in ROWS.size() - 1: for i in N: var a := first + j * N + i; var b := first + j * N + (i + 1) % N; for k in [a, b, a + N, b, b + N, a + N]: st.add_index(k)
		first += ROWS.size() * N
	var m := MeshInstance3D.new(); m.name = "HoneySpill"; m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 45.0
	if not _paints.has("spill"): var p := ShaderMaterial.new(); p.shader = load("res://shaders/honey_ooze.gdshader"); p.set_shader_parameter("fold", 0.35); p.set_shader_parameter("dense", 1.5); _paints["spill"] = p
	m.material_override = _paints["spill"]; one(); return m


## Drips from each of [from] down to [to].
static func drips(from: Array, to: float, kind := "honey", seed_ := 1) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var m := MultiMeshInstance3D.new(); m.name = "Drips"; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _drop_mesh(); mm.instance_count = from.size(); var lands := []; var box := AABB(from[0], Vector3.ZERO)
	for i in from.size():
		var at: Vector3 = from[i]; var turn := r.randf_range(4.5, 9.0) if kind == "honey" else r.randf_range(1.3, 4.0); var dice := r.randf(); var fat := r.randf_range(0.035, 0.065) if kind == "honey" else r.randf_range(0.012, 0.020)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at)); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(dice, at.y - to, fat, turn)); box = box.expand(at).expand(Vector3(at.x, to, at.z)); lands.append([at, to, turn, dice, fat, -1])
	m.multimesh = mm; m.custom_aabb = box.grow(0.3); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 45.0
	if not _paints.has("drip " + kind): var p := ShaderMaterial.new(); p.shader = load("res://shaders/liquid_drip.gdshader"); p.set_shader_parameter("thick", 1.0 if kind == "honey" else 0.0); _paints["drip " + kind] = p
	m.material_override = _paints["drip " + kind]; var ear := Timer.new(); ear.wait_time = 0.06; ear.autostart = true; m.add_child(ear); ear.timeout.connect(_landing.bind(m, lands, kind)); one(); return m


## When a drop lands it leaves a ring (if there's anything there to leave it in), and plinks.
static func _landing(m: Node3D, lands: Array, kind: String) -> void:
	var cam := m.get_viewport().get_camera_3d() if m.get_viewport() else null; var near := cam == null or cam.global_position.distance_to(m.to_global(m.custom_aabb.get_center())) < 25.0
	if not near: return
	for q in lands:
		var honey := kind == "honey"; var go := 0.80 if honey else 0.62; var fall: float = q[0].y - q[1]; var reach: float = minf(0.42 if honey else 0.05, fall * 0.7) + q[4] * 0.8; var t: float = fposmod(_me.now / q[2] + q[3], 1.0) * q[2] - go * q[2] - sqrt(maxf(fall - reach, 0.0) / 4.9); var turn := int(_me.now / q[2] + q[3])
		if t < 0.0 or t > 0.3 or q[5] == turn: continue
		q[5] = turn; var at := m.to_global(Vector3(q[0].x, q[1], q[0].z)); ring(at, q[4] * (1.6 if honey else 1.5)); var sfx = _sfx()
		if sfx: sfx.play("plop" if honey else "drip", at, -24.0 if honey else -17.0, randf_range(0.6, 0.8) if honey else randf_range(0.9, 1.4))


## A rope of honey from [from] down to [to], coiling where it lands: on the ground, or on whoever's under it (honey_rope.gd).
static func pour(from: Vector3, to: float, fat := 0.09) -> Node3D: one(); return load("res://scripts/liquid/honey_rope.gd").new().build(from, to, fat)


# ---------------------------------------------------------------- shapes the shaders pull about

static var _shapes := {}
static func tube(rows: int, sides: int) -> ArrayMesh:
	var key := "%d %d" % [rows, sides]
	if not _shapes.has(key): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _tube(st, rows, sides, 0.0, 0); _shapes[key] = st.commit()
	return _shapes[key]


static func _tube(st: SurfaceTool, rows: int, sides: int, which: float, first: int) -> void:
	for j in rows + 1: for i in sides + 1: var a := TAU * i / sides; st.set_uv(Vector2(float(i) / sides, float(j) / rows)); st.set_uv2(Vector2(which, 0)); st.set_normal(Vector3(cos(a), 0, sin(a))); st.add_vertex(Vector3(cos(a) * 0.05, -float(j) / rows, sin(a) * 0.05))
	for j in rows: for i in sides: var a := first + j * (sides + 1) + i; var b := a + sides + 1; for k in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(k)


static func _drop_mesh() -> ArrayMesh:
	if not _shapes.has("drop"): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _tube(st, 12, 8, 0.0, 0); _tube(st, 9, 8, 1.0, 13 * 9); _shapes["drop"] = st.commit()
	return _shapes["drop"]
