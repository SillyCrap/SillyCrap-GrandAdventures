extends Node3D
## The exchange's off-track sorting drift. The working floor opens in layers
## beyond the old west wall while original rails and all exits keep their grades.
const GATE_Z := -108.9
const GATE_HALF := 2.85
const FLOOR_Y := -205.0
const THRESHOLD := Vector3(-61.75,FLOOR_Y,GATE_Z)
const ROOM := [
	Vector4(-61.73,-108.9,2.84,0.00),Vector4(-63.6,-108.92,2.91,0.06),
	Vector4(-66.50,-109.35,3.48,0.42),Vector4(-70.15,-109.18,4.35,0.78),
	Vector4(-74.08,-109.77,4.95,0.81),Vector4(-77.56,-110.20,4.30,0.81),
	Vector4(-79.34,-110.60,2.72,0.81),
]
var rock:Material
var timber:Material

func build(hall_rock:Material, tones:Array) -> Node3D:
	name="JadeExchangeSortingDrift"
	rock=hall_rock
	timber=Mats.dark_wood()
	_rockwork()
	_portal_frame(THRESHOLD+Vector3(-0.65,0,0),2.70,4.56)
	_portal_frame(Vector3(-69.35,FLOOR_Y+0.70,-109.27),3.52,5.18)
	_set_workface()
	_guide(tones)
	return self

func _cross(i:int)->Array[Vector3]:
	var p:Vector4=ROOM[i]
	var a:float=p.x
	var y:=FLOOR_Y+p.w
	var l:float=p.y-p.z
	var r:float=p.y+p.z
	var bump:=0.0 if i==0 else sin(float(i)*1.84)*0.21
	var height:=4.67 if i<2 else 5.2+absf(sin(float(i)*0.9))*1.03
	return [Vector3(a,y,l),Vector3(a,y,r),Vector3(a,y+height*.67,r+.29),
		Vector3(a,y+height*.96,r-.68+bump),Vector3(a,y+height,l+1.17+bump),
		Vector3(a,y+height*.70,l-.24)]

func _rockwork()->void:
	var floor:=SurfaceTool.new();floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shell:=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid:=PackedVector3Array()
	for i in ROOM.size()-1:
		var a:=_cross(i)
		var b:=_cross(i+1)
		_quad(floor,a[0],a[1],b[0],b[1])
		solid.append_array([a[0],a[1],b[0],a[1],b[1],b[0]])
		for j in range(1,a.size()):
			var k:=(j+1)%a.size()
			_quad(shell,a[j],b[j],a[k],b[k])
			solid.append_array([a[j],b[j],a[k],b[j],b[k],a[k]])
	var end:=_cross(ROOM.size()-1)
	for i in range(1,end.size()-1):
		_tri(shell,end[0],end[i],end[i+1])
		solid.append_array([end[0],end[i],end[i+1]])
	_flush(floor,rock,"WidenedSortingFloor")
	_flush(shell,rock,"ShapedSortingDrift")
	var b:=StaticBody3D.new()
	b.name="WalkableSortingDrift"
	var s:=ConcavePolygonShape3D.new()
	s.backface_collision=true
	s.set_faces(solid)
	var slot:=CollisionShape3D.new();slot.shape=s;b.add_child(slot);add_child(b)

func _portal_frame(at:Vector3,width:float,height:float)->void:
	for sign_ in [-1.0,1.0]:
		var side:float=width*sign_
		_beam_line(at+Vector3(0,-0.02,side),at+Vector3(0,height,side),0.28,timber)
		_beam_line(at+Vector3(0,height-1.14,side),at+Vector3(0,height,side-sign_*1.02),0.18,timber)
		Architecture._box(self,Vector3(0.58,0.39,0.48),at+Vector3(0,0.18,side),rock)
	_beam_line(at+Vector3(0,height,-width-0.29),at+Vector3(0,height,width+0.29),0.31,timber)
	for side_ in [-0.68,0.68]:
		_compact_lantern(at+Vector3(0,height-0.31,width*side_))

func _set_workface()->void:
	var bench:=Vector3(-74.8,-204.19,-113.0)
	Architecture._box(self,Vector3(3.8,0.21,0.92),bench+Vector3.UP*0.79,Mats.wood())
	for d in [-1.57,1.57]:
		_beam_line(bench+Vector3(d,0.02,-0.31),bench+Vector3(d,0.73,0.31),0.14,timber)
	for i in 3:
		var p:=bench+Vector3(-1.23+i*1.22,0.92,0)
		Architecture._box(self,Vector3(0.46,0.15,0.43),p,timber)
		for j in 2:
			var ore:=MeshInstance3D.new()
			var gem:=PrismMesh.new();gem.size=Vector3(0.20+j*0.09,0.27,0.21)
			ore.mesh=gem;ore.material_override=Mats.jadeite()
			ore.position=p+Vector3(j*0.13,0.19,0.025)
			ore.rotation=Vector3(0.3,j*1.4+i*0.35,i*0.22)
			add_child(ore)
	var panel:=Vector3(-75.1,-202.24,-113.83)
	_sign(panel,"JADE ASSAY • SORTING BENCH",Color("#ead4a0"),0.010,false)
	# Low-poly stack on the dry ledge, out of the walking aisle.
	for i in 3:
		var p:=Vector3(-76.82-i*0.29,-203.96+0.21*float(i%2),-107.17+0.30*sin(i))
		var crate:=Architecture._box(self,Vector3(0.47,0.42,0.44),p,Mats.wood())
		crate.rotation.y=0.19*sin(float(i)*1.2)
		for d in [-0.163,0.163]:
			Architecture._box(crate,Vector3(0.05,0.45,0.463),Vector3(d,0,0),timber)
	var light:=OmniLight3D.new()
	light.position=Vector3(-72.3,-201.22,-110.10)
	light.light_color=Color("#ffe1a6");light.light_energy=1.55;light.omni_range=6.7
	add_child(light)

func _guide(tones:Array)->void:
	# Player-facing board at the shaft mouth; arrows also appear at each turn.
	var board:=Vector3(-36.5,-201.04,-107.5)
	for offset in [-1.90,1.90]:
		var pin:=board+Vector3(offset,0.68,-0.01)
		_beam_line(pin,pin+Vector3(0,8.95,-0.30),0.058,timber)
	Architecture._box(self,Vector3(5.32,1.66,0.20),board,timber)
	_sign(board+Vector3(0,0.55,0.13),"JADEITE EXCHANGE",Color("#f0ce91"),0.012,false)
	_sign(board+Vector3(0,0.13,0.13),"1  Honeyvein  ←",tones[0],0.010,false)
	_sign(board+Vector3(0,-0.23,0.13),"2  Cliffworks  →",tones[1],0.010,false)
	_sign(board+Vector3(0,-0.59,0.13),"3  MOUNT GLOOM  ↑",tones[2],0.009,false)
	_sign(Vector3(-60.86,-201.15,GATE_Z),"SORTING DRIFT",Color("#f1d6a4"),0.010,true)


## In the sheltered drift these lamps are close and mostly still. Use the
## game's painted paper finish without the outdoor lantern's dense trim.
func _compact_lantern(at:Vector3)->void:
	Architecture._box(self,Vector3(.027,.32,.027),at-Vector3.UP*.16,timber)
	var lamp:=MeshInstance3D.new()
	var paper:=SphereMesh.new()
	paper.radius=.24;paper.height=.41;paper.radial_segments=12;paper.rings=5
	paper.material=Mats.lantern_paper()
	lamp.mesh=paper;lamp.position=at-Vector3.UP*.50;add_child(lamp)
	for dy in [-.20,.20]:
		var cap:=MeshInstance3D.new();var brass:=CylinderMesh.new()
		brass.top_radius=.096;brass.bottom_radius=.10;brass.height=.055;brass.radial_segments=10;brass.rings=0
		brass.material=Mats.gold();cap.mesh=brass;cap.position=lamp.position+Vector3.UP*dy
		add_child(cap)
	var dyed:=StandardMaterial3D.new()
	dyed.albedo_color=Color("#a74b2c");dyed.roughness=.94
	Architecture._box(self,Vector3(.058,.24,.040),lamp.position-Vector3.UP*.325,dyed)


func _beam_line(a:Vector3,b:Vector3,w:float,mat:Material)->void:
	var x:=Architecture._box(self,Vector3(w,w,a.distance_to(b)),(a+b)*0.5,mat)
	var direction:Vector3=(b-a).normalized()
	x.basis=Basis.looking_at(direction,Vector3.RIGHT if absf(direction.dot(Vector3.UP))>0.96 else Vector3.UP)

func _sign(at:Vector3,s:String,c:Color,pixels:float,billboard:bool)->void:
	var label:=Label3D.new()
	label.text=s;label.modulate=c;label.outline_size=13;label.font_size=44;label.pixel_size=pixels
	label.position=at
	if billboard:label.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(label)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	for p in [a,b,c]:
		st.set_uv(Vector2(p.x*.46+p.y*.12,p.z*.41+p.y*.31))
		st.set_color(Color(0.43,0.38,0.29).lightened(.09*sin(p.x*2.1+p.z*.82)))
		st.add_vertex(p)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	_tri(st,a,b,c)
	_tri(st,b,d,c)

func _flush(s:SurfaceTool,mat:Material,label:String)->void:
	s.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=s.commit();m.material_override=mat;m.name=label
	add_child(m)
