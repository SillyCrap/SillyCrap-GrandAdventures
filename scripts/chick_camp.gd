extends StaticBody3D
## Cheeks's new highland training compound, on the native mountain shelf.
const PLAN:=preload("res://scripts/chick_camp_landform.gd")
const WINDOW_ROOMS:=preload("res://scripts/visual/window_rooms.gd")
const SPILL:=preload("res://scripts/visual/dusk_spill.gd")
const ENTRY:=PLAN.ORIGIN
const DOOR:=Vector3(-20.,0.,-14.5)
const DRILL:=PLAN.DRILL
var frame:=preload("res://scripts/visual/timber_batch.gd").new(16.)
var beam:=Mats.dark_wood()
var boards:=Mats.wood()
var stone:=Mats.stone()
var paint:=Mats.lacquer()
var glow:=Mats.paper(.82)
var straw:=Mats.gold()
var powder:=StandardMaterial3D.new()
var cloth_finish:=StandardMaterial3D.new()
var ground:Node
var _banners:Array[Node3D]=[]
var _wind:=0.
var _route_lanterns:Array[Vector3]=[]

func build(land:Node,boss:Npc)->Node3D:
	name="CheeksChickCamp"
	position=ENTRY
	ground=land
	powder.albedo_color=Color("#e7edf4")
	powder.roughness=.94
	cloth_finish.albedo_color=Color("#a93d31")
	cloth_finish.albedo_texture=preload("res://assets/shared/world_detail/wool_016_color.webp")
	cloth_finish.normal_enabled=true
	cloth_finish.normal_texture=preload("res://assets/shared/world_detail/wool_016_normal.webp")
	cloth_finish.roughness_texture=preload("res://assets/shared/world_detail/wool_016_roughness.webp")
	cloth_finish.roughness=.92
	cloth_finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	_walk()
	_yard(land)
	_roost()
	_barracks()
	_training()
	_pavers(Vector2(0,19),Vector2(0,10),2.8)
	_pavers(Vector2(-20,-10),Vector2(-20,-14.1),2.5)
	_pavers(Vector2(17,-9),Vector2(17,-12),2.5)
	_pavers(Vector2(-14,4),Vector2(-19,1.9),2.0)
	_pavers(Vector2(12,12),Vector2(20,13),2.0)
	_shelter_trees()
	add_child(preload("res://scripts/chick_camp_training.gd").new().build(land))
	frame.install(self,"CampTimber")
	boss.routine=PLAN.STOPS.duplicate(true)
	boss.squad_formation=_formation
	boss.extra["chick_drill_origin"]=ENTRY
	return self

func _formation(chick:Npc,boss:Npc,normal:Vector3)->Vector3:
	var slot:int=chick.extra.get("drill_slot",0)
	if boss.extra.get("at_stop",false) and boss.routine[boss.routine_i][1]=="drill":
		var center:Vector3=boss.routine[boss.routine_i][0]-ENTRY
		if boss.routine_i==0:
			return ENTRY+PLAN.formation(slot)
		return ENTRY+PLAN.formation(slot,center+Vector3(0,0,2.2))
	return normal

func _hit(at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(axes,at)
	add_child(collider)


func _solid(at: Vector3, size: Vector3, mat: Material) -> void:
	frame.box(at,size,mat)
	_hit(at,size)


func _walk()->void:
	# Cairns, signs, and lanterns follow the real rounded road. No second
	# collision surface above the native grade, no hidden teleport.
	for i in range(3,PLAN.ROUTE.size()-2):
		var w:Vector3=PLAN.ROUTE[i]
		var next:Vector3=PLAN.ROUTE[i+1]
		var direction:Vector3=(next-w).normalized()
		var side:=Vector3(-direction.z,0,direction.x)*4.7
		var p:=w+side
		p.y=ground.land_face_y(p.x,p.z)
		_lantern(p-ENTRY,1.8)
	var w:Vector3=PLAN.ROUTE[1]
	var p:=w+Vector3(5.0,0,-.6)
	p.y=ground.land_face_y(p.x,p.z)
	_signboard(p-ENTRY,"CHICK CAMP  •  HIGH ROAD",2.8)
	for i in [0,2,5,7,9]:
		var a:Vector3=PLAN.ROUTE[i]
		var b:Vector3=PLAN.ROUTE[i+1]
		var v:Vector3=(b-a).normalized()
		var off:=Vector3(-v.z,0,v.x)*5.2
		var pt:=a+off
		pt.y=ground.land_face_y(pt.x,pt.z)-.05
		Paths.cairn(self,pt-ENTRY,71+i)

func _yard(_land:Node)->void:
	# 56 x 44m military grounds (over twenty times the original floor).
	# Native ground is the floor, stone foundations sit into it.
	_fence(Vector3(-28,0,-22),Vector3(28,0,-22))
	_fence(Vector3(-28,0,-22),Vector3(-28,0,10.0))
	_fence(Vector3(-28,0,19.0),Vector3(-28,0,20))
	_fence(Vector3(28,0,-22),Vector3(28,0,-15.0))
	_fence(Vector3(28,0,-5.0),Vector3(28,0,20))
	_fence(Vector3(-28,0,20),Vector3(-5.0,0,20))
	_fence(Vector3(5.0,0,20),Vector3(28,0,20))
	_tower(Vector3(-7.1,0,20))
	_tower(Vector3(7.1,0,20))
	for x:float in [-4.8,4.8]:
		_solid(Vector3(x,.18,20),Vector3(.72,.36,.72),stone)
		_solid(Vector3(x,2.58,20),Vector3(.46,4.80,.46),paint)
	_solid(Vector3(0,4.9,20),Vector3(9.95,.48,.7),paint)
	_roof(Vector3(0,5.18,20),5.4,2.85,"grey")
	# Open timber gable lattice: a central gold chicken insignia and
	# triangular bracing, above the full-height unobstructed gateway.
	frame.box(Vector3(0,6.23,20.15),Vector3(.28,2.10,.26),paint)
	for side:float in [-1.,1.]:
		frame.beam(Vector3(0,6.97,20.15),Vector3(side*3.85,5.17,20.15),.22,beam)
		frame.beam(Vector3(side*1.65,6.15,20.15),Vector3(side*1.65,5.17,20.15),.16,beam)
	frame.box(Vector3(0,6.22,20.35),Vector3(1.10,1.10,.13),straw,Basis(Vector3.BACK,PI*.25))
	_label("C",Vector3(0,6.22,20.44),.013)
	_label("CHEEKS  •  BOOT CAMP",Vector3(0,4.87,20.4),.0115)
	_signboard(Vector3(-10,0,14),"PARADE  /  ACTION TO RALLY",3.15)
	_signboard(Vector3(14,0,14),"TRAINING & SUPPLY",3.1)
	_signboard(Vector3(-25,0,14),"WEST AGILITY COURSE",2.8)
	_signboard(Vector3(24,0,-9),"EAST & NORTH TRAINING",2.8)
	for center:Vector3 in [PLAN.DRILL,Vector3(-4.,0.,-7.8),Vector3(13.,0.,2.2)]:
		for slot in 10:
			var p:=PLAN.formation(slot,center)
			frame.box(p+Vector3.UP*.018,Vector3(.88,.036,.14),straw)
	# Parade rectangle and separate spectator strips stay open.
	for x in [-12.,10.]:
		frame.box(Vector3(x,.02,4.),Vector3(.19,.04,24),stone)
	for z in [-8.,16.]:
		frame.box(Vector3(-1,.02,z),Vector3(22,.04,.19),stone)
	_solid(Vector3(-3.3,.32,-13.8),Vector3(7.6,.64,2.8),stone)
	frame.box(Vector3(-3.3,.68,-13.8),Vector3(7.7,.14,2.9),boards)
	for x in [-9.,2.5]:
		_banner(Vector3(x,0,-12.8),4.2)
	for p in [Vector3(-14,0,15),Vector3(13,0,10),Vector3(-12,0,-9),Vector3(10,0,-13),Vector3(24,0,12),Vector3(-24,0,11)]:
		_lantern(p,2.6)
	# Short benches and supply racks against the perimeter, never on the lane.
	for x in [-23.,22.5]:
		for z in [8.,11.5]:
			_solid(Vector3(x,.37,z),Vector3(2.8,.74,.79),stone)
			frame.box(Vector3(x,.77,z),Vector3(3.0,.12,.85),boards)

func _barracks()->void:
	_hut(Vector3(17.,0,-16.4),15.,8.4,"SQUAD BARRACKS","green",true)
	_hut(Vector3(-1.,0,-18.5),10.4,5.8,"CHEEKS COMMAND","red",false)
	# A taller double-eave command hall terminates the parade sightline.
	var crown:=Vector3(-1.,4.6,-18.5)
	frame.box(crown,Vector3(4.5,1.95,3.3),boards)
	for dx:float in [-1.9,1.9]:
		frame.box(crown+Vector3(dx,0,1.7),Vector3(.22,2.05,.23),paint)
		frame.box(crown+Vector3(dx*.45,.22,1.71),Vector3(1.0,.77,.11),glow)
	_roof(crown+Vector3.UP*1.1,3.0,4.4,"green")
	_hut(Vector3(-21.5,0,-2.5),10.6,8.5,"FIELD MESS","grey",false)
	_hut(Vector3(21.,0,9.4),10.2,6.7,"QUARTERMASTER","red",false)
	# The two side huts face south, with doors kept open. The mess has
	# a sheltered table, the barracks its own six additional nest beds.
	for x in [-24.7,-19.6]:
		_solid(Vector3(x,.42,-1.7),Vector3(1.55,.84,2.4),boards)
		for z in [-2.2,-1.65,-1.05]:
			frame.box(Vector3(x,.91,z),Vector3(.32,.12,.32),straw)
	for i in 6:
		var side:float=-1. if i<3 else 1.
		var at:=Vector3(17.+side*5.1,.26,-18.7+float(i%3)*1.4)
		_solid(at,Vector3(2.0,.52,1.25),beam)
		frame.box(at+Vector3.UP*.36,Vector3(1.91,.22,1.14),straw)
	for x in [18.2,23.3]:
		for j in 3:
			_solid(Vector3(x,.31+float(j)*.62,9.0),Vector3(.62,.62,.67),boards)

func _hut(c:Vector3,w:float,d:float,title:String,tile:String,bunk:bool)->void:
	var face:=c.z+d*.5
	frame.box(c+Vector3(0,-.085,0),Vector3(w,.20,d),stone)
	for sg in [-1.,1.]:
		_solid(c+Vector3(sg*(w*.5-.12),1.7,0),Vector3(.24,3.4,d),boards)
		_solid(Vector3(c.x+sg*(w*.25+.7),1.7,face),Vector3(w*.5-1.4,3.4,.24),boards)
		for zz in [-d*.5,0.,d*.5]:
			frame.box(c+Vector3(sg*w*.5,1.78,zz),Vector3(.30,3.56,.30),paint)
		var wp:=Vector3(c.x+sg*(w*.25+.7),1.75,face+.14)
		frame.box(wp,Vector3(1.85,1.2,.09),glow)
		for dx in [-.9,-.3,.3,.9]:
			frame.box(wp+Vector3(dx,0,.07),Vector3(.10,1.24,.08),beam)
		frame.box(wp+Vector3(0,0,.07),Vector3(1.95,.10,.08),beam)
		frame.box(Vector3(c.x+sg*1.4,1.47,face+.05),Vector3(.25,2.94,.32),paint)
	_solid(c+Vector3(0,1.7,-d*.5),Vector3(w,3.4,.24),boards)
	_solid(Vector3(c.x,3.22,face),Vector3(3,.36,.28),beam)
	_roof(c+Vector3.UP*3.48,w*.58,d+1.7,tile)
	_label(title,Vector3(c.x,3.18,face+.2),.0068)
	_lantern(Vector3(c.x-w*.38,0,face+1.05),2.4)
	_lantern(Vector3(c.x+w*.38,0,face+1.05),2.4)

func _training()->void:
	# A separate rope-and-log obstacle field. Space between obstacles
	# is deliberately roomy for the normal player size, with actual solids.
	for i in 3:
		var x:=17.6+float(i)*2.9
		for z in [-7.5,-3.0]:
			_solid(Vector3(x,1.25,z),Vector3(.28,2.5,.28),beam)
		frame.beam(Vector3(x,1.9,-7.5),Vector3(x,1.9,-3.),.13,boards)
		frame.beam(Vector3(x,.66,-7.5),Vector3(x,.66,-3.),.12,beam)
		for j in 5:
			frame.beam(Vector3(x,.10,-7.5+float(j)*1.125),Vector3(x,1.9,-7.5+float(j)*1.125),.05,straw)
	for i in 4:
		var x:=18.8+float(i)*1.8
		_solid(Vector3(x,.22,2.7),Vector3(.66,.44,3.0),beam)
		frame.box(Vector3(x,.48,2.7),Vector3(.60,.09,2.9),powder)
	_label("ROPE COURSE",Vector3(22.,2.4,-8.7),.007)
	for k in 3:
		var p:=Vector3(14.8+2.1*k,0,7.5)
		_solid(p+Vector3.UP*.3,Vector3(.72,.60,.72),stone)
		frame.box(p+Vector3.UP*1.17,Vector3(.21,1.8,.21),beam)
		frame.box(p+Vector3(0,1.65,.16),Vector3(.76,.76,.22),straw)
		frame.box(p+Vector3(0,1.65,.29),Vector3(.27,.27,.05),paint)
		frame.box(p+Vector3.UP*2.06,Vector3(.56,.13,.42),powder)
	for p:Vector3 in [Vector3(-24,0,5.3),Vector3(-21.8,0,5.3)]:
		_solid(p+Vector3.UP*.41,Vector3(1.4,.82,1.5),stone)
		frame.box(p+Vector3.UP*.91,Vector3(1.5,.18,1.6),boards)
		frame.box(p+Vector3(.3,1.15,.18),Vector3(.49,.31,.55),straw)

func _pavers(a:Vector2,b:Vector2,width:float)->void:
	var along:Vector2=(b-a).normalized()
	var side:=Vector2(-along.y,along.x)
	var n:=ceili(a.distance_to(b)/.85)
	var rows:=ceili(width/.70)
	for i in n:
		for j in rows:
			var p:=a.lerp(b,(i+.5)/n)+side*((float(j)+.5)/rows-.5)*width
			p+=along*sin(float(i*13+j*7))*.035
			var y:float=ground.land_face_y(ENTRY.x+p.x,ENTRY.z+p.y)-ENTRY.y
			var low:=y
			var hi:=y
			for dx:float in [-.38,.38]:
				for dz:float in [-.36,.36]:
					var value:float=ground.land_face_y(ENTRY.x+p.x+dx,ENTRY.z+p.y+dz)-ENTRY.y
					low=minf(low,value);hi=maxf(hi,value)
			if hi-low>.11:continue
			frame.box(Vector3(p.x,y+.023,p.y),Vector3(width/rows-.035,.041,a.distance_to(b)/n-.05),stone,Basis(Vector3.UP,atan2(along.x,along.y)))

func _shelter_trees()->void:
	# A continuous but irregular sheltered windbreak outside the palisade.
	# Include low, snow-clad stones and scrub; reject steep footing and
	# keep every instance away from the real walking corridor.
	var locations:Array[Vector2]=[Vector2(-30,-18),Vector2(-30,-6),Vector2(-30,5),Vector2(-30,15),Vector2(30,-17),Vector2(30,-6),Vector2(30,6),Vector2(30,17),Vector2(-19,-25),Vector2(-7,-25),Vector2(9,-25),Vector2(20,-25),
		Vector2(-35,-27),Vector2(-39,-19),Vector2(-39,-9),Vector2(-36,2),Vector2(-37,11),Vector2(-35,22),Vector2(-26,28),Vector2(-18,37),Vector2(-10,47),Vector2(-32,39),
		Vector2(37,-26),Vector2(39,-15),Vector2(36,-3),Vector2(40,9),Vector2(37,23),Vector2(29,32),Vector2(23,42),Vector2(36,46),Vector2(38,56),Vector2(22,63)]
	for kind in ["pines","bush_snow","rocks_b"]:
		var kit:Array=Terrain.kit_mesh(kind)
		if kit.is_empty():continue
		var transforms:Array[Transform3D]=[]
		for i in locations.size():
			var p:=locations[i]
			if kind=="bush_snow":p+=Vector2(-1.8 if i%2 else 1.8,2.6)
			if kind=="rocks_b":
				if i%2==1:continue
				p+=Vector2(2.4,-2.8)
			var world:=Vector2(ENTRY.x+p.x,ENTRY.z+p.y)
			if PLAN.sample(world).x<7.5 or PLAN.TRAINING.clear_plants(world):continue
			var y:float=ground.land_face_y(world.x,world.y)
			var lo:=y
			var hi:=y
			for dx:float in [-.8,.8]:
				for dz:float in [-.8,.8]:
					var value:float=ground.land_face_y(world.x+dx,world.y+dz)
					lo=minf(lo,value);hi=maxf(hi,value)
			if hi-lo>1.2 or hi-y>.7:continue
			var h:=5.0+float(i%3)*.8 if kind=="pines" else (1.1+float(i%3)*.2 if kind=="bush_snow" else 1.2+float(i%3)*.4)
			var size:float=float(kit[1])*h
			var seated:=y-ENTRY.y-(kit[0] as Mesh).get_aabb().position.y*size-.075
			transforms.append(Transform3D(Basis(Vector3.UP,float(i)*1.83).scaled(Vector3.ONE*size),Vector3(p.x,seated,p.y)))
		if transforms.is_empty():continue
		var batch:=MultiMesh.new()
		batch.mesh=kit[0]
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.instance_count=transforms.size()
		for i in transforms.size():batch.set_instance_transform(i,transforms[i])
		var mesh:=MultiMeshInstance3D.new()
		mesh.name="CampWindbreak_"+kind
		mesh.multimesh=batch
		add_child(mesh)

func _fence(a:Vector3,b:Vector3)->void:
	var count:=ceili(a.distance_to(b)/1.4)
	var span:Vector3=(b-a).abs()
	_hit((a+b)*.5+Vector3.UP*.8,span+Vector3(.25,1.65,.25))
	frame.beam(a+Vector3.UP*.18,b+Vector3.UP*.18,.35,stone)
	frame.beam(a+Vector3.UP*.85,b+Vector3.UP*.85,.21,boards)
	frame.beam(a+Vector3.UP*1.43,b+Vector3.UP*1.43,.19,beam)
	for i in count+1:
		var p:=a.lerp(b,float(i)/count)
		frame.box(p+Vector3.UP*.98,Vector3(.30,1.96,.30),beam)
		frame.box(p+Vector3.UP*1.99,Vector3(.36,.12,.36),powder)

func _tower(p:Vector3)->void:
	_solid(p+Vector3.UP*.3,Vector3(3.35,.60,3.35),stone)
	for x in [-1.3,1.3]:
		for z in [-1.3,1.3]:
			_solid(p+Vector3(x,2.15,z),Vector3(.36,4.3,.36),paint)
			frame.beam(p+Vector3(x,.55,z),p+Vector3(-x,3.25,z),.18,beam)
	frame.box(p+Vector3.UP*3.45,Vector3(3.4,.3,3.4),boards)
	for z in [-1.62,1.62]:
		frame.box(p+Vector3(0,3.9,z),Vector3(3.5,.7,.16),paint)
	_lantern(p+Vector3(0,2.9,1.38),1.0,false)
	_roof(p+Vector3.UP*4.62,2.2,4.15,"green")
	_banner(p+Vector3(0,5.1,0),2.2)

func _roof(p:Vector3,radius:float,depth:float,tile:="grey")->void:
	var mat:=Mats.roof(tile)
	# Layered sweep: steep ridge, shallow eave, slight upswept tips.
	var xs:=[0.,.33,.66,.92,1.0]
	var ys:=[.47,.27,.12,0.,.045]
	for sg in [-1.,1.]:
		for i in xs.size()-1:
			var a:=p+Vector3(sg*radius*xs[i],radius*ys[i],0)
			var b:=p+Vector3(sg*radius*xs[i+1],radius*ys[i+1],0)
			var dir:Vector3=(b-a).normalized()*sg
			var axes:=Basis(dir,Vector3(-dir.y,dir.x,0),Vector3.BACK)
			frame.box((a+b)*.5,Vector3(a.distance_to(b)+.035,.19,depth),mat,axes)
			frame.box((a+b)*.5+axes.y*.12,Vector3(a.distance_to(b)*.82,.11,depth*.82),powder,axes)
		frame.box(p+Vector3(sg*radius,.05,0),Vector3(.16,.18,depth+.10),paint)
	frame.box(p+Vector3.UP*(radius*.47+.10),Vector3(.26,.25,depth+.3),mat)
	for z in [-depth*.5,depth*.5]:
		frame.box(p+Vector3(0,radius*.47+.14,z),Vector3(.46,.36,.29),paint)

func _lantern(at:Vector3,h:float,pole:=true)->void:
	if pole:
		frame.box(at+Vector3.UP*h*.5,Vector3(.16,h,.16),beam)
		frame.box(at+Vector3(0,h-.15,.37),Vector3(.16,.15,.74),beam)
	var p:=at+Vector3(0,h-.42,.62 if pole else 0.)
	frame.box(p,Vector3(.40,.51,.40),glow)
	for y in [-.30,.30]:
		frame.box(p+Vector3.UP*y,Vector3(.47,.12,.47),paint)

func _banner(p:Vector3,h:float)->void:
	frame.box(p+Vector3.UP*h*.5,Vector3(.14,h,.14),beam)
	frame.box(p+Vector3(.45,h-.12,0),Vector3(1.1,.12,.12),beam)
	var flag:=MeshInstance3D.new()
	var cloth:=BoxMesh.new()
	cloth.size=Vector3(.82,1.25,.035)
	cloth.material=cloth_finish
	flag.mesh=cloth
	flag.position=p+Vector3(.47,h-.85,0)
	flag.extra_cull_margin=.5
	add_child(flag)
	_banners.append(flag)

func _process(delta:float)->void:
	_wind+=delta
	for i in _banners.size():
		_banners[i].rotation.y=sin(_wind*1.45+i*.9)*.16

func _signboard(p:Vector3,words:String,h:float)->void:
	for x in [-1.5,1.5]:
		frame.box(p+Vector3(x,h*.5,0),Vector3(.16,h,.16),beam)
	frame.box(p+Vector3(0,h-.30,0),Vector3(3.8,.65,.20),boards)
	_label(words,p+Vector3(0,h-.30,.13),.005)

func _label(words:String,at:Vector3,pixel:float)->void:
	var lbl:=Label3D.new()
	lbl.text=words
	lbl.position=at
	lbl.font_size=42
	lbl.pixel_size=pixel
	lbl.outline_size=8
	lbl.modulate=Color("#ffdc82")
	add_child(lbl)

func _roost() -> void:
	var center := DOOR+Vector3.FORWARD*2.23
	var panes := SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solid(center+Vector3(0,1.43,-2.19),Vector3(5.70,2.86,.18),beam)
	for s: float in [-1.,1.]:
		_solid(center+Vector3(s*2.74,1.43,0),Vector3(.18,2.86,4.45),boards)
		_solid(DOOR+Vector3(s*2.30,1.43,0),Vector3(1.12,2.86,.20),boards)
		frame.box(DOOR+Vector3(s*1.69,1.28,0),Vector3(.19,2.56,.34),paint)
		# These front wall panels are solid; only the central doorway
		# looks into the actual six-nest room.
		var glass := DOOR+Vector3(s*2.30,1.48,.112)
		WINDOW_ROOMS.surround(frame,glass,1.00,.81,Basis.IDENTITY,paint,.075,.084)
		WINDOW_ROOMS.add_pane(panes,glass,1.00,.81,Basis.IDENTITY,false,.52,false,WINDOW_ROOMS.ROOST,s*2.30)
		for y: float in [1.05,1.45,1.91]:
			frame.box(DOOR+Vector3(s*2.30,y,.19),Vector3(1.12,.065,.065),beam)
		# Raised straw nests along both sides leave a full-height central aisle.
		for row in 3:
			var nest := center+Vector3(s*2.0,.24,row*1.1-1.12)
			_solid(nest,Vector3(1.15,.48,1.05),beam)
			frame.box(nest+Vector3.UP*.28,Vector3(1.11,.15,.95),straw)
			frame.box(nest+Vector3(s*.28,.42,0),Vector3(.35,.16,.75),powder)
	_solid(DOOR+Vector3.UP*2.74,Vector3(5.73,.43,.27),paint)
	_solid(center+Vector3.UP*2.98,Vector3(5.68,.18,4.55),beam)
	WINDOW_ROOMS.install(self,panes)
	frame.box(center+Vector3.UP*2.61,Vector3(.53,.51,.53),glow)
	var lamp := OmniLight3D.new()
	lamp.name = "RoostLamplight"
	lamp.position = center+Vector3.UP*2.35
	lamp.light_color = Color("#ffca8d")
	lamp.omni_range = 2.5
	SPILL.tag(lamp,.14,.96,3.25)
	add_child(lamp)
	_roof(center+Vector3.UP*3.12,3.27,5.26,"red")


func _sign(words: String, at: Vector3, scale_: float) -> void:
	var letters := Label3D.new()
	letters.position = at
	letters.rotation.y = PI*.5
	letters.font_size = 43
	letters.pixel_size = scale_
	letters.text = words
	letters.modulate = Color("#ffdc82")
	letters.outline_size = 9
	add_child(letters)
