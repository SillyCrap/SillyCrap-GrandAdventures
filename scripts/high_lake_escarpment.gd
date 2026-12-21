extends Node3D
## World-space rock on either side of the meltwater cut. Use the same cues
## as the winter mountain behind it: broken vertical slabs, uneven ledges,
## and snow in shelves and gullies instead of a smooth white skin.
const LAND := preload("res://scripts/high_lake_landform.gd")
const STONE := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const RELIEF := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const SNOW := preload("res://assets/shared/world_detail/snow_02_color.webp")
const BANDS := [0.0,.17,.23,.38,.45,.57,.63,.81,.88,1.0]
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
	var center:Vector3=row[0]
	var width:float=row[1]
	var rise:float=row[2]
	var lean:float=row[3]
	var broken:float=row[4]
	var seed:float=row[5]
	var turn:=Basis(Vector3.UP,float(row[6]) if row.size()>6 else 0.)
	var depth_axis:=turn*Vector3.RIGHT
	const COLS:=13
	var rows:Array[PackedVector3Array]=[]
	for j in BANDS.size():
		var band:float=BANDS[j]
		var section:=PackedVector3Array()
		for i in COLS:
			var u:=lerpf(-1.,1.,float(i)/float(COLS-1))
			var off:=sin(i*2.21+seed)*.49+cos(i*1.32+seed)*.25
			var lateral:=width*u*(1.-band*.24)+band*1.9*sin(seed)
			var fracture:=cos(i*2.64+seed)*.74 + .41*sin(i*.92+seed)
			var exposed:=sin(PI*float(i)/(COLS-1))
			var step:=(.67+.68*sin(i*.96+j*1.12+seed)) if j in [1,3,5,7] else (-.36 if j in [2,4,6,8] else 0.)
			var depth:float=-lean*band+exposed*(2.55+fracture+step)-1.75*absf(u)
			if i==0 or i==COLS-1:depth-=2.1
			var point:=center+turn*Vector3(depth,0.,lateral)
			var y:=center.y+rise*band+(sin(i*.87+j*.23+seed)*1.45+off*.5)*smoothstep(0.,.23,band)
			y+=pow(band,3.)*broken*(.58*cos(u*3.65+seed)+off*.12)
			if j==0:
				y=minf(y,terrain.land_face_y(point.x,point.z)-.85)
			elif i==0 or i==COLS-1:
				y=lerpf(y,terrain.land_face_y(point.x,point.z)-.14,.50)
			point.y=y
			section.append(point)
		for index in [COLS-1,0]:
			var v:=section[index]-depth_axis*(4.7+3.3*band)
			v.y=minf(v.y+.25,terrain.land_face_y(v.x,v.z)-.34)
			section.append(v)
		rows.append(section)
	for j in rows.size()-1:
		for i in rows[j].size():
			var k:=(i+1)%rows[j].size()
			var a:=rows[j][i]; var b:=rows[j][k]
			var c:=rows[j+1][i];var d:=rows[j+1][k]
			var front:=turn*(Vector3.RIGHT if i<COLS-1 else (Vector3.LEFT if i==COLS else (Vector3.BACK if i==COLS-1 else Vector3.FORWARD)))
			var crack:=.46+.54*sin(i*5.2+seed)*sin(j*.68+1.7)
			var tint:=Color(clampf(crack,.0,1.),.76 if j in [1,3,5,7] else .18,0.,1.)
			_fractured_face(st,a,b,c,front,tint)
			_fractured_face(st,b,d,c,front,tint)
	var crown:PackedVector3Array=rows.back()
	var cap:=PackedVector3Array()
	for i in COLS:
		var p:=crown[i]
		p-=depth_axis*(.75+1.35*pow(absf(sin(seed+i*.54)),1.8))
		p.y-=.49+.48*absf(cos(seed+i*.97))
		cap.append(p)
	for i in COLS-1:
		var back:Vector3=cap[i].lerp(cap[i+1],.5)-depth_axis*5.1-Vector3.UP*1.8
		back.y=minf(back.y,terrain.land_face_y(back.x,back.z)-.4)
		var cap_mask:=.28+.60*pow(absf(sin(seed+i*.64)),1.3)
		var cap_tint:=Color(.3,.84,cap_mask,1.)
		_fractured_face(st,crown[i],crown[i+1],cap[i],Vector3.UP,cap_tint)
		_fractured_face(st,crown[i+1],cap[i+1],cap[i],Vector3.UP,cap_tint)
		_tri(st,cap[i],cap[i+1],back,Vector3.UP,Color(.3,.94,0.,1.))
	return COLS

func _fractured_face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,face:Vector3,tint:Color)->void:
	if maxf(a.distance_to(b),maxf(a.distance_to(c),b.distance_to(c)))<1.1:
		_tri(st,a,b,c,face,tint)
		return
	var edges:=[a,a.lerp(b,.5),b,b.lerp(c,.5),c,c.lerp(a,.5)]
	var n:=(c-a).cross(b-a).normalized()
	if n.dot(face)<0.:n=-n
	var core:=(a+b+c)/3.
	var seed:=core.x*.61+core.y*.78+core.z*.42
	core+=n*(.071*sin(seed*2.7)+.049*cos(seed*.58))
	for i in edges.size():
		var v:=tint
		v.r=clampf(v.r+.052*sin(float(i)*2.3+seed),0.,1.)
		_tri(st,edges[i],edges[(i+1)%edges.size()],core,face,v)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,face:Vector3,tint:Color)->void:
	if (c-a).cross(b-a).dot(face)<0.:
		var swap:=b;b=c;c=swap
	st.set_smooth_group(-1)
	for p:Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)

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
	rock=rock*vec3(1.06,1.025,1.02)*(.82+stone*.35+freckle*.15);
	rock=mix(rock,rock*.69,COLOR.r*.24);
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
