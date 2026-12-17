extends Node3D
## Cliffworks' distant lookouts: Walter's high-altitude flock and a secondary
## ash ribbon issuing from Mount Gloom's own crater. No path, light or collision.

const BIRDS := 5
const ASH_PUFFS := 15
const FLIGHT_CENTER := Vector3(-287.0,213.0,-828.5)
const FLIGHT_RADIUS := Vector2(35.0,38.0)
const FLIGHT_RATE := 0.19
const GLOOM_VOLCANO_H := 90.0
const GLOOM_OFFSET := 40.0
const POD_ORBIT := Vector2(25.0,19.0)

var ash_source: Vector3
var bird_positions := PackedVector3Array()
var ash_positions := PackedVector3Array()
var dolphin_positions := PackedVector3Array()

var _gliders: MultiMeshInstance3D
var _ash: Array[MeshInstance3D] = []
var _dolphins: Array[Node3D] = []
var _fallback_wings: Array[Array] = []
var _dolphin_air := Vector3.ZERO
var _clock := 0.0
var _start := 0.58


func build(cliff: Node3D, actual_volcano: Volcano = null) -> Node3D:
	name = "JadeCliffVista"
	# The supplied line is at world origin. Its start is used only for
	# orientation/flight phase, not to imply that the wildlife rides the track.
	assert(cliff != null)
	var pad: Array = HighMountain.PADS["gloom"]
	var gloom := Vector3(pad[0],pad[2],pad[1])
	var toward_bear := (HighMountain.PEAK-gloom)*Vector3(1,0,1)
	toward_bear = toward_bear.normalized()
	var cone_at := gloom-toward_bear*(float(pad[3])+GLOOM_OFFSET)+Vector3.DOWN*25.0
	ash_source = cone_at+Vector3.UP*(GLOOM_VOLCANO_H+1.2)
	if is_instance_valid(actual_volcano):
		cone_at=actual_volcano.global_position if actual_volcano.is_inside_tree() else actual_volcano.position
		ash_source=cone_at+Vector3.UP*(actual_volcano.height+1.2)
	_dolphin_air = gloom+Vector3(-11.0,90.0,-34.0)
	_install_gliders()
	_install_ash()
	_install_dolphins()
	_update_vista()
	return self


func _install_gliders() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = SkyLife.penguin_mesh()
	mm.instance_count = BIRDS
	for i in BIRDS:
		mm.set_instance_custom_data(i,Color(float(i)*0.173,0.91+i*0.049,0,0))
	_gliders=MultiMeshInstance3D.new()
	_gliders.name="WestValleySkyPenguins"
	_gliders.multimesh = mm
	_gliders.material_override = SkyLife.bird_material()
	_gliders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gliders.custom_aabb=AABB(FLIGHT_CENTER-Vector3(55,24,59),Vector3(110,48,118))
	add_child(_gliders)
	bird_positions.resize(BIRDS)


func _install_ash() -> void:
	var group := Node3D.new()
	group.name = "MountGloomCraterAsh"
	add_child(group)
	var sh := Shader.new()
	sh.code = ASH_SHADER
	for i in ASH_PUFFS:
		var sheet := MeshInstance3D.new()
		sheet.name = "AshLobe%02d" % i
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		sheet.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("seed",float(i)*1.731)
		sheet.material_override = mat
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.extra_cull_margin = 28.0
		group.add_child(sheet)
		_ash.append(sheet)
	ash_positions.resize(ASH_PUFFS)

 
func _install_dolphins() -> void:
	var group := Node3D.new()
	group.name = "MountGloomHighDolphinPair"
	add_child(group)
	dolphin_positions.resize(2)
	for i in 2:
		var bank := Node3D.new()
		bank.name = "HighDolphin%d" % (i+1)
		group.add_child(bank)
		_dolphins.append(bank)
		var path: String = SkyDolphins.MODELS[i]
		if not ResourceLoader.exists(path):
			path = SkyDolphins.MODELS[0]
		var wings: Array = []
		if ResourceLoader.exists(path):
			var body := (load(path) as PackedScene).instantiate() as Node3D
			body.scale = Vector3.ONE * (7.4 if i==0 else 6.5)
			body.rotation.y = PI
			_decor_only(body)
			bank.add_child(body)
			var anim := _find_fly(body)
			if anim and anim.has_animation("fly"):
				# Don't write loop flags to a resource shared with the ferry.
				anim.animation_finished.connect(func(anim_name: StringName):
					if anim_name==&"fly":
						anim.play("fly"))
				anim.play("fly")
				anim.speed_scale=0.53
		else:
			wings = _far_dolphin_mesh(bank,7.4 if i==0 else 6.5)
		_fallback_wings.append(wings)


static func _decor_only(node: Node) -> void:
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	if node is Area3D:
		node.monitoring = false
		node.monitorable = false
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_decor_only(child)


static func _find_fly(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_fly(child)
		if found and found.has_animation("fly"):
			return found
	return null


func _dolphin_loop(angle: float) -> Vector3:
	return _dolphin_air+Vector3(cos(angle)*POD_ORBIT.x,4.1*sin(angle*2.0+0.31),sin(angle)*POD_ORBIT.y)


func _step_dolphins() -> void:
	for i in _dolphins.size():
		# This loop is above and north-west of the dock, not the ferry's
		# east-bound arc; it is entirely scenery.
		var a := fposmod(2.76+_clock*0.106-float(i)*0.49,TAU)
		var lead := _dolphin_loop(a)
		var dir := (_dolphin_loop(a+0.029)-lead).normalized()
		var cross := dir.cross(Vector3.UP).normalized()
		var p := lead+cross*float(i)*7.2+Vector3.UP*(i*6.2+sin(_clock*0.56+i)*1.8)
		var bank := _dolphins[i]
		bank.position=p
		bank.basis=Basis.looking_at(dir,Vector3.UP).rotated(dir,-0.20+sin(a)*0.12)
		dolphin_positions[i]=p
		var wings: Array = _fallback_wings[i]
		for j in wings.size():
			wings[j].rotation.z=sin(_clock*1.09+i*0.81)*(0.19 if j==0 else -0.19)


## Low-LOD mobile/export fallback for builds that do not carry the GLBs.
## Repeats the blue/white winged silhouette without saddle, hitbox or particles.
func _far_dolphin_mesh(parent: Node3D, factor: float) -> Array:
	var colors := StandardMaterial3D.new()
	colors.vertex_color_use_as_albedo = true
	colors.vertex_color_is_srgb = true
	colors.cull_mode = BaseMaterial3D.CULL_DISABLED
	colors.roughness = 0.81
	var blue := Color(0.30,0.51,0.62)
	var belly := Color(0.69,0.80,0.82)
	var st := _dolphin_surface()
	var profile := [
		Vector3(-0.98,-0.09,0.050),Vector3(-0.79,-0.08,0.084),
		Vector3(-0.63,-0.01,0.195),Vector3(-0.33,0.00,0.223),
		Vector3(0.13,0.01,0.194),Vector3(0.48,0.01,0.122),Vector3(0.80,0.075,0.043)]
	for row in profile.size()-1:
		for j in 10:
			var q: Vector3 = profile[row]
			var r: Vector3 = profile[row+1]
			var a := TAU*j/10.0
			var b := TAU*(j+1)/10.0
			var tone := belly if (cos(a)+cos(b))< -0.34 else blue
			var v := Vector3(sin(a)*q.z,q.y+cos(a)*q.z*0.84,q.x)
			var w := Vector3(sin(b)*q.z,q.y+cos(b)*q.z*0.84,q.x)
			var x := Vector3(sin(a)*r.z,r.y+cos(a)*r.z*0.84,r.x)
			var y := Vector3(sin(b)*r.z,r.y+cos(b)*r.z*0.84,r.x)
			_dolphin_tri(st,v,x,w,tone)
			_dolphin_tri(st,w,x,y,tone)
	_dolphin_tri(st,Vector3(0,0.155,0.05),Vector3(0,0.43,0.19),Vector3(0,0.15,0.37),blue.darkened(0.19))
	for side: float in [-1.0,1.0]:
		_dolphin_tri(st,Vector3(0,0.06,0.63),Vector3(side*0.45,0.085,0.89),Vector3(side*0.17,0.06,0.96),blue)
		_dolphin_tri(st,Vector3(0,0.06,0.63),Vector3(side*0.17,0.06,0.96),Vector3(0,0.08,0.79),blue.lightened(0.12))
	_dolphin_finish(st,parent,colors,factor)
	var wings: Array = []
	for side: float in [-1.0,1.0]:
		var wing_pivot := Node3D.new()
		wing_pivot.position=Vector3(side*0.135,0.05,-0.30)*factor
		parent.add_child(wing_pivot)
		st=_dolphin_surface()
		var wrist:=Vector3(side*0.39,0.08,0.13)
		var shoulder:=Vector3.ZERO
		var tip:=Vector3(side*0.88,0.10,0.53)
		var hem:=Vector3(side*0.20,-0.026,0.45)
		_dolphin_tri(st,shoulder,wrist,hem,blue.lightened(0.08))
		_dolphin_tri(st,wrist,tip,hem,blue.darkened(0.16))
		_dolphin_tri(st,hem,tip,Vector3(side*0.49,0.035,0.58),blue.lightened(0.20))
		_dolphin_finish(st,wing_pivot,colors,factor)
		wings.append(wing_pivot)
	return wings


static func _dolphin_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	return st


static func _dolphin_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for p: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)


static func _dolphin_finish(st: SurfaceTool,parent: Node3D,mat: Material,factor: float) -> void:
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.mesh=st.commit()
	mi.material_override=mat
	mi.scale=Vector3.ONE*factor
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _process(delta: float) -> void:
	_clock += delta
	_update_vista()


func _flight(a: float) -> Vector3:
	return FLIGHT_CENTER+Vector3(cos(a)*FLIGHT_RADIUS.x,
		4.9*sin(a*2.0+0.81)+2.9*cos(a),sin(a)*FLIGHT_RADIUS.y)


func _update_vista() -> void:
	_step_dolphins()
	var a := fposmod(_start+_clock*FLIGHT_RATE,TAU)
	for i in BIRDS:
		# Nearest gliders lead a loose echelon, with a bank and small height split.
		var row: int = (i+1)/2
		var sign_side := 0.0 if i==0 else (-1.0 if i%2==0 else 1.0)
		var yaw := a-float(row)*0.096
		var head := _flight(yaw)
		var fwd := (_flight(yaw+0.03)-head).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var at := head+right*sign_side*float(row)*3.45
		at.y += float(row)*-0.87+sin(_clock*1.15+float(i))*0.84
		var air_size := 3.1+float((BIRDS-i)%4)*0.13
		var frame := Basis.looking_at(fwd,Vector3.UP).rotated(fwd,0.23+sin(yaw*1.11)*0.11)
		_gliders.multimesh.set_instance_transform(i,Transform3D(frame.scaled(Vector3.ONE*air_size),at))
		bird_positions[i]=at
	for i in _ash.size():
		# A persistent dense source feeds soft lobes that arc leeward as they rise.
		var t := float(i)/float(ASH_PUFFS-1)
		var twist := t*8.39+_clock*0.36
		var sweep := pow(t,1.62)
		var at := ash_source+Vector3(-49.0*sweep+sin(twist)*t*8.5,51.0*pow(t,0.87),
			-20.0*sweep+cos(twist*0.92)*t*9.3)
		var spread := Vector2(8.7+31.0*t,11.0+12.0*t)
		spread *= 0.96+sin(twist+float(i))*0.11
		var sheet := _ash[i]
		sheet.position = at
		var mat := sheet.material_override as ShaderMaterial
		mat.set_shader_parameter("sheet_size",spread)
		mat.set_shader_parameter("age",t)
		mat.set_shader_parameter("twist",sin(twist)*0.65-t*0.50)
		ash_positions[i]=at


const ASH_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 sheet_size = vec2(16.0);
uniform float seed = 0.0;
uniform float age = 0.0;
uniform float twist = 0.0;
float hash21(vec2 p){return fract(sin(dot(p,vec2(77.39,139.81)))*43758.5453);}
float billow(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 across=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec2 p=VERTEX.xy*sheet_size;
	p=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*p;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(origin+across*p.x+up*p.y,1.0)).xyz;
}
void fragment(){
	vec2 p=(UV-vec2(0.5))*2.0;
	float shape=1.0-length(p);
	vec2 q=p*3.7+vec2(seed+TIME*0.12,seed*0.37+TIME*0.075);
	float smoke=billow(q)*0.74+billow(q*2.27-vec2(0.27,0.40))*0.26;
	float feather=smoothstep(0.035,0.75,shape);
	float billows=smoothstep(0.19,0.81,shape+(smoke-0.54)*0.51);
	vec3 umber=vec3(0.19,0.155,0.14);
	vec3 slate=vec3(0.45,0.43,0.435);
	ALBEDO=mix(umber,slate,clamp(age*0.69+smoke*0.35,0.0,1.0));
	ALPHA=feather*billows*(0.47-0.23*age)*(1.0-smoothstep(0.73,1.0,age));
}
"""
