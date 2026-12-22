extends Node3D
## World-space rock on either side of the meltwater cut. Use the same cues
## as the winter mountain behind it: broken vertical slabs, uneven ledges,
## and snow in shelves and gullies instead of a smooth white skin.
const LAND := preload("res://scripts/high_lake_landform.gd")
const STONE := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const RELIEF := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const SNOW := preload("res://assets/shared/world_detail/snow_02_color.webp")
var _rock_group:=0
# East-facing front center, across half width, rise above the toe, back lean,
# crown relief and seed. Stagger forms so joints do not line up like bricks.
const BUTTRESSES := [
	[Vector3(-111.0,157.4,-807.9),9.7,23.1,8.2,4.7,2.75],
	[Vector3(-103.9,158.6,-800.7),10.3,17.2,6.0,3.9,7.10],
	[Vector3(-112.9,158.2,-816.0),3.2,10.2,4.0,2.8,1.45],
	[Vector3(-104.8,166.1,-850.1),8.3,22.1,7.2,4.0,4.70],
	[Vector3(-105.0,162.7,-861.4),12.7,25.5,10.4,5.8,6.92],
	[Vector3(-117.8,174.7,-851.4),4.2,17.4,7.3,4.2,11.20],
	[Vector3(-126.2,178.5,-852.8),7.8,19.8,9.0,5.8,5.63],
	[Vector3(-139.1,176.6,-874.8),11.2,24.1,10.0,6.0,4.20],
	[Vector3(-87.7,162.3,-852.0),5.7,14.8,4.7,2.8,6.21],
	[Vector3(-88.7,155.7,-843.1),5.2,21.0,5.0,2.3,8.70],
	[Vector3(-94.1,160.9,-839.9),4.5,14.2,5.1,1.8,3.83],
	# The rounded bank directly behind the north-facing bridge lantern.
	# These faces wrap south, across the actual view from the deck.
	[Vector3(-84.0,158.4,-834.0),5.7,13.0,3.3,1.5,6.02,-1.5707963],
	[Vector3(-78.2,159.0,-833.3),4.6,12.4,3.4,1.45,1.87,-1.5707963],
	# Surveyed from bridge eye: these higher, north-east-facing ledges
	# mask the formerly blank native slab behind the northern watchtower.
	# Feet sit above the market shelf; the fronts stay away from the
	# actual bridge/rail and the upper crowns lean back into native rock.
	[Vector3(-83.8,171.2,-843.9),5.4,15.0,3.1,2.0,8.31,0.0,true],
	[Vector3(-81.5,173.0,-852.5),6.8,18.0,4.0,2.5,12.47,0.0,true],
	[Vector3(-81.0,174.2,-861.7),6.0,16.7,4.0,2.2,4.65,0.0,true],
	# The overview camera sees the tall bare south market shoulder.
	# Anchors were sampled on native rock, well above the old trail.
	[Vector3(-77.9,176.5,-772.5),5.5,19.0,3.4,2.5,3.82,0.0,true],
	[Vector3(-81.2,170.6,-779.0),5.1,18.0,3.9,2.2,8.95,0.0,true],
	[Vector3(-75.4,179.5,-767.4),5.0,15.5,3.0,2.1,15.61,0.0,true],

]
const TALUS := [
	[Vector2(-100.1,-808.9),"rocks_a",4.9,.43],
	[Vector2(-97.4,-806.0),"rocks_c",3.7,1.5],
	[Vector2(-104.6,-813.1),"rocks_b",3.4,2.8],
	[Vector2(-102.4,-842.9),"rocks_d",3.1,.77],
	[Vector2(-101.3,-846.6),"boulders",4.5,2.9],
	[Vector2(-97.2,-854.3),"rocks_a",4.4,1.2],
]

func build(terrain) -> Node3D:
	name="HighLakeFracturedEscarpment"
	var stone:=SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var buried:=0
	for row:Array in BUTTRESSES:
		buried+=_buttress(stone,terrain,row)
	stone.index()
	stone.generate_normals()
	var body:=MeshInstance3D.new()
	body.name="GlacialRockFaces"
	body.mesh=stone.commit()
	var sh:=Shader.new()
	sh.code=SHADE
	var finish:=ShaderMaterial.new()
	finish.shader=sh
	finish.set_shader_parameter("rock_scan",STONE)
	finish.set_shader_parameter("rock_relief",RELIEF)
	finish.set_shader_parameter("powder",SNOW)
	body.material_override=finish
	add_child(body)
	var props:=0
	for row:Array in TALUS:
		var p:Vector2=row[0]
		if LAND.sample(p,LAND.FLOW).x<6.7 or LAND.footway(p).x<9.:continue
		if seat_rock(self,terrain,p,row[1],row[2],row[3],.76):props+=1
	set_meta("rock_buttresses",BUTTRESSES.size())
	set_meta("grounded_roots",buried)
	set_meta("kit_talus_groups",props)
	return self

## Snowbank slopes are steeper than the imported group's footprint. Match
## the slope, then seat the lower model vertices against the real triangles
## instead of trusting the imported pivot or just one height sample.
static func seat_rock(parent:Node3D,terrain,p:Vector2,asset:String,width:float,yaw:float,squash:float)->Node3D:
	var root:=Kit.place(parent,asset,Vector3(p.x,terrain.land_face_y(p.x,p.y),p.y),yaw,width,"",squash)
	if not root:return null
	var reach:=clampf(width*.28,.48,2.65)
	var dx:float=(terrain.land_face_y(p.x+reach,p.y)-terrain.land_face_y(p.x-reach,p.y))/(reach*2.)
	var dz:float=(terrain.land_face_y(p.x,p.y+reach)-terrain.land_face_y(p.x,p.y-reach))/(reach*2.)
	var up:=Vector3(-clampf(dx,-.67,.67),1.,-clampf(dz,-.67,.67)).normalized()
	var forward:Vector3=(Basis(Vector3.UP,yaw)*Vector3.BACK).slide(up).normalized()
	root.basis=Basis(up.cross(forward).normalized(),up,forward)
	var bounds:=Kit._bounds(root)
	var gaps:=PackedFloat32Array()
	for mi:Node in root.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=(mi as MeshInstance3D).mesh
		if not mesh:continue
		var local:=Kit._xf_to(mi,root)
		for face in mesh.get_surface_count():
			var pts:PackedVector3Array=mesh.surface_get_arrays(face)[Mesh.ARRAY_VERTEX]
			var stride:=maxi(1,ceili(float(pts.size())/640.))
			for k in range(0,pts.size(),stride):
				var v:=local*pts[k]
				if v.y>bounds.position.y+bounds.size.y*.32:continue
				var q:=root.transform*v
				gaps.append(q.y-terrain.land_face_y(q.x,q.z))
	var shift:=bounds.position.y
	if not gaps.is_empty():
		gaps.sort()
		shift=maxf(gaps[floori((gaps.size()-1)*.86)],gaps[gaps.size()-1]-.20)
	root.position.y-=shift+.23
	root.set_meta("surface_contact_samples",gaps.size())
	return root

func _buttress(st:SurfaceTool,terrain,row:Array)->int:
	# A rounded, layered glacial buttress with a broad crown, not the
	# previous jagged triangle grid. Loft asymmetric rock sections into
	# the actual mountain; each base is sunk and the back is buried.
	var center:Vector3=row[0]
	var width:float=row[1]
	var rise:float=row[2]
	var lean:float=row[3]
	var crown:float=row[4]
	var seed_:float=row[5]
	var turn:=Basis(Vector3.UP,float(row[6]) if row.size()>6 else 0.)
	var tall_slab:bool=row.size()>7 and bool(row[7])
	const RINGS:=28
	const SIDES:=52
	var rings:Array[PackedVector3Array]=[]
	var colors:Array[PackedColorArray]=[]
	for j in RINGS+1:
		var t:=float(j)/RINGS
		var section:=PackedVector3Array()
		var tones:=PackedColorArray()
		# The upper beds recede into a wide irregular cap. A short,
		# curved shoulder rounds the crown rather than tapering to a tip.
		var taper:=1.-.19*t
		var shoulder:=smoothstep(.83 if tall_slab else .75,1.0,t)
		taper*=lerpf(1.,.46 if tall_slab else .22,shoulder)
		var bed:=.36*sin(t*TAU*5.2+seed_)+.17*sin(t*TAU*11.1+seed_*.3)
		var ledge:=smoothstep(.31,.70,absf(sin(t*TAU*4.2+seed_)))
		for i in SIDES:
			var angle:=TAU*float(i)/SIDES
			var cs:=cos(angle)
			var sn:=sin(angle)
			# A shallow superellipse keeps broad stone faces, while the
			# smaller staggered ribs follow real rock weathering.
			var sx:=signf(cs)*pow(absf(cs),.60)
			var sz:=signf(sn)*pow(absf(sn),.72)
			var ribs:float=(.49 if tall_slab else .36)*sin(angle*7.0+t*4.7+seed_)+.19*sin(angle*13.0-t*7.2+seed_*.6)
			var chipped:=.11*sin(angle*23.0+t*21.5+seed_)
			var depth:= -3.2-lean*t + taper*(5.3*sx + maxf(0.,cs)*(bed+ribs+chipped))
			var lateral:=width*taper*sz*(.91+.047*sin(angle*5.0+seed_+t*4.1)) + t*.96*sin(seed_)
			var y:=center.y+rise*t+sin(angle*3.0+seed_+t*2.4)*.62*smoothstep(0.,.20,t)
			y+=crown*.21*sin(angle*2.0+seed_)*shoulder
			y-=shoulder*.63*(.64+.36*cos(angle*4.0+seed_))
			var v:=center+turn*Vector3(depth,0.,lateral)
			# Retain the old mountain bounds: the visible front never
			# extends farther into the waterfall than the former face.
			var land:float=terrain.land_face_y(v.x,v.z)
			if j==0:y=minf(y,land-.68)
			elif cs<-.48:
				y=lerpf(y,minf(y,land-.24),smoothstep(.48,.99,-cs)*.81)
			if j==RINGS:
				y=minf(y,center.y+rise+crown*.12)
			v.y=y
			section.append(v)
			var fissure:=.5+.5*sin(angle*5.+seed_+t*3.1)
			tones.append(Color(fissure,lerpf(.20,.73,ledge),shoulder*.68,.55 if tall_slab else 1.))
		rings.append(section)
		colors.append(tones)
	_rock_group+=1
	for j in RINGS:
		for i in SIDES:
			var k:=(i+1)%SIDES
			var a:Vector3=rings[j][i]
			var b:Vector3=rings[j][k]
			var c:Vector3=rings[j+1][i]
			var d:Vector3=rings[j+1][k]
			var angle:=TAU*(float(i)+.5)/SIDES
			var outward:=turn*Vector3(cos(angle),.24,sin(angle))
			_loft_face(st,a,b,c,colors[j][i],colors[j][k],colors[j+1][i],outward)
			_loft_face(st,b,d,c,colors[j][k],colors[j+1][k],colors[j+1][i],outward)
	var crest:Vector3=Vector3.ZERO
	for v:Vector3 in rings.back():crest+=v
	crest/=SIDES
	crest.y+=.27
	for i in SIDES:
		var k:=(i+1)%SIDES
		_loft_face(st,rings.back()[i],rings.back()[k],crest,colors.back()[i],colors.back()[k],Color(.4,.8,.76,.55 if tall_slab else 1.),Vector3.UP)
	return SIDES

func _loft_face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color,outward:Vector3)->void:
	if (c-a).cross(b-a).dot(outward)<0.:
		var swap:=b
		b=c
		c=swap
		var shade:=cb
		cb=cc
		cc=shade
	st.set_smooth_group(_rock_group)
	st.set_color(ca);st.add_vertex(a)
	st.set_color(cb);st.add_vertex(b)
	st.set_color(cc);st.add_vertex(c)

const SHADE := """
shader_type spatial;
render_mode diffuse_burley,cull_disabled;
uniform sampler2D rock_scan:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_relief:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D powder:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 wn;
float hashp(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.54); }
float field(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hashp(i),hashp(i+vec2(1,0)),f.x),mix(hashp(i+vec2(0,1)),hashp(i+1.),f.x),f.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	float wind=field(wp.xz*.21+vec2(wp.y*.079,2.1));
	float stone=field(vec2(wp.z*.19,wp.y*.41));
	vec3 weight=pow(abs(normalize(wn)),vec3(3.));
	weight/=max(dot(weight,vec3(1.)),.001);
	vec2 face=vec2(wp.z+wp.y*.25,-wp.y)*.19;
	vec3 rock=texture(rock_scan,face).rgb*weight.x+
		texture(rock_scan,wp.xz*.19).rgb*weight.y+texture(rock_scan,wp.xy*.19).rgb*weight.z;
	float freckle=field(vec2(wp.z,wp.y)*1.9+wp.x*.51);
	float bed = (wp.y+wp.x*.19-wp.z*.10)*.25+field(wp.xz*.106)*2.03+wind*.48;
	float strata = (1.-smoothstep(.036,.17,abs(fract(bed)-.5)))*smoothstep(.34,.77,stone*.55+wind*.45);
	float fractures = 1.-smoothstep(.03,.14,abs(fract(wp.z*.30+wp.x*.27+field(vec2(wp.y*.13,wp.z*.09))*.81)-.5));
	fractures*=smoothstep(.31,.69,field(vec2(wp.y*.42,wp.z*.095)));
	rock=rock*vec3(1.08,1.045,1.00)*(.82+stone*.33+freckle*.15)*(1.-.14*strata-.11*fractures);
	rock=mix(rock,rock*.75,COLOR.r*.21);
	rock=rock*mix(vec3(.82,.92,1.03),vec3(1.23,1.18,1.10),smoothstep(.52,1.,COLOR.a))+vec3(.025,.018,.012)*(0.7+stone*.6);
	float shelf=max(wn.y,0.);
	float frost=field(vec2(wp.z*.49,wp.y*.34)+wp.x*.32);
	float snow=smoothstep(.32,.68,shelf+(wind-.48)*.43+(COLOR.g-.40)*.23);
	snow*=smoothstep(.28,.69,wind*.53+frost*.47);
	float powder_catch=smoothstep(.25,.73,COLOR.b)*smoothstep(.18,.67,shelf+.30);
	snow=max(snow,powder_catch*(.76+.24*frost));
	float dust = texture(powder,wp.xz*.39).r;
	ALBEDO=mix(rock,vec3(.75,.81,.89)*(.83+.18*dust),snow);
	vec2 bump=texture(rock_relief,face).rg*2.-1.;
	vec3 tangent=normalize(cross(vec3(0.,1.,0.),wn)+vec3(.0001));
	vec3 across=normalize(cross(wn,tangent));
	vec3 relief=tangent*bump.x+across*bump.y;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(relief*(1.-snow)*.31,0.)).xyz);
	ROUGHNESS=mix(.84,.97,snow);
	SPECULAR=mix(.26,.16,snow);
}
"""
