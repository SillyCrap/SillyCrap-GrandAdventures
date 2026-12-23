extends Node3D
## The bee cave has a cold. That's where all the honey comes from (the owner: "almost like the cave sneezed from time to time").
## Every couple of minutes, while somebody's about to see it, it breathes in: the haze and the lanterns lean towards it, the comb glows up,
## the bees get out while they can. Then it goes. Lumps of honey fly out over the lake and land on whatever's there: in the lake, on the
## boardwalks, on roofs, on you. The blast goes across the bog after them and takes anybody who's in the way with it.
##
## honey_bog.gd puts it in. sneeze_now() sets it off. In a game over the network the host's cave sneezes, and says so in state().

signal sneezed

const LAND := preload("res://scripts/world/bog_land.gd")
const TOWN := preload("res://scripts/world/bog_town.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const STIR := preload("res://scripts/buildings/stir.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const LIP := Vector3(-181.8, -26.6, -127.0)      # where it all comes out
const ACHOO := 4.75                               # how long it takes to get there
const CLIP := 3.15                                # and where in the recording it does
const LONG := 26.0                                # then everything's landed, run off, and quiet again
const FAST := 24.0                                # the blast (m/s)
const REACH := 62.0
const FALL := 9.0
const SPARE := 1.7                                # it never aims at you: this close to you, though

var count := 0
var t := -1.0                                     # since it started breathing in; less than nothing: nothing's going on
var _wait := 0.0
var _look := 0.0
var _poke := 0.0
var _hit := {}                                    # who the blast has been past
var _lumps := []                                  # [node, speed, how long, how big]
var _bees: MultiMeshInstance3D
var _dice := RandomNumberGenerator.new()
var _bog: Node3D


static func on(bog: Node3D) -> Node3D: var me = new(); me.name = "CaveCold"; me._bog = bog; bog.add_child(me); return me


func _ready() -> void: add_to_group(&"cave_cold"); _wait = randf_range(22.0, 40.0)


func sneeze_now(at := 0.0, which := -1) -> void:
	count = which if which >= 0 else count + 1; t = at; _hit.clear(); _dice.seed = count * 977 + 5; _swarm()
	if at < 0.4: var s := _sfx(); if s: s.rumble_at(LIP, 0.35, 70.0)
	if at < ACHOO: get_tree().create_timer(maxf(ACHOO - CLIP - at, 0.01), false, true).timeout.connect(func(): if t >= 0.0 and _sfx(): _sfx().play_stream(load("res://assets/audio/bog/cave_sneeze.ogg"), LIP, 6.0, 1.0, &"SFX", 95.0, 18.0))


## For the guests: which sneeze this is, and how far into it.
func state() -> Array: return [count, snappedf(t, 0.05)]
func follow(row: Array) -> void: if row.size() > 1 and int(row[0]) != count and float(row[1]) >= 0.0: sneeze_now(float(row[1]), int(row[0]))


func _physics_process(dt: float) -> void:
	if t < 0.0: _idle(dt); return
	var was := t; t += dt; var haze = _bog.haze if _bog else null; var glow = _bog.cave.glow if _bog and _bog.get("cave") else null
	if t < ACHOO:
		var k := smoothstep(0.2, 3.9, t); for hitch in [2.62, 3.32]: k += 0.22 * maxf(0.0, 1.0 - absf(t - hitch) / 0.22)      # (ah... ah...)
		if haze: haze.breath(minf(k, 1.0))
		if glow: glow.light_energy = 2.8 + 5.0 * k
		_poke -= dt
		if _poke <= 0.0: _poke = 0.30; _lean(-0.5 * k, LIP.z + randf_range(4.0, 26.0))
		for p in _about(16.0): if not p.puppet and not p.frozen: p.velocity += ((LIP - p.global_position) * Vector3(1, 0, 1)).normalized() * 2.4 * k * dt * 10.0 * (1.0 - p.global_position.distance_to(LIP) / 16.0)
	elif was < ACHOO: _go()
	else:
		var front := (t - ACHOO) * FAST
		if front < REACH + 8.0:
			_poke -= dt
			if _poke <= 0.0: _poke = 0.12; _lean(1.1 * (1.0 - 0.7 * front / REACH), LIP.z + front)
			_blast(front)
		if glow: glow.light_energy = move_toward(glow.light_energy, 2.8, dt * 3.0)
	_fly(dt); _buzz()
	if t > LONG and _lumps.is_empty(): t = -1.0; _wait = randf_range(85.0, 150.0); if _bees: _bees.visible = false


## Nobody to see it, no sneeze. (On a guest's machine it's the host's cave that decides.)
func _idle(dt: float) -> void:
	_look -= dt
	if _look > 0.0: return
	_look = 0.5; var main := get_tree().current_scene; var net = main.get("net") if main else null; if net and net.is_guest(): return
	if get_tree().get_nodes_in_group("pet").any(func(p): return p is Pet and p.controlled and p.global_position.distance_to(LIP + Vector3(0, 0, 32)) < 48.0): _wait -= 0.5
	if _wait <= 0.0: sneeze_now()


func _about(reach: float) -> Array: return get_tree().get_nodes_in_group("pet").filter(func(p): return p is Pet and is_instance_valid(p) and p.global_position.distance_to(LIP) < reach and p.global_position.z > LIP.z - 9.0)


## Everything that hangs or grows leans: to the cave, or (much more) away from it.
func _lean(hard: float, z: float) -> void:
	var at := Vector3(LIP.x + randf_range(-15.0, 15.0), DECK + 1.6, z); STIR.poke(at, Vector3(0.12 * hard, 0.05 * absf(hard), hard))
	if absf(hard) > 0.3: load("res://scripts/land/life.gd").poke(Vector3(at.x, LAND.HONEY + 0.4, at.z), Vector3(0, 0, hard) * 1.6)
const DECK := LAND.HONEY + 1.05


func _go() -> void:
	sneezed.emit(); if _bog and _bog.haze: _bog.haze.breath(0.0); _bog.haze.sneeze()
	if _bog and _bog.get("cave") and _bog.cave.glow: _bog.cave.glow.light_energy = 9.0
	var s := _sfx(); if s: s.rumble_at(LIP, 0.9, 80.0)
	for p in _about(REACH): if p.controlled and not p.puppet: _jolt(p, 0.55 if p.global_position.distance_to(LIP) < 30.0 else 0.25)
	var who := _about(REACH).filter(func(p): return p.controlled)
	for at in _targets(who): _throw(at, _dice.randf_range(0.22, 0.50))
	for i in 5 if FINE.lite else 12: _throw(LIP + Vector3(_dice.randf_range(-11, 11), HONEY_DROP, _dice.randf_range(5, 19)), _dice.randf_range(0.07, 0.15))
	get_tree().call_group(&"bog_frog", &"bless", LIP); get_tree().call_group(&"lily_pads", &"gust", LIP, 3.4)
	if not who.is_empty(): get_tree().create_timer(3.2, false).timeout.connect(func(): if is_instance_valid(who[0]): Narrator.tell(self, "cave_sneeze", who[0]))
const HONEY_DROP := LAND.HONEY - LIP.y


## Out over the lake mostly; a few on the walks, where they stay for a while; one close to each player, never right on top of them.
func _targets(who: Array) -> Array:
	var out := []; var many := 5 if FINE.lite else 9
	for i in many: var far := _dice.randf_range(9.0, 52.0); var wide := _dice.randf_range(-0.42, 0.42); out.append(Vector3(LIP.x + sin(wide) * far, LAND.HONEY, LIP.z + cos(wide) * far))
	for name_ in ["CaveWalk", "CaveWalk", "EastWalk", "TeaWalk"]: var line: Array = TOWN.WALKS[name_][0]; var i := _dice.randi_range(0, line.size() - 2); var q: Vector2 = line[i].lerp(line[i + 1], _dice.randf()); out.append(Vector3(q.x, DECK, q.y))
	for p in who.slice(0, 5): var side := Vector2.from_angle(_dice.randf() * TAU) * _dice.randf_range(SPARE, SPARE + 1.6); if p.global_position.z > LIP.z + 6.0: out.append(p.global_position + Vector3(side.x, 0, side.y))
	return out


func _throw(at: Vector3, size: float) -> void:
	var from := LIP + Vector3(_dice.randf_range(-4.0, 4.0), _dice.randf_range(-2.0, 1.2), 0.0); var way := at - from; var long := 0.75 + way.length() / FAST * _dice.randf_range(0.85, 1.15)
	var node := LIQUID.blob(size); node.top_level = true; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(node); node.global_position = from; _lumps.append([node, way / long + Vector3.UP * 0.5 * FALL * long, 0.0, size])


func _fly(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	for q in _lumps.duplicate():
		var node: MeshInstance3D = q[0]; var from := node.global_position; q[1] += Vector3.DOWN * FALL * dt; q[2] += dt; var to: Vector3 = from + q[1] * dt; var v: Vector3 = q[1]
		if q[2] > 8.0 or to.y < LAND.HONEY - 6.0: _lumps.erase(q); node.queue_free(); continue
		var side := v.cross(Vector3.UP).normalized(); var along := v.normalized(); var pull := 1.0 + minf(v.length() * 0.028, 0.75); node.global_transform = Transform3D(Basis(side / sqrt(pull), along * pull, side.cross(along) / sqrt(pull)), to)      # (drawn out long by going so fast)
		var pool: Array = LIQUID.under(to)
		if not pool.is_empty() and to.y <= pool[1] and from.y > pool[1] - 0.6:
			LIQUID.splash(Vector3(to.x, pool[1], to.z), clampf(q[3] * 1.9, 0.10, 1.0), pool[0]); _lumps.erase(q); node.queue_free(); continue
		if q[2] < 0.25: continue
		var ray := PhysicsRayQueryParameters3D.create(from, to + along * q[3] * 0.5, 1 | 2 | 4); var hit := space.intersect_ray(ray)
		if not hit.is_empty(): _splat(hit, v, q[3]); _lumps.erase(q); node.queue_free()


## It's landed on something that isn't honey.
func _splat(hit: Dictionary, v: Vector3, size: float) -> void:
	var at: Vector3 = hit.position; var n: Vector3 = hit.normal; LIQUID.splash(at, clampf(size * 1.7, 0.1, 0.9), "honey", true); var s := _sfx()
	if hit.collider is Pet:
		var p: Pet = hit.collider; if not p.puppet: LIQUID.smeared(p, 4.0); if size > 0.2: p.gusted(v * Vector3(1, 0, 1), 4.0); return
		return
	if size < 0.2: return
	if s: s.play_stream(load("res://assets/audio/bog/honey_squelch.ogg"), at, -2.0, randf_range(0.7, 0.9))
	if n.y > 0.7: LIQUID.puddle(self, at + Vector3.UP * 0.1, size * 1.7, 28.0)
	elif absf(n.y) < 0.5:                                                          # a wall: it slides down that
		var out := (n * Vector3(1, 0, 1)).normalized(); var down := size * 5.0; var run: Node3D = LIQUID.run([at + Vector3.UP * size * 0.7 + out * 0.03, at + out * 0.05, at + Vector3.DOWN * down * 0.5 + out * 0.03, at + Vector3.DOWN * down + out * 0.01], size * 2.4, out, randi() % 99, size * 0.4); add_child(run)
		run.scale = Vector3(1, 1, 1); var tween := run.create_tween(); tween.tween_interval(20.0); tween.tween_property(run, "position", -out * size * 0.7, 6.0); tween.tween_callback(run.queue_free)


## The blast gets to somebody: right at the mouth it has them over, further down it's a good shove.
func _blast(front: float) -> void:
	for p in _about(REACH):
		if _hit.has(p) or p.global_position.distance_to(LIP) > front: continue
		_hit[p] = true; var way: Vector3 = (p.global_position - LIP) * Vector3(1, 0, 1); var far := way.length(); way = (way.normalized() + Vector3(0, 0, 0.6)).normalized()
		if p.puppet or p.frozen or p.get("fainted") or Wind.indoors(p.global_position) or p.global_position.y > LIP.y + 9.0: continue
		if far < 13.0: LIQUID.smeared(p, 4.5)
		p.gusted(way, lerpf(7.5, 1.6, clampf(far / REACH, 0.0, 1.0)))


func _jolt(p, secs: float) -> void:
	var main := get_tree().current_scene; if main == null or not main.get("players") is Array: return
	for pl in main.players: if pl.pet == p and pl.cam and pl.cam.has_method("shake"): pl.cam.shake(secs)


# ---------------------------------------------------------------- the bees

const SWARM := 18
## They know what's coming: out they go, all over the place, and back in when it's over.
func _swarm() -> void:
	if _bees == null:
		_bees = MultiMeshInstance3D.new(); _bees.name = "Bees"; _bees.top_level = true; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _bee(); mm.instance_count = SWARM; _bees.multimesh = mm; _bees.custom_aabb = AABB(Vector3(-205, -33, -140), Vector3(48, 16, 48)); _bees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bees.visibility_range_end = 60.0
		var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/tiny_bee.gdshader"); _bees.material_override = paint; add_child(_bees); for i in SWARM: mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	_bees.visible = true; _buzz()


func _where(i: int, at: float) -> Vector3:
	var own := fmod(i * 0.618, 1.0); var out := smoothstep(0.6 + own * 1.8, 2.2 + own * 2.2, at) * (1.0 - smoothstep(15.0 + own * 4.0, 19.0 + own * 5.0, at)); var a := i * 2.4 + at * (1.1 + own * 0.8)
	var far := Vector3(LIP.x + sin(i * 2.4) * (5.0 + 8.0 * own), LIP.y - 0.5 + 2.5 * sin(i * 1.7), LIP.z + 8.0 + 12.0 * own)
	return Vector3(DOOR.x, DOOR.y, DOOR.z).lerp(far, out) + Vector3(cos(a * 2.0), 0.5 * sin(a * 3.1), sin(a * 1.6)) * (0.5 + 1.6 * out)
const DOOR := Vector3(-181.0, -27.8, -137.5)


func _buzz() -> void:
	if _bees == null or not _bees.visible: return
	for i in SWARM:
		var at := _where(i, t); var way := _where(i, t + 0.06) - at; _bees.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(way if way.length() > 0.001 else Vector3.FORWARD, Vector3.UP).scaled(Vector3.ONE * 1.5), at))


## A bee you'd hardly see the shape of: a striped body and two wings (UV.x: which bit; the shader beats the wings).
static func _bee() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); const R := 7; const S := 8; var k := 0
	for j in R + 1:
		var a := PI * j / R; for i in S + 1: var b := TAU * i / S; var n := Vector3(sin(a) * cos(b), sin(a) * sin(b), -cos(a)); st.set_normal(n); st.set_uv(Vector2(0.0, float(j) / R)); st.add_vertex(n * Vector3(0.055, 0.055, 0.095)); k += 1
	for j in R: for i in S: var q := j * (S + 1) + i; for v in [q, q + 1, q + S + 1, q + 1, q + S + 2, q + S + 1]: st.add_index(v)
	for side in [-1.0, 1.0]:
		for p in [Vector3(0.02, 0.05, -0.03), Vector3(0.17, 0.06, -0.07), Vector3(0.19, 0.06, 0.02), Vector3(0.03, 0.05, 0.03)]: st.set_normal(Vector3.UP); st.set_uv(Vector2(side, absf(p.x) / 0.19)); st.add_vertex(p * Vector3(side, 1, 1))
		for v in [0, 1, 2, 0, 2, 3]: st.add_index(k + v)
		k += 4
	return st.commit()


func _sfx() -> Node: return get_node_or_null("/root/Sfx")
