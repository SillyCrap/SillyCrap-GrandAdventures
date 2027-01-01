extends Node3D
class_name WaterFx
## Splashes, for water and for honey, where something falls into something.
##  - splash(): where a fall lands. Droplets thrown up and out (they arc and drop back), rings of foam
##    spreading out across the pool and fading, and (for water) a mist rolling off it. Honey is slow and heavy:
##    fat globs that barely leave the surface, thick rings, no mist, a glossy shine.
##  - Drips: a drop gathers at a tip, stretches, lets go, falls, and plops into whatever's below with a ring
##    and a tiny crown of droplets (and a little sound, if you're close).
## Everything here is a CPUParticles3D or a shader on a quad: cheap enough to scatter about.

const WATER := {"drop": Color(0.73, 0.87, 0.97, 0.74), "ring": Color(0.89, 0.95, 0.99), "speed": 1.0}
const HONEY := {"drop": Color(0.77, 0.38, 0.074, 1.0), "ring": Color(1.0, 0.88, 0.58), "speed": 0.28}

var kind := "water"
var width := 2.0
var drips: Array = []               # {tip: Vector3, floor_y: float, t: float, every: float, drop: Node3D, falling: bool, v: float}
var plops := 0                      # (tests) how many drips have landed
var rings: Array = []               # little rings spreading where drips landed: [node, age]


## A splash where a fall of [kind] ("water" or "honey") [w] wide comes down, facing [face] (the way the fall
## runs out across the pool, for the throw of the droplets).
static func splash(parent: Node3D, at: Vector3, w: float, kind_ := "water", face := Vector3.FORWARD, sound := true) -> WaterFx:
	var fx := WaterFx.new()
	fx.kind = kind_; fx.width = w
	fx.name = "Splash"
	fx.position = at
	parent.add_child(fx)
	fx._droplets(face)
	fx._foam()
	if kind_ == "water":
		fx._mist()
	if sound:
		var s = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Sfx")
		if s:
			s.loop_at("waterfall_loop" if kind_ == "water" else "stream_loop", fx, -8.0 if kind_ == "water" else -18.0)
	return fx


## A low, directional spray at a river rapid. The channel material supplies
## the trailing foam: no waterfall mist, expanding quads or per-frame solver.
static var _current_drop: Mesh
static func _rapid_beads() -> Mesh:
	if _current_drop == null:
		var bead := SphereMesh.new()
		bead.radius = 0.035; bead.height = 0.07; bead.radial_segments = 5; bead.rings = 2
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.72, 0.86, 0.94)
		material.roughness = 0.28
		bead.material = material
		_current_drop = bead
	return _current_drop


static func current_spray(parent: Node3D, at: Vector3, span: float, downstream: Vector3, speed: float) -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.name = "RapidSpray"
	spray.position = at
	spray.rotation.y = atan2(downstream.x, downstream.z)
	spray.amount = 14
	spray.lifetime = 0.52
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(span * 0.45, 0.015, 0.48)
	spray.direction = Vector3(0.0, 0.64, 1.0).normalized()
	spray.spread = 23.0
	spray.gravity = Vector3(0.0, -8.5, 0.0)
	spray.initial_velocity_min = speed * 0.52
	spray.initial_velocity_max = speed * 0.81
	spray.scale_amount_min = 0.50
	spray.scale_amount_max = 1.22
	spray.mesh = _rapid_beads()
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spray)
	return spray


## Shared rapid bead mesh, one very small short-lived crown. The river owns the pool.
static func hoof_spray() -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.name = "WetHoofSpray"
	spray.emitting = false
	spray.one_shot = true
	spray.explosiveness = 1.0
	spray.amount = 5
	spray.lifetime = 0.35
	spray.direction = Vector3(0,0.91,0.28).normalized()
	spray.spread = 51.0
	spray.gravity = Vector3(0,-9.8,0)
	spray.initial_velocity_min = 0.73
	spray.initial_velocity_max = 1.48
	spray.scale_amount_min = 0.47
	spray.scale_amount_max = 0.86
	spray.mesh = _rapid_beads()
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return spray


## A spot where drops keep gathering and falling: from [tip] down onto [floor_y], one every [every] seconds or so.
static func dripper(parent: Node3D, kind_ := "honey") -> WaterFx:
	var fx := WaterFx.new()
	fx.kind = kind_; fx.name = "Drips"
	parent.add_child(fx)
	return fx


func _init() -> void:
	add_to_group(&"far_rest_props")


func add_drip(tip: Vector3, floor_y: float, every := 3.0) -> void:
	var drop := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.09 if kind == "honey" else 0.05; sm.height = sm.radius * 2.0
	sm.radial_segments = 8; sm.rings = 4
	sm.material = _drop_material()
	drop.mesh = sm
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.position = tip
	drop.scale = Vector3.ZERO
	add_child(drop)
	drips.append({"tip": tip, "floor_y": floor_y, "t": randf() * every, "every": every, "drop": drop, "falling": false, "v": 0.0})


func _process(dt: float) -> void:
	for d in drips:
		var drop: Node3D = d.drop
		if not d.falling:
			d.t += dt
			var grow := clampf(d.t / d.every, 0.0, 1.0)                 # gathering at the tip, then stretching
			drop.scale = Vector3(grow, grow * (1.0 + grow * (1.2 if kind == "honey" else 0.5)), grow)
			drop.position = d.tip - Vector3(0, grow * (0.12 if kind == "honey" else 0.05), 0)
			if d.t >= d.every:
				d.falling = true; d.v = 0.0
		else:
			d.v += 9.8 * dt
			drop.position.y -= d.v * dt
			drop.scale = Vector3(0.8, 1.5, 0.8) if kind == "honey" else Vector3(0.7, 1.4, 0.7)
			if drop.position.y <= d.floor_y:
				_plop(Vector3(drop.position.x, d.floor_y, drop.position.z))
				d.falling = false; d.t = 0.0; d.every = randf_range(2.0, 4.5) if kind == "honey" else randf_range(0.8, 2.0)
				drop.scale = Vector3.ZERO; drop.position = d.tip
	for r in rings.duplicate():                                          # the rings from landed drips
		r[1] += dt
		var k: float = r[1] / (1.6 if kind == "honey" else 0.9)
		var n: MeshInstance3D = r[0]
		n.scale = Vector3.ONE * (0.2 + k * (1.1 if kind == "honey" else 0.8))
		n.set_instance_shader_parameter("fade", 1.0 - k)
		if k >= 1.0:
			n.queue_free(); rings.erase(r)


## A drip landing: a ring spreading on the surface, a little crown of droplets, a plop.
func _plop(at: Vector3) -> void:
	plops += 1
	var ring := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); q.orientation = PlaneMesh.FACE_Y
	ring.mesh = q; ring.material_override = _ring_material()
	ring.position = to_local(at) + Vector3(0, 0.03, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	rings.append([ring, 0.0])
	var crown := CPUParticles3D.new()
	crown.one_shot = true; crown.emitting = true; crown.explosiveness = 1.0
	crown.amount = 6 if kind == "honey" else 8; crown.lifetime = 0.6 if kind == "honey" else 0.45
	crown.direction = Vector3.UP; crown.spread = 35.0
	crown.initial_velocity_min = 0.6 * (0.6 if kind == "honey" else 1.0); crown.initial_velocity_max = 1.4 * (0.6 if kind == "honey" else 1.0)
	crown.gravity = Vector3(0, -9.8, 0)
	crown.scale_amount_min = 0.5; crown.scale_amount_max = 1.0
	crown.mesh = _bead_mesh(0.03 if kind == "water" else 0.04)
	crown.position = to_local(at)
	add_child(crown)
	get_tree().create_timer(1.2, false).timeout.connect(crown.queue_free)
	var s = get_node_or_null("/root/Sfx")
	if s:
		var cam := get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_to(at) < 18.0:
			s.play("plop" if kind == "honey" else "drip", at, -14.0, randf_range(0.85, 1.15))


# ------------------------------------------------------------------ the splash's parts

func _droplets(face: Vector3) -> void:
	var p := CPUParticles3D.new(); p.name = "Droplets"
	var honey := kind == "honey"
	p.amount = 18 if honey else 60
	p.lifetime = 1.4 if honey else 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(width * 0.45, 0.05, 0.3)
	p.direction = (Vector3.UP * 1.6 + face.normalized() * 0.6).normalized()
	p.spread = 22.0 if honey else 42.0
	p.initial_velocity_min = 0.44 if honey else 2.2
	p.initial_velocity_max = 1.0 if honey else 4.2
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.4
	p.mesh = _bead_mesh(0.07 if honey else 0.045)
	add_child(p)


## Foam (or honey) rings: a few quads that spread out from where the fall lands and fade, over and over.
func _foam() -> void:
	for k in 3:
		var ring := MeshInstance3D.new(); ring.name = "Ring%d" % k
		var q := QuadMesh.new(); q.size = Vector2(width * 2.4, width * 2.4); q.orientation = PlaneMesh.FACE_Y
		ring.mesh = q
		var m := _spread_material().duplicate() as ShaderMaterial
		m.set_shader_parameter("offset", k / 3.0)
		ring.material_override = m
		ring.position.y = 0.04 + k * 0.005
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)


func _mist() -> void:
	var mist := CPUParticles3D.new(); mist.name = "Mist"
	mist.amount = 30; mist.lifetime = 2.6
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; mist.emission_box_extents = Vector3(width * 0.5, 0.1, 0.6)
	mist.direction = Vector3(0, 1, 0); mist.spread = 55.0; mist.gravity = Vector3(0, 0.25, 0)
	mist.initial_velocity_min = 0.5; mist.initial_velocity_max = 1.4
	mist.scale_amount_min = 0.9; mist.scale_amount_max = 2.2
	var curve := Curve.new(); curve.add_point(Vector2(0, 0.4)); curve.add_point(Vector2(0.4, 1.0)); curve.add_point(Vector2(1, 1.3))
	mist.scale_amount_curve = curve
	var grad := Gradient.new(); grad.set_color(0, Color(1, 1, 1, 0.35)); grad.set_color(1, Color(1, 1, 1, 0.0))
	mist.color_ramp = grad
	var q := QuadMesh.new(); q.size = Vector2(1.0, 1.0)
	q.material = _water_mist_material()
	mist.mesh = q
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.position.y = 0.3
	mist.add_to_group(&"waterfall_wet_mist") # live authored plume, no collider/property changes
	add_child(mist)


static var _mist_finish: ShaderMaterial
static func _water_mist_material() -> ShaderMaterial:
	if not _mist_finish:
		var shader:=Shader.new()
		shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, skip_vertex_transform;
uniform float mist_density : hint_range(0.,1.) = .14;
void vertex() {
	// Face only the currently rendered viewport. Read scale and center
	// from each CPU particle, without the engine's textured particle
	// billboard variant that produced black disks in Compatibility.
	vec3 center=MODELVIEW_MATRIX[3].xyz;
	vec2 size=vec2(length(MODELVIEW_MATRIX[0].xyz),length(MODELVIEW_MATRIX[1].xyz));
	VERTEX=center+vec3(VERTEX.xy*size,0.0);
}
void fragment() {
	vec2 q=(UV-.5)*2.0;
	float soft=1.0-smoothstep(.08,1.0,dot(q,q));
	ALBEDO=vec3(.85,.92,.96);
	ALPHA=soft*soft*COLOR.a*mist_density;
}
"""
		_mist_finish=ShaderMaterial.new()
		_mist_finish.shader=shader
	return _mist_finish


# ------------------------------------------------------------------ looks

static var _dot: Texture2D
static func _soft_dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 64; t.height = 64
		_dot = t
	return _dot


func _bead_mesh(r: float) -> Mesh:
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0; sm.radial_segments = 6; sm.rings = 3
	sm.material = _drop_material()
	return sm


static var _mats := {}
func _drop_material() -> Material:
	var key := "drop_" + kind
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		var c: Color = (HONEY if kind == "honey" else WATER)["drop"]
		m.albedo_color = c
		m.roughness = 0.05 if kind == "honey" else 0.15
		m.metallic_specular = 1.0 if kind == "honey" else 0.6
		if kind == "honey":
			m.emission_enabled = true; m.emission = Color(0.86, 0.46, 0.098); m.emission_energy_multiplier = 0.16
			m.clearcoat_enabled = true; m.clearcoat = 0.6; m.clearcoat_roughness = 0.12
		else:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


## Rings that keep spreading out from the middle and fading (foam on water; thick slow rings on honey).
func _spread_material() -> ShaderMaterial:
	var key := "spread_" + kind
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 tint = vec3(1.0);
uniform float speed = 1.0;
uniform float offset = 0.0;
uniform float thick = 0.06;
uniform bool water_foam = false;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float k = fract(TIME * speed * 0.55 + offset);              // how far this ring has spread
	float front = k*.95;
	if (!water_foam) {
		float a = atan(p.y,p.x);
		front += .035*sin(a*3.0+k*4.2)+.015*cos(a*7.0-k*3.3);
	}
	float ring = 1.0 - smoothstep(0.0, thick + k * 0.05, abs(r - front));
	float broken = smoothstep(0.25, 0.65, vn(vec2(atan(p.y, p.x) * 3.0, r * 6.0 - TIME * speed)));
	float churn = (1.0 - smoothstep(0.0, 0.35, r)) * (0.5 + 0.5 * vn(p * 7.0 + TIME * speed * 2.0));   // white water right under it
	ALBEDO = tint;
	float rim = ring * (1.0 - k) * mix(0.5, 1.0, broken);
	if (water_foam) {
		// Break up the ring and feather its outside; honey keeps its dense ring.
		rim *= mix(0.20, 0.86, broken);
		churn *= mix(0.40, 0.78, broken);
	} else {
		rim *= .21+.86*broken;
		churn *= .28;
	}
	ALPHA = clamp(rim + churn * 0.75, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r));
}
"""
		var m := ShaderMaterial.new(); m.shader = sh
		var t: Dictionary = HONEY if kind == "honey" else WATER
		m.set_shader_parameter("tint", Vector3(t.ring.r, t.ring.g, t.ring.b))
		m.set_shader_parameter("speed", t.speed)
		m.set_shader_parameter("thick", 0.1 if kind == "honey" else 0.043)
		m.set_shader_parameter("water_foam", kind == "water")
		_mats[key] = m
	return _mats[key]


## One ring, faded by hand (instance "fade"), for a drip landing.
func _ring_material() -> ShaderMaterial:
	var key := "ring_" + kind
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 tint = vec3(1.0);
instance uniform float fade = 1.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = 1.0 - smoothstep(0.0, 0.12, abs(r - 0.8));
	ALBEDO = tint;
	ALPHA = ring * fade * 0.9;
}
"""
		var m := ShaderMaterial.new(); m.shader = sh
		var t: Dictionary = HONEY if kind == "honey" else WATER
		m.set_shader_parameter("tint", Vector3(t.ring.r, t.ring.g, t.ring.b))
		_mats[key] = m
	return _mats[key]
