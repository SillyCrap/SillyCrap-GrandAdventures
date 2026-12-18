extends Node3D
class_name WeedField
## Alf's Patch: a fenced farm terrace high beyond the Spires. Rows of plants (fan
## leaves, frosted tops) sway in the wind; a faint green haze hangs over them. Wander in and you come over
## a bit giggly (a sparkle, a dopey line), now and then.

var plants: MultiMeshInstance3D
var count := 0
var area: Area3D
var mellowed := 0                   # (tests)
var _inside := {}                   # pet -> time of their last dopey line
# each plant: where it stands, its turn, how flattened it is (0 up .. 1 flat on the ground), which way it
# fell, and a springy bend (pushed aside by whoever's brushing through, wobbling back when they've gone)
var spot: PackedVector2Array
var yaw: PackedFloat32Array
var flat: PackedFloat32Array
var fall: PackedFloat32Array
var bend: PackedVector2Array
var bend_v: PackedVector2Array
var centre := Vector3.ZERO
var whistle_t := -1.0               # >= 0 while Alf's whistle is springing them back up (time since it began)
var whistle_from := Vector2.ZERO
var whistled := 0                   # (tests)


var plot := Rect2()
var remote_recovery := false
var _rest := 0.0
var _dew_clock := 0.0
var _dew_main: Node
var _fence_finish: StandardMaterial3D

func build(terrain, rect: Rect2) -> WeedField:
	plot = rect
	name = "WeedField"
	var rng := RandomNumberGenerator.new(); rng.seed = 420
	var xfs: Array[Transform3D] = []
	var finishes: Array[Color] = []
	var x := rect.position.x + 1.0
	while x < rect.end.x - 0.8:                                             # rows
		var z := rect.position.y + 1.0
		while z < rect.end.y - 0.8:
			var at := Vector3(row_x(x, z, rect) + rng.randf_range(-0.13, 0.13), 0, z + rng.randf_range(-0.14, 0.14))
			at.y = terrain.ground_y(at.x, at.z) + 0.10
			var size_random := rng.randf()
			var row := int(round((x - rect.position.x - 1.0) / 1.60))
			var t := clampf((z - rect.position.y) / rect.size.y, 0.0, 1.0)
			# Keep the exact crop sites and sway IDs. Alternating stages and a thinner
			# cross-row silhouette let the cultivated soil be read between rows.
			var maturity := clampf([0.61, 1.0, 0.76, 0.88, 0.64, 0.95][row % 6] as float
				+ 0.08 * sin(t * TAU + float(row) * 1.3) + (size_random - 0.5) * 0.17, 0.55, 1.06)
			var height_scale := lerpf(0.83, 1.59, (maturity - 0.55) / 0.51)
			var canopy := lerpf(0.76, 1.07, (maturity - 0.55) / 0.51)
			var turn := rng.randf() * TAU
			xfs.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(canopy * 0.87, height_scale, canopy * 1.06)), at))
			var sun_hardening := clampf(maturity - 0.18 + sin(z * 1.07 + x * 0.54) * 0.14, 0.0, 1.0)
			finishes.append(Color(0.93, 0.95, 1.0).lerp(Color(1.09, 0.87, 0.67), sun_hardening))
			spot.append(Vector2(at.x, at.z)); yaw.append(turn)
			z += 1.35
		x += 1.6
	count = xfs.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true                    # (the GL renderer wants both, or it misreads the custom data)
	mm.use_custom_data = true
	mm.mesh = plant_mesh()
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
		mm.set_instance_color(i, finishes[i])
	flat.resize(count); fall.resize(count); bend.resize(count); bend_v.resize(count)
	plants = MultiMeshInstance3D.new()
	plants.multimesh = mm
	plants.material_override = _sway_material()
	add_child(plants)
	_fence(terrain, rect)
	_haze(terrain, rect)
	area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	var mid := Vector3(rect.get_center().x, 0, rect.get_center().y)
	mid.y = terrain.ground_y(mid.x, mid.z) + 1.0
	centre = mid
	bs.size = Vector3(rect.size.x + 2.0, 12.0, rect.size.y + 2.0)
	cs.shape = bs
	area.position = mid
	area.add_child(cs)
	area.body_entered.connect(func(b): if b is Pet: _inside[b] = -100.0; Narrator.tell(self, "patch", b))
	area.body_exited.connect(func(b): _inside.erase(b))
	add_child(area)
	return self


## Wandering through: now and then a sparkle and a dopey line.
func _physics_process(dt: float) -> void:
	_sway(dt)


func _process(dt: float) -> void:
	_dew_clock -= dt
	if _dew_clock <= 0.0:
		_dew_clock = 0.22
		if not is_instance_valid(_dew_main):
			_dew_main = get_tree().root.get_node_or_null("Main")
		if _dew_main != null:
			var day: DayCycle = _dew_main.get("day") as DayCycle
			var sun: DirectionalLight3D = _dew_main.get("sun") as DirectionalLight3D
			if day != null and sun != null:
				_apply_dew(morning_dew(day.t),sun.global_basis.z.normalized())
	var now := Time.get_ticks_msec() / 1000.0
	for p in _inside.keys():
		if not is_instance_valid(p):
			_inside.erase(p)
			continue
		if now - float(_inside[p]) > 12.0:
			_inside[p] = now
			mellowed += 1
			Anime.emote(p, "sparkle", 1.6)
			if p.speech:
				p.speech.say(["Whoa... the snow is, like... breathing.", "Heh. Heh heh.", "Why are my hooves so... far away?",
					"I could really go for some honey right now.", "Everything's... fine. Totally fine."][randi() % 5])

	if remote_recovery and _inside.is_empty() and whistle_t < 0.0 and needs_tending():
		_rest += dt
		if _rest > 38.0:
			whistle_up(centre, false)
			_rest = 0.0
	else:
		_rest = 0.0


# ------------------------------------------------------------------ brushing through, trampling, whistling up

const BRUSH := 1.3                  # how near you have to be to push a plant aside
const TRAMPLE := 1.05               # ...and to squash it, if you're moving

## Plants lean away from anyone pushing through and spring back (with a wobble) once they're past. Run
## through and they get trampled flat, and stay flat, until Alf comes and whistles them back up.
func _sway(dt: float) -> void:
	if count == 0:
		return
	var pushers: Array = []
	for p in _inside.keys():
		if is_instance_valid(p):
			pushers.append(p)
	if pushers.is_empty() and whistle_t < 0.0 and not _moving():
		return
	if whistle_t >= 0.0:
		whistle_t += dt
	var mm := plants.multimesh
	var still_flat := 0
	for i in count:
		var want := Vector2.ZERO
		for p in pushers:
			var at: Vector3 = p.global_position
			var off := spot[i] - Vector2(at.x, at.z)
			var d := off.length()
			if d < BRUSH:
				var away := off / maxf(d, 0.01)
				want += away * (1.0 - d / BRUSH) * 0.9
				var v := Vector2(p.velocity.x, p.velocity.z)
				if d < TRAMPLE and v.length() > 1.2 and flat[i] < 1.0:      # trodden on: down it goes
					if flat[i] == 0.0:
						fall[i] = v.normalized().rotated(yaw[i]).angle()              # (in its own turn)
					flat[i] = minf(1.0, flat[i] + dt * (2.5 if v.length() > 4.0 else 1.6))
		if whistle_t >= 0.0 and flat[i] > 0.0 and whistle_t > spot[i].distance_to(whistle_from) * 0.12:
			flat[i] = maxf(0.0, flat[i] - dt * 1.8)                          # ...and up it springs again
			if flat[i] == 0.0:
				bend_v[i] -= Vector2.from_angle(fall[i]).rotated(-yaw[i]) * 2.5   # with a boing
		if flat[i] > 0.0:
			still_flat += 1
		bend_v[i] += (want - bend[i]) * 60.0 * dt
		bend_v[i] *= exp(-5.0 * dt)
		bend[i] += bend_v[i] * dt
		var lb := bend[i].rotated(yaw[i])                                 # (into the plant's own turn)
		mm.set_instance_custom_data(i, Color(flat[i], lb.x, lb.y, fall[i]))
	if whistle_t > 4.0 or (whistle_t >= 0.0 and still_flat == 0):
		whistle_t = -1.0


func _moving() -> bool:
	for i in count:
		if bend[i].length_squared() > 0.0001 or bend_v[i].length_squared() > 0.0001:
			return true
	return false


## DayCycle's lowest sun is at .5. Condensation peaks shortly after
## that turning point and disappears during the warm climb to midday.
static func morning_dew(t: float) -> float:
	return smoothstep(.38,.535,t)*(1.0-smoothstep(.577,.78,t))


func _apply_dew(amount: float, sunward: Vector3) -> void:
	if plants != null:
		var m := plants.material_override as ShaderMaterial
		m.set_shader_parameter("dew",amount)
		m.set_shader_parameter("sunward_world",sunward)
	if _fence_finish != null:
		_fence_finish.roughness = lerpf(.89,.71,amount)


## Common centerlines for the sculpted beds and the plants themselves.
static func row_x(base_x: float, z: float, rect: Rect2) -> float:
	var along := (z - rect.position.y) / rect.size.y
	return base_x + sin(along * PI) * 0.90 + sin(along * TAU) * 0.26


## A farm cat flattens a little strip; nothing is lost, sold, or removed.
func scuff_at(at: Vector3, motion: Vector3, radius := 1.42) -> int:
	if plants == null or motion.length_squared() < 0.01:
		return 0
	var hits := 0
	var here := Vector2(at.x, at.z)
	var face := Vector2(motion.x, motion.z).angle()
	for i in count:
		if spot[i].distance_squared_to(here) >= radius * radius or flat[i] >= 0.82:
			continue
		flat[i] = 1.0
		fall[i] = face
		bend_v[i] += Vector2.from_angle(face - yaw[i]) * 1.55
		var lean := bend[i].rotated(yaw[i])
		plants.multimesh.set_instance_custom_data(i, Color(flat[i], lean.x, lean.y, fall[i]))
		hits += 1
	return hits


## How many are lying flat.
func trampled() -> int:
	var n := 0
	for f in flat:
		if f > 0.6:
			n += 1
	return n


## Enough of a mess that Alf should come and sort it out.
func needs_tending() -> bool:
	return trampled() >= 4


## Alf's whistle: from where he stands, the flattened plants spring back up, nearest first.
func whistle_up(from: Vector3, play_whistle := true) -> void:
	whistle_from = Vector2(from.x, from.z)
	whistle_t = 0.0
	whistled += 1
	var s = get_node_or_null("/root/Sfx")
	if s and play_whistle:
		var w := whistle_sound()
		for k in 3:
			get_tree().create_timer(k * 0.42, false).timeout.connect(func(): s.play_stream(w, from + Vector3.UP * 1.5, -4.0, [1.0, 1.26, 1.5][k]))


static var _whistle: AudioStreamWAV
## A two-note, sliding whistle (made here, no file).
static func whistle_sound() -> AudioStreamWAV:
	if _whistle:
		return _whistle
	var rate := 22050
	var n := int(rate * 0.38)
	var data := PackedByteArray(); data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var f := 1150.0 + 380.0 * smoothstep(0.0, 0.12, t) + sin(t * 38.0) * 22.0
		ph += TAU * f / rate
		var env := minf(1.0, t / 0.03) * minf(1.0, (0.38 - t) / 0.08)
		var v := (sin(ph) * 0.85 + sin(ph * 2.0) * 0.08 + randf_range(-0.04, 0.04)) * env * 0.5
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	_whistle = AudioStreamWAV.new()
	_whistle.format = AudioStreamWAV.FORMAT_16_BITS
	_whistle.mix_rate = rate
	_whistle.data = data
	return _whistle


# ------------------------------------------------------------------ the plant

## A weed plant, 1 m tall: a stalk, fans of seven pointed leaflets up it, a frosted top.
static func plant_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stalk := Color(0.25, 0.45, 0.18)
	_quad_stalk(st, 0.95, 0.02, stalk)
	var leaf := Color(0.36, 0.63, 0.17)
	for tier in 5:                                                          # pairs of fans, each pair turned a
		var y := 0.18 + tier * 0.15                                          # quarter from the one below; wide,
		var size := 0.56 - tier * 0.072                                        # flat, on stalks reaching out
		for k in 3:
			var yaw := tier * 1.05 + k * TAU / 3.0
			var reach := Basis(Vector3.UP, yaw) * Vector3(0, 0, size * 0.35)
			_petiole(st, Vector3(0, y, 0), Vector3(0, y + 0.05, 0) + reach, stalk)
			_fan(st, Vector3(0, y + 0.05, 0) + reach, yaw, size, leaf.lerp(Color(0.45, 0.78, 0.3), tier * 0.15))
	_cola(st, Vector3(0, 0.84, 0), 0.075, 0.28, Color(0.54, 0.65, 0.24), Color(0.97, 0.71, 0.34))
	st.generate_normals()
	return st.commit()


static func _quad_stalk(st: SurfaceTool, h: float, w: float, col: Color) -> void:
	for k in 2:
		var side := Vector3(w, 0, 0) if k == 0 else Vector3(0, 0, w)
		for v in [-side, side, side + Vector3.UP * h, -side, side + Vector3.UP * h, -side + Vector3.UP * h]:
			st.set_color(col); st.add_vertex(v)


## A fan leaf: nine long, thin leaflets splayed from one point (the middle ones longest), each one feathered
## with fine barbs down both edges, drooping a touch at the tips: soft and feathery rather than spiky.
static func _fan(st: SurfaceTool, at: Vector3, yaw: float, size: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.15)
	for i in 9:
		var a := (i - 4) * 0.36
		var length := size * (1.0 - absf(i - 4) * 0.13)
		var dir := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var droop := Vector3(0, -length * 0.18, 0)
		var tip := at + b * (dir * length + droop)
		var w := length * 0.092
		var spine_mid := at + b * (dir * length * 0.5 + droop * 0.3)
		for v in [at, spine_mid + b * side * w, tip, at, tip, spine_mid - b * side * w]:
			st.set_color(col); st.add_vertex(v)
		for k in 5:                                                         # the feathering: barbs angled to the tip
			var t := 0.2 + k * 0.15
			var on := at + b * (dir * length * t + droop * t * t)
			var out := at + b * (dir * length * (t + 0.13) + droop * t * t)
			var bw := w * (1.9 - t * 1.2)
			var lit := col.lerp(Color(0.6, 0.88, 0.45), 0.25)
			for sgn in [-1.0, 1.0]:
				for v in [on, out + b * side * (bw * sgn), on + b * (dir * length * 0.06)]:
					st.set_color(lit); st.add_vertex(v)


static func _petiole(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var w := Vector3(0, 0.012, 0)
	for v in [a - w, b - w, b + w, a - w, b + w, a + w]:
		st.set_color(col); st.add_vertex(v)


## The top: a lumpy, frosty bud, a few rounded knobs stacked up the stalk with little leaves poking out.
static func _cola(st: SurfaceTool, at: Vector3, r: float, h: float, col: Color, frost: Color) -> void:
	for k in 4:
		var c := at + Vector3(sin(k * 2.1) * r * 0.35, h * k / 4.0, cos(k * 2.1) * r * 0.35)
		var rr := r * (1.0 - k * 0.18)
		var pts := [Vector3(rr, 0, 0), Vector3(-rr, 0, 0), Vector3(0, rr * 1.3, 0), Vector3(0, -rr * 1.1, 0), Vector3(0, 0, rr), Vector3(0, 0, -rr)]
		for f in [[0, 2, 4], [4, 2, 1], [1, 2, 5], [5, 2, 0], [0, 4, 3], [4, 1, 3], [1, 5, 3], [5, 0, 3]]:
			for i in f:
				st.set_color(col.lerp(frost, 0.45 if f[1] == 2 else 0.15)); st.add_vertex(c + pts[i])
		_fan(st, c, k * 1.7, r * 2.2, col.lerp(Color(0.3, 0.6, 0.2), 0.5))


static func _sway_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 plant_skin;
varying vec3 plant_n;
uniform float dew : hint_range(0.0,1.0) = 0.0;
uniform vec3 sunward_world = vec3(0.,1.,0.);
float droplet_hash(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
// INSTANCE_CUSTOM: r = how flat it's been trampled, gb = the springy push aside, a = which way it fell
void vertex() {
	float h = max(VERTEX.y, 0.0);
	float trod = INSTANCE_CUSTOM.r;
	plant_skin = VERTEX;
	plant_n = NORMAL;
	vec2 lean = INSTANCE_CUSTOM.gb + vec2(cos(INSTANCE_CUSTOM.a), sin(INSTANCE_CUSTOM.a)) * trod * 1.45;
	float sway = (sin(TIME * 1.4 + float(INSTANCE_ID) * 0.7) * 0.06 + sin(TIME * 3.1 + float(INSTANCE_ID)) * 0.015) * (1.0 - trod);
	lean += vec2(sway, sway * 0.6);
	float amt = min(length(lean), 1.5);
	if (amt > 0.001) {
		vec2 d = lean / length(lean);
		float a = amt * clamp(0.35 + h * 1.1, 0.0, 1.0);                   // bends more towards the top
		vec3 axis = normalize(vec3(d.y, 0.0, -d.x));
		float c = cos(a), s = sin(a);
		VERTEX = VERTEX * c + cross(axis, VERTEX) * s + axis * dot(axis, VERTEX) * (1.0 - c);
		NORMAL = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
	}
	VERTEX.y = max(VERTEX.y, 0.03);                                        // (lying on the snow, not in it)
	COLOR.rgb *= 1.0 - trod * 0.25;
}
void fragment() {
	float near = smoothstep(0.9, 2.6, -VERTEX.z);                         // leaves in the camera's face fade out
	if (near < 1.0 && fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) > near) {
		discard;
	}
	float root = smoothstep(0.10,0.82,plant_skin.y);
	float ribs = sin(plant_skin.x * 31.0 + plant_skin.z * 19.0 + plant_skin.y * 7.1);
	float facets = sin(plant_skin.x * 80.0 - plant_skin.z * 91.0) * sin(plant_skin.y * 75.0);
	ALBEDO = COLOR.rgb * mix(vec3(.72,.78,.63),vec3(1.02,1.01,.83),root) * (.88 + ribs*.08 + facets*.043);
	EMISSION = COLOR.rgb * 0.023 * root;
	vec3 coords=plant_skin*31.5;
	vec3 cells=floor(coords);
	float seed=droplet_hash(cells);
	vec2 local=fract(coords.xz)-vec2(.23+seed*.53,.24+droplet_hash(cells+13.3)*.50);
	float radius=.12+seed*.12;
	float rim_aa=max(.025,length(fwidth(coords.xz))*.62);
	float open_leaf=smoothstep(.24,.74,abs(normalize(plant_n).y))*smoothstep(.18,.51,plant_skin.y);
	float bead=(1.-smoothstep(radius-rim_aa,radius+rim_aa,length(local)))
		*step(.60,seed)*open_leaf*dew*(1.-smoothstep(.23,.82,rim_aa));
	float wet=dew*root*(.15+open_leaf*.27);
	ROUGHNESS = mix(mix(.81,.64,root),.17,max(bead*.90,wet*.52));
	SPECULAR = .29+wet*.16+bead*.38;
	// Bright white pinpricks only at grazing sunrise angles, not emissive dots.
	vec3 light_dir=normalize((VIEW_MATRIX*vec4(sunward_world,0.)).xyz);
	vec3 half_ray=normalize(VIEW+light_dir);
	vec3 dome=normalize(NORMAL+vec3(local.x,-local.y,0.)*.92);
	float sparkle=pow(max(dot(dome,half_ray),0.),18.)*bead;
	EMISSION += vec3(.72,.85,.80)*sparkle*.19;
	ALBEDO *= 1.-wet*.14;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


# ------------------------------------------------------------------ the fence, the sign, the haze

func _fence(terrain, rect: Rect2) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(.59,.44,.30)
	wood.albedo_texture = Mats.wood_texture()
	var grain := Mats.painted("planks_n")
	wood.normal_texture = grain if grain != null else Mats.fiber_finish(false).normal_texture
	wood.normal_enabled = wood.normal_texture != null
	wood.normal_scale = .62
	wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	wood.roughness = .89
	_fence_finish = wood
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]; var b: Vector2 = corners[(i + 1) % 4]
		var n := int(a.distance_to(b) / 2.0)
		for k in n + 1:
			var p := a.lerp(b, float(k) / maxf(n, 1))
			if i == 3 and k == n / 2:
				continue                                                    # (a gap to walk in by)
			var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.12, 1.0, 0.12); pm.material = wood
			post.mesh = pm
			post.position = Vector3(p.x, terrain.ground_y(p.x, p.y) + 0.45, p.y)
			add_child(post)
	var sp := Vector2(rect.position.x - 0.5, rect.get_center().y + 1.6)      # a little board on a post by the gap
	var gy: float = terrain.ground_y(sp.x, sp.y)
	var board := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.06, 0.55, 1.2); bm.material = wood
	board.mesh = bm
	board.position = Vector3(sp.x, gy + 1.25, sp.y)
	board.rotation.x = 0.06
	add_child(board)
	var stake := MeshInstance3D.new(); var km := BoxMesh.new(); km.size = Vector3(0.1, 1.2, 0.1); km.material = wood
	stake.mesh = km
	stake.position = Vector3(sp.x + 0.05, gy + 0.55, sp.y)
	add_child(stake)
	var sign := Label3D.new()
	sign.text = "ALF'S HONEYWEED FARM\n(keep out, man)"
	sign.font_size = 48; sign.pixel_size = 0.0035; sign.outline_size = 8
	sign.modulate = Color(0.8, 1.0, 0.6)
	sign.position = Vector3(-0.04, 0, 0)
	sign.rotation.y = -PI * 0.5
	board.add_child(sign)


func _haze(terrain, rect: Rect2) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(rect.size.x * 0.5, 0.4, rect.size.y * 0.5)
	var c := rect.get_center()
	p.position = Vector3(c.x, terrain.ground_y(c.x, c.y) + 1.2, c.y)
	p.gravity = Vector3(0, 0.05, 0)
	p.initial_velocity_min = 0.05; p.initial_velocity_max = 0.2
	p.scale_amount_min = 1.5; p.scale_amount_max = 3.0
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = WindFx.puff_texture()
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.7, 1.0, 0.7, 0.0)); ramp.add_point(0.4, Color(0.75, 1.0, 0.75, 0.09))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.8, 1.0, 0.8, 0.0))
	p.color_ramp = ramp
	add_child(p)
