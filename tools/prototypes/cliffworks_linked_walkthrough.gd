extends SceneTree
## Isolated connection test, with production-art Survey Walk and chasm rooms
## and two placeholder station pads. The live map is not changed by running it.
const START=Vector3(0,0,-1.9)
const OUTER=Vector3(118,5,2)
const END_PAD=Vector3(138,12,1)
const CAVE_SHIFT=Vector3(16.80,7.30,-107.90)
var first:Node3D
var room:Node3D
var world:=Node3D.new()
var report:Dictionary={}
var gates:Array[Area3D]=[]
var hero:CharacterBody3D
var portal_log:Array[String]=[]
var portal_lock:=0
var up_tick:=0
var light_mark:=Vector3.ZERO
func _initialize()->void:
	run.call_deferred()
func box(p:Vector3,size:Vector3,mat:Material)->void:
	var world_box:=StaticBody3D.new()
	world_box.position=p
	var shell:=BoxShape3D.new();shell.size=size
	var col:=CollisionShape3D.new();col.shape=shell
	world_box.add_child(col)
	var bm:=BoxMesh.new();bm.size=size
	var cover:=MeshInstance3D.new();cover.mesh=bm;cover.material_override=mat
	world_box.add_child(cover);world.add_child(world_box)
func gate(tag:String,p:Vector3,size:Vector3,face:Vector3,dest:Vector3)->void:
	var a:=Area3D.new();a.name=tag
	a.position=p+Vector3.UP*1.16
	a.rotation.y=atan2(face.x,face.z)
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=size;c.shape=shape;a.add_child(c);a.collision_mask=2
	a.body_entered.connect(func(b):
		if b==hero and portal_lock==0:
			portal_lock=24
			portal_log.append(tag)
			b.set_deferred("global_position",dest+Vector3.UP*.15)
			b.set_deferred("velocity",Vector3.ZERO)
	)
	world.add_child(a);gates.append(a)
func inner_link(mat:Material)->void:
	# Walk continuously off the tunnel section onto the chasm ledge.
	# This short sill is parallel to the tunnel, down below the floor tops.
	box(Vector3(3.8,12.30,-88.04),Vector3(2.82,.34,1.62),mat)
func make_way(inside:PackedVector3Array)->PackedVector3Array:
	# Compress collinear authoring slices for the test walker, never skip turns.
	var p:=PackedVector3Array()
	for i in inside.size():
		if i==0 or i==inside.size()-1 or i%5==0:p.append(inside[i])
	return p
func walk_points(points:PackedVector3Array,tag:String)->bool:
	var frames:=0
	var min_height:=INF
	var miss:=0
	var max_unfloor:=0
	var ungr:=0
	for j in range(points.size()):
		var goal:=points[j]
		var local_frames:=0
		while Vector2(hero.position.x-goal.x,hero.position.z-goal.z).length()>.34:
			if local_frames>260:
				print("BLOCKED ",tag," target ",goal," got ",hero.position," floor ",hero.is_on_floor())
				return false
			await physics_frame
			portal_lock=maxi(0,portal_lock-1)
			var offset:=Vector3(goal.x-hero.position.x,0,goal.z-hero.position.z)
			var v:=offset.normalized()*3.65
			hero.velocity=Vector3(v.x,hero.velocity.y-.50,v.z)
			hero.move_and_slide()
			local_frames+=1
			frames+=1
			min_height=minf(min_height,hero.position.y)
			if not hero.is_on_floor():ungr+=1
			else: ungr=0
			max_unfloor=maxi(max_unfloor,ungr)
			if hero.position.y<goal.y-2.0:miss+=1
	if max_unfloor>35 or miss>2:
		print("WALK ISSUE ",tag," air frames ",max_unfloor," below ",miss," min ",min_height)
		return false
	print("WALK ",tag," », ",frames," physics frames; longest brief floor release ",max_unfloor)
	return true
func take_gate(from:Vector3,tag:String,expect:Vector3)->bool:
	var got:=portal_log.size()
	for i in 155:
		await physics_frame
		portal_lock=maxi(0,portal_lock-1)
		var v:=Vector3(from.x-hero.position.x,0,from.z-hero.position.z).normalized()*2.2
		hero.velocity=Vector3(v.x,hero.velocity.y-.50,v.z)
		hero.move_and_slide()
		if portal_log.size()>got:
			for n in 36:
				await physics_frame
				portal_lock=maxi(0,portal_lock-1)
				hero.velocity=Vector3(0,hero.velocity.y-.50,0)
				hero.move_and_slide()
			var ok:=portal_log[-1]==tag and hero.position.distance_to(expect)<1.0 and hero.is_on_floor()
			print("PORTAL ",tag," ",ok," landed ",hero.position," expected ",expect)
			return ok
	print("MISSED PORTAL ",tag," at ",hero.position)
	return false
func run()->void:
	root.add_child(world)
	first=SurveyRoom.new().build();world.add_child(first)
	room=GoldenRoom.new().build();room.position=CAVE_SHIFT;world.add_child(room)
	var surface:=Mats.dark_wood()
	# Grounded station proxies exercise approach angles, destination width
	# and signal isolation without claiming a full live-map hookup.
	box(OUTER+Vector3(0,-.18,0),Vector3(12,.36,12),surface)
	box(END_PAD+Vector3(0,-.18,0),Vector3(12,.36,12),surface)
	var low_ext:=OUTER+Vector3(0,0,-2.5)
	var low_arrival:=OUTER+Vector3(0,0,1.1)
	var low_return:=Vector3(0,0,-.64)
	var chasm_end:=CAVE_SHIFT+Vector3(24,14.20,-57)
	var chasm_return:=CAVE_SHIFT+Vector3(21.0,13.45,-51.75)
	var gloom_ext:=END_PAD+Vector3(0,0,2.75)
	var gloom_arrival:=END_PAD+Vector3(0,0,-1.3)
	gate("EnterSurvey",low_ext,Vector3(2.7,2.60,.83),Vector3.FORWARD,START)
	gate("ReturnRailhead",low_return,Vector3(2.76,2.60,.72),Vector3.BACK,low_arrival)
	gate("ExitToGloom",chasm_end,Vector3(2.65,2.60,1.0),Vector3(.49,0,-.87),gloom_arrival)
	gate("ReturnFromGloom",gloom_ext,Vector3(2.7,2.60,.85),Vector3.BACK,chasm_return)
	hero=CharacterBody3D.new()
	hero.collision_layer=2;hero.collision_mask=1;hero.floor_snap_length=.60;hero.floor_max_angle=deg_to_rad(50.0)
	var hull:=CollisionShape3D.new();var form:=BoxShape3D.new()
	form.size=Vector3(1.1,1.26,1.1);hull.shape=form;hull.position.y=.64;hero.add_child(hull)
	world.add_child(hero);hero.position=low_arrival+Vector3.UP*.1
	var path:=PackedVector3Array()
	for v:Vector4 in first.points:
		if v.z<-2.1:path.append(Vector3(v.x,v.y,v.z))
	for strip in [room.main_strip,room.bridge_strip,room.far_strip]:
		for v:Vector3 in strip:path.append(v+CAVE_SHIFT)
	path.resize(path.size()-2)
	var inside:=make_way(path)
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--test"):
		for n in 5:await physics_frame
		if not await take_gate(low_ext,"EnterSurvey",START):quit(1);return
		if not await walk_points(inside,"railhead to upper approach"):quit(2);return
		if not await take_gate(chasm_end,"ExitToGloom",gloom_arrival):quit(3);return
		if not await take_gate(gloom_ext,"ReturnFromGloom",chasm_return):quit(4);return
		inside.reverse()
		inside=inside.slice(4)
		if not await walk_points(inside,"upper approach to railhead"):quit(5);return
		if not await take_gate(low_return,"ReturnRailhead",low_arrival):quit(6);return
		print("PASS: four doors and both walks, cart-free")
		quit()
		return
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#17202c")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#9eb3ce")
	env.environment.ambient_light_energy=.31
	env.environment.fog_enabled=true
	env.environment.fog_light_color=Color("#343037")
	env.environment.fog_density=.0040
	world.add_child(env)
	var camera:=Camera3D.new();world.add_child(camera);camera.current=true;camera.fov=70
	room.aim(Vector3(2.55,0.16,-8.0))
	for vv in [
		[Vector3(3.2,13.86,-84.5),Vector3(4.2,13.15,-105.1),"Survey Walk - Doorway into the chasm"],
		[CAVE_SHIFT+Vector3(-17.2,10.2,7.5),CAVE_SHIFT+Vector3(.5,7.8,-15),"Survey Walk - Chasm beyond the passage"]
	]:
		camera.position=vv[0];camera.look_at(vv[1])
		for n in 4:await RenderingServer.frame_post_draw
		print("PHOTO ",vv[2]," ",root.get_texture().get_image().save_jpg(OS.get_environment("SHOT_PATH").path_join(vv[2]+".jpg"),.94))
	quit()


class SurveyRoom:
	extends Node3D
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
		Vector4(3.9,12.12,-82.0,2.58),Vector4(3.8,12.50,-87.90,2.6),Vector4(3.8,12.50,-88.55,2.6),
	]
	var points := PackedVector4Array()
	var ground := PackedVector3Array()
	var walls := PackedVector3Array()
	var kit := Node3D.new()
	var bark: Material
	var lantern_wood: Material
	func tri(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3)->void:
		dst.append_array(PackedVector3Array([a,b,c]))
	func quad(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
		dst.append_array(PackedVector3Array([a,b,c,b,d,c]))
	func route() -> void:
		for k in MARKS.size()-1:
			var a:Vector4=MARKS[k]
			var b:Vector4=MARKS[k+1]
			var steps:=ceili(absf(b.z-a.z)/.78)
			for i in steps:
				var point:=a.lerp(b,float(i)/steps)
				point.y=clampf(-point.z/87.9,0.,1.)*12.5
				points.append(point)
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
		if name_=="ContinuousWalkFloor":
			# One planar ramp avoids the tiny internal faces a broad Pet box
			# can snag on. Its excess width is entirely behind solid walls.
			var body:=StaticBody3D.new()
			var c:=CollisionShape3D.new()
			var hull:=ConvexPolygonShape3D.new()
			var support:=PackedVector3Array()
			for z in [0.03,-87.9]:
				for x in [-11.0,11.0]:
					var y:=clampf(-z/87.9,0.,1.)*12.5
					support.append(Vector3(x,y,z))
					support.append(Vector3(x,y-.40,z))
			# Extend the planar hull through the seam and taper to the exact
			# start width of the adjoining rock shelf. Its top arc is continuous.
			for x in [1.12,4.65]:
				var y:=12.5+2.5*.6/7.
				support.append(Vector3(x,y,-90.40))
				support.append(Vector3(x,y-.40,-90.40))
			hull.points=support;c.shape=hull;body.add_child(c);kit.add_child(body)
			return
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
	func build()->Node3D:
		add_child(kit)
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
		return self


class GoldenRoom:
	extends Node3D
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
		var support:=PackedVector3Array()
		var rails:=PackedVector3Array()
		var continuous:=PackedVector3Array()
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
			if tag!="LanternLedge" or a.z<17.94:
				quad(support,left,nleft,right,nright)
				for pos in [left,nleft,right,nright]:
					continuous.append(pos)
					continuous.append(pos-Vector3.UP*.42)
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
		geom(tag,deck,basalt,false,not bridge)
		if tag=="OptionalIslandDescent":
			geom(tag+"Floor",support,basalt,true,false)
		else:
			var body:=StaticBody3D.new();body.name=tag+"SolidRamp"
			var col:=CollisionShape3D.new()
			var shape:=ConvexPolygonShape3D.new();shape.points=continuous
			col.shape=shape;body.add_child(col);scene.add_child(body)
		if not cut.is_empty():geom(tag+"RockShelf",cut,basalt)
		if not rails.is_empty():geom(tag+"Guard",rails,rope,true,false)
	func crossings()->void:
		var line:=MAIN.duplicate()
		for i in line.size():
			line[i].y=lerpf(5.2,9.6,(20.-line[i].z)/52.)
		main_strip=sample(line)
		var side_path:=ISLAND_SPUR.duplicate()
		side_path[0].y=line[3].y
		side_path[1].y=line[3].y
		side_strip=sample(side_path)
		var far_line:=FAR.duplicate()
		for i in far_line.size():
			far_line[i].y=lerpf(11.4,14.2,(-40.-far_line[i].z)/17.)
		far_strip=sample(far_line)
		var a:Vector3=MAIN[-1];var b:Vector3=FAR[0]
		for i in 49:
			var t:=float(i)/48.
			bridge_strip.append(a.lerp(b,t))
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
		light.look_at(to_global(p))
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
	func build()->Node3D:
		add_child(scene)
		basalt=STONE.profile("jade_shell")
		basalt.set_shader_parameter("datum",0.)
		basalt.set_shader_parameter("stone_dark",Vector3(.067,.067,.072))
		basalt.set_shader_parameter("stone_light",Vector3(.24,.22,.20))
		wood=Mats.dark_wood();rope=solid_material(Color("#66503c"),.83);gold=solid_material(Color("#ffca4f"),.25,.7,.73)
		cavern();honey_surface();crossings();island();eye_tower()
		point_light(Vector3(-13,10,17),Color("#7b9bc0"),3.7,29.)
		point_light(Vector3(-14,5,-7),Color("#ffc474"),2.2,29.)
		point_light(Vector3(3,4,-10),Color("#ffd173"),2.14,35.)
		point_light(Vector3(17,14,-39),Color("#e88448"),3.6,26.)
		point_light(Vector3(15,20,-18),Color("#edac5c"),3.2,26.)
		return self

