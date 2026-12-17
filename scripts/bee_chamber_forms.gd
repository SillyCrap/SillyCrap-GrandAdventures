extends RefCounted
## Broad cave forms, not evenly spaced props. Each buttress joins an existing
## wall or roof bed; the south entry, lake boardwalk and throne stay open.
static var _finish: ShaderMaterial
const MASS := [
	# x, z, height, footing, maximum crown, strike
	[Vector2(-19.9,-14.4),14.65,2.35,2.95,1.28],
	[Vector2(-23.05,-11.80),9.18,1.36,1.65,2.03],
	[Vector2(17.36,-16.4),13.34,1.89,2.45,0.36],
	[Vector2(22.4,13.0),8.75,1.53,2.35,0.73],
	[Vector2(-22.7,15.0),10.94,1.72,2.16,1.69],
	[Vector2(2.4,-25.3),10.23,2.24,3.02,2.35],
]

const WALL := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 anchor = vec3(-181.0,-58.5,-204.0);
uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool real_normal = false;
varying vec3 wp;
varying vec3 nw;
float hash21(vec2 p) {return fract(sin(dot(p,vec2(67.37,149.59)))*43758.5453);}
float bed(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-anchor;
	nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 rock_noise(vec3 p,vec3 w) {
	return texture(rock_color,p.zy).rgb*w.x+texture(rock_color,p.xz).rgb*w.y+
		texture(rock_color,p.xy).rgb*w.z;
}
vec2 rock_slope(vec2 uv) {
	vec2 rg = texture(rock_normal,uv).rg*2.0-1.0;
	return rg*vec2(1.0,-1.0)/sqrt(max(0.21,1.0-dot(rg,rg)));
}
vec3 normal_bump(vec3 p,vec3 w) {
	vec2 a=rock_slope(p.zy);
	vec2 b=rock_slope(p.xz);
	vec2 c=rock_slope(p.xy);
	return vec3(0.0,a.y,a.x)*w.x+vec3(b.x,0.0,b.y)*w.y+vec3(c.x,c.y,0.0)*w.z;
}
void fragment() {
	vec3 w=pow(abs(nw),vec3(4.6));
	w/=max(dot(w,vec3(1.0)),0.001);
	float rock_bands = bed(vec2(wp.x*0.41+wp.z*0.44,wp.y*1.05 + bed(wp.xz*0.139)*2.5));
	float fissure = bed(vec2(wp.x*0.84-wp.z*0.62,wp.y*2.5));
	float shape = bed(wp.xz*0.185+vec2(wp.y*0.08,-wp.y*0.105));
	float dark = smoothstep(0.31,0.78,shape*0.57+fissure*0.43);
	float damp = smoothstep(0.39,0.78,shape)*(1.0-smoothstep(2.2,11.0,wp.y));
	float clay = smoothstep(-11.0,18.0,wp.x) * (0.35 + 0.65*bed(wp.xz*0.12));
	vec3 deep=mix(vec3(0.115,0.123,0.136),vec3(0.158,0.109,0.071),clay);
	vec3 stone=mix(vec3(0.27,0.221,0.17),vec3(0.35,0.255,0.171),clay*0.61);
	vec3 colors=mix(stone,deep,dark*0.69 + damp*0.15);
	vec3 texture_base=rock_noise(wp*0.31,w);
	vec3 texture_grit=rock_noise(wp*1.31+vec3(0.0,0.29,0.41),w);
	ALBEDO=colors*(0.77+rock_bands*0.39)*mix(vec3(0.62),texture_base*1.64,0.83)
		*(0.84+0.31*texture_grit);
	// Real triplanar normals ride the broader relief of bedding and fissures.
	float height_relief = (rock_bands - fissure * 0.33) * 0.092;
	vec3 rx = cross(dFdy(wp), nw);
	vec3 ry = cross(nw, dFdx(wp));
	float det = dot(dFdx(wp), rx);
	vec3 grade = sign(det)*(rx*dFdx(height_relief)+ry*dFdy(height_relief))/max(abs(det),0.000001);
	grade *= min(1.0,0.36/max(length(grade),0.001));
	vec3 bump = vec3(0.0);
	if(real_normal){
		vec3 p = wp + vec3(rock_bands,fissure,shape)*0.29;
		bump = (normal_bump(p*0.45,w)*0.51+normal_bump(p*1.27+vec3(0.57,0.39,0.22),w)*0.24)
			* mix(1.0,0.70,damp);
		bump-=nw*dot(bump,nw);
	}
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump-grade,0.0)).xyz);
	ROUGHNESS=mix(0.97,0.51,damp);
	SPECULAR=mix(0.21,0.38,damp);
}
"""


static func material() -> ShaderMaterial:
	if _finish:
		return _finish
	var sh := Shader.new()
	sh.code = WALL
	_finish = ShaderMaterial.new()
	_finish.shader = sh
	var color := Mats.painted("rock")
	_finish.set_shader_parameter("rock_color",color if color else Mats.stone_texture())
	var normal := Mats.painted("rock_n")
	_finish.set_shader_parameter("rock_normal",normal if normal else _fallback_normal())
	_finish.set_shader_parameter("real_normal",true)
	return _finish


## The preview and some exports have no painted atlas. Make a true,
## seamless mipmapped normal from an irregular periodic stone height.
static func _fallback_normal() -> Texture2D:
	const SIZE := 128
	var img := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(x,y) * TAU / float(SIZE)
			var curl := 0.81 * sin(p.x * 2.0 - p.y * 3.0)
			var seam := sin(p.x * 5.0 + p.y * 6.0 + curl)
			var ridge := cos(p.x * 7.0 - p.y * 4.0 + sin(p.x+p.y * 2.0))
			var coarse := 0.16*seam + 0.16*ridge
			var grain := 0.055*sin(p.x * 17.0 + p.y * 13.0) * cos(p.x * 19.0-p.y * 16.0)
			var h := 0.52+coarse+grain
			img.set_pixel(x,y,Color(h,h,h))
	img.bump_map_to_normal_map(4.50)
	img.generate_mipmaps(true)
	return ImageTexture.create_from_image(img)


## Patches of ceiling bow down in the dark rear, and buckle up by the east
## terraces. Fade to the original surface at all roof holes and entry seam.
static func ceiling_delta(pos: Vector2, t: float) -> float:
	var drift := sin(pos.x*0.28+pos.y*0.147+sin(pos.y*0.37)*0.92)
	var high := sin(pos.x*0.105-pos.y*0.22)
	var side := (1.0-smoothstep(-12.0,4.0,pos.y))*1.06
	side -= smoothstep(-4.0,19.0,pos.x)*0.68
	var edge := smoothstep(0.09,0.35,t)*(1.0-smoothstep(0.78,0.99,t))
	if pos.y > 13.0:
		edge *= smoothstep(3.7,10.4,absf(pos.x))
	for slot: Vector3 in Valley.CHAMBER_LIGHTS.roof_slots():
		var d := pos.distance_to(Vector2(slot.x,slot.y))
		edge *= smoothstep(slot.z+0.84,slot.z+3.45,d)
	return (drift*1.47+high*0.48-side)*edge


static func dress(parent: Node3D, center: Vector3) -> void:
	var node := Node3D.new()
	node.name = "CaveRibsAndButtresses"
	node.position = center
	parent.add_child(node)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in MASS.size():
		var part: Array = MASS[i]
		var at: Vector2 = part[0]
		var y: float = part[1]
		var foot: float = part[2]
		var top: float = part[3]
		var strike: float = part[4]
		_column(st,at,y,foot,top,strike,i)
		# Match the base, not an invisible bounding box around the entire cave.
		# These solid feet are well off the boards and lower main approach.
		var rock := StaticBody3D.new()
		rock.name="ButtressFoot_%d"%i
		rock.position=Vector3(at.x,1.34,at.y)
		var cs:=CollisionShape3D.new()
		var form:=CylinderShape3D.new()
		form.radius=foot*0.67
		form.height=3.0
		cs.shape=form
		rock.add_child(cs)
		node.add_child(rock)
	st.generate_normals()
	var wi:=MeshInstance3D.new()
	wi.name="CoalescedBedrock"
	wi.mesh=st.commit()
	# The crack bands remain readable in unlit pockets from the material,
	# while the much larger old cave shell is still the main shadow caster.
	wi.material_override=material()
	node.add_child(wi)


static func _column(st: SurfaceTool, a: Vector2, tall: float, foot: float, top: float, strike: float, seed: int) -> void:
	const N:=11
	var rings:=PackedVector3Array()
	var levels: Array[Vector2]=[Vector2(-0.16,1.25),Vector2(0.06,1.09),Vector2(0.19,0.75),
		Vector2(0.40,0.61),Vector2(0.58,0.73),Vector2(0.74,0.69),Vector2(0.89,0.85),Vector2(1.0,1.13)]
	for j in levels.size():
		var t:=levels[j]
		var y:=t.x*tall
		var radius:=lerpf(foot,top,clampf(t.x,0.0,1.0))*t.y
		var lean:=Vector2(cos(strike),sin(strike))*sin(t.x*2.42)*(0.98+0.39*cos(seed*1.2))
		for i in N:
			var angle:=TAU * i/N + strike + sin(j*1.4+i*1.7+seed)*0.13
			var flank:=0.93+0.19*sin(angle*5.0+seed*1.8)+0.09*sin(j*2.8+i*1.6)
			var p:=a+Vector2(cos(angle)*1.1,sin(angle))*radius*flank+lean
			var wiggle:=0.46*cos(angle*3.0+float(j)*1.95+seed) * smoothstep(0.0,0.35,t.x)
			rings.append(Vector3(p.x,y+wiggle,p.y))
	for j in levels.size()-1:
		for i in N:
			var ni:=(i+1)%N
			var a0:=rings[j*N+i]; var a1:=rings[j*N+ni]
			var b0:=rings[(j+1)*N+i]; var b1:=rings[(j+1)*N+ni]
			for p:Vector3 in [a0,b0,a1,a1,b0,b1]:
				st.set_uv(Vector2(p.x+p.z*0.21,p.y)*0.26)
				st.add_vertex(p)
	# Close the crown; it disappears into the dome on the tallest columns.
	var cap:=Vector3(a.x,tall-0.02,a.y)
	for i in N:
		st.add_vertex(cap)
		st.add_vertex(rings[(levels.size()-1)*N+(i+1)%N])
		st.add_vertex(rings[(levels.size()-1)*N+i])
