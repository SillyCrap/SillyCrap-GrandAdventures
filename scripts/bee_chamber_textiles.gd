extends RefCounted
class_name BeeChamberTextiles
## Quiet, cave-worn fabrics. Nothing in this helper moves the walkable court or its lights.
const RED := Color(0.56, 0.20, 0.155)
const BLUE := Color(0.19, 0.37, 0.41)
const FLAX := Color(0.56, 0.40, 0.22)
const CAVE_LAYER := 2

const FABRIC := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
instance uniform vec4 dye : source_color = vec4(0.47,0.21,0.16,1.0);
instance uniform float variation = 1.0;
instance uniform float patchwork = 0.0;
instance uniform float flutter = 0.0;
instance uniform float detail_gain = 1.0;
float grain(vec2 pt) {
	return fract(sin(dot(floor(pt),vec2(47.83,93.27))) * 4781.318);
}
void vertex(){
	float slack=UV.y*UV.y;
	VERTEX.z+=slack*flutter*(sin(2.4*UV.x+variation+TIME*0.83)*0.59+
		cos(UV.x*4.9+UV.y*2.2-TIME*0.44+variation)*0.41);
}
void fragment(){
	vec2 p=UV;
	vec2 cell=floor(p*vec2(3.2,5.8)+vec2(0.12*sin(p.y*32.0),0.06*cos(p.x*41.0)));
	vec2 tile=fract(p*vec2(3.2,5.8)+vec2(0.12*sin(p.y*32.0),0.06*cos(p.x*41.0)));
	float selection=grain(cell+vec2(variation,1.0));
	vec3 collage=mix(vec3(0.31,0.075,0.049),vec3(0.075,0.155,0.167),step(0.31,selection));
	collage=mix(collage,vec3(0.38,0.237,0.121),step(0.72,selection));
	vec3 base=mix(dye.rgb,collage,patchwork*0.89);
	float width=min(p.x,1.0-p.x);
	float border=step(0.04,width)*(1.0-step(0.15,width));
	float border_knot=1.0-step(0.090,abs(fract(p.y*10.0)*2.0-1.0)+abs(width-0.090)*15.0);
	float mark=smoothstep(0.026,0.043,width)*(1.0-smoothstep(0.048,0.068,width));
	float band=step(0.83,p.y)*(1.0-step(0.916,p.y));
	float band_cloud=(1.0-smoothstep(0.052,0.091,abs(p.y-(0.87+sin(p.x*18.85)*0.023))))*band;
	vec3 thread=vec3(0.44,0.247,0.106);
	base=mix(base,thread,(mark*0.56+border*border_knot*0.34+band_cloud*0.67)*(1.0-0.7*patchwork));
	vec2 seam=min(tile,1.0-tile);
	float stitch_x=(1.0-smoothstep(0.021,0.050,seam.x))*smoothstep(0.36,0.58,fract(p.y*52.0))*(1.0-smoothstep(0.76,0.96,fract(p.y*52.0)));
	float stitch_y=(1.0-smoothstep(0.022,0.048,seam.y))*smoothstep(0.36,0.58,fract(p.x*45.0))*(1.0-smoothstep(0.76,0.96,fract(p.x*45.0)));
	base=mix(base,vec3(0.51,0.37,0.21),max(stitch_x,stitch_y)*patchwork*0.6);
	vec2 weave=p*vec2(139.0,172.0);
	vec2 waves=sin(weave*6.2831853);
	float hatching=cos(weave.x*6.2831853)*cos(weave.y*6.2831853);
	float fade=1.0-smoothstep(5.2,31.0,-VERTEX.z);
	float damp=clamp(sin(23.0*p.x+6.0*sin(p.y*7.0))*cos(p.y*15.0-p.x*5.1)*0.33+0.23,0.0,1.0);
	float edge_stain=smoothstep(0.67,1.0,p.y)*0.13+(1.0-smoothstep(0.0,0.075,width))*0.12;
	ALBEDO=base*(1.0-damp*0.27-edge_stain+fade*(hatching*0.093+0.045*grain(weave)));
	NORMAL_MAP=vec3(0.5+waves.x*0.23*fade,0.5+waves.y*0.23*fade,1.0);
	NORMAL_MAP_DEPTH=detail_gain*0.52;
	ROUGHNESS=0.92+damp*0.06;
	SPECULAR=0.27;
}
"""
static var _fabric: ShaderMaterial
static var _cord_mat: StandardMaterial3D
static var _rack_mat: StandardMaterial3D


static func dress(parent: Node3D, center: Vector3) -> void:
	if parent.has_node("QueenChamberTextiles"):
		return
	var drapers := Node3D.new()
	drapers.name = "QueenChamberTextiles"
	drapers.position = center
	parent.add_child(drapers)
	# Short, asymmetric devotional standards flank the queen; neither reaches
	# into the standing deck, prompt sightline, or light shaft.
	_standard(drapers, "IndigoCourtStandard", Vector3(-3.62, 9.31, 2.01), -0.18, 1.37, 2.12, BLUE, 2.0)
	_standard(drapers, "RussetCourtStandard", Vector3(3.68, 9.44, 1.89), 0.17, 1.43, 2.24, RED, 7.0)
	# The bottom of each textile hangs over the shell edge, never a floor surface.
	_panel(drapers, "PatchedShellApprenticeDrape", Vector3(-3.49, 6.63, -2.04), -1.31,
		1.73, 1.66, RED, 8.0, 0.96, 0.040, 0.16)
	_panel(drapers, "PatchedCourtRunnerDrop", Vector3(-3.86, 6.47, 1.21), -0.84,
		1.54, 2.18, FLAX, 7.0, 1.0, 0.035, 0.12)
	_rail(drapers, Vector3(-3.96, 6.66, -1.34), Vector3(-3.60, 6.67, -2.88), 0.045, true)
	_rail(drapers, Vector3(-4.49, 6.51, 1.71), Vector3(-3.46, 6.51, 0.70), 0.046, true)
	# Hanging remnants on the side shelves frame the room. The pieces are
	# tangent to the stone rim and back from the two amber spill points.
	_shelf(drapers, Vector3(-22.4, 8.39, 4.47), -1.29, 2.4, 3)
	_shelf(drapers, Vector3(-15.8, 9.45, -16.0), -2.33, 2.6, 8)
	_shelf(drapers, Vector3(17.1, 9.25, -16.5), 2.46, 2.55, 11)


## Optional tethers in turtle-model units. The scale/animation of the turtle
## carries these, not the level's collision. Do not call more than once.
static func decorate_turtle(turtle: Node3D) -> void:
	if turtle.has_node("TurtleWornTextileTies"):
		return
	var ties := Node3D.new()
	ties.name = "TurtleWornTextileTies"
	turtle.add_child(ties)
	for i in 3:
		var anchor: Vector3 = [Vector3(-0.592, 0.416, 0.318), Vector3(0.366, 0.433, 0.607),
			Vector3(-0.292, 0.416, -0.523)][i]
		var yaw := [-1.16, 0.52, -2.53][i] as float
		var along := Basis(Vector3.UP,yaw).x
		var dy := 0.128 + float(i % 2) * 0.047
		_panel(ties, "TravelerClothTie_%d" % i, anchor, yaw, 0.134 + 0.023 * i, dy,
			BLUE if i == 1 else RED, 2.0 + i * 5.0, 1.0, 0.0048, 0.037)
		_rail(ties, anchor - along * 0.080 + Vector3.UP*0.007, anchor + along * 0.080 + Vector3.UP*0.007, 0.005, true)


static func _standard(parent: Node3D, title: String, at: Vector3, yaw: float, w: float, drop: float, dye: Color, k: float) -> void:
	var axis := Basis(Vector3.UP,yaw).x
	_panel(parent, title, at, yaw, w, drop, dye, k, 0.14, 0.042, 0.06)
	_rail(parent, at - axis * (w*0.55) + Vector3.UP*0.034, at + axis * (w*0.55) + Vector3.UP*0.034, 0.051, false)
	for edge: float in [-1.0,1.0]:
		var end := at + axis*edge*(w*0.43)
		_rail(parent,end,end-Vector3.UP*0.28,0.026,true)
		_rail(parent,end + Vector3.DOWN*0.29,end - Vector3.UP*0.46,0.044,true)


static func _shelf(parent: Node3D, at: Vector3, yaw: float, span: float, seed_: int) -> void:
	var axis := Basis(Vector3.UP,yaw).x
	_rail(parent,at-axis*span*0.55,at+axis*span*0.55,0.055,false)
	for i in 3:
		var p := at + axis * (float(i-1)*span*0.34) + Vector3.DOWN * (0.025+float(i%2)*0.045)
		var shade := [RED,BLUE,FLAX][(i+seed_)%3] as Color
		_panel(parent, "ShelfBrocade_%d_%d" % [seed_,i], p, yaw+float(i-1)*0.135,
			span*(0.30+0.025*i), 0.83+float((i+seed_)%3)*0.26, shade, seed_+i*4.0,
			0.18 if i==2 else 0.68, 0.028, 0.09)
	for edge: float in [-1.0, 1.0]:
		var ba := at + axis*edge*span*0.51
		_rail(parent,ba - Vector3.UP*0.47,ba + Vector3.UP*0.28,0.072,false)


static func _panel(parent: Node3D, title: String, at: Vector3, yaw: float, width: float, drop: float,
		dye: Color, seed_: float, patch: float, flutter: float, drape: float) -> void:
	if _fabric == null:
		_fabric = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = FABRIC
		_fabric.shader = shader
	const W := 22
	const H := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(H+1):
		var v := float(row)/float(H)
		for col in range(W+1):
			var u := float(col)/float(W)
			var x := (u - 0.5)*width*(1.0+v*0.042*sin(seed_+u*4.6))
			var hem := (0.025*sin(u*TAU*3.0+seed_)+0.034*sin(u*TAU*5.0+seed_*0.67)+0.039*absf(u-0.58))*drop
			var y := -drop*v - hem*v*v*v
			var pleat := ((sin(u*20.42)+0.38*sin(u*39.1+v*2.1))*width*0.044)
			var z := pleat*(0.62+v*0.38) + cos(u*4.4+0.55)*v*v*drape
			_vert(st, Vector3(x,y,z),Vector2(u,v))
	for row in H:
		for col in W:
			var n := row*(W+1)+col
			for idx: int in [n,n+W+1,n+1,n+1,n+W+1,n+W+2]:
				st.add_index(idx)
	# Frayed threads are low-poly strips, dark and fine at their tips.
	for col in W:
		var u := (float(col)+0.18)/float(W)
		var a := Vector3((u-0.5)*width,-drop,
			(sin(u*20.42)+0.38*sin(u*39.1+2.1))*width*0.041+cos(u*4.4+0.55)*drape)
		var end := a + Vector3(sin(u*38.0)*width*0.024,-drop*(0.033+0.053*absf(sin(float(col)*3.714+seed_))),cos(u*51.0)*width*0.014)
		var fray := Vector3.RIGHT*width*(0.005+(0.006 if col%3==0 else 0.0))
		var index := (W+1)*(H+1)+col*3
		_vert(st,a-fray,Vector2(u,0.965))
		_vert(st,a+fray,Vector2(u+0.009,0.97))
		_vert(st,end,Vector2(u,1.0))
		for idx: int in [index,index+1,index+2]:
			st.add_index(idx)
	st.generate_normals()
	st.generate_tangents()
	var textile := MeshInstance3D.new()
	textile.name = title
	textile.mesh = st.commit()
	textile.material_override = _fabric
	textile.light_mask = CAVE_LAYER
	textile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	textile.position = at
	textile.rotation.y = yaw
	textile.set_instance_shader_parameter("dye",dye)
	textile.set_instance_shader_parameter("variation",seed_)
	textile.set_instance_shader_parameter("patchwork",patch)
	textile.set_instance_shader_parameter("flutter",flutter)
	textile.set_instance_shader_parameter("detail_gain",1.12 if patch>0.50 else 0.86)
	parent.add_child(textile)


static func _vert(st: SurfaceTool, p: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(p)


static func _rail(parent: Node3D, a: Vector3, b: Vector3, thick: float, cord: bool) -> void:
	if _cord_mat == null:
		_cord_mat = StandardMaterial3D.new()
		_cord_mat.albedo_color = Color(0.43,0.32,0.18)
		_cord_mat.roughness = 0.97
		_rack_mat = StandardMaterial3D.new()
		_rack_mat.albedo_color = Color(0.26,0.124,0.085)
		_rack_mat.roughness = 0.93
	var pole := CylinderMesh.new()
	pole.height = a.distance_to(b)
	pole.top_radius = thick*0.84
	pole.bottom_radius = thick
	pole.radial_segments = 6
	var mesh := MeshInstance3D.new()
	mesh.mesh = pole
	mesh.material_override = _cord_mat if cord else _rack_mat
	mesh.position = (a+b)*0.5
	mesh.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	mesh.light_mask = CAVE_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
