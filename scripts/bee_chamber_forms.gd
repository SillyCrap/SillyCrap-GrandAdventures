extends RefCounted
## Broad cave forms, not evenly spaced props. Each buttress joins an existing
## wall or roof bed; the south entry, lake boardwalk and throne stay open.
static var _finish: ShaderMaterial
const ROOF_RINGS := 25
const ROOF_SIDES := 68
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
varying highp vec3 wp;
varying vec3 nw;
float hash21(highp vec2 p) {
	// Keep the actual hash in full precision on mobile: half-floats round
	// off the fraction after multiplying by the large salt.
	highp float salted = sin(dot(p,vec2(67.37,149.59))) * 43758.5453;
	return fract(salted);
}
float bed(highp vec2 p) {
	highp vec2 i=floor(p),f=fract(p);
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
	highp vec3 dx = dFdx(wp), dy = dFdy(wp);
	highp float meters_per_pixel = max(length(dx),length(dy));
	float fine_visible = 1.0 - smoothstep(0.17,0.52,meters_per_pixel);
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
	// The upper geology is the same bedrock as the buttresses, but its flaked
	// bedding is broad enough to cast relief from the floor of the chamber.
	float ceiling = smoothstep(7.0,12.5,wp.y)*smoothstep(0.29,0.77,abs(nw.y));
	float reef = bed(vec2(wp.x*0.69+wp.z*0.35,wp.z*0.80-wp.x*0.25+shape*1.52));
	float broken = bed(vec2(wp.x*1.29-wp.z*0.88,wp.z*1.47+wp.y*0.93));
	float shelf = pow(abs(sin(wp.x*0.67+wp.z*1.1+shape*3.9+reef*1.54)),2.1);
	float flake = ceiling*mix(reef,broken,0.33);
	// Preserve the painted atlas at the walls and lower patchwork, but let
	// darker fissures and worn bedding interrupt its regular polygon cells overhead.
	vec3 weathered = colors * (0.68 + 0.45*reef + 0.19*rock_bands
		+ 0.15*broken + shelf*0.11);
	weathered = mix(weathered,weathered*vec3(1.12,1.02,0.89),smoothstep(0.44,0.86,reef)*0.52);
	float scurf = bed(vec2(wp.x*2.83+wp.z*1.46,wp.y*2.24-wp.z*0.67));
	ALBEDO = mix(ALBEDO,weathered,0.44+ceiling*0.22);
	ALBEDO *= mix(0.99,0.88+scurf*0.22,fine_visible);
	ALBEDO *= 1.0 + (flake-0.5*ceiling)*0.34;
	ALBEDO += vec3(0.044,0.036,0.026)*flake*smoothstep(0.09,0.66,shelf);
	float height_relief = (rock_bands - fissure * 0.33) * 0.092
		+ ceiling*(reef*0.101 + broken*0.035 + shelf*0.037);
	highp vec3 rx = cross(dy, nw);
	highp vec3 ry = cross(nw, dx);
	highp float det = dot(dx, rx);
	vec3 grade = sign(det)*(rx*dFdx(height_relief)+ry*dFdy(height_relief))/max(abs(det),0.000001);
	grade *= min(1.0,0.36/max(length(grade),0.001));
	vec3 bump = vec3(0.0);
	if(real_normal){
		vec3 p = wp + vec3(rock_bands,fissure,shape)*0.29;
		bump = (normal_bump(p*0.38,w)*0.59+normal_bump(p*1.48+vec3(0.57,0.39,0.22),w)*0.32)
			* mix(1.0,0.70,damp);
		bump-=nw*dot(bump,nw);
	}
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump*mix(0.55,1.0,fine_visible)-grade,0.0)).xyz);
	ROUGHNESS=clamp(mix(0.97,0.73,damp)+flake*0.08 - shelf*ceiling*0.06,0.69,0.99);
	SPECULAR=mix(0.16,0.25,damp);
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
	var strike := pos.x * 0.47 + pos.y * 0.32
	var cross_bed := pos.x * 0.36 - pos.y * 0.67
	# Finite, uneven folds pull the ceiling down in places instead of adding
	# small noise everywhere. None of the original slot boundaries change.
	var seam := sin(strike + sin(cross_bed*0.47)*1.39)
	var ridge := signf(seam)*pow(absf(seam),1.78)
	var snag := sin(cross_bed*1.31 + sin(strike)*1.19)
	var broken := sin(pos.x*1.16+pos.y*0.82+snag*0.82)
	var broad := (0.46+0.54*pow(absf(cos(cross_bed*0.28)),1.31))
	return (drift*1.47+high*0.48-side+(ridge*0.78+snag*0.31+broken*0.18)*broad)*edge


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
	_honey_mineral_collars(node)


## Sample the same two planar triangles used by Valley._cavern_shell.
## Not the smooth nominal ellipse: even near the outer bands the root will
## intersect the shell instead of hanging below it or getting lost above it.
static func roof_surface(at: Vector2) -> float:
	var angle := fposmod(atan2(at.y,at.x),TAU)
	var flank := floori(angle*ROOF_SIDES/TAU)
	var guess := floori(at.length()*ROOF_RINGS/(Valley.CAVE_R+0.7))
	for row in range(maxi(0,guess-2),mini(ROOF_RINGS,guess+3)):
		for step in range(-1,2):
			var side := posmod(flank+step,ROOF_SIDES)
			var a := Valley._roof_vertex(Vector3.ZERO,row,side,ROOF_RINGS,ROOF_SIDES)
			var b := Valley._roof_vertex(Vector3.ZERO,row,side+1,ROOF_RINGS,ROOF_SIDES)
			var c := Valley._roof_vertex(Vector3.ZERO,row+1,side,ROOF_RINGS,ROOF_SIDES)
			var d := Valley._roof_vertex(Vector3.ZERO,row+1,side+1,ROOF_RINGS,ROOF_SIDES)
			var h := _on_triangle(at,a,b,c)
			if h > -INF:
				return h
			h = _on_triangle(at,b,d,c)
			if h > -INF:
				return h
	return Valley.chamber_roof_height(at.length())


static func _on_triangle(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> float:
	var v := Vector2(b.x-a.x,b.z-a.z)
	var w := Vector2(c.x-a.x,c.z-a.z)
	var q := p - Vector2(a.x,a.z)
	var det := v.cross(w)
	if absf(det) < 0.00001:
		return -INF
	var u := q.cross(w)/det
	var t := v.cross(q)/det
	if minf(u,t) < -0.0001 or u+t > 1.0001:
		return -INF
	return a.y+(b.y-a.y)*u+(c.y-a.y)*t


## parent is already placed at chamber center, like the Queen Court root.
## An optional wax tip leaves the widest rock root in the same bed as the roof.
static func add_stalactite(parent: Node3D, at: Vector2, length: float, width: float,
		seed: int, wax_tip: Material = null) -> void:
	for slot: Vector3 in Valley.CHAMBER_LIGHTS.roof_slots():
		if at.distance_to(Vector2(slot.x,slot.y)) < slot.z + width*2.7 + 0.22:
			return
	const SIDES := 9
	const DEPTH := [0.0,0.21,0.53,0.79,1.0]
	const WIDTH := [2.46,1.11,0.83,0.40,0.06]
	var root_y := roof_surface(at)
	# The busy walk begins below the roof line; preserve the original tip
	# envelope even if the new ceiling cut hangs asymmetrically lower.
	var nominal := Valley.chamber_roof_height(at.length())
	var down := maxf(0.65,minf(length,root_y-nominal+length+0.48))
	var points := PackedVector3Array()
	for row in DEPTH.size():
		for j in SIDES:
			var a := TAU*j/SIDES + float(seed)*0.19
			var fluted := 0.91 + 0.24*sin(a*3.0+seed) + 0.12*cos(a*5.0-row*1.7)
			var drift := Vector2(sin(seed+0.91),cos(seed*1.13))*float(DEPTH[row])*width*0.62
			var xy := at + Vector2(cos(a),sin(a))*width*float(WIDTH[row])*fluted + drift
			var y := root_y-down*float(DEPTH[row]) + sin(a*3+row+seed)*0.095
			if row == 0:
				# Every shoulder vertex goes safely into its own local roof
				# plane; there is no planar, contrasting cylinder cap.
				y = roof_surface(xy) + 0.32
			points.append(Vector3(xy.x,y,xy.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for row in DEPTH.size()-1:
		if wax_tip and row == DEPTH.size()-2:
			_emit_rock(parent,st,"FoldedStoneStalactite",material())
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
		for j in SIDES:
			var k := (j+1)%SIDES
			var lo := row*SIDES
			var hi := lo+SIDES
			for q in [lo+j,hi+j,lo+k,lo+k,hi+j,hi+k]:
				var v := points[int(q)]
				st.set_uv(Vector2(v.x+v.z*0.21,v.y)*0.26)
				st.add_vertex(v)
	_emit_rock(parent,st,"MineralTip" if wax_tip else "FoldedStoneStalactite",wax_tip if wax_tip else material())


static func _honey_mineral_collars(parent: Node3D) -> void:
	# These five annuli tie honey recesses into the real inclined rock. No
	# vertices enter the cutout. Daylight shafts and existing ray cards are untouched.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const N := 24
	for seed in 5:
		var slot := Valley.CHAMBER_LIGHTS.honey_slot(seed)
		var opening := Vector2(slot.x,slot.y)
		var rim := PackedVector3Array()
		for row in 4:
			for j in N:
				var a := TAU*j/N
				var r: float = slot.z + [0.53,0.25,0.06,0.11][row] 					+ (0.018+float(row%2)*0.012)*sin(a*5.0+seed)
				var xy := opening+Vector2(cos(a),sin(a))*r
				var y: float = roof_surface(xy) + [0.16,-0.14,0.10,1.06][row]
				y += 0.045*float(row)*sin(a*3.0+seed*2.12)
				rim.append(Vector3(xy.x,y,xy.y))
		for row in 3:
			for j in N:
				var k := (j+1)%N
				for q in [row*N+j,(row+1)*N+j,row*N+k,row*N+k,(row+1)*N+j,(row+1)*N+k]:
					st.add_vertex(rim[int(q)])
	_emit_rock(parent,st,"HoneySlotsMineralCollars",material())


static func _emit_rock(parent: Node3D, st: SurfaceTool, label: String, mat: Material) -> void:
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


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
