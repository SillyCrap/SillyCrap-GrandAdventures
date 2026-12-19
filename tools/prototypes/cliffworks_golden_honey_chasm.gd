extends SceneTree
## A standalone Godot route/lighting prototype, never loaded by Main.
## The Mount Gloom landing is a placeholder. The optional ring is decorative.
const STONE = preload("res://scripts/cave_rock_finish.gd")
const MAIN = [
	Vector3(-13,5.2,20),Vector3(-16,5.8,13),Vector3(-19,6.3,7),Vector3(-21.15,7.2,1.2),
	Vector3(-22,7.2,-2),Vector3(-22.48,7.2,-5.0),Vector3(-23,7.8,-10),Vector3(-23.4,8.25,-19),
	Vector3(-22.3,8.8,-27),Vector3(-17.0,9.6,-32)
]
const FAR = [Vector3(10,11.4,-40),Vector3(16,12.2,-44),Vector3(20,13.2,-50),Vector3(24,14.2,-57)]
const ISLAND_SPUR = [Vector3(-22,7.2,-2),Vector3(-18.3,7.20,-.8),Vector3(-14.0,5.95,3.2),Vector3(-8.4,4.3,5.0),Vector3(-3.0,2.65,3.4),Vector3(.65,1.25,-.52),Vector3(2.20,0.15,-4.50),Vector3(2.60,0.15,-8.0)]
const LAKE_Y=-1.65
const GOLD=Color("#f6b447")
var scene=Node3D.new()
var basalt:ShaderMaterial
var wood:Material
var rope:Material
var gold:Material
var light:SpotLight3D
var beam:MeshInstance3D
var eye_pos := Vector3(16.25,18.55,-15.55)
var main_strip:PackedVector3Array
var side_strip:PackedVector3Array
var bridge_strip:PackedVector3Array
var far_strip:PackedVector3Array
var phase=0.0

func _initialize() -> void:
	run.call_deferred()
func solid_material(c:Color,r:float,g:=0.0,metal:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.roughness=r;m.metallic=metal
	if g>0.0:
		m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=g
	return m
func box(p:Vector3,size:Vector3,mat:Material,rotation_:=0.0)->MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	var n:=MeshInstance3D.new()
	n.mesh=m;n.position=p;n.rotation.y=rotation_;n.material_override=mat
	scene.add_child(n)
	return n
func bar(a:Vector3,b:Vector3,width:float,mat:Material)->MeshInstance3D:
	var p:=box((a+b)*.5,Vector3(width,a.distance_to(b),width),mat)
	p.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return p
func quad(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	dst.append_array(PackedVector3Array([a,b,c,b,d,c]))
func geom(tag:String,faces:PackedVector3Array,mat:Material,collision:=false,visible:=true)->void:
	if visible:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for v in faces: st.add_vertex(v)
		st.generate_normals()
		var mi:=MeshInstance3D.new()
		mi.name=tag;mi.mesh=st.commit();mi.material_override=mat
		scene.add_child(mi)
	if collision:
		var body:=StaticBody3D.new();body.name=tag+"Support"
		var col:=CollisionShape3D.new();var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true;shape.set_faces(faces);col.shape=shape
		body.add_child(col);scene.add_child(body)
func point_light(p:Vector3,c:Color,e:float,re:float)->void:
	var n:=OmniLight3D.new()
	n.position=p;n.light_color=c;n.light_energy=e;n.omni_range=re
	scene.add_child(n)
func lantern(p:Vector3)->void:
	box(p,Vector3(.27,.36,.27),solid_material(GOLD,.3,1.10))
	for y in [-.23,.23]: box(p+Vector3.UP*y,Vector3(.42,.10,.42),rope)
	point_light(p+Vector3.UP*.14,GOLD,2.4,10.)
func rock_tower(at:Vector3,r:Vector2,height:float,key:int)->void:
	var faces:=PackedVector3Array()
	var prior:=PackedVector3Array()
	for j in 5:
		var ring:=PackedVector3Array()
		for i in 9:
			var a:=float(i)*TAU/9.
			var f:float=[1.17,1.0,.86,.72,.57][j]
			f*=1.+.16*sin(float(i)*2.47+float(key)*.91+float(j)*.77)
			var lean:=Vector3(sin(float(key)*1.9)*j*.61,0,cos(float(key)*.78)*j*.43)
			ring.append(at+lean+Vector3(cos(a)*r.x*f,height*float(j)*.25+.22*cos(float(i)*2.28+float(j)),sin(a)*r.y*f))
		if not prior.is_empty():
			for i in 9:
				var n:=(i+1)%9
				quad(faces,prior[i],prior[n],ring[i],ring[n])
		prior=ring
	for i in 9:
		faces.append_array(PackedVector3Array([prior[i],prior[(i+1)%9],at+Vector3(sin(float(key)*1.9)*2.44,height+.07,cos(float(key)*.78)*1.72)]))
	geom("FracturedPillar",faces,basalt)
func cavern()->void:
	var faces:=PackedVector3Array()
	var prior:=PackedVector3Array()
	for j in 8:
		var ring:=PackedVector3Array()
		for i in 46:
			var a:=float(i)*TAU/46.
			var f:float=[.84,1.00,1.04,1.03,1.01,.94,.78,.34][j]
			f+=.13*sin(float(i)*1.16+float(j)*.33)+.057*cos(float(i)*2.31+float(j)*.79)
			ring.append(Vector3(cos(a)*31.5*f,-7.5+j*5.8+1.5*sin(float(i)*.62+float(j)*1.30),-14.+sin(a)*43.5*f))
		if not prior.is_empty():
			for i in 46:
				var n:=(i+1)%46
				quad(faces,prior[i],ring[i],prior[n],ring[n])
		prior=ring
	for i in 46:faces.append_array(PackedVector3Array([prior[i],Vector3(0,35,-14),prior[(i+1)%46]]))
	geom("HugeFoldedCeilingAndCliffs",faces,basalt)
	for p in [
		[Vector3(-26,-8,12), Vector2(4.2,5.4),27.0],
		[Vector3(-30,-8,-13),Vector2(4.8,6.3),30.0],
		[Vector3(-30,-8,-24),Vector2(5.4,6.0),31.0],
		[Vector3(25,-8,-4),Vector2(5.8,6.7),35.0],
		[Vector3(29,-8,-24),Vector2(7.1,7.),37.0],
		[Vector3(25,-8,-48),Vector2(7.6,8.6),34.0],
		[Vector3(-22,-8,-39),Vector2(4.9,5.1),21.0],
		[Vector3(4,-8,-47),Vector2(6.5,7.4),16.0]
	]:
		rock_tower(p[0],p[1],p[2],int(absf(p[0].z)))
func sample(marks:Array)->PackedVector3Array:
	var out:=PackedVector3Array()
	for i in marks.size()-1:
		var a:Vector3=marks[i];var b:Vector3=marks[i+1]
		var steps:=ceili(a.distance_to(b)/.60)
		for k in steps: out.append(a.lerp(b,float(k)/steps))
	out.append(marks[-1])
	return out
func catwalk(tag:String,pts:PackedVector3Array,width:float,bridge:=false,guard:=false)->void:
	var deck:=PackedVector3Array()
	var cut:=PackedVector3Array()
	var rails:=PackedVector3Array()
	var previous:=Vector3.ZERO
	for i in pts.size()-1:
		var a:=pts[i];var b:=pts[i+1]
		var d:=(b-a).normalized()
		var across:=d.cross(Vector3.UP).normalized()
		var next:=(pts[mini(i+2,pts.size()-1)]-a).normalized().cross(Vector3.UP).normalized()
		if i==0:previous=across
		var w:=width*.5
		var left:=a+previous*w;var right:=a-previous*w
		var nleft:=b+next*w;var nright:=b-next*w
		quad(deck,left,nleft,right,nright)
		if bridge:
			var len:=a.distance_to(b)
			var at:=(a+b)*.5-Vector3.UP*.065
			var skew:=sin(float(i)*1.78)
			var board:=box(at,Vector3(width+skew*.11,.14,len*.93),wood,atan2(d.x,d.z)+skew*.041)
			board.rotation.z=.025*skew
		else:
			quad(cut,left,nleft,left+previous*.47-Vector3.UP*(2.0+.58*sin(i*.43)),nleft+next*.47-Vector3.UP*(2.0+.58*sin((i+1)*.43)))
			quad(cut,right,nright,right-previous*.32-Vector3.UP*1.75,nright-next*.32-Vector3.UP*1.75)
		if guard:
			for k:float in [-1.,1.]:
				if tag=="LanternLedge" and k>0.0 and a.z>-5.4 and a.z<1.7: continue
				var rail_a:=a+previous*w*k
				var rail_b:=b+next*w*k
				quad(rails,rail_a,rail_b,rail_a+Vector3.UP*.95,rail_b+Vector3.UP*.95)
				bar(rail_a+Vector3.UP*.89,rail_b+Vector3.UP*.89,.057,rope)
				bar(rail_a+Vector3.UP*.48,rail_b+Vector3.UP*.48,.035,rope)
				if i%4==0: bar(rail_a-Vector3.UP*.15,rail_a+Vector3.UP*1.02,.13,wood)
		previous=next
	geom(tag,deck,basalt,true,not bridge)
	if not cut.is_empty():geom(tag+"RockShelf",cut,basalt)
	if not rails.is_empty():geom(tag+"Guard",rails,rope,true,false)
func crossings()->void:
	main_strip=sample(MAIN)
	side_strip=sample(ISLAND_SPUR)
	far_strip=sample(FAR)
	var a:Vector3=MAIN[-1];var b:Vector3=FAR[0]
	for i in 49:
		var t:=float(i)/48.
		bridge_strip.append(a.lerp(b,t)-Vector3.UP*(sin(t*PI)*1.92))
	catwalk("LanternLedge",main_strip,3.85,false,true)
	catwalk("OptionalIslandDescent",side_strip,2.62)
	catwalk("TrestleAcrossTheDrop",bridge_strip,2.28,true,true)
	catwalk("UpperGloomApproach",far_strip,3.4,false,true)
	for s in [1,2,4,6]:
		var p:Vector3=MAIN[s];lantern(p+Vector3(-1.64,1.06,0.0))
		bar(p+Vector3(-1.64,-.14,0.0),p+Vector3(-1.64,.87,0.0),.13,rope)
	for p:Vector3 in [MAIN[-1],FAR[0],FAR[-1]]:
		for dx in [-1.4,1.4]:
			bar(p+Vector3(dx,-.8,0),p+Vector3(dx,2.48,0),.34,wood)
			lantern(p+Vector3(dx,2.12,-.15))
		bar(p+Vector3(-1.65,2.32,0),p+Vector3(1.65,2.32,0),.31,wood)
	var start:Vector3=FAR[-1]
	var sign:=Label3D.new();sign.text="↑  MOUNT GLOOM";sign.font_size=44;sign.pixel_size=.010
	sign.modulate=Color("#ffd18c");sign.outline_size=10
	sign.position=start+Vector3(0,2.78,.12)
	scene.add_child(sign)
func honey_surface()->void:
	var lake:=MeshInstance3D.new()
	var grid:=PlaneMesh.new();grid.size=Vector2(76,99);grid.subdivide_width=36;grid.subdivide_depth=37
	lake.mesh=grid;lake.position=Vector3(0,LAKE_Y,-15)
	var glow:=ShaderMaterial.new();glow.shader=Shader.new()
	glow.shader.code="""
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
	VERTEX.y+=.042*sin(p.y*.58+p.x*.21-TIME*1.08)+.025*sin(p.x*1.02-p.y*.32+TIME*.78);
}
void fragment(){
	float r=length((p-vec2(3.,4.))/vec2(28.5,42.));
	float q=sin(p.x*.26+p.y*.35+sin(p.y*.16)*1.3-TIME*.21)*.5+.5;
	float f=pow(1.-max(dot(normalize(NORMAL),normalize(VIEW)),0.),2.74);
	float lines=pow(max(.0,sin(p.x*1.5+p.y*2.1+3.*sin(p.y*.35)-TIME*.71)),9.);
	float wide=sin(p.x*.6+p.y*.21+TIME*.41)*.5+.5;
	vec3 deep=mix(vec3(.28,.071,.005),vec3(.73,.309,.023),q*.75);
	float margin=smoothstep(.80,1.16,r);
	vec3 body=mix(deep,vec3(.13,.054,.014),margin*.82);
	ALBEDO=body+vec3(.34,.20,.05)*wide*.19;
	EMISSION=body*(.58-margin*.24)+vec3(1.,.65,.18)*(lines*.054+f*.10);
	NORMAL=normalize(NORMAL+vec3(sin(p.y*.61+p.x*.86-TIME)*.11,sin(p.x*.54-p.y*.91+TIME*.83)*.070,0));
	ROUGHNESS=.27+wide*.14+margin*.12;
	METALLIC=.18;
}
"""
	lake.material_override=glow;scene.add_child(lake)
	var flow:=solid_material(Color("#b96515"),.26,.41,.13)
	for f in [
		[Vector3(24.7,19,-11),Vector3(22.8,LAKE_Y,-10.4),.61],
		[Vector3(24.0,15.8,-13),Vector3(22.0,LAKE_Y,-12.4),.34],
		[Vector3(-27.9,20.0,-30),Vector3(-25.6,LAKE_Y,-29.7),.48],
		[Vector3(12,26.0,-40),Vector3(10,LAKE_Y,-39),.25]
	]:
		var rod:=CylinderMesh.new();rod.top_radius=f[2]*.85;rod.bottom_radius=f[2]*1.15;rod.height=f[0].distance_to(f[1]);rod.radial_segments=9
		var n:=MeshInstance3D.new();n.mesh=rod;n.position=(f[0]+f[1])*.5;n.basis=Basis(Quaternion(Vector3.UP,(f[0]-f[1]).normalized()));n.material_override=flow
		scene.add_child(n)
		rock_tower(f[0]+Vector3(1.1,-2.1,-.9),Vector2(3.25,2.82),7.8,int(absf(f[0].z))+21)
		point_light(f[1]+Vector3.UP*2.0,Color("#ff9b24"),2.75,23.0)
func island()->void:
	var top:=PackedVector3Array();var cliff:=PackedVector3Array()
	var c:=Vector3(2.5,.15,-8.0)
	for i in 18:
		var a:=float(i)*TAU/18.;var b:=float(i+1)*TAU/18.
		var p:=c+Vector3(cos(a)*5.0*(.92+.13*sin(i*1.82)),0,sin(a)*4.8)
		var q:=c+Vector3(cos(b)*5.0*(.92+.13*sin((i+1)*1.82)),0,sin(b)*4.8)
		top.append_array(PackedVector3Array([c,p,q]))
		quad(cliff,p,q,p-Vector3.UP*2.2,q-Vector3.UP*2.2)
	geom("RingIsland",top,basalt,true)
	geom("SlickIslandWalls",cliff,basalt)
	var ped:=Vector3(3.3,.15,-8.85)
	var base:=CylinderMesh.new()
	base.top_radius=.56;base.bottom_radius=.83;base.height=.90;base.radial_segments=8
	var plinth:=MeshInstance3D.new();plinth.mesh=base;plinth.position=ped+Vector3.UP*.45;plinth.material_override=basalt;scene.add_child(plinth)
	var tm:=TorusMesh.new();tm.inner_radius=.222;tm.outer_radius=.315;tm.rings=26;tm.ring_segments=12
	var n:=MeshInstance3D.new();n.mesh=tm;n.material_override=gold;n.position=ped+Vector3(0,1.16,0);n.rotation=Vector3(.84,.28,.12)
	scene.add_child(n)
	point_light(n.position+Vector3(0,.74,1.5),Color("#ffd56b"),1.25,4.65)
func eye_tower()->void:
	var p:=Vector3(19,-4.5,-20.4)
	rock_tower(p,Vector2(4.5,4.22),22.5,5)
	var black:=solid_material(Color("#242322"),.81)
	for i in 4:
		var y:=10.1+float(i)*2.02
		box(Vector3(18.2,y,-19.2),Vector3(5.8-float(i)*.65,1.22,4.25-float(i)*.47),black,.12)
		var off:=2.45-float(i)*.28
		for e in [-1.,1.]:
			bar(Vector3(18.2+off*e,y,-16.9),Vector3(17.85+off*e,y+1.69,-17.11),.24,black)
	var front:=Vector3(-.77,-.10,.62).normalized()
	var horizontal:=front.cross(Vector3.UP).normalized()
	var crown:=box(eye_pos-front*.60,Vector3(3.65,1.32,1.2),black,atan2(front.x,front.z))
	var eye_rim:=solid_material(Color("#ed9e34"),.38,1.3)
	for sign_:float in [-1.,1.]:
		for i in 12:
			var u:=float(i)/12.
			var v:=float(i+1)/12.
			var pa:=eye_pos+horizontal*lerpf(-1.50,1.50,u)+Vector3.UP*sin(u*PI)*.48*sign_
			var pb:=eye_pos+horizontal*lerpf(-1.50,1.50,v)+Vector3.UP*sin(v*PI)*.48*sign_
			bar(pa,pb,.146,eye_rim)
	for i in [-1.6,1.6]:
		bar(eye_pos+horizontal*i-front*.32-Vector3.UP*.81,eye_pos+horizontal*i-front*.32+Vector3.UP*.94,.33,black)
	var eye:=SphereMesh.new();eye.radius=.31;eye.height=.62
	var pupil:=MeshInstance3D.new();pupil.mesh=eye;pupil.position=eye_pos+front*.13;pupil.material_override=solid_material(Color("#ffd682"),.30,3.1);scene.add_child(pupil)
	light=SpotLight3D.new();light.position=eye_pos;light.light_color=Color("#ffca69");light.light_energy=3.1;light.spot_angle=8.0;light.spot_range=71.;light.shadow_enabled=true
	scene.add_child(light)
	beam=MeshInstance3D.new();beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s:=ShaderMaterial.new();s.shader=Shader.new()
	s.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
void fragment(){
	ALBEDO=vec3(.98,.67,.29);
	ALPHA=pow(max(0.,1.-abs(dot(normalize(NORMAL),normalize(VIEW)))),1.4)*.056*(1.-UV.y*.56);
}
"""
	beam.material_override=s
	var cone:=CylinderMesh.new()
	cone.height=1.0;cone.top_radius=.008;cone.bottom_radius=.124;cone.radial_segments=27
	beam.mesh=cone
	scene.add_child(beam)
func aim(p:Vector3)->void:
	light.look_at(p)
	var delta:=p-eye_pos
	beam.position=(p+eye_pos)*.5
	beam.basis=Basis(Quaternion(Vector3.UP,-delta.normalized())).scaled_local(Vector3.ONE*delta.length())
func sweep(t:float)->void:
	var x:=sin(t*.63)
	aim(Vector3(-5.0+x*9.5,.64+sin(t*.29)*1.92,-16.5+cos(t*.63)*12.0))

func music() -> AudioStreamWAV:
	var rate:=22050
	var duration:=19.2
	var pcm:=PackedByteArray();pcm.resize(int(rate*duration)*2)
	var roots:=[55.,49.0,46.25,51.91]
	for i in int(rate*duration):
		var t:=float(i)/rate
		var gain:=smoothstep(0.,2.7,t)*(1.-smoothstep(duration-2.6,duration,t))
		var chord:=mini(3,int(t/4.8))
		var local:=fposmod(t,4.8)
		var bloom:=smoothstep(0.,1.6,local)*(1.-smoothstep(3.65,4.8,local))
		var f:float=roots[chord]
		var bass:=sin(TAU*36.71*t)*.082+sin(TAU*73.42*t+.23*sin(TAU*.19*t))*.041
		var strings:=.0
		for ratio:float in [1.,1.5,2.3811,3.0]:
			var k:=f*ratio
			strings+=(sin(TAU*k*t+.8*sin(TAU*4.2*t))+sin(TAU*(k+.72)*t+.42*sin(TAU*3.7*t))*.62+sin(TAU*k*2.0*t)*.22)*.029
		var dt:=t-4.68
		var swell:=smoothstep(0.,.22,dt)*(1.-smoothstep(.82,2.9,dt))
		var sting:=(sin(TAU*110.*t)+.23*sin(TAU*330.37*t)+.18*sin(TAU*263.1*t))*.12*swell
		var dot_:=fposmod(t+.10,1.47)
		var drip:=sin(TAU*(441.*dot_-22.*dot_*dot_))*exp(-dot_*12.)*.044
		var sound:=tanh((bass+strings*bloom+sting+drip)*gain*1.6)*.68
		pcm.encode_s16(i*2,int(sound*32766.))
	var w:=AudioStreamWAV.new();w.format=AudioStreamWAV.FORMAT_16_BITS;w.mix_rate=rate;w.data=pcm
	return w
func test(pts:PackedVector3Array,id:String,space:PhysicsDirectSpaceState3D)->void:
	var hits:=0
	var obstruction:=0
	var capsule:=CapsuleShape3D.new();capsule.radius=.35;capsule.height=1.4
	for i in range(pts.size()-1):
		var p:=pts[i].lerp(pts[i+1],.27)
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.58,p-Vector3.UP*.58))
		if not hit.is_empty() and absf(hit.position.y-p.y)<.14:hits+=1
		elif id=="optional descent" or id=="wall path":
			print("SPUR FLOOR ", p, " got ",hit.get("position")," ",hit.get("collider"))
		var qp:=PhysicsShapeQueryParameters3D.new();qp.shape=capsule;qp.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.84)
		var blocked:=space.intersect_shape(qp,2)
		if not blocked.is_empty():
			obstruction+=1
			if id=="optional descent" or id=="wall path": print("SPUR HIT ", p, " ",blocked[0].collider.name)
	print("CHASM ",id," ",hits,"/",pts.size()-1," floor; ",obstruction," overlaps")
func run()->void:
	root.add_child(scene)
	basalt=STONE.profile("jade_shell")
	basalt.set_shader_parameter("datum",0.)
	basalt.set_shader_parameter("stone_dark",Vector3(.067,.067,.072))
	basalt.set_shader_parameter("stone_light",Vector3(.24,.22,.20))
	wood=Mats.dark_wood();rope=solid_material(Color("#66503c"),.83);gold=solid_material(Color("#ffca4f"),.25,.7,.73)
	cavern();honey_surface();crossings();island();eye_tower()
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#131a21")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#8fa9c6");env.environment.ambient_light_energy=.40
	env.environment.fog_enabled=true;env.environment.fog_light_color=Color("#3a3339");env.environment.fog_density=.0038
	scene.add_child(env)
	point_light(Vector3(-13,10,17),Color("#7b9bc0"),3.7,29.)
	point_light(Vector3(-14,5,-7),Color("#ffc474"),2.2,29.)
	point_light(Vector3(3,4,-10),Color("#ffd173"),2.14,35.)
	point_light(Vector3(17,14,-39),Color("#e88448"),3.6,26.)
	point_light(Vector3(15,20,-18),Color("#edac5c"),3.2,26.0)
	var cam:=Camera3D.new();scene.add_child(cam);cam.current=true
	var score:=music()
	print("CHASM original music seconds ",score.get_length()," PCM bytes ",score.data.size())
	var stem_out:=OS.get_environment("SHOT_PATH")
	if not stem_out.is_empty(): score.save_to_wav(stem_out.path_join("Golden Honey Chasm - Original cue"))
	var player:=AudioStreamPlayer.new();player.stream=score;player.volume_db=-9.0
	scene.add_child(player);player.play()
	for n in 4:await physics_frame
	var space:=scene.get_world_3d().direct_space_state
	test(main_strip,"wall path",space);test(side_strip,"optional descent",space);test(bridge_strip,"bridge",space);test(far_strip,"Gloom approach",space)
	print("CHASM ring has support ",not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(3.3,1.3,-8.85),Vector3(3.3,-.5,-8.85))).is_empty())
	for v in [
		[Vector3(-17.2,10.2,7.5),Vector3(0.5,7.8,-15),72.,Vector3(2.5,.2,-8),"Golden Honey Chasm - First reveal"],
		[Vector3(1.18,1.56,-4.9),Vector3(4.7,1.88,-10.6),55.,Vector3(1,.14,-8),"Golden Honey Chasm - Ring island"],
		[Vector3(-13.35,11.40,-32.85),Vector3(9,10.3,-40.6),68.,Vector3(-3,8.2,-36.),"Golden Honey Chasm - Bridge toward Mount Gloom"]
	]:
		cam.position=v[0];cam.look_at(v[1]);cam.fov=v[2];aim(v[3])
		for n in 5:await RenderingServer.frame_post_draw
		print("CHASM SHOT ",v[4]," ",root.get_texture().get_image().save_jpg(stem_out.path_join(v[4]+".jpg"),.94))
	var light_first:=light.global_basis
	sweep(1.9)
	print("CHASM sweep moves ",not light.global_basis.is_equal_approx(light_first)," origin fixed ",light.position==eye_pos)
	if OS.get_cmdline_user_args().has("--live"):
		cam.position=Vector3(-18.4,8.0,8.6);cam.look_at(Vector3(2,8,-13))
		player.play()
		for tick in 1100:
			sweep(float(tick)/60.)
			await RenderingServer.frame_post_draw
	quit()
