extends Node3D
## Detail rig for the two actual reed pollinators; the existing authored
## path, per-player activation and 14Hz flight clock own travel.
var wing_hinges: Array[Node3D]=[]
var hind_wings: Array[Node3D]=[]
var legs: Array[Array]=[]
var feelers: Array[Array]=[]
var abdomen: Node3D
var gold:=Color("dc9a32")
var dark: StandardMaterial3D
var joint_material: StandardMaterial3D
var silk: StandardMaterial3D
var vein: StandardMaterial3D
var eye_material: StandardMaterial3D
var _source_sphere: SphereMesh
var _flight_clock:=0.
var automatic_flight:=false

func _mat(color:Color,roughness:=.78)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color;m.roughness=roughness
	return m

func _pivot(parent:Node3D,n:String,at:Vector3)->Node3D:
	var p:=Node3D.new();p.name=n;p.position=at;parent.add_child(p);return p

func _ellipsoid(parent:Node3D,n:String,at:Vector3,dims:Vector3,mat:Material)->MeshInstance3D:
	var mesh:=MeshInstance3D.new();mesh.name=n;mesh.mesh=_source_sphere
	mesh.position=at;mesh.scale=dims;mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh);return mesh

func _rod(parent: Node3D,n:String,a:Vector3,b:Vector3,r:float,m:Material)->MeshInstance3D:
	var mesh:=MeshInstance3D.new();mesh.name=n;var cylinder:=CylinderMesh.new();cylinder.radial_segments=10
	cylinder.top_radius=r*.66;cylinder.bottom_radius=r;cylinder.height=a.distance_to(b);mesh.mesh=cylinder
	mesh.position=(a+b)*.5;mesh.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	mesh.material_override=m;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh);return mesh

func _fur(parent:Node3D,center:Vector3,dims:Vector3,count:int,striped:bool)->void:
	# Crossed fine tapered fibers, one shared mesh per body segment. The
	# close silhouette is natural fuzzy insect fur rather than a toy sphere.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish:=_mat(Color.WHITE,.95);finish.vertex_color_use_as_albedo=true;finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.set_material(finish)
	const PHI:=2.39996323
	for i in count:
		var y:=1.-2.*(float(i)+.5)/count
		var a:=float(i)*PHI
		var r:=sqrt(maxf(0.,1.-y*y))
		var local:=Vector3(cos(a)*r,y,sin(a)*r)
		var at:=center+local*dims
		var normal:Vector3=(local/dims).normalized()
		var tangent:Vector3=normal.cross(Vector3.UP).normalized()
		if tangent.length_squared()<.1:tangent=Vector3.RIGHT
		var cross:Vector3=tangent.cross(normal).normalized()
		var length:=.0038+.0065*(.5+.5*sin(float(i)*3.1419))
		var width:=.0011+.0004*sin(float(i)*1.35)
		var tip:=at+normal*length+Vector3.BACK*.0018
		var tint:=Color("bd8744").lerp(Color("f5c579"),.5+.5*sin(float(i)*2.9))
		if striped:
			var stripe:=smoothstep(-.14,.14,sin(local.z*9.4+.4))
			tint=Color("534031").lerp(tint,stripe)
		for axis in [tangent,cross]:
			for q in [at-axis*width,at+axis*width,tip]:
				surface.set_color(tint if q!=tip else tint.lightened(.14))
				surface.set_normal(normal);surface.add_vertex(q)
	var fuzzy:=MeshInstance3D.new();fuzzy.name="FineFur";fuzzy.mesh=surface.commit();fuzzy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fuzzy)

func _banded_abdomen()->MeshInstance3D:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var source:=SurfaceTool.new();source.create_from(_source_sphere,0)
	var arrays:=source.commit_to_arrays()
	var ps:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ns:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var dims:=Vector3(.087,.076,.122)
	for i in ids:
		var p:=ps[i]
		var stripe:=smoothstep(-.14,.14,sin(p.z*9.4+.4))
		var softness:=.92+.08*sin(p.x*53.+p.y*43.+p.z*61.)
		var color:=Color("3d281d").lerp(gold,stripe)*softness;color.a=1.
		st.set_color(color);st.set_normal((ns[i]/dims).normalized());st.add_vertex(p*dims)
	var m:=_mat(Color.WHITE,.79);m.vertex_color_use_as_albedo=true;m.rim_enabled=true;m.rim=.10
	var mesh:=MeshInstance3D.new();mesh.name="StripedAbdomen";mesh.mesh=st.commit();mesh.material_override=m
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;abdomen.add_child(mesh);_fur(abdomen,Vector3.ZERO,dims,580,true);return mesh

func _membrane(parent:Node3D,s:float,length:float,width:float,back:float)->void:
	# Distinct tapered fore/hind wings; actual curved outlines with a thin
	# membrane and shallow raised veins. Not opaque ellipsoid props.
	var points:=PackedVector3Array([Vector3.ZERO])
	const SEG:=28
	for i in SEG:
		var a:=TAU*float(i)/SEG
		var u:float=(1.-cos(a))*.5
		var x:float=s*length*u
		var zz:float=sin(a)*width*(.55+.45*u)+back*u
		var yy:float=.006*sin(PI*u)
		points.append(Vector3(x,yy,zz))
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(silk)
	var center:=Vector3(s*length*.48,.006,back*.48)
	for i in SEG:
		for p in [center,points[i+1],points[(i+1)%SEG+1]]:
			st.set_normal(Vector3.UP);st.add_vertex(p)
	var m:=MeshInstance3D.new();m.name="TranslucentMembrane";m.mesh=st.commit()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(m)
	var mid:=Vector3(s*length*.58,.007,back*.58)
	var tip:=Vector3(s*length*.98,.002,back)
	_rod(parent,"PrimaryVein",Vector3.ZERO,mid,.0012,vein)
	_rod(parent,"DistalVein",mid,tip,.00085,vein)
	for i in 3:
		var u:=.48+float(i)*.17
		var origin:=Vector3(s*length*u,.006,back*u)
		for v in [-1.,1.]:
			var target:=Vector3(s*length*minf(.97,u+.13),.003,back*u+v*width*(.68-.15*i))
			_rod(parent,"BranchVein",origin,target,.00065,vein)

func build(variant:int)->Array[Node3D]:
	gold=Color("dca04a") if variant==0 else Color("e6ae49")
	_source_sphere=SphereMesh.new();_source_sphere.radius=1.;_source_sphere.height=2.
	_source_sphere.radial_segments=28;_source_sphere.rings=15
	dark=_mat(Color("352820"));joint_material=_mat(Color("6a4832"),.61)
	eye_material=_mat(Color("211914"),.18);eye_material.clearcoat_enabled=true;eye_material.clearcoat=.5
	silk=_mat(Color(.81,.88,.88,.68),.25);silk.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;silk.cull_mode=BaseMaterial3D.CULL_DISABLED
	vein=_mat(Color(.31,.27,.18,.72),.55);vein.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_ellipsoid(self,"Thorax",Vector3(0,.0,-.036),Vector3(.067,.065,.076),_mat(Color("9c6b38")))
	_fur(self,Vector3(0,0,-.036),Vector3(.067,.065,.076),340,false)
	abdomen=_pivot(self,"AbdomenJoint",Vector3(0,0,.050));_banded_abdomen()
	var head:=_pivot(self,"HeadJoint",Vector3(0,.0,-.105))
	_ellipsoid(head,"Head",Vector3.ZERO,Vector3(.049,.049,.052),dark)
	_ellipsoid(head,"MandibleL",Vector3(-.013,-.025,-.045),Vector3(.012,.009,.015),joint_material)
	_ellipsoid(head,"MandibleR",Vector3(.013,-.025,-.045),Vector3(.012,.009,.015),joint_material)
	for i in 2:
		var side:=float(2*i-1)
		_ellipsoid(head,"CompoundEye"+str(i),Vector3(side*.038,.005,-.016),Vector3(.023,.031,.034),eye_material)
		var antenna:=_pivot(head,"AntennaRoot"+str(i),Vector3(side*.018,.035,-.025))
		var upper:=Vector3(side*.020,.025,-.031)
		_rod(antenna,"AntennaScape",Vector3.ZERO,upper,.004,joint_material)
		var bend:=_pivot(antenna,"AntennaElbow",upper)
		var tip:=Vector3(side*.017,.016,-.032)
		_rod(bend,"AntennaFlagellum",Vector3.ZERO,tip,.003,dark)
		_ellipsoid(bend,"AntennaTip",tip,Vector3(.005,.005,.007),joint_material)
		feelers.append([antenna,bend])
		# One primary hinge per side retains existing authored 14Hz wing
		# motion. The hind wing has its own pivot, giving a visible venation
		# overlap and independently fanned four-wing anatomy.
		var primary:=_pivot(self,"ForewingHinge"+str(i),Vector3(side*.051,.045,-.019))
		_membrane(primary,side,.155,.041,.006);wing_hinges.append(primary)
		var hind:=_pivot(primary,"HindwingHinge",Vector3(side*.005,0,.024))
		_membrane(hind,side,.117,.032,.027);hind_wings.append(hind)
		for j in 3:
			var hip:=_pivot(self,"Leg%d.%d_Coxa"%[i,j],Vector3(side*.043,-.025,-.075+.043*j))
			var thigh_end:=Vector3(side*.029,-.014,.006*(j-1))
			_rod(hip,"Femur",Vector3.ZERO,thigh_end,.008,joint_material)
			var knee:=_pivot(hip,"Knee",thigh_end)
			var shin_end:=Vector3(side*.021,-.021,.011*(j-1))
			_rod(knee,"Tibia",Vector3.ZERO,shin_end,.0055,dark)
			var ankle:=_pivot(knee,"TarsusJoint",shin_end)
			var foot:=Vector3(side*.012,-.014,.010*(j-1))
			_rod(ankle,"Tarsus",Vector3.ZERO,foot,.0035,joint_material)
			if j==2:
				_ellipsoid(knee,"PollenBasket",shin_end*.55,Vector3(.009,.011,.012),_mat(Color("d8a239"),.93))
			legs.append([hip,knee,ankle,side,j])
	set_process(automatic_flight)
	return wing_hinges

func _process(dt:float)->void:
	if automatic_flight and is_visible_in_tree():
		_flight_clock+=dt
		pose(_flight_clock,false)

func pose(t:float,resting:bool)->void:
	if abdomen:
		abdomen.rotation.x=.026*sin(t*4.3)*(0.55 if resting else 1.)
	for i in legs.size():
		var leg:=legs[i];var side:float=leg[3];var j:float=leg[4]
		var hip:Node3D=leg[0];var knee:Node3D=leg[1];var ankle:Node3D=leg[2]
		hip.rotation.z=side*(.09 if resting else -.53+.08*sin(t*6.+j))
		knee.rotation.z=side*(-.06 if resting else -.47)
		ankle.rotation.x=.08*sin(t*3.+j) if resting else .23
	for i in feelers.size():
		var side:=float(2*i-1)
		feelers[i][0].rotation.z=side*.09*sin(t*3.+i)
		feelers[i][1].rotation.x=.08*sin(t*4.1-i)
	for i in hind_wings.size():
		hind_wings[i].rotation.y=float(2*i-1)*(.10 if resting else .13*sin(t*9.+i))
