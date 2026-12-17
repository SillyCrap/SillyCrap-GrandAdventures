extends RefCounted
class_name BeeChamberFeeders
## Two unplayable, render-only honey gutters connect existing roof plunge
## bowls to the lake. Existing ponds, sticky behavior, and the dry route stay as-is.

const WEST := [
	Vector2(-21.28,5.52), Vector2(-19.8,5.34), Vector2(-17.20,4.42),
	Vector2(-15.06,3.92), Vector2(-13.46,2.81), Vector2(-10.78,1.80), Vector2(-8.72,1.46),
]
const REAR_EAST := [
	Vector2(14.37,-17.36), Vector2(14.62,-16.16), Vector2(13.53,-14.71),
	Vector2(12.12,-13.94), Vector2(11.91,-12.65), Vector2(10.21,-11.23),
	Vector2(7.76,-7.92), Vector2(6.20,-6.32),
]
const TAPS := [7, 9]
const U_BANDS := 6
const SPOKES := 64
const LIQUID := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform sampler2D normal_water : hint_normal, repeat_enable, filter_linear_mipmap;
varying float thickness;
varying float end_blend;
varying float pool_fade;

void vertex() {
	thickness = COLOR.r;
	end_blend = COLOR.g;
	pool_fade = COLOR.b;
	float along = UV.y;
	float swell = sin(along * 2.6 - TIME * 3.5) * 0.009 + cos(along * 4.2 - TIME * 2.6) * 0.007;
	VERTEX.y += swell * thickness * pool_fade;
}
void fragment() {
	float t = TIME;
	vec2 uv = vec2(UV.x, UV.y * 0.69 - t * 0.56);
	vec2 n = texture(normal_water, uv * vec2(0.93, 0.58)).rg * 2.0 - 1.0;
	float fres = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.1);
	float ripple = texture(normal_water,uv * vec2(3.17,0.73)).r;
	float folds = sin(UV.x * 21.0 + ripple * 3.9 + sin(UV.y * 1.2 - t * 1.33) * 0.91);
	float thread = smoothstep(0.44,0.95,folds) * smoothstep(0.33,0.71,ripple);
	float edge_dist = min(UV.x,1.0 - UV.x);
	float active_fringe = smoothstep(0.03,0.16,edge_dist + n.x * 0.035);
	vec3 shallow = vec3(0.83,0.45,0.065);
	vec3 dark = vec3(0.48,0.214,0.022);
	ALBEDO = mix(shallow,dark,thickness * 0.67) * (0.88 + thread * 0.27);
	NORMAL = normalize(NORMAL + vec3(n.x * 0.20, n.y * 0.095,0.0) * active_fringe);
	EMISSION = vec3(1.0,0.57,0.105) * (0.099 + fres * 0.11 + thread * 0.132);
	SPECULAR = 0.52;
	ROUGHNESS = mix(0.29,0.17,thickness) - thread * 0.036;
	CLEARCOAT = 0.34;
	ALPHA = active_fringe * end_blend * pool_fade * (0.77 + fres * 0.16);
}
"""

const TRANSITION := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float phase = 0.0;
void fragment() {
	vec2 p = (UV-0.5) * 2.0;
	p.x *= 1.48;
	float r = length(p);
	float advance = fract(r * 2.38 - TIME * 0.83 + phase);
	float rim = smoothstep(0.59,0.83,advance) - smoothstep(0.86,0.96,advance);
	float broken = 0.66 + 0.34 * sin(p.x * 7.0 + sin(p.y * 7.7 + phase));
	float softness = smoothstep(0.11,0.29,r) * (1.0-smoothstep(0.59,0.96,r));
	ALBEDO = vec3(0.92,0.54,0.16);
	ALPHA = rim * softness * broken * 0.15;
}
"""

static var _liquid: ShaderMaterial
static var _transition: ShaderMaterial


static func dress(chamber: Node3D, center: Vector3, lake: MeshInstance3D = null) -> void:
	var root := Node3D.new()
	root.name = "HoneyLakeFeederRuns"
	root.position = center
	chamber.add_child(root)
	var edge := _lake_outline(lake, center)
	_run(root, WEST, 0, edge)
	_run(root, REAR_EAST, 1, edge)


static func _strand_material() -> ShaderMaterial:
	if _liquid == null:
		var sh := Shader.new()
		sh.code = LIQUID
		_liquid = ShaderMaterial.new()
		_liquid.shader = sh
		_liquid.set_shader_parameter("normal_water",Valley.CHAMBER_HONEY._normal_texture())
	return _liquid


## The lake is supplied by Valley. Read its rendered perimeter instead of
## assuming its playable/historical radius, so both channels connect across edits.
static func _lake_outline(lake: MeshInstance3D, center: Vector3) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	radii.resize(SPOKES)
	if lake == null or not lake.mesh is ArrayMesh:
		radii.fill(10.5)
		return radii
	var mesh := lake.mesh as ArrayMesh
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in vertices:
		var rel := lake.transform * p - center # Both lake and center are chamber-local, before tree entry.
		var pos := Vector2(rel.x,rel.z)
		var spoke := posmod(roundi(atan2(pos.y,pos.x)*float(SPOKES)/TAU),SPOKES)
		radii[spoke] = maxf(radii[spoke],pos.length())
	for i in range(SPOKES):
		if radii[i] < 1.0:
			var max_r := 0.0
			for off in [-3,-2,-1,1,2,3]:
				max_r = maxf(max_r,radii[posmod(i+off,SPOKES)])
			radii[i] = max_r if max_r > 1.0 else 10.5
	return radii


static func _edge_at(p: Vector2, edge: PackedFloat32Array) -> float:
	var t := fposmod(atan2(p.y,p.x)*float(SPOKES)/TAU,float(SPOKES))
	var i := floori(t)
	return lerpf(edge[i],edge[(i+1)%SPOKES],t-float(i))


static func _run(root: Node3D, route: Array, kind: int, edge: PackedFloat32Array) -> void:
	var pts := _sample_curve(route, TAPS[kind])
	var run := _make_surface()
	var rocks := _make_surface()
	var stream := PackedVector3Array()
	var outline_a := PackedVector3Array()
	var outline_b := PackedVector3Array()
	var markers := PackedVector2Array()
	var uv_v := 0.0
	var impact := Vector2.ZERO
	var done := false
	var base_width := 0.70 if kind == 0 else 0.49
	for i in range(pts.size()):
		var p := pts[i]
		var before := pts[maxi(0,i-1)]
		var after := pts[mini(i+1,pts.size()-1)]
		var tangent := (after-before).normalized()
		var across := Vector2(-tangent.y,tangent.x)
		var t := float(i)/float(pts.size()-1)
		if i > 0:
			uv_v += p.distance_to(before)
		var outside_lake := p.length() - _edge_at(p,edge)
		var lake_blend := smoothstep(-0.45,0.47,outside_lake)
		var skim_pool := _side_pool_mask(p,kind)
		var open := 0.7 + 0.24 * sin(uv_v*0.71+kind) + 0.127 * cos(uv_v*2.62)
		var delta := 1.0 - smoothstep(0.0,2.6,outside_lake)
		var width := base_width * (0.92 + open * 0.37 + delta * 0.65)
		# The visually eroded bed stays just above the unchanged flat collider.
		# Where a basin already has honey, dip beneath it rather than stack two faces.
		var water_y := lerpf(0.044,0.117,1.0-t) + 0.015*sin(uv_v*1.62+float(kind))
		water_y = lerpf(0.036,water_y,lake_blend)
		water_y = lerpf(0.026,water_y,skim_pool)
		var fringe := smoothstep(0.0,0.15,t) * smoothstep(-1.11,-0.34,outside_lake)
		if not done and outside_lake < -0.19:
			impact = p
			impact -= tangent * 0.06
			done = true
		for j in range(U_BANDS + 1):
			var f := float(j) / float(U_BANDS)
			var side := (f * 2.0 - 1.0)
			var wiggle := 1.0 + sin(uv_v * 1.32 + float(kind) + side * 2.32) * 0.128
			var q := p + across * width * side * wiggle
			var core := 1.0 - smoothstep(0.18,1.0,absf(side))
			stream.append(Vector3(q.x,water_y + core*0.018,q.y))
			markers.append(Vector2(fringe,skim_pool))
		outline_a.append(Vector3(p.x,water_y,p.y))
		outline_b.append(Vector3(across.x,width,across.y))
		for j in range(U_BANDS+1):
			var col := float(j) / float(U_BANDS)
			var core := 1.0 - smoothstep(0.18,1.0,absf(col*2.0-1.0))
			var idx := i * (U_BANDS+1) + j
			run.set_uv(Vector2(col,uv_v))
			run.set_color(Color(core,markers[idx].x,markers[idx].y))
			run.add_vertex(stream[idx])
	for i in range(pts.size()-1):
		for j in range(U_BANDS):
			var a := i * (U_BANDS+1) + j
			for idx in [a,a+U_BANDS+1,a+1,a+1,a+U_BANDS+1,a+U_BANDS+2]:
				run.add_index(idx)
		# Intermittent split slate at the sides, not two straight rails.
		if i % 2 == 0 and i+2 < pts.size():
			for side in [-1.0,1.0]:
				_bank(rocks,outline_a,outline_b,i,side,kind,edge)
	_finish(root,run,"SeepingWestHoneyRun" if kind==0 else "NarrowRearHoneyRun",_strand_material())
	var shale := StandardMaterial3D.new()
	shale.vertex_color_use_as_albedo = true
	shale.vertex_color_is_srgb = true
	shale.cull_mode = BaseMaterial3D.CULL_DISABLED
	shale.roughness = 0.92
	_finish(root,rocks,"WestRunFracturedShale" if kind==0 else "RearRunFracturedShale",shale)
	if done:
		_ripple(root,impact,kind)


static func _sample_curve(route: Array, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(route.size()-1):
		var a: Vector2 = route[maxi(0,i-1)]
		var b: Vector2 = route[i]
		var c: Vector2 = route[i+1]
		var d: Vector2 = route[mini(route.size()-1,i+2)]
		for j in range(steps):
			pts.append(b.cubic_interpolate(c,a,d,float(j)/float(steps)))
	pts.append(route[-1])
	return pts


static func _side_pool_mask(p: Vector2, kind: int) -> float:
	if kind != 0:
		return 1.0
	return smoothstep(2.72,4.32,p.distance_to(Vector2(-17.85,4.7)))


static func _make_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _bank(st: SurfaceTool, bed: PackedVector3Array, widths: PackedVector3Array,
		i: int, side: float, kind: int, edge: PackedFloat32Array) -> void:
	var p0 := bed[i]
	var p2 := bed[i+2]
	var mid := (p0+p2)*0.5
	var mid_xz := Vector2(mid.x,mid.z)
	if mid_xz.length() < _edge_at(mid_xz,edge)+0.46 or i < 4:
		return
	if _side_pool_mask(Vector2(mid.x,mid.z),kind) < 0.44 or int((i+kind*3)*1.5+side*0.13) % 4 == 0:
		return
	var a := widths[i]
	var b := widths[i+2]
	var h := 0.08 + 0.11 * (0.5 + 0.5*sin(i * 0.75 + side + kind))
	var a_out := Vector3(a.x,0,a.z) * side
	var b_out := Vector3(b.x,0,b.z) * side
	var q0 := Vector3(p0.x,0.016,p0.z) + a_out * a.y * 0.96
	var q1 := Vector3(p2.x,0.015,p2.z) + b_out * b.y * 0.95
	var q2 := Vector3(p0.x,0.025,p0.z) + a_out * (a.y + h * 1.95)
	var q3 := Vector3(p2.x,0.025,p2.z) + b_out * (b.y + h * 1.34)
	var raised := (q0+q1+q2+q3)*0.25 + Vector3.UP * h
	var shade := Color(0.25,0.229,0.194).lerp(Color(0.43,0.37,0.29),0.5+0.5*sin(i*1.39+kind))
	_face(st,q0,q1,raised,shade.darkened(0.19))
	_face(st,q1,q3,raised,shade)
	_face(st,q3,q2,raised,shade.lightened(0.07))
	_face(st,q2,q0,raised,shade)


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for p: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)


static func _finish(root: Node3D, st: SurfaceTool, label: String, surface: Material) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.material_override = surface
	mesh.layers = Valley.CAVE_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh)


static func _ripple(root: Node3D, impact: Vector2, kind: int) -> void:
	if _transition == null:
		var sh := Shader.new()
		sh.code = TRANSITION
		_transition = ShaderMaterial.new()
		_transition.shader = sh
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.15 if kind == 0 else 1.62,2.28 if kind == 0 else 1.69)
	var ripple := MeshInstance3D.new()
	ripple.name = "FeederRings_%d" % kind
	ripple.mesh = quad
	ripple.position = Vector3(impact.x,0.127,impact.y)
	ripple.rotation.y = atan2(impact.x,impact.y)
	ripple.layers = Valley.CAVE_LAYER
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ripple.material_override = _transition
	ripple.set_instance_shader_parameter("phase",float(kind)*0.42)
	root.add_child(ripple)
