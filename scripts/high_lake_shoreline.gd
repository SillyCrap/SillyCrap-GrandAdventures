extends Node3D
## Discrete, bank-hugging ice shelves and sheltered trees at the lake below
## the bridge. Visual only: the existing lake and terrain still own contact.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const ESCARPMENT:=preload("res://scripts/high_lake_escarpment.gd")
const ARC:=[Vector3(.21,.57,.81),Vector3(.93,1.26,.74),Vector3(1.61,1.91,1.0),Vector3(2.01,2.37,.84),Vector3(-1.38,-1.12,.72)]
const FOREST:=[Vector4(1.02,1.47,1.06,1.20),Vector4(.48,.94,1.094,1.26),Vector4(.01,.29,1.11,1.22),Vector4(-.43,-.18,1.12,1.28)]
const LAKE_ICE := preload("res://assets/shared/world_detail/snow_04_normal.webp")

func build(terrain)->Node3D:
	name="HighLakeLowerShore"
	_ice(terrain)
	_shingle(terrain)
	_copses(terrain)
	add_child(preload("res://scripts/high_lake_thaw_ground.gd").new().build(terrain))
	return self

func _ice(terrain)->void:
	const SEGS:=31
	const ROWS:=7
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var geometry:=0
	for arc:Vector3 in ARC:
		var patch:=PackedVector3Array()
		var mesh_uv:=PackedVector2Array()
		for i in SEGS+1:
			var pct:=float(i)/SEGS
			var a:=lerpf(arc.x,arc.y,pct)
			var band:=sin(pct*PI)
			for j in ROWS+1:
				var u:=float(j)/ROWS
				var width:float=(.010+.054*pow(maxf(0.,band),.8))*arc.z
				width*=.80+.18*sin(19.3*a)+.12*cos(43.0*a)+.10*sin(107.3*a)
				var r:float=.998+u*.017-(1.-u)*width
				var pt:=LAND.edge(a,r)
				var ground:float=terrain.land_face_y(pt.x,pt.y)
				patch.append(Vector3(pt.x,maxf(LAND.LAKE_Y+.029,ground+.022),pt.y))
				mesh_uv.append(Vector2(u,pct))
		for i in SEGS:
			for j in ROWS:
				var k:=i*(ROWS+1)+j
				for v:int in [k,k+1,k+ROWS+1,k+1,k+ROWS+2,k+ROWS+1]:
					st.set_normal(Vector3.UP)
					st.set_uv(mesh_uv[v])
					st.add_vertex(patch[v])
		geometry+=1
	var frost:=MeshInstance3D.new()
	frost.name="LakeEdgeShelfIce"
	frost.mesh=st.commit()
	frost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh:=Shader.new();sh.code=ICE
	var mat:=ShaderMaterial.new();mat.shader=sh
	mat.set_shader_parameter("frost_relief",LAKE_ICE)
	mat.render_priority=2
	frost.material_override=mat
	add_child(frost)
	set_meta("ice_shelves",geometry)

func _shingle(terrain)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SLICES:=34
	for arc:Vector3 in [Vector3(.38,1.24,1.),Vector3(1.36,1.97,1.),Vector3(-.43,.04,.8),Vector3(-1.68,-.93,.72),Vector3(2.38,2.76,.6)]:
		var samples:=PackedVector3Array()
		var uvs:=PackedVector2Array()
		for i in SLICES+1:
			var t:=float(i)/SLICES
			var a:=lerpf(arc.x,arc.y,t)
			for j in 6:
				var u:=float(j)/5.
				var width:float=(.017+.015*sin(a*10.6)+.009*cos(a*23.7))*arc.z
				var pt:=LAND.edge(a,.998+u*maxf(width,.010))
				var y:float=terrain.land_face_y(pt.x,pt.y)+.035
				samples.append(Vector3(pt.x,y,pt.y))
				uvs.append(Vector2(u,t))
		for i in SLICES:
			for j in 5:
				var k:=i*6+j
				for v:int in [k,k+1,k+6,k+1,k+7,k+6]:
					st.set_uv(uvs[v]);st.set_normal(Vector3.UP);st.add_vertex(samples[v])
	var bank:=MeshInstance3D.new()
	bank.name="ExposedWetShingle"
	bank.mesh=st.commit()
	bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader:=Shader.new()
	shader.code=SHINGLE
	var mat:=ShaderMaterial.new();mat.shader=shader
	mat.set_shader_parameter("pebbles",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	mat.set_shader_parameter("grit",preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp"))
	mat.render_priority=-2
	bank.material_override=mat
	add_child(bank)

const SHINGLE:="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform sampler2D pebbles:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D grit:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float fleck=texture(pebbles,wp.xz*.8).r;
	float bank=smoothstep(.03,.27,UV.x)*(1.-smoothstep(.43,.99,UV.x+fleck*.25));
	bank*=smoothstep(.00,.11,UV.y)*(1.-smoothstep(.88,1.,UV.y));
	ALBEDO=texture(pebbles,wp.xz*.83).rgb*vec3(.54,.62,.69);
	NORMAL_MAP=texture(grit,wp.xz*.83).rgb;
	NORMAL_MAP_DEPTH=.36;
	ROUGHNESS=.52+.32*UV.x;
	ALPHA=bank*.87;
}
"""

func _copses(terrain)->void:
	var kit:Array=Terrain.pine_kit()
	var count:=0
	var soft:=0
	if kit.is_empty():return
	var rng:=RandomNumberGenerator.new()
	rng.seed=563624
	var mesh:Mesh=kit[0]
	var poses:Array[Transform3D]=[]
	var anchors:Array[Vector2]=[]
	for arc:Vector4 in FOREST:
		for i in 21:
			var a:=lerpf(arc.x,arc.y,float(i%11)/10.)+rng.randf_range(-.024,.024)
			var r:=remap(i,0.,20.,arc.z,arc.w)+rng.randf_range(-.032,.032)
			var p:=LAND.edge(a,r)
			if p.x<42. or LAND.clear_plants(p) or LAND.footway(p).x<3.9:continue
			var y:float=terrain.land_face_y(p.x,p.y)
			if y<LAND.LAKE_Y+.58:continue
			var clear:=true
			for q:Vector2 in anchors:
				if q.distance_squared_to(p)<7.0:
					clear=false
					break
			if not clear:continue
			var slope:=0.
			for of:Vector2 in [Vector2(.65,.55),Vector2(-.65,.55),Vector2(.65,-.55),Vector2(-.65,-.55)]:
				slope=maxf(slope,absf(terrain.land_face_y(p.x+of.x,p.y+of.y)-y))
			if slope>.66:continue
			var h:=rng.randf_range(2.6,5.9)
			var scale:float=float(kit[1])*h
			var at:=Vector3(p.x,y-mesh.get_aabb().position.y*scale-.042,p.y)
			var spread:=.82+.15*sin(p.x*.81+p.y*.57)
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(spread,1.,spread)*scale),at))
			anchors.append(p);count+=1
			var brush:=p+Vector2(rng.randf_range(-1.8,1.8),rng.randf_range(-1.2,1.22))
			if count%3==0 and LAND.footway(brush).x>4.1 and terrain.land_face_y(brush.x,brush.y)>LAND.LAKE_Y+.36:
				var shrub:=Vector3(brush.x,terrain.land_face_y(brush.x,brush.y)-.13,brush.y)
				Kit.place(self,"bush_snow",shrub,rng.randf()*TAU,rng.randf_range(1.05,2.25))
				soft+=1
			if count%7==0 and LAND.footway(brush).x>5.:
				ESCARPMENT.seat_rock(self,terrain,brush,"rocks_c",rng.randf_range(1.2,2.75),rng.randf()*TAU,.54)
	if not poses.is_empty():
		preload("res://scripts/pine_render_chunks.gd").add_to(self,mesh,poses,"ShorelinePineUnderstory",135.)
	set_meta("lower_shore_pines",count)
	set_meta("lower_shore_shrubs",soft)

const ICE:="""
shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
uniform sampler2D frost_relief:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 wp;
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
vec4 a=fract(sin(vec4(i.x+i.y*57.,i.x+1.+i.y*57.,i.x+(i.y+1.)*57.,i.x+1.+(i.y+1.)*57.))*43758.545);
return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float crumb=n(wp.xz*1.9);
	float milky=n(wp.xz*.39)*.55+crumb*.45;
	float end=smoothstep(.01,.17,UV.y)*(1.-smoothstep(.85,.995,UV.y));
	float lip=smoothstep(.06,.78,UV.x+(crumb-.44)*.34);
	float bank=1.-smoothstep(.79,1.02,UV.x);
	float salt=pow(max(1.-abs(sin(wp.x*.59+wp.z*.77+n(wp.xz*.42)*3.2))*3.6,0.),1.6);
	ALBEDO=mix(vec3(.33,.55,.65),vec3(.79,.88,.92),clamp(milky*.54+lip*.63+salt*.14,0.,1.));
	ROUGHNESS=.36+.44*lip;
	SPECULAR=.34;
	NORMAL_MAP=texture(frost_relief,wp.xz*.52).rgb;
	NORMAL_MAP_DEPTH=.23;
	ALPHA=end*bank*lip*(.58+milky*.29);
}
"""
