extends Node3D
## Exposed rail-side wind marker and powdered snow at the Bear Watch Terrace.
## Purely visual: never changes Wind, weather, a player, indoor shelter, or physics.

const POWDER_MAX := 24
var _snow: MultiMeshInstance3D


## Both mount points use parent's local coordinates. Put the mast just inside
## one end rail; keep the snow batch centred in the walkable area.
static func attach(parent: Node3D, mast_at: Vector3, deck_at: Vector3) -> Node3D:
	var gusts := new()
	gusts.name = "TerraceWindMarker"
	gusts.position = mast_at
	parent.add_child(gusts)
	gusts._mount()
	gusts._pennant()
	gusts._powder(deck_at-mast_at)
	if gusts.is_inside_tree():
		gusts._apply_budget()
	else:
		# BearWharf builds its deck before it joins the live SceneTree.
		gusts.tree_entered.connect(gusts._apply_budget, CONNECT_ONE_SHOT)
	var check := Timer.new()
	check.wait_time = 0.65
	check.autostart = true
	check.timeout.connect(gusts._apply_budget)
	gusts.add_child(check)
	return gusts


func _mount() -> void:
	# One light mesh for the oak pole, ringed iron foot and the brass tip.
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ring_part(body,Vector3(0,1.30,0),2.60,0.066,0.053,Color("#614b39"))
	_ring_part(body,Vector3(0,0.119,0),0.235,0.103,0.093,Color("#484756"))
	for y: float in [2.14,2.35,2.52]:
		_ring_part(body,Vector3(0,y,0),0.052,0.075,0.075,Color("#ad8765"))
	_ring_part(body,Vector3(0,2.655,0),0.113,0.078,0.010,Color("#bd943f"))
	body.generate_normals()
	var pole := MeshInstance3D.new()
	pole.name = "OakRailMast"
	pole.mesh = body.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.82
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pole.material_override = mat
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pole)


static func _ring_part(s: SurfaceTool,p: Vector3,h: float,lower: float,upper: float,col: Color) -> void:
	for i in 8:
		var a := float(i)*TAU/8.0
		var b := float(i+1)*TAU/8.0
		var a0 := Vector3(cos(a)*lower,-h*0.5,sin(a)*lower)
		var b0 := Vector3(cos(b)*lower,-h*0.5,sin(b)*lower)
		var a1 := Vector3(cos(a)*upper,h*0.5,sin(a)*upper)
		var b1 := Vector3(cos(b)*upper,h*0.5,sin(b)*upper)
		for v in [a0,a1,b0,a1,b1,b0,a1,Vector3.UP*h*0.5,b1]:
			s.set_color(col)
			s.add_vertex(p+v)


func _pennant() -> void:
	var cloth := MeshInstance3D.new()
	cloth.name = "ForkedWeatherPennant"
	cloth.position.y = 2.34
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(1,1)
	q.subdivide_width = 13
	q.subdivide_depth = 5
	cloth.mesh = q
	cloth.material_override = _mat(CLOTH)
	cloth.custom_aabb = AABB(Vector3(-2.55,-1.50,-2.55),Vector3(5.10,2.92,5.10))
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloth)


func _powder(offset: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = q
	batch.instance_count = POWDER_MAX
	_snow = MultiMeshInstance3D.new()
	_snow.name = "RailHeightWindblownPowder"
	_snow.position = offset
	_snow.multimesh = batch
	_snow.material_override = _mat(POWDER)
	_snow.custom_aabb = AABB(Vector3(-10.0,-0.48,-9.3),Vector3(20.0,2.4,18.6))
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_snow)
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 58182
	for i in POWDER_MAX:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(seeds.randf(),seeds.randf(),seeds.randf(),seeds.randf()))


func _apply_budget() -> void:
	if not is_inside_tree() or not is_instance_valid(_snow):
		return
	var tier: int = int(SaveGame.get_setting("material_quality"))
	var host := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	var mobile: bool = OS.has_feature("android") or (is_instance_valid(host) and host.get("force_mobile_budget")==true)
	var count: int = 8 if tier==1 else (24 if tier==2 else (12 if mobile else 18))
	_snow.multimesh.visible_instance_count = count


static func _mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = code
	m.shader = sh
	return m


const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform vec3 wind;
varying float tension;

void vertex() {
	float u=UV.x;
	float v=1.0-UV.y*2.0;
	vec3 local_w=transpose(mat3(MODEL_MATRIX))*wind;
	vec3 forward=normalize(vec3(local_w.x+0.07,0,local_w.z+0.05));
	vec3 side=cross(vec3(0,1,0),forward);
	tension=smoothstep(0.8,8.8,length(local_w));
	float pressure=0.5+0.5*sin(TIME*1.66-u*4.8);
	float reach=mix(1.29,2.27,tension);
	float notch=pow(1.0-abs(v),1.25)*smoothstep(0.42,1.0,u)*0.43;
	float lengthwise=(u*reach-notch);
	float sag=-(0.65-0.49*tension)*u*u;
	float along=sin(TIME*(2.8+2.1*tension)-u*7.8+v*1.4);
	float crosswind=(along*0.205+0.19*sin(TIME*2.1-u*2.6))*u*(0.69+0.62*tension);
	vec3 base=forward*(0.050+lengthwise)+vec3(0,v*(0.364-u*0.112)+sag,0);
	base.y+=u*(pressure*0.13+along*(0.065+0.105*tension));
	VERTEX=base+side*crosswind;
	NORMAL=normalize(side-0.37*along*u*forward+vec3(0,along*u*0.42,0));
}
void fragment() {
	float weave=0.97+sin(UV.x*416.0)*sin(UV.y*208.0)*0.026;
	float edge=min(UV.y,1.0-UV.y);
	float hem=1.0-smoothstep(0.022,0.047,edge);
	float band=smoothstep(0.69,0.718,UV.x)*(1.0-smoothstep(0.749,0.770,UV.x));
	float stain=0.93+0.067*sin(UV.x*17.0+sin(UV.y*11.0)*0.8);
	ALBEDO=mix(vec3(0.51,0.148,0.071)*stain,vec3(0.82,0.51,0.14),max(hem,band)*0.83)*weave;
	ROUGHNESS=0.93;
}
"""


const POWDER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
global uniform vec3 wind;
varying float coverage;

void vertex() {
	vec3 local_w=transpose(mat3(MODEL_MATRIX))*wind;
	vec3 f=normalize(vec3(local_w.x+0.07,0,local_w.z+0.05));
	vec3 r=cross(vec3(0,1,0),f);
	float tension=smoothstep(1.0,8.5,length(local_w));
	vec4 s=INSTANCE_CUSTOM;
	float breathing=0.43+0.38*sin(TIME*1.64)+0.19*sin(TIME*3.2+1.38);
	// Constant mean travel speed avoids discontinuous jumps when wind gusts change.
	float t=fract(TIME*(0.39+s.w*0.14)+s.x);
	float crosswind=(s.y*2.0-1.0)*3.8;
	vec3 p=f*((t-0.50)*(9.8+4.4*s.w))+r*crosswind;
	p.y=0.22+s.z*0.96+0.16*sin(t*5.0+s.x*7.9);
	p+=f*VERTEX.x*(0.28+s.w*0.55+tension*.37);
	p.y+=VERTEX.y*(0.027+s.z*0.037);
	VERTEX=p;
	float fade=smoothstep(0.02,0.20,t)*(1.0-smoothstep(0.76,0.99,t));
	coverage=fade*(0.22+0.45*tension)*smoothstep(0.13+s.w*0.27,0.82,breathing);
}
void fragment() {
	float core=pow(max(0.0,1.0-abs(UV.y*2.0-1.0)),1.65);
	float taper=pow(sin(UV.x*3.14159),0.63);
	ALBEDO=vec3(0.84,0.91,1.0);
	ALPHA=coverage*core*taper;
}
"""
