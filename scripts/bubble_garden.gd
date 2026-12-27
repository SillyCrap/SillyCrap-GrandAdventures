extends Node3D
## Built only during a visit. Cloud radii in pads drive both drawing and bounce.
const FILM := preload("res://shaders/bubble_film.gdshader")
const HUES := ["ff506f","ff9835","ffe85b","5ae199","40d9ff","6470ff","cd6dff"]
const pads := [
	Vector4(0,-4,7,5.8), Vector4(-6,-1,-1,4.2), Vector4(6,1,-2,4.0),
	Vector4(0,5,-10,4.6),Vector4(-12,5,-6,3.6),Vector4(12,7,5,3.9),
	Vector4(-13,-5,9,4.4),Vector4(14,-6,-8,4.8),Vector4(6,-11,13,4.6),
	Vector4(-3,-12,-10,6.1),Vector4(-4,4,14,3.8),Vector4(3,11,1,4.4),
	Vector4(0,-17,1,6.1),Vector4(-8,12,6,3.9),Vector4(-1,12,-13,3.4)
]
var pillows: Array[Node3D] = []
var pearls: MultiMeshInstance3D
var pearl_shapes: Array[Transform3D] = []
var missing := {}
var orbs: Array[Node3D] = []
var squash := PackedVector2Array()
var clock := 0.0
var replica:=false
var _wire_initialized:=false
var bead := SphereMesh.new()
var soap := ShaderMaterial.new()
var shine := StandardMaterial3D.new()


func _mesh(shape: Mesh, mat: Material, label: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = shape
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _batch(at: Array, mat: Material, label: String) -> MultiMeshInstance3D:
	var cloud := MultiMeshInstance3D.new()
	cloud.name = label
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = bead
	multi.instance_count = at.size()
	for i in at.size():
		multi.set_instance_transform(i,at[i])
	cloud.multimesh = multi
	cloud.material_override = mat
	add_child(cloud)
	return cloud


func _ball(at: Vector3, size: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(size),at)


func plant() -> void:
	name = "PocketSky"
	bead.radius = 1.
	bead.height = 2.
	bead.radial_segments = 16
	bead.rings = 9
	soap.shader = FILM
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color("fff4b8")
	var sphere := SphereMesh.new()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 64
	sphere.rings = 36
	var sky := ShaderMaterial.new()
	sky.shader = Shader.new()
	sky.shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled, cull_front;
varying vec3 dir;
void vertex(){dir=VERTEX;}
void fragment(){
	vec3 d=normalize(dir);
	vec3 c=mix(vec3(.67,.39,.84),vec3(1.,.78,.63),smoothstep(-.55,.02,d.y));
	c=mix(c,vec3(.11,.61,1.),smoothstep(-.04,.36,d.y));
	c=mix(c,vec3(.042,.12,.56),smoothstep(.27,.92,d.y));
	float sun=max(0.,dot(d,normalize(vec3(-.49,.33,-.81))));
	ALBEDO=c+vec3(1.,.69,.39)*(pow(sun,9.)*.45+pow(sun,140.)*.55+smoothstep(.997,.999,sun));
}"""
	_mesh(sphere,sky,"ApricotSky").scale = Vector3.ONE*92.
	var shell := soap.duplicate() as ShaderMaterial
	shell.set_shader_parameter("envelope",true)
	shell.render_priority = -5
	_mesh(sphere,shell,"GreatSoapBubble").scale = Vector3.ONE*25.
	_clouds()
	_rainbow(Vector3(0,-7,-15.2),15.8,.12)
	_rainbow(Vector3(-9,-9,6),12.5,-1.29)
	_rainbow(Vector3(9,-3,7),11.7,.96)
	var globe := SphereMesh.new()
	globe.radius = 1.
	globe.height = 2.
	globe.radial_segments = 32
	globe.rings = 18
	for i in 42:
		var orb := _mesh(globe,soap,"Pinball")
		orb.scale = Vector3.ONE*(.76+.52*(.5+.5*cos(i*1.73)))
		orbs.append(orb)
		orb.position = _path(i,0.)
	var little := pearl_shapes
	for i in 110:
		var theta := i*2.4
		var height := sin(5.4*i)
		var r := sqrt(1.-height*height)
		var at := Vector3(r*cos(theta),height,r*sin(theta))*(19.+4.*sin(i*1.13))
		little.append(_ball(at,Vector3.ONE*(.12+.33*absf(sin(7.2*i)))))
	pearls = _batch(little,soap,"DriftingPearls")


func _clouds() -> void:
	var soft := ShaderMaterial.new()
	soft.shader = Shader.new()
	soft.shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 n;
void vertex(){n=MODEL_NORMAL_MATRIX*NORMAL;}
void fragment(){
	vec3 normal=normalize(n);
	float light=dot(normal,normalize(vec3(-.35,.87,-.35)));
	vec3 color=mix(vec3(.39,.36,.78),vec3(.71,.81,1.),smoothstep(-.92,.12,light));
	color=mix(color,vec3(1.,.982,.91),smoothstep(-.03,.58,light));
	float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),3.);
	ALBEDO=mix(color,vec3(1.,.83,.93),rim*.56);
}"""
	var banks := []
	for i in 49:
		var angle := TAU*i/24. + floorf(i/24.)*.39
		var r := 49.+9.*cos(i*3.72)
		var bank := Vector3(r*cos(angle),-15.+11.*sin(i*3.1)+floorf(i/24.)*14.,r*sin(angle))
		for j in 7:
			var p := bank+Vector3(6.*sin(i+2.4*j),j*.83,5.*cos(2.4*j))
			banks.append(_ball(p,Vector3(9.-j*.56,4.+2.*sin(i+j),8.-j*.58)))
	for i in 28:
		banks.append(_ball(Vector3(cos(i*2.4)*i,-33.,sin(i*2.4)*i),Vector3(10.,6.,10.)))
	_batch(banks,soft,"CloudSea")
	for pad: Vector4 in pads:
		var pieces := [_ball(Vector3(0,.5,0),Vector3(1.,.47,1.))]
		for i in 13:
			var d := Vector3(cos(TAU*i/13.),0,sin(TAU*i/13.))
			var r := .32+.076*sin(i*2.54+pad.x)
			pieces.append(_ball(d*.71+Vector3.UP*.46,Vector3(r,.36+.102*cos(1.43*i+pad.z),r)))
		for i in 6:
			var d := Vector3(cos(TAU*i/6.),0,sin(TAU*i/6.))
			pieces.append(_ball(d*.395+Vector3.UP*.60,Vector3(.397,.39+.055*cos(i*1.74+pad.z),.397)))
		var pillow := _batch(pieces,soft,"Pillow")
		pillow.position = Vector3(pad.x,pad.y-pad.w*.51,pad.z)
		pillow.scale = Vector3(pad.w,pad.w*.51,pad.w)
		pillows.append(pillow)
		squash.append(Vector2.ZERO)


func _rainbow(base: Vector3, radius: float, yaw: float) -> void:
	var ribbon := SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in HUES.size():
		var r := radius-j*.265
		var c := Color(HUES[j])
		for i in 52:
			var a := Vector3(cos(PI*i/52.),sin(PI*i/52.),0)
			var b := Vector3(cos(PI*(i+1)/52.),sin(PI*(i+1)/52.),0)
			c.a = .72*smoothstep(.0,6.,minf(i,51-i))
			for p in [a*r,b*r,a*(r-.27),a*(r-.27),b*r,b*(r-.27)]:
				ribbon.set_color(c)
				ribbon.add_vertex(p)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = -3
	var arc := _mesh(ribbon.commit(),mat,"PrismArc")
	arc.position = base
	arc.rotation.y = yaw


func _path(i: int,t: float) -> Vector3:
	var angle := i*2.4+t*(.16 if i%2==0 else -.125)
	var r := 4.5+fmod(i*3.67,12.)
	return Vector3(r*cos(angle),-10.5+fmod(i*4.7,24.)+sin(t*.93+i*1.77)*1.24,r*sin(angle))


func press(index: int, impact: float) -> void:
	if replica:return
	squash[index] = Vector2(squash[index].x,-clampf(impact*.49,6.,11.))


func pop_near(chest: Vector3) -> Vector3:
	if replica:return Vector3.INF
	for orb in orbs:
		if orb.visible and chest.distance_squared_to(orb.position)<pow(orb.scale.x+.56,2.):
			orb.hide()
			_spray(orb.position)
			var regrow := orb.create_tween()
			regrow.tween_interval(3.5)
			var size := orb.scale
			orb.scale = Vector3.ONE*.02
			regrow.tween_callback(orb.show)
			regrow.tween_property(orb,"scale",size,.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			return orb.position
	if chest.length_squared() > 13.5*13.5:
		var point := pearls.transform.affine_inverse()*chest
		for i in pearl_shapes.size():
			var tf := pearl_shapes[i]
			if not missing.has(i) and tf.origin.distance_squared_to(point)<pow(tf.basis.x.x+.62,2.):
				missing[i] = clock+3.
				pearls.multimesh.set_instance_transform(i,_ball(Vector3.ZERO,Vector3.ZERO))
				_spray(pearls.transform*tf.origin)
				return pearls.transform*tf.origin
	return Vector3.INF


func _spray(at: Vector3) -> void:
	var flecks := []
	for i in 13:
		var d := Vector3(cos(i*2.4),sin(i*7.3),sin(i*2.4))
		flecks.append(_ball(d,Vector3.ONE*(.035 if i%2 else .082)))
	var burst := _batch(flecks,shine,"SparklingSpray")
	burst.position = at
	var tw := burst.create_tween()
	tw.tween_property(burst,"scale",Vector3.ONE*2.1,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(burst.queue_free)


func _physics_process(dt: float) -> void:
	clock += dt
	for i in orbs.size():
		orbs[i].position = _path(i,clock)
	pearls.rotation.y = clock*.087
	for i in missing.keys():
		if not replica and clock >= missing[i]:
			pearls.multimesh.set_instance_transform(i,pearl_shapes[i])
			missing.erase(i)
	for i in pillows.size():
		var state := squash[i]
		if state == Vector2.ZERO:
			continue
		# Damped vertical spring, with a wider belly under compression.
		state.y -= (275.*state.x + 14.*state.y)*dt
		state.x += state.y*dt
		if state.length_squared() < .00004:
			state = Vector2.ZERO
		squash[i] = state
		var side := 1.-state.x*.4
		pillows[i].scale = Vector3(side,.51*(1.+state.x),side)*pads[i].w

## Small host visual snapshot. A zero orb byte denotes a pop, otherwise
## quantized visible scale; missing pearls are indices. Physics remains host.
func wire_state()->Array:
	var scales:=PackedByteArray()
	for orb in orbs:scales.append(clampi(roundi(orb.scale.x*100.),1,254) if orb.visible else 0)
	return [clock,scales,PackedByteArray(missing.keys()),squash]

func apply_wire_state(row:Array)->bool:
	if not replica or row.size()!=4 or not (row[0] is float or row[0] is int) or not is_finite(float(row[0])) or row[0]<0. or row[0]>864000. or not row[1] is PackedByteArray or row[1].size()!=orbs.size() or not row[2] is PackedByteArray or row[2].size()>pearl_shapes.size() or not row[3] is PackedVector2Array or row[3].size()!=pads.size():return false
	for i in row[2]:
		if i>=pearl_shapes.size():return false
	for v in row[3]:
		if not v.is_finite() or absf(v.x)>2. or absf(v.y)>35.:return false
	clock=float(row[0])
	for i in orbs.size():
		var orb:=orbs[i]
		orb.position=_path(i,clock)
		var show_orb:bool=row[1][i]>0
		if _wire_initialized and orb.visible and not show_orb:_spray(orb.position)
		orb.visible=show_orb
		if show_orb:orb.scale=Vector3.ONE*float(row[1][i])*.01
	for i in pearl_shapes.size():
		var absent:bool=i in row[2]
		if absent and not missing.has(i):
			if _wire_initialized:_spray(pearls.transform*pearl_shapes[i].origin)
			missing[i]=INF
			pearls.multimesh.set_instance_transform(i,_ball(Vector3.ZERO,Vector3.ZERO))
		elif not absent and missing.has(i):
			missing.erase(i);pearls.multimesh.set_instance_transform(i,pearl_shapes[i])
	pearls.rotation.y=clock*.087
	squash=row[3]
	for i in pads.size():
		var x:=squash[i].x
		var side:=1.-x*.4
		pillows[i].scale=Vector3(side,.51*(1.+x),side)*pads[i].w
	_wire_initialized=true
	return true
