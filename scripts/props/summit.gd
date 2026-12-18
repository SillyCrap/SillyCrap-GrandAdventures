extends Area3D
class_name Summit
## The top. Everyone who's playing has to make it here.

signal reached

var inside := {}
var flag: MeshInstance3D


func build(at: Vector3) -> Summit:
	position = at
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(6, 4, 4)
	col.shape = b; col.position.y = 2
	add_child(col)
	var pole := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.06; pm.bottom_radius = 0.08; pm.height = 4.5
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.55, 0.4, 0.25); pm.material = pmat
	pole.mesh = pm; pole.position = Vector3(0, 2.25, -1.2)
	add_child(pole)
	flag = MeshInstance3D.new()
	flag.name = "WeatheredSummitPennant"
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.74,0.92)
	cloth.subdivide_width = 14
	cloth.subdivide_depth = 10
	var sh := Shader.new()
	sh.code = STRIPED_CLOTH
	var ink := ShaderMaterial.new()
	ink.shader = sh
	cloth.material = ink
	flag.mesh = cloth
	flag.position = Vector3(0.87,3.87,-1.2)
	flag.extra_cull_margin = 0.45
	add_child(flag)
	var bell := MeshInstance3D.new(); var bm := SphereMesh.new(); bm.radius = 0.22; bm.height = 0.4
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.95, 0.75, 0.25); bmat.metallic = 0.9; bmat.roughness = 0.25
	bm.material = bmat; bell.mesh = bm; bell.position = Vector3(0.1, 3.2, -1.2)
	add_child(bell)
	body_entered.connect(func(n): if n is Pet: inside[n] = true; reached.emit())
	body_exited.connect(func(n): inside.erase(n))
	return self


# The sheet's striped flag snaps in the same global wind as the other
# prayer flags. Its hoist stays on the existing pole; no new transforms
# need to be replicated and the Summit Area3D is unchanged.
const STRIPED_CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform vec3 wind;
void vertex(){
	float loose=pow(UV.x,1.37);
	float weather=clamp(length(wind)*0.09,0.0,1.0);
	float billow=sin(UV.x*9.7- TIME*(2.9+weather*2.1)+UV.y*3.6);
	float ripple=sin(UV.x*19.4+UV.y*13.0-TIME*6.3);
	VERTEX.z+=loose*(billow*(0.065+0.15*weather)+ripple*0.03);
	VERTEX.y-=loose*0.125*(1.0-weather)*UV.x;
	VERTEX.x-=smoothstep(0.72,1.0,UV.x)*(0.08+0.14*pow(abs(sin(UV.y*16.2+0.55)),2.2));
	NORMAL=normalize(NORMAL+vec3(-loose*cos(UV.x*9.7-TIME*(2.9+weather*2.1)+UV.y*3.6)*0.33,
		-loose*billow*0.065,0.0));
}
void fragment(){
	float stripes=sin(UV.y*8.0*3.1415926);
	float border=smoothstep(0.0,0.046,UV.y)*(1.0-smoothstep(0.956,1.0,UV.y));
	float streak=sin(UV.x*101.0)*sin(UV.y*87.0);
	float sundamage=smoothstep(0.12,1.0,UV.x)*0.18;
	vec3 iron=vec3(0.49,0.106,0.073);
	vec3 linen=vec3(0.82,0.69,0.50);
	vec3 pigment=mix(iron,linen,smoothstep(-0.11,0.14,stripes));
	ALBEDO=mix(iron*0.73,pigment,border)*(0.87+0.105*streak+sundamage);
	ROUGHNESS=0.95;
	SPECULAR=0.13;
}
"""
