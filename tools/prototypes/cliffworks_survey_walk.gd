extends SceneTree
## Standalone design test for the Old Survey Walk; not loaded by Main.
## Proposed connections: lower Cliffworks railhead ↔ survey room ↔ upper Adit
## landing; optional middle transfer. No portal or cart is in this scene.
const STONE = preload("res://scripts/cave_rock_finish.gd")
const MARKS = [
	Vector4(0,0,0,2.18),Vector4(.2,.35,-5.6,2.17),Vector4(1.2,1.30,-11.8,2.65),
	Vector4(4.1,2.75,-20.7,3.0),Vector4(3.8,4.05,-28.0,3.7),
	Vector4(.1,5.25,-35.4,5.3),Vector4(-5.0,6.65,-43.4,6.7),
	Vector4(-6.0,7.50,-51.1,5.4),Vector4(-2.8,8.80,-59.7,3.25),
	Vector4(2.3,10.0,-66.8,2.88),Vector4(4.4,11.05,-74.6,2.75),
	Vector4(3.9,12.12,-82.0,2.58),Vector4(3.8,12.50,-87.90,2.6),
]
var points := PackedVector4Array()
var ground := PackedVector3Array()
var walls := PackedVector3Array()
var kit := Node3D.new()
var bark: Material
var lantern_wood: Material
func _initialize() -> void:
	run.call_deferred()
func tri(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3)->void:
	dst.append_array(PackedVector3Array([a,b,c]))
func quad(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	dst.append_array(PackedVector3Array([a,b,c,b,d,c]))
func route() -> void:
	for k in MARKS.size()-1:
		var a:Vector4=MARKS[k]
		var b:Vector4=MARKS[k+1]
		var steps:=ceili(absf(b.z-a.z)/.78)
		for i in steps: points.append(a.lerp(b,float(i)/steps))
	points.append(MARKS[-1])
func xyz(p:Vector4)->Vector3:return Vector3(p.x,p.y,p.z)
func arch(i:int)->PackedVector3Array:
	var p:=points[i]
	var along:=(xyz(points[mini(i+1,points.size()-1)])-xyz(points[maxi(i-1,0)])).normalized()
	var side:=Vector3(-along.z,0,along.x).normalized()
	var room:=smoothstep(3.0,6.0,p.w)
	var cap:=3.97+room*3.85+.37*sin(p.z*.41)
	var ring:=PackedVector3Array()
	for j in 13:
		var a:=PI*float(j)/12.
		var shoulder:=sin(a)
		var jag:=(cos(float(j)*2.13+p.z*.17)*.19+sin(float(j)*1.64-p.z*.42)*.22)*shoulder
		var extent:=cos(a)*(p.w+jag)+shoulder*sin(p.z*.25)*.40
		ring.append(xyz(p)+side*extent+Vector3.UP*(pow(shoulder,.67)*cap+jag))
	return ring
func mass(name_:String,faces:PackedVector3Array,mat:Material)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in faces:
		st.set_color(Color.WHITE)
		st.add_vertex(p)
	st.generate_normals()
	var surf:=MeshInstance3D.new()
	surf.name=name_
	surf.mesh=st.commit()
	surf.material_override=mat
	kit.add_child(surf)
	var body:=StaticBody3D.new()
	body.name=name_+"Collision"
	var cs:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	cs.shape=shape
	body.add_child(cs)
	kit.add_child(body)
func box(at:Vector3,w:Vector3,mat:Material,r:float=0.0)->void:
	var b:=BoxMesh.new();b.size=w
	var node:=MeshInstance3D.new();node.mesh=b;node.material_override=mat
	node.position=at;node.rotation.y=r
	kit.add_child(node)
func label(at:Vector3,txt:String,yaw_:float)->void:
	box(at-Vector3(sin(yaw_),0,cos(yaw_))*.055,Vector3(2.92,.56,.09),bark,yaw_)
	var l:=Label3D.new()
	l.text=txt
	l.font_size=45
	l.pixel_size=.0073
	l.outline_size=9
	l.modulate=Color("#f4ce91")
	l.position=at+Vector3(sin(yaw_),0,cos(yaw_))*.008
	l.rotation.y=yaw_
	kit.add_child(l)
func lamp(at:Vector3,c:Color,pow_:float,range_:float)->void:
	var bulb:=StandardMaterial3D.new()
	bulb.emission_enabled=true
	bulb.emission=c
	bulb.emission_energy_multiplier=1.16
	bulb.albedo_color=c
	box(at,Vector3(.22,.34,.22),bulb)
	for y in [-.22,.22]:
		box(at+Vector3.UP*y,Vector3(.31,.12,.31),bark)
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=c
	light.light_energy=pow_
	light.omni_range=range_
	kit.add_child(light)
func frame(id:int)->void:
	var p:=points[id]
	var at:=xyz(p)
	var w:=p.w*.75
	var yaw:=atan2(points[id+1].x-p.x,-(points[id+1].z-p.z))
	var side:=Vector3(cos(yaw),0,sin(yaw))
	var height:=minf(p.w*.33+2.,3.9)
	for sign_ in [-1.,1.]:
		box(at+side*w*sign_+Vector3.UP*height*.48,Vector3(.29,height,.3),bark,-yaw)
	box(at+Vector3.UP*height,Vector3(w*2.0+.48,.30,.39),lantern_wood,-yaw)
	lamp(at+Vector3.UP*(height-.56)+side*(w-.3),Color("#ffbd66"),2.65,12.)
func run()->void:
	root.add_child(kit)
	bark=Mats.dark_wood()
	lantern_wood=Mats.wood()
	route()
	var last:=arch(0)
	for i in range(1,points.size()):
		var ring:=arch(i)
		quad(ground,last[0],ring[0],last[12],ring[12])
		for j in 12:quad(walls,last[j],last[j+1],ring[j],ring[j+1])
		last=ring
	var fmat := STONE.profile("ash_floor")
	var wmat := STONE.profile("jade_shell")
	fmat.set_shader_parameter("datum",0.0)
	wmat.set_shader_parameter("datum",0.0)
	mass("ContinuousWalkFloor",ground,fmat)
	mass("CleavedCavernSides",walls,wmat)
	for i in [4,17,35,50,72,94,111]:
		if i+1<points.size(): frame(i)
	box(Vector3(-1.75,1.34,-6.01),Vector3(.21,2.67,.25),bark,.03)
	label(Vector3(-.24,2.48,-5.95),"OLD SURVEY WALK",0.)
	box(Vector3(-9.02,8.20,-48.0),Vector3(.20,2.02,.24),bark,-.09)
	label(Vector3(-7.9,9.1,-47.9),"UPPER ADIT  →",.0)
	label(Vector3(4.36,14.2,-82.50),"←  RAILHEAD",PI)
	var plank:=Vector3(-8.5,7.60,-48.2)
	box(plank,Vector3(2.28,.15,1.2),lantern_wood,.23)
	for d in [-.85,.85]:
		box(plank+Vector3(d,-.43,0),Vector3(.20,.80,.88),bark,.23)
	for i in 3:
		box(Vector3(-8.2-float(i)*.35,7.32,-44.1-float(i)*.32),Vector3(.41,.53,.49),bark,float(i)*.37)
	var jade:=StandardMaterial3D.new()
	jade.albedo_color=Color("#456c67");jade.emission_enabled=true;jade.emission=Color("#245c51");jade.emission_energy_multiplier=.32
	for i in 5:
		var loc:=Vector3(-1.4+sin(float(i)*2.2)*.52,7.9+float(i)*.39,-48.0+float(i)*.39)
		var part:=MeshInstance3D.new()
		var gem:=PrismMesh.new();gem.size=Vector3(.48,1.86,.71)
		part.mesh=gem;part.material_override=jade
		part.position=loc;part.rotation=Vector3(.17,.40+float(i)*.70,.35-float(i)*.12)
		kit.add_child(part)
	box(Vector3(-2.28,7.96,-46.38),Vector3(.14,.77,.17),bark)
	box(Vector3(-2.18,8.12,-46.38),Vector3(.39,.10,.35),bark)
	lamp(Vector3(-2.1,8.35,-46.38),Color("#74b9ab"),2.35,11.7)
	box(Vector3(-7.9,7.90,-45.38),Vector3(.16,.73,.15),bark)
	box(Vector3(-7.9,8.17,-45.38),Vector3(.37,.08,.35),bark)
	lamp(Vector3(-7.9,8.40,-45.38),Color("#fbaf5b"),2.02,10.9)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#18232a")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c0cfdb")
	env.environment.ambient_light_energy=.32
	root.add_child(env)
	var cam:=Camera3D.new()
	root.add_child(cam);cam.current=true;cam.fov=65
	for n in 4:await physics_frame
	var shape:=CapsuleShape3D.new()
	shape.radius=.36;shape.height=1.43
	var space:=kit.get_world_3d().direct_space_state
	var supported:=0
	var blocked:=0
	var grade:=0.0
	for i in range(1,points.size()-1):
		var p:=xyz(points[i]).lerp(xyz(points[i+1]),.17)
		var prev:=xyz(points[i-1]).lerp(xyz(points[i]),.17)
		grade=maxf(grade,rad_to_deg(atan2(absf(p.y-prev.y),Vector2(p.x-prev.x,p.z-prev.z).length())))
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.7,p-Vector3.UP*.7))
		if not hit.is_empty() and absf(hit.position.y-p.y)<.075:supported+=1
		else: print("BYPASS SUPPORT MISS ",i," ",p," ",hit.get("position"))
		var qp:=PhysicsShapeQueryParameters3D.new();qp.shape=shape
		qp.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.83)
		if not space.intersect_shape(qp,1).is_empty():blocked+=1
	print("BYPASS ",supported,"/",points.size()-2," floor; ",blocked," blocked; grade ",grade)
	for v in [
		[Vector3(.05,1.72,-2.7),Vector3(.4,1.84,-9.8),"Hidden walking bypass - Survey entrance"],
		[Vector3(-4.18,8.22,-39.5),Vector3(-5.16,8.88,-54.0),"Hidden walking bypass - Abandoned survey room"]
	]:
		cam.position=v[0];cam.look_at(v[1])
		for n in 5:await RenderingServer.frame_post_draw
		print(v[2]," ",root.get_texture().get_image().save_jpg(OS.get_environment("SHOT_PATH").path_join(v[2]+".jpg"),.94))
	quit()
