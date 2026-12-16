extends Node3D
class_name SkyLife
## Life in the far sky, so the valley never looks frozen:
##  - flocks of Walter's penguins flying in V formation on long loops over the valley and the peaks
##    (low-poly stand-ins this far off: a few dozen triangles, wings flapped in the shader);
##  - sky lanterns drifting up out of the valley city, swaying, and fading as they climb.
##  - now and then one penguin loses the plot: it drops out of formation, tumbles, and comes flapping
##    all the way in to smack into something in town. Far off it's the low-poly stand-in; once it's
##    close it swaps to the full model. If it pops near you there's a bass thump and a rumble.
## Each is one MultiMesh, so a sky full of them costs a couple of draw calls.

const FLOCKS := [   # centre of the loop, radii (x, z), height, speed (rad/s), birds
	[Vector3(0, 0, 150), Vector2(110, 60), 34.0, 0.05, 9],
	[Vector3(-60, 0, 230), Vector2(80, 45), 52.0, -0.045, 7],
	[Vector3(70, 0, 110), Vector2(60, 70), 24.0, 0.06, 5],
	[Vector3(0, 0, -160), Vector2(140, 50), 70.0, -0.035, 9],
	[Vector3(-120, 0, -40), Vector2(40, 90), 48.0, 0.05, 6],
]
const LANTERNS := 60
const LANTERN_TOP := 75.0

var penguins: MultiMeshInstance3D
var lanterns: MultiMeshInstance3D
var birds: Array = []              # where each penguin is (the MultiMesh is write-only headless)
var flocks: Array = []             # {centre, radii, h, speed, n, a}
var lights: Array = []             # {pos, rise, phase}
var t := 0.0
var next_straggle := 30.0
var straggler: Dictionary = {}     # {node, low, full, vel, target, tumble, flock_k}
var out_k := -1                    # the formation slot the straggler left (hidden till it rejoins)
var rejoin := 0.0
var straggles := 0                 # crashes so far (tests)
var went_close := false            # the straggler swapped to its full model (tests)
var last_thump := 0.0              # how hard the last crash shook the nearest player, 0..1 (tests)
var released := 0                  # lanterns let go so far (tests)
var rng := RandomNumberGenerator.new()


func build() -> SkyLife:
	name = "SkyLife"
	rng.seed = 7
	var count := 0
	for f in FLOCKS:
		flocks.append({"centre": f[0], "radii": f[1], "h": f[2], "speed": f[3], "n": f[4], "a": rng.randf() * TAU})
		count += f[4]
	penguins = _instances(penguin_mesh(), count, _bird_shader())
	for i in count:
		penguins.multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.85, 1.2), 0, 0))
	add_child(penguins)
	lanterns = _instances(lantern_mesh(), LANTERNS, _lantern_shader())
	for i in LANTERNS:
		lights.append({})
		_release(i, rng.randf_range(-18.0, LANTERN_TOP - 5.0))     # already scattered up the sky
	add_child(lanterns)
	_step(0.0)
	return self


func _instances(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))   # they move; never cull them wrongly
	return mi


func _process(dt: float) -> void:
	_step(dt)


func _step(dt: float) -> void:
	t += dt
	var k := 0
	for f in flocks:
		f.a += f.speed * dt
		var lead := _loop(f, f.a)
		var ahead := _loop(f, f.a + signf(f.speed) * 0.02)
		var fwd := (ahead - lead).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var bank := -signf(f.speed) * 0.25                               # leaning into the turn
		for i in f.n:
			var row: int = (i + 1) / 2
			var side: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			var at: Vector3 = lead - fwd * row * 2.6 + right * side * row * 2.2
			at.y += sin(t * 0.7 + i * 1.3) * 0.4 - row * 0.3
			var b := Basis.looking_at(fwd, Vector3.UP).rotated(fwd, bank)
			var size := 0.0 if k == out_k else 2.2
			penguins.multimesh.set_instance_transform(k, Transform3D(b.scaled(Vector3.ONE * size), at))
			if birds.size() <= k:
				birds.append(at)
			birds[k] = at
			k += 1
	_straggler(dt)
	var w = get_node_or_null("/root/Wind") if is_inside_tree() else null
	var drift := Vector3(1.2, 0, 0.4)
	if w != null:
		var v: Vector3 = w.at(Vector3(0, 10, 120))
		drift = Vector3(v.x, 0, v.z) * 0.25
	for i in LANTERNS:
		var l: Dictionary = lights[i]
		l.pos += (Vector3(0, l.rise, 0) + drift) * dt
		if l.pos.y > LANTERN_TOP:
			_release(i, -18.0)
			l = lights[i]
		var sway := Vector3(sin(t * 0.9 + l.phase) * 0.35, 0, cos(t * 0.7 + l.phase) * 0.35)
		var fade := clampf((LANTERN_TOP - l.pos.y) / 25.0, 0.0, 1.0)
		var xf := Transform3D(Basis(Vector3(0, 0, 1), sin(t + l.phase) * 0.08).scaled(Vector3.ONE * 1.6), l.pos + sway)
		lanterns.multimesh.set_instance_transform(i, xf)
		lanterns.multimesh.set_instance_custom_data(i, Color(fade, l.phase, 0, 0))


# ------------------------------------------------------------------ the one that falls out

func _main():
	var n := get_parent()
	while n != null and not n.has_method("feel"):
		n = n.get_parent()
	return n


## One penguin peels off the back of a formation and heads for something solid in town.
## [at] picks what it hits (tests); otherwise somewhere near one of the players.
func straggle(at = null) -> bool:
	if not straggler.is_empty() or birds.is_empty():
		return false
	var main = _main()
	var lv = get_parent().level if get_parent() and "level" in get_parent() else null
	if at == null:
		var spots: Array = lv.flock.targets if lv and lv.flock else []
		if spots.is_empty():
			return false
		var near := Vector3.ZERO
		if main and not main.players.is_empty():
			near = main.players[randi() % main.players.size()].pet.global_position
		spots = spots.duplicate()
		spots.sort_custom(func(a, b): return _spot(a).distance_to(near) < _spot(b).distance_to(near))
		at = _spot(spots[randi() % mini(3, spots.size())])
	var k := _tail_bird()
	out_k = k
	var n := Node3D.new(); n.name = "Straggler"
	add_child(n)
	n.global_position = birds[k]
	var low := MeshInstance3D.new(); low.mesh = penguin_mesh(); low.material_override = penguins.material_override
	low.scale = Vector3.ONE * 2.2
	n.add_child(low)
	var full: Node3D = null
	if ResourceLoader.exists("res://assets/models/folk/walter_mini.glb"):
		full = (load("res://assets/models/folk/walter_mini.glb") as PackedScene).instantiate()
		full.scale = Vector3.ONE * 0.55
		full.rotation = Vector3(PI * 0.42, PI, 0)                    # belly down, beak forward
		full.visible = false
		n.add_child(full)
		n.set_meta("penguin", full)
	straggler = {"node": n, "low": low, "full": full, "vel": Vector3(0, -2, 0), "target": at, "tumble": 1.6}
	return true


static func _spot(s) -> Vector3:
	return s.global_position + Vector3(0, 1, 0) if s is Node3D else s


## The last bird in the longest formation (never a leader).
func _tail_bird() -> int:
	var k := 0; var best := 0; var best_n := 0
	for f in flocks:
		if f.n > best_n:
			best_n = f.n; best = k + f.n - 1
		k += f.n
	return best


func _straggler(dt: float) -> void:
	if rejoin > 0.0:
		rejoin -= dt
		if rejoin <= 0.0:
			out_k = -1
	if straggler.is_empty():
		next_straggle -= dt
		if next_straggle <= 0.0 and is_inside_tree():
			next_straggle = rng.randf_range(25.0, 45.0)
			straggle()
		return
	var e := straggler
	var n: Node3D = e.node
	var to: Vector3 = e.target - n.global_position
	if e.tumble > 0.0:                                                 # oops: dropping out, flailing
		e.tumble -= dt
		e.vel += Vector3(0, -9.0, 0) * dt
		n.rotate_object_local(Vector3.FORWARD, dt * 9.0)
		n.rotate_object_local(Vector3.RIGHT, dt * 4.0)
	else:                                                              # then flapping hard, straight at it
		var speed := clampf(to.length() * 0.35, 9.0, 26.0)
		e.vel = e.vel.lerp(to.normalized() * speed + Vector3(sin(t * 5.0), sin(t * 7.0) * 0.6, 0) * 1.5, minf(1.0, 2.5 * dt))
		if e.vel.length() > 0.1:
			n.look_at(n.global_position + e.vel, Vector3.UP)
		if e.full:
			e.full.rotation.z = sin(t * 24.0) * 0.4
	n.global_position += e.vel * dt
	# up close it's the real thing; far off, the cheap one
	var main = _main()
	var near := 1e9
	if main:
		for pl in main.players:
			near = minf(near, pl.pet.global_position.distance_to(n.global_position))
	var close := near < 60.0 and e.full != null
	e.low.visible = not close
	if e.full:
		e.full.visible = close
	went_close = went_close or close
	if to.length() < 0.8 or (e.tumble <= 0.0 and e.vel.dot(to) < 0.0 and to.length() < 3.0):
		_crash(main, near)


func _crash(main, near: float) -> void:
	var n: Node3D = straggler.node
	var at := n.global_position
	straggles += 1
	var lv = get_parent().level if "level" in get_parent() else null
	if lv and lv.flock:
		lv.flock._poof({"node": n, "crash_at": null, "gone": 0.0})       # feathers and a pop
	last_thump = clampf(1.0 - near / 18.0, 0.0, 1.0)
	if last_thump > 0.0:
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.rumble(0.35 + last_thump * 0.65)                          # the bass bumps
		if main:
			main.feel(at, 1.0, 18.0)                                    # and the pad gives a thud
	straggler = {}
	n.queue_free()
	rejoin = 6.0                                                        # a dazed replacement flies back up


func _loop(f: Dictionary, a: float) -> Vector3:
	return f.centre + Vector3(cos(a) * f.radii.x, f.h + sin(a * 2.0) * 4.0, sin(a) * f.radii.y)


## A lantern lets go from a rooftop in the valley city.
func _release(i: int, y: float) -> void:
	var z := rng.randf_range(90.0, 240.0)
	var x := rng.randf_range(-90.0, 90.0) * (0.35 + (z - 62.0) / 260.0)
	lights[i] = {"pos": Vector3(x, y, z), "rise": rng.randf_range(0.7, 1.4), "phase": rng.randf() * TAU}
	released += 1


# ------------------------------------------------------------------ meshes

## A penguin in flight, in a few dozen triangles: black back, white belly, orange beak and feet,
## and two flat flippers (UV.x = 1 at the tips, which the shader flaps).
static func penguin_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var black := Color(0.08, 0.09, 0.12); var white := Color(0.95, 0.96, 1.0); var orange := Color(1.0, 0.55, 0.12)
	var nose := Vector3(0, 0.02, -0.62); var tail := Vector3(0, 0, 0.6)
	var ring: Array = []
	for k in 6:
		var a := TAU * k / 6.0
		ring.append(Vector3(sin(a) * 0.26, cos(a) * 0.22, -0.05))
	for k in 6:
		var a: Vector3 = ring[k]; var b: Vector3 = ring[(k + 1) % 6]
		var col := white if (a.y + b.y) < -0.05 else black
		_tri(st, nose, b, a, col, 0.0)
		_tri(st, tail, a, b, col, 0.0)
	_tri(st, nose + Vector3(-0.05, 0, 0.05), nose + Vector3(0.05, 0, 0.05), nose + Vector3(0, -0.02, -0.14), orange, 0.0)
	for s in [-1.0, 1.0]:
		_tri(st, tail + Vector3(s * 0.08, -0.05, -0.05), tail + Vector3(s * 0.16, -0.06, 0.12), tail + Vector3(s * 0.02, -0.06, 0.1), orange, 0.0)
		var root_f := Vector3(s * 0.22, 0.02, -0.22); var root_b := Vector3(s * 0.22, 0.02, 0.12)
		var tip := Vector3(s * 0.85, -0.02, 0.1)
		st.set_color(black); st.set_uv(Vector2(0, 0)); st.add_vertex(root_f)
		st.set_uv(Vector2(1, 0)); st.add_vertex(tip)
		st.set_uv(Vector2(0, 0)); st.add_vertex(root_b)
		st.set_color(white); st.set_uv(Vector2(0, 0)); st.add_vertex(root_b + Vector3(0, -0.01, 0))
		st.set_uv(Vector2(1, 0)); st.add_vertex(tip + Vector3(0, -0.01, 0))
		st.set_uv(Vector2(0, 0)); st.add_vertex(root_f + Vector3(0, -0.01, 0))
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, u: float) -> void:
	for v in [a, b, c]:
		st.set_color(col); st.set_uv(Vector2(u, 0)); st.add_vertex(v)


## A paper sky lantern: a tapered box, glowing brightest at the open bottom (UV.y).
static func lantern_mesh() -> ArrayMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.34; m.bottom_radius = 0.26; m.height = 0.62
	m.radial_segments = 6; m.rings = 1
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.get_mesh_arrays())
	return am


# ------------------------------------------------------------------ shaders

static func _bird_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 haze = vec3(0.72, 0.76, 0.86);
varying float dist;
void vertex() {
	float flap = sin(TIME * 9.0 * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 6.283);
	VERTEX.y += flap * UV.x * 0.5;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	ALBEDO = mix(COLOR.rgb, haze, smoothstep(80.0, 420.0, dist) * 0.55);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _lantern_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;
varying float fade;
void vertex() {
	fade = INSTANCE_CUSTOM.x;
}
void fragment() {
	// paper glowing orange, brightest down at the flame end
	vec3 c = mix(vec3(0.95, 0.32, 0.08), vec3(1.0, 0.8, 0.42), UV.y) * (1.2 + UV.y * 0.9);
	ALBEDO = c;
	ALPHA = fade * 0.95;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
