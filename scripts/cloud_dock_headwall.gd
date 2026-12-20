extends RefCounted
## A single joined visual escarpment rooted behind the Cloud Dock halls.
## Front profiles are world-locked at unequal depths. Rear surfaces tie the
## four faces together and the toe is buried in the old terrain.
const EYE:=Vector3(58.4,43.8,-87.4)
const AIM:=Vector3(95.0,42.0,-63.6)
const OPTIC:=0.5543090515 # tan(58 degrees / 2)
# Each row: [across-screen coordinate, screen height, forward depth in metres].
# The root is behind the shrine; not in the footpath or above the landing.
const PROFILES:=[
	[[237,248,78.0],[270,251,73.0],[305,254,71.0],[341,247,74.0],[373,243,81.0],[402,238,88.0]],
	[[214,217,76.5],[243,211,69.9],[276,229,65.3],[322,219,68.0],[367,217,76.3],[403,210,85.5]],
	[[212,182,77.0],[239,172,70.0],[268,184,64.8],[320,178,66.5],[367,179,75.4],[398,174,83.2]],
	[[218,145,77.2],[247,134,70.8],[277,149,64.7],[322,139,66.0],[362,144,74.1],[389,149,82.4]],
	[[230,106,77.2],[254,93,71.0],[283,108,65.5],[328,99,66.5],[360,103,74.0],[382,113,82.0]],
	[[250,75,77.5],[273,65,71.8],[293,74,65.9],[329,67,66.2],[355,68,74.0],[371,79,81.0]],
	[[260,42,77.8],[276,34,71.4],[299,48,66.0],[334,34,67.1],[355,44,74.0],[369,50,80.5]],
	[[267,4,77.8],[282,-4,71.6],[300,6,66.3],[333,-3,67.0],[353,5,74.0],[366,15,80.7]],
	[[276,-37,78.0],[291,-45,72.0],[307,-40,67.5],[331,-46,68.1],[352,-38,74.8],[364,-29,80.5]],
	[[290,-76,78.2],[306,-80,73.1],[322,-84,70.1],[338,-82,70.0],[350,-75,76.1],[362,-62,81.0]]
]

# Two stepped stone returns, descending into the lower snow shoulder.
const SHOULDER := [
	[[455,250,82.0],[484,250,91.0]],
	[[448,219,76.0],[471,223,89.0]],
	[[440,178,71.5],[457,191,86.0]],
	[[422,149,70.5],[448,153,86.0]],
	[[410,115,71.0],[431,133,87.8]],
	[[397,86,74.0],[423,115,89.0]],
	[[391,67,77.6],[407,109,90.5]],
	[[385,47,82.1],[399,98,90.5]],
	[[375,18,84.5],[392,80,93.0]],
	[[368,-34,87.2],[384,67,94.0]]
]
const CLEAVAGE := [
	Vector3(-33.5,1.25,2.55),Vector3(-27.0,1.40,3.1),Vector3(-21.8,.86,2.46),
	Vector3(-17.7,1.57,3.20),Vector3(-12.1,1.2,2.8),Vector3(-8.5,.96,2.85),
	Vector3(-2.7,1.31,2.71),Vector3(3.0,1.18,2.59)
]

# across center, width, elevation, projection, slope along bench
const SPURS := [
	Vector4(-5.2,5.8,59.8,3.2), Vector4(1.9,4.7,55.5,3.0),
	Vector4(5.4,5.3,70.1,3.6), Vector4(-1.5,5.9,77.0,3.75),
	Vector4(-6.1,5.25,85.2,2.65)
]
const SPUR_DIP := [.18,-.28,.34,-.15,.24]
# Crest offsets across the original six front profiles plus two returns:
# one high split pillar, an incised saddle, and a lower broken shoulder.
const CROWN_RISE := [4.2,6.6,-2.4,-6.5,1.4,-1.8,-2.8,-3.6]
const CROWN_SETBACK := [0.8,-0.9,2.2,4.1,-0.55,1.4,1.2,1.9]


static func install(level:Node3D, terrain:Terrain) -> Node3D:
	var existing:=level.get_node_or_null("CloudDockFracturedHeadwall") as Node3D
	if existing:
		return existing
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lens:=Transform3D(Basis.IDENTITY,EYE).looking_at(AIM)
	var rows:Array[PackedVector3Array]=[]
	var samples:=terrain.visual_surface_vertices()
	for j in PROFILES.size():
		var row: Array = PROFILES[j] + SHOULDER[j]
		var v:=PackedVector3Array()
		for i in row.size():
			var p:Array = row[i]
			var point := lens*Vector3((p[0]/400.0-1.0)*OPTIC*16.0/9.0*p[2],(1.0-p[1]/225.0)*OPTIC*p[2],-p[2])
			# Shape the control rows, not just one projected silhouette.
			# Moving the crest and returns together keeps it one rock mass
			# when seen from across the ravine or from the trail.
			var crown := smoothstep(6.0,9.0,float(j))
			point.y += CROWN_RISE[i]*crown
			point -= lens.basis.z*CROWN_SETBACK[i]*crown
			v.append(point)
		# The front turns into two returns well behind the contour.
		for edge in [7,0]:
			var attached:=v[edge] - lens.basis.z * (10.0 if edge==7 else 12.0)
			attached += lens.basis.x * (-4.0 if edge==7 else 9.0)
			v.append(attached)
		rows.append(v)
	var buried:=0
	for i in rows[0].size():
		var root:Vector3=rows[0][i]
		var floor_y:=terrain.visual_surface_y(root.x,root.z,samples)
		root.y=minf(root.y,floor_y-1.35)
		rows[0][i]=root
		if root.y < floor_y-1.3: buried+=1
	# Author a broad tread/a short riser/a fractured face in depth,
	# instead of trying to emboss ledges onto one long smooth slope.
	var terraces:Array[PackedVector3Array]=[]
	for j in rows.size()-1:
		terraces.append(rows[j])
		if j in [2,3,4,5,6]:
			for k in 2:
				var tread := PackedVector3Array()
				for i in rows[j].size():
					var split:=.61+(.08 if i%2 else -.07) + float(k)*.12
					var q:Vector3=rows[j][i].lerp(rows[j+1][i],split)
					var depth := ([0.0,0.0,.3,1.5,3.0,4.2,4.5,2.9,0.0,0.0][i] as float)
					depth *= (.86 + .14*sin(j*1.41+i*.8))
					q += lens.basis.z*depth*(1.0 if k==0 else .18)
					if k==1 and i in [5,6,7]:
						q.y -= .52
					tread.append(q)
				terraces.append(tread)
	terraces.append(rows[-1])
	rows=terraces
	for j in rows.size()-1:
		for i in rows[j].size():
			var k:=(i+1)%rows[j].size()
			var a:Vector3=rows[j][i]
			var b:Vector3=rows[j][k]
			var c:Vector3=rows[j+1][i]
			var d:Vector3=rows[j+1][k]
			st.set_smooth_group(i)
			if i < 8:
				_divide(st,a,b,c,d,lens)
			else:
				_emit(st,a,c,b);_emit(st,b,c,d)
	for k in range(1,rows[-1].size()-1):
		st.set_smooth_group(12)
		_emit(st,rows[-1][0],rows[-1][k+1],rows[-1][k])
		_emit(st,rows[0][0],rows[0][k],rows[0][k+1])
	st.index()
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name="CloudDockFracturedHeadwall"
	mesh.mesh=st.commit()
	var stone:=Shader.new()
	stone.code=GRANITE
	var finish:=ShaderMaterial.new()
	finish.shader=stone
	finish.set_shader_parameter("across_axis",lens.basis.x)
	finish.set_shader_parameter("scan_albedo",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	finish.set_shader_parameter("scan_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	mesh.material_override=finish
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mesh)
	print("HEADWALL toe_anchors=",buried,"/",rows[0].size()," vertices=",mesh.mesh.surface_get_array_len(0))
	return mesh

static func _divide(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,lens: Transform3D)->void:
	const CELLS:=7
	var local:=lens.affine_inverse()
	var grid := PackedVector3Array()
	for j in CELLS+1:
		for i in CELLS+1:
			var u:=float(i)/CELLS
			var v:=float(j)/CELLS
			grid.append(_fracture(a.lerp(b,u).lerp(c.lerp(d,u),v),lens,local))
	for j in CELLS:
		for i in CELLS:
			var index:=j*(CELLS+1)+i
			_emit(st,grid[index],grid[index+CELLS+1],grid[index+1])
			_emit(st,grid[index+1],grid[index+CELLS+1],grid[index+CELLS+2])

static func _fracture(p: Vector3,lens: Transform3D,world_to_view: Transform3D)->Vector3:
	var q:=world_to_view*p
	var across:=q.x
	var y:=p.y
	var form:=smoothstep(43.0,53.0,y)*(1.0-smoothstep(95.0,116.0,y))
	var loss:=0.0
	for split: Vector3 in CLEAVAGE:
		var offset:=.12*(y-67.0)+.24*sin(y*.48+split.x)
		var cut:=1.0-smoothstep(.10,split.y,absf(across-split.x-offset))
		loss=maxf(loss,cut*split.z*(.77+.23*sin(y*.24+split.x*.76)))
	# Discontinuous erosion benches stagger rather than ring the pillar.
	var levels:=Vector3(52.0+across*.15,63.4-across*.13,78.6+ across*.11)
	var ledge:=0.0
	for j in 3:
		var qy:=y-levels[j]-.62*sin(across*.42+j*1.7)
		var lip:=smoothstep(-.95,-.40,qy)*(1.0-smoothstep(-.30,.20,qy))
		var window:=smoothstep(.10,.43,.5+.5*sin(across*.30+j*2.13))
		ledge=maxf(ledge,lip*window*(1.05+.18*j))
	var chip_size:=.24*sin(y*.91+across*2.3)*sin(across*.68-y*.36)
	var edge:=smoothstep(-37.0,-34.8,across)*(1.0-smoothstep(7.4,10.3,across))
	var bench:=0.0
	for i in SPURS.size():
		var spur:Vector4=SPURS[i]
		var dx:=across-spur.x
		var dy:float=y-spur.z-SPUR_DIP[i]*dx-.24*sin(across*1.48+i)
		var reach:=absf(dx) / spur.y
		var extent:=clampf((1.0-reach)*2.9,0.0,1.0)
		extent *= 1.0-clampf((absf(dx-.46*spur.y)-.22)*(-1.5),0.0,.24)
		# Thicker stone below the bench; rapid recession ABOVE it opens
		# a gently rising exposed tread rather than another round rib.
		var tier:=clampf((dy+5.8)*.29,0.0,1.0)*clampf((1.45-dy)*.62,0.0,1.0)
		var toe:=0.0
		bench=maxf(bench,(tier+toe)*extent*spur.w*1.25)
	return p + lens.basis.z*((ledge-loss+chip_size)*form*edge+bench)

# South rail envelope (+0.8m inside the cliff side). Protect the live
# deck from decorative geometry even when no collider is attached to it.
const QUAY_KEEP_OUT := [
	Vector2(75.4,-67.35),Vector2(78.9,-67.40),Vector2(83.1,-67.49),
	Vector2(88.4,-68.08),Vector2(94.1,-68.40),Vector2(101.2,-69.01),
	Vector2(109.3,-69.64),Vector2(116.1,-70.25),Vector2(123.8,-70.31),
	Vector2(132.1,-69.93),Vector2(138.5,-69.52),Vector2(144.4,-69.32),
	Vector2(147.1,-69.84),Vector2(149.6,-70.62)
]

static func _deck_clear(p:Vector3)->Vector3:
	if p.x<72.0 or p.x>152.0 or p.y<22.0 or p.y>47.0:
		return p
	var rail_z:float=QUAY_KEEP_OUT[-1].y
	for j in QUAY_KEEP_OUT.size()-1:
		var a:Vector2=QUAY_KEEP_OUT[j]
		var b:Vector2=QUAY_KEEP_OUT[j+1]
		if p.x<=b.x:
			rail_z=lerpf(a.y,b.y,clampf(inverse_lerp(a.x,b.x,p.x),0.0,1.0))
			break
	var height_mask:=smoothstep(22.0,31.0,p.y)*(1.0-smoothstep(40.0,47.0,p.y))
	var side_mask:=smoothstep(72.0,75.3,p.x)*(1.0-smoothstep(149.3,152.0,p.x))
	p.z+=maxf(0.0,rail_z+.55-p.z)*height_mask*side_mask
	return p

static func _emit(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	for raw:Vector3 in [a,b,c]:
		var p:=_deck_clear(raw)
		st.set_color(Color(0,0,0,0))
		st.set_uv(Vector2(p.x,p.y)*.2)
		st.add_vertex(p)

const GRANITE := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 across_axis = vec3(.55,0,-.83);
uniform sampler2D scan_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scan_strength : hint_range(0.0,1.0) = 1.0;
varying highp vec3 p;
varying vec3 wnormal;
float hash2(vec2 st) {
	vec3 k=fract(vec3(st.xyx)*.1031);
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
float noise2(vec2 st) {
	vec2 i=floor(st), f=fract(st);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
vec3 relief_normal(vec3 view_pos,vec3 normal,float h,float weight) {
	vec3 a=dFdx(view_pos),b=dFdy(view_pos);
	vec3 x=cross(b,normal),y=cross(normal,a);
	float area=dot(a,x);
	vec3 g=sign(area)*(x*dFdx(h)+y*dFdy(h))/max(abs(area),.000003);
	return normalize(normal-weight*g/max(1.0,length(g)*.92));
}
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wnormal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	highp vec3 geom=cross(dFdx(p),dFdy(p));
	float face_up=abs(normalize(geom).y)*step(0.0,wnormal.y);
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	float fine=1.0-smoothstep(.16,.69,pixel);
	float u=dot(p-vec3(58.4,43.8,-87.4),across_axis);
	vec2 strike=vec2(u,p.y);
	float rock_wash=noise2(strike*vec2(.19,.081)+p.xz*.042);
	float bed=noise2(vec2(u*.29,(p.y+u*.24)*.63));
	float fleck_band=noise2(vec2(u*.46-p.y*.11,p.y*.38));
	float grain_belt=noise2(strike*vec2(.71,1.04)+vec2(p.x*.247,p.z*.183));
	float pebbles=noise2(strike*1.63+p.xz*.39);
	float grain=noise2(strike*4.03+p.z*.21)-.5;
	float crack=0.;
	const float centers[8]=float[8](-33.5,-27.0,-21.8,-17.7,-12.1,-8.5,-2.7,3.0);
	const float widths[8]=float[8](1.25,1.4,.86,1.57,1.2,.96,1.31,1.18);
	for(int i=0;i<8;i++){
		float joint=.12*(p.y-67.0)+.24*sin(p.y*.48+centers[i]);
		float d=abs(u-centers[i]-joint);
		crack=max(crack,1.0-smoothstep(.04,.60*widths[i],d));
	}
	float seam=noise2(vec2(u*.42,(p.y+u*.16)*.103));
	crack*=smoothstep(.17,.82,seam);
	vec3 granite=mix(vec3(.235,.254,.282),vec3(.56,.497,.410),rock_wash);
	granite*=.74+.21*bed+.21*grain_belt+.17*pebbles+.20*grain*fine;
	granite=mix(granite,vec3(.106,.120,.145),crack*.67);
	float leeward=noise2(strike*vec2(.30,.131))*.69+fleck_band*.23+pebbles*.08;
	float lee_margin=smoothstep(-12.0,6.0,u);
	float shelf=mix(max(wnormal.y,0.),face_up,.70);
	float snow=smoothstep(.40,.70,shelf+(leeward-.55)*.23+lee_margin*.052);
	snow*=smoothstep(.36,.70,leeward)*smoothstep(51.,72.,p.y);
	vec3 drift=mix(vec3(.56,.61,.67),vec3(.87,.86,.82),.52+.43*pebbles);
	// Project the scan along this particular cliff, not across world terrain.
	// Break up its repetition with the existing broad rock field; snow and
	// authored dark recesses keep the same positions and blend independently.
	vec2 scan_uv=vec2(u,-p.y)*.145+vec2(rock_wash*.29,bed*.10);
	float bare=scan_strength*(1.0-smoothstep(.53,.91,face_up));
	vec3 scanned=texture(scan_albedo,scan_uv).rgb;
	vec3 relief_data=texture(scan_relief,scan_uv).rgb;
	scanned *= mix(1.12,.68,crack*.66) * mix(.86,1.19,rock_wash);
	granite=mix(granite,scanned,bare*.77);
	ALBEDO=mix(granite,drift,snow);
	ROUGHNESS=mix(mix(.82,clamp(relief_data.b,.64,.94),bare*.61),.93,snow);
	SPECULAR=mix(.29,.19,snow);
	EMISSION=ALBEDO*(.034+.055*max(wnormal.y,0.));
	float relief=(bed*.15+grain_belt*.19+pebbles*.084+grain*.043-crack*.20)*(1.0-snow);
	NORMAL=relief_normal(VERTEX,NORMAL,relief,fine*mix(.82,.52,bare));
	vec2 normal_xy=(relief_data.rg*2.0-1.0)*(.43*bare*fine*(1.0-snow));
	vec3 axis_x=across_axis-wnormal*dot(wnormal,across_axis);
	axis_x/=max(length(axis_x),.001);
	vec3 axis_y=vec3(0.,1.,0.)-wnormal*wnormal.y-axis_x*axis_x.y;
	axis_y/=max(length(axis_y),.001);
	vec3 scan_offset=axis_x*normal_xy.x+axis_y*normal_xy.y;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(scan_offset,0.)).xyz);
}
"""
