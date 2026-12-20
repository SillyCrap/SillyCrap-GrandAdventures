extends Node3D
## Replaces the closed Inn shell at its existing Lantern Town footprint.
## No waterwheel or fictional tributary: the current river is across town.
const FLOOR := .28
const LEFT := -3.18
const RIGHT := 3.16
const REAR := -2.43
const FRONT := 2.06
const DOOR := -.72
const PORCH := 3.39
const ENTRY := 4.48
const WOOD := Color("#836044")
const FRAME := Color("#493223")
const PLASTER := Color("#b19b78")
const SLATE := Color("#424b49")
const WARM := Color("#e9a04e")
const IRON := Color("#38383b")
var bits: Dictionary[Color,Array] = {}
var nav := PackedVector3Array([
	Vector3(DOOR,.0,ENTRY+.26),Vector3(DOOR,.01,ENTRY),
	Vector3(DOOR,FLOOR,PORCH-.25),Vector3(DOOR,FLOOR,FRONT-.56),
	Vector3(DOOR,FLOOR,.36),Vector3(.33,FLOOR,-.94),
])

static func build_tavern() -> Node3D:
	var n:=load("res://scripts/casey_tumbledown_tavern.gd").new() as Node3D
	n.name="CaseysTumbledownTavern"
	n._build()
	return n

func clear_shelter(snow: Node) -> void:
	# The plaza already has procedural wind-piled snow. Brush only beneath
	# this covered shell/porch so its tallest pillows cannot poke through
	# the lower timber floor. Keep the live atlas elsewhere.
	for x in range(9):
		for z in range(8):
			var at := Vector3(lerpf(-3.0,3.0,float(x)/8.),0.,lerpf(-2.15,3.10,float(z)/7.))
			snow.sweep(transform*at,1.04)

func _build() -> void:
	set_meta("roof_ridge",4.65)
	set_meta("eave_anchor",Vector3(0.,2.57,3.02))
	_platform()
	_shell()
	_roof()
	_counter_and_benches()
	_porch()
	_flush()

func _platform() -> void:
	# The flat main plaza is already at y=0 and stays in place. The lowered,
	# embedded tavern sill replaces the old 0.70 m raised sealed foundation.
	var foundation:=Architecture._box(self,Vector3(6.63,.65,4.77),Vector3(-.02,-.33,-.22),Mats.stone())
	foundation.name="EmbeddedTavernMasonry"
	_solid(Vector3(-.01,FLOOR-.15,-.14),Vector3(6.58,.30,4.67),"TavernTaproomFloor")
	for ext in [Vector2(-3.31,DOOR-1.145),Vector2(DOOR+1.145,3.28)]:
		_solid(Vector3((ext.x+ext.y)*.5,FLOOR-.115,2.75),Vector3(ext.y-ext.x,.23,1.42),"TavernPorchWing")
	for i in 23:
		var z:=lerpf(-2.49,3.47,(i+.5)/23.)
		_piece(Vector3(0,FLOOR-.068,z),Vector3(6.59,.136,5.96/23.-.009),FRAME if i in [0,22] else WOOD)
	var a:=Vector3(DOOR,.006,ENTRY)
	var b:=Vector3(DOOR,FLOOR,PORCH)
	var z:Vector3=(a-b).normalized()
	var x:=Vector3.RIGHT;var y:=z.cross(x).normalized()
	var tilt:=Basis(x,y,z)
	var span:=a.distance_to(b)
	# One continuous physical lane through the ramp crest; the porch's
	# sides do not carry a vertical lip across the entrance.
	var run:=SurfaceTool.new();run.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [Vector3(DOOR,FLOOR,2.145),b,a,Vector3(DOOR,.006,ENTRY+.18)]
	var half_width:=1.145
	for i in points.size()-1:
		var u:=points[i]-Vector3.RIGHT*half_width
		var v:=points[i]+Vector3.RIGHT*half_width
		var w:=points[i+1]+Vector3.RIGHT*half_width
		var k:=points[i+1]-Vector3.RIGHT*half_width
		for at in [u,v,w,u,w,k]: run.add_vertex(at)
	var approach:=StaticBody3D.new()
	approach.name="TavernApproach"
	approach.collision_mask=0
	var ramp:=CollisionShape3D.new()
	ramp.shape=run.commit().create_trimesh_shape()
	approach.add_child(ramp);add_child(approach)
	var n:=ceili(span/.19)
	for i in n:
		_piece(a.lerp(b,(i+.5)/n)-y*.055,Vector3(2.29,.11,span/n-.009),WOOD,tilt)
	_piece(a+Vector3(0,-.041,.084),Vector3(2.29,.082,.19),WOOD)
	for edge:float in [-1.18,1.18]:
		_beam(a+Vector3(edge,-.09,0),b+Vector3(edge,-.09,0),.139,FRAME)

func _shell() -> void:
	var hi:=2.95
	for x:float in [LEFT,RIGHT]:
		for z:float in [REAR,-.10,FRONT]:
			_piece(Vector3(x,1.60,z),Vector3(.17,2.68,.18),FRAME)
		_wall(Vector3(x,1.62,(FRONT+REAR)*.5),Vector3(.16,2.7,FRONT-REAR),"TaproomSide")
	_wall(Vector3(0,1.62,REAR),Vector3(RIGHT-LEFT,2.7,.16),"TaproomBack")
	# Width 2.42m; timber door leaves are open along the jambs. No old box
	# collider occupies the opening and no interaction is needed to enter.
	var a:=DOOR-1.21;var b:=DOOR+1.21
	_wall(Vector3((LEFT+a)*.5,1.62,FRONT),Vector3(a-LEFT,2.7,.16),"PorchLeftJamb")
	_wall(Vector3((RIGHT+b)*.5,1.62,FRONT),Vector3(RIGHT-b,2.7,.16),"PorchRightJamb")
	_wall(Vector3(DOOR,2.86,FRONT),Vector3(2.42,.22,.16),"PorchHeader")
	for s:float in [-1.,1.]:
		var hinge:=Vector3(DOOR+s*1.285,1.36,FRONT+.24)
		var turn:=Basis(Vector3.UP,s*.94)
		_piece(hinge,Vector3(.52,2.0,.105),WOOD,turn)
		for y in [.66,1.90]: _piece(Vector3(hinge.x,y,hinge.z)+turn.z*.066,Vector3(.60,.12,.08),FRAME,turn)
	for y in [.53,1.57,2.76]:
		_beam(Vector3(LEFT,y,REAR-.08),Vector3(RIGHT,y,REAR-.08),.161,FRAME)
		for x:float in [LEFT,RIGHT]:
			_beam(Vector3(x,y,REAR),Vector3(x,y,FRONT),.177,FRAME)
	_beam(Vector3(LEFT,2.93,FRONT+.05),Vector3(RIGHT,2.93,FRONT+.05),.215,FRAME)
	for x in [-2.30,1.14,2.48]:
		_window(Vector3(x,1.73,FRONT+.1),.88,.86)
	for z in [-1.47,.25,1.25]:
		_window(Vector3(LEFT-.10,1.79,z),.85,.91,-PI*.5)
		_window(Vector3(RIGHT+.10,1.79,z),.85,.91,PI*.5)
	# Rear stone hearth with dark soot frame and no active hazard.
	_piece(Vector3(2.48,1.22,REAR+.15),Vector3(.88,1.9,.32),IRON)
	_piece(Vector3(2.48,1.77,REAR+.39),Vector3(1.02,.16,.63),FRAME)

func _roof() -> void:
	var main:=Architecture.roof(6.52,5.03,1.48,.54,.27,Mats.roof("grey"))
	main.position=Vector3(.02,3.05,-.21)
	main.rotation.y=.025
	add_child(main)
	var little:=Architecture.roof(2.18,2.31,.62,.31,.19,Mats.roof("grey"))
	little.position=Vector3(-2.23,2.67,2.53)
	little.rotation.y=-.045
	add_child(little)
	# Low lean-to eave instead of a square canopy, patch-painted in slate.
	var a:=Vector3(.89,2.68,2.10)
	var b:=Vector3(.89,2.36,3.58)
	var z:Vector3=(b-a).normalized()
	var basis:=Basis(Vector3.RIGHT,z.cross(Vector3.RIGHT),z)
	_piece((a+b)*.5,Vector3(4.65,.14,a.distance_to(b)),SLATE,basis)
	for i in 11:
		var x:=lerpf(-1.31,3.11,float(i)/10)
		_piece(Vector3(x,2.46,3.51),Vector3(.105,.13,.24),FRAME,basis)
	var cap:=Architecture._box(self,Vector3(.42,1.05,.38),Vector3(2.46,4.16,-1.45),Mats.stone())
	cap.name="OldHearthChimney"
	_piece(Vector3(2.46,4.71,-1.45),Vector3(.61,.14,.55),SLATE)
	_placard("CASEY’S\nTUMBLEDOWN TAVERN",Vector3(-.56,3.29,2.51),.0075,3.87)

func _counter_and_benches() -> void:
	# Discrete furnishing shapes and collisions, not another wall in the
	# travel lane. A real open area remains between the porch and tap counter.
	_piece(Vector3(-.38,.72,-1.80),Vector3(3.71,.85,.59),FRAME)
	_piece(Vector3(-.38,1.18,-1.80),Vector3(3.82,.126,.71),WOOD)
	_solid(Vector3(-.38,.74,-1.8),Vector3(3.78,.92,.68),"CaseysTapCounter")
	for i in 8:
		_piece(Vector3(-2.05+i*.48,.73,-1.484),Vector3(.055,.80,.087),WOOD)
	_piece(Vector3(-1.17,1.86,REAR+.20),Vector3(3.50,.14,.36),FRAME)
	_piece(Vector3(-1.17,2.28,REAR+.20),Vector3(3.50,.13,.36),FRAME)
	for i in 5:
		_jug(Vector3(-2.32+i*.56,1.93,REAR+.23),.111,Color("#986746") if i%2==0 else Color("#735946"))
	_jug(Vector3(.74,1.26,-1.77),.154,Color("#a66c37"))
	_jug(Vector3(1.12,1.26,-1.81),.100,Color("#477271"))
	# Two trestle benches beneath the side windows.
	for x:float in [-2.76,2.75]:
		_piece(Vector3(x,.69,-.03),Vector3(.47,.115,2.20),WOOD)
		for z in [-.88,.81]: _piece(Vector3(x,.47,z),Vector3(.32,.37,.20),FRAME)
		_solid(Vector3(x,.535,-.04),Vector3(.43,.49,2.18),"TaproomBench")
	for x in [-2.91,2.92]:
		_beam(Vector3(x,2.88,-1.64),Vector3(x,2.88,1.93),.15,FRAME)
		_lantern(Vector3(x,2.43,-.86),.14)
	var warmth:=OmniLight3D.new()
	warmth.name="TavernAmberInterior";warmth.position=Vector3(.02,2.48,-.34)
	warmth.light_color=Color("#ffb563");warmth.light_energy=1.18;warmth.omni_range=5.4;warmth.shadow_enabled=false
	add_child(warmth)

func _porch() -> void:
	for x:float in [-3.02,2.98]:
		_beam(Vector3(x,FLOOR,3.16),Vector3(x,2.59,3.16),.148,FRAME)
		_beam(Vector3(x,1.94,3.14),Vector3(x,2.52,2.45),.093,FRAME)
	for x in [1.69,2.36]:
		_barrel(Vector3(x,FLOOR,2.74))
	_rail(Vector3(-3.10,FLOOR,3.37),Vector3(DOOR-1.19,FLOOR,3.37))
	_rail(Vector3(DOOR+1.19,FLOOR,3.37),Vector3(3.10,FLOOR,3.37))
	_rail(Vector3(-3.14,FLOOR,3.34),Vector3(-3.14,FLOOR,2.11))
	_rail(Vector3(3.13,FLOOR,3.34),Vector3(3.13,FLOOR,2.11))
	var hush:=OmniLight3D.new()
	hush.name="TavernDoorGlow";hush.position=Vector3(DOOR,2.30,2.67)
	hush.light_color=Color("#ffbd76");hush.light_energy=.68;hush.omni_range=3.25;hush.shadow_enabled=false
	add_child(hush)

func _barrel(p:Vector3) -> void:
	_jug(p,.28,WOOD,.58)
	for y:float in [.14,.46]:
		var ring:=MeshInstance3D.new();var mesh:=CylinderMesh.new()
		mesh.top_radius=.289;mesh.bottom_radius=.289;mesh.height=.057;mesh.radial_segments=12;mesh.rings=0
		ring.mesh=mesh;ring.material_override=_mat(IRON);ring.position=p+Vector3.UP*y
		add_child(ring)
	_solid(p+Vector3.UP*.26,Vector3(.515,.52,.51),"PorchBarrel")

func _jug(p:Vector3,r:float,color:Color,height:=.25) -> void:
	var m:=MeshInstance3D.new();var c:=CylinderMesh.new()
	c.top_radius=r*.84;c.bottom_radius=r;c.height=height;c.radial_segments=12;c.rings=0
	m.position=p+Vector3.UP*(height*.5);m.mesh=c;m.material_override=_mat(color)
	add_child(m)
	_piece(p+Vector3.UP*(height+.015),Vector3(r*.91,.04,r*.84),FRAME)

func _lantern(p:Vector3,r:float) -> void:
	var m:=MeshInstance3D.new();var c:=SphereMesh.new()
	c.radius=r;c.height=r*2.25;c.radial_segments=10;c.rings=5
	m.position=p;m.mesh=c;m.material_override=_mat(WARM);m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_beam(p+Vector3.UP*r,p+Vector3.UP*(r+.23),.023,FRAME)
	for d in [-1.,1.]: _piece(p+Vector3.UP*(r*d),Vector3(r*1.33,.049,r*1.22),FRAME)

func _window(p:Vector3,w:float,h:float,yaw:=0.) -> void:
	var basis:=Basis(Vector3.UP,yaw)
	_piece(p,Vector3(w+.13,h+.133,.08),FRAME,basis)
	_piece(p+basis.z*.056,Vector3(w,h,.049),WARM,basis)
	for x in [-.31,.0,.31]: _piece(p+basis*Vector3(w*x,0,.091),Vector3(.052,h,.029),FRAME,basis)
	_piece(p+basis.z*.094,Vector3(w,.049,.05),FRAME,basis)

func _placard(name_:String,at:Vector3,size_:float,width:float) -> void:
	_piece(at,Vector3(width,.81,.127),FRAME)
	var sign_:=Label3D.new();sign_.text=name_;sign_.font_size=42;sign_.pixel_size=size_;sign_.outline_size=6
	sign_.modulate=Color("#f2d396");sign_.position=at+Vector3.FORWARD*-.069
	add_child(sign_)

func _wall(p:Vector3,size:Vector3,label:String) -> void:
	_piece(p,size,PLASTER)
	_solid(p,size,label)

func _rail(a:Vector3,b:Vector3) -> void:
	for p in [a,b]: _piece(p+Vector3.UP*.43,Vector3(.123,.89,.123),FRAME)
	for y:float in [.35,.75]: _beam(a+Vector3.UP*y,b+Vector3.UP*y,.068,FRAME)
	var z:Vector3=(b-a).normalized()
	_solid((a+b)*.5+Vector3.UP*.40,Vector3(.12,.86,a.distance_to(b)), "PorchGuard",Basis(Vector3.UP.cross(z),Vector3.UP,z))

func _solid(p:Vector3,size:Vector3,label:String,basis:=Basis.IDENTITY) -> void:
	var b:=StaticBody3D.new();b.name=label;b.transform=Transform3D(basis,p)
	b.collision_mask=0
	var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=size;shape.shape=box;b.add_child(shape);add_child(b)

func _mat(color:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.87
	if color in [WOOD,FRAME]:
		m.albedo_texture=Mats.wood_texture();m.albedo_color=color.lightened(.42)
	if color==WARM:
		m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=.64
	return m

func _beam(a:Vector3,b:Vector3,w:float,color:Color) -> void:
	var y:Vector3=(b-a).normalized()
	var x:=y.cross(Vector3.FORWARD).normalized()
	if x.length_squared()<.02:x=y.cross(Vector3.RIGHT).normalized()
	_piece((a+b)*.5,Vector3(w,a.distance_to(b),w),color,Basis(x,y,x.cross(y)))

func _piece(p:Vector3,size:Vector3,color:Color,basis:=Basis.IDENTITY) -> void:
	if not bits.has(color): bits[color]=[]
	bits[color].append(Transform3D(basis.scaled_local(size),p))

func _flush() -> void:
	for shade in bits:
		var b:=BoxMesh.new();b.size=Vector3.ONE;b.material=_mat(shade)
		var batch:=MultiMesh.new();batch.mesh=b;batch.transform_format=MultiMesh.TRANSFORM_3D;batch.instance_count=bits[shade].size()
		for i in batch.instance_count: batch.set_instance_transform(i,bits[shade][i])
		var node:=MultiMeshInstance3D.new();node.multimesh=batch;add_child(node)
	bits.clear()
