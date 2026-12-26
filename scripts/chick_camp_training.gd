extends StaticBody3D
## Real optional obstacles, training terraces and a seat-independent local
## hurdle timeboard. Through routes never require a jump or special move.
signal trial_started(body:Pet)
signal trial_finished(body:Pet, seconds:float)
const PLAN:=preload("res://scripts/chick_camp_training_landform.gd")
const CAMP:=preload("res://scripts/chick_camp_landform.gd")
var batch:=preload("res://scripts/visual/timber_batch.gd").new(16.)
var wood:=Mats.wood()
var dark:=Mats.dark_wood()
var stone:=Mats.stone()
var lacquer:=Mats.lacquer()
var gold:=Mats.gold()
var snow:=StandardMaterial3D.new()
var glow:=Mats.paper(.85)
var terrain:Node
var scores:Dictionary={}
var _runs:Dictionary={}
var _timeboard:Label3D
var _clock:=0.
var _bridge:Node3D
var _wake_timer:=0.

func build(ground:Node)->Node3D:
	name="CheeksTrainingTerraces"
	position=-CAMP.ORIGIN
	terrain=ground
	snow.albedo_color=Color("#e4ebf1")
	snow.roughness=.93
	_west()
	_east()
	_north()
	_approach_details()
	_windbreak()
	batch.install(self,"TrainingTimber")
	return self

func _solid(label:String,p:Vector3,size:Vector3,finish:Material,basis:=Basis.IDENTITY)->void:
	batch.box(p,size,finish,basis)
	_collision(label,p,size,basis)

func _collision(label:String,p:Vector3,size:Vector3,basis:=Basis.IDENTITY)->void:
	var coll:=CollisionShape3D.new()
	coll.name=label
	var block:=BoxShape3D.new()
	block.size=size
	coll.shape=block
	coll.transform=Transform3D(basis,p)
	add_child(coll,true)

func _seat(p:Vector2)->Vector3:
	return Vector3(p.x,terrain.land_face_y(p.x,p.y),p.y)

func _ramp(label:String,a:Vector3,b:Vector3,width:float,rail:=false,weld:=false)->void:
	var tangent:Vector3=(b-a).normalized()
	var basis:=Basis.looking_at(tangent,Vector3.UP)
	var thickness:=.18
	if weld:
		batch.box((a+b)*.5-basis.y*thickness*.5,Vector3(width,thickness,a.distance_to(b)+.015),wood,basis)
		_ramp_tread(label,a,b,width)
	else:
		_solid(label,(a+b)*.5-basis.y*thickness*.5,Vector3(width,thickness,a.distance_to(b)+.015),wood,basis)
	for t:float in [.18,.50,.82]:
		var p:=a.lerp(b,t)
		for side:float in [-1.,1.]:
			var foot:=p+basis.x*side*(width*.40)
			var y:float=terrain.land_face_y(foot.x,foot.z)
			if p.y-y>.28:batch.box(Vector3(foot.x,(p.y+y)*.5,foot.z),Vector3(.26,p.y-y,.26),dark)
	if rail:
		for side:float in [-1.,1.]:
			var off:=basis.x*side*(width*.5-.09)
			var lo:=a+off
			var hi:=b+off
			for t:float in [.00,.33,.66,1.]:
				var p:=lo.lerp(hi,t)
				_solid(label+"Rail",p+Vector3.UP*.43,Vector3(.13,.87,.13),dark)
			# Solid side rails following the sloped deck.
			_solid(label+"RailLine",(lo+hi)*.5+Vector3.UP*.52,Vector3(.11,.88,lo.distance_to(hi)+.015),dark,basis)

func _ramp_tread(label:String,a:Vector3,b:Vector3,width:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tang:Vector3=(b-a).slide(Vector3.UP).normalized()
	var side:=Vector3(-tang.z,0,tang.x)
	var a_ground:float=terrain.land_face_y(a.x,a.z)
	var b_ground:float=terrain.land_face_y(b.x,b.z)
	var extend_a:=.68 if absf(a.y-a_ground)<.28 else 0.
	var extend_b:=.68 if absf(b.y-b_ground)<.28 else 0.
	var run:=Vector2(b.x-a.x,b.z-a.z).length()
	var rows:Array[PackedVector3Array]=[]
	var n:=ceili((run+extend_a+extend_b)/.32)
	for i in n+1:
		var d:float=lerpf(-extend_a,run+extend_b,float(i)/n)
		var t:=clampf(d/run,0.,1.)
		var p:=a.lerp(b,t)
		if d<0.:p+=tang*d
		if d>run:p+=tang*(d-run)
		var row:=PackedVector3Array()
		for k:float in [-1.,1.]:
			var q:=p+side*k*width*.5
			var ground:float=terrain.land_face_y(q.x,q.z)
			var y:float=p.y
			if extend_a>0.:
				y=lerpf(ground+.004,p.y,smoothstep(0.,.70,d))
			if extend_b>0.:
				y=lerpf(ground+.004,y,smoothstep(0.,.70,run-d))
			q.y=maxf(y,ground+.004)
			row.append(q)
		rows.append(row)
	for i in n:
		var l:=rows[i];var r:=rows[i+1]
		for p in [l[0],r[1],l[1],l[0],r[0],r[1]]:st.add_vertex(p)
	st.generate_normals()
	var body:=StaticBody3D.new();body.name=label+"Tread"
	var coll:=CollisionShape3D.new()
	var shape:=st.commit().create_trimesh_shape()
	shape.backface_collision=true
	coll.shape=shape;body.add_child(coll);add_child(body)

func _west()->void:
	_sign(Vector3(17,82,-482),"WEST • AGILITY & BALANCE")
	# Low arches are optional, fully open, wide enough for usual pets.
	# A taller character can always use the outside lane.
	for z:float in [-489.,-492.,-495.]:
		for side:float in [-1.,1.]:
			_solid("TunnelPost",Vector3(19.+side*1.32,82.90,z),Vector3(.24,1.80,.26),dark)
		_solid("LowTunnel",Vector3(19.,83.89,z),Vector3(2.9,.18,.36),wood)
		batch.box(Vector3(19.,84.04,z),Vector3(2.95,.12,.40),snow)
	_sign(Vector3(19,82,-486.5),"DUCK WALK")
	# Optional Larry-specific squeeze lane. A normal standing llama is
	# intentionally too tall; holding his existing Action scoot fits.
	# The regular tunnel and all bypasses stay open to everyone.
	for z:float in [-490.,-493.,-496.]:
		for sg:float in [-1.,1.]:
			_solid("ScootJamb",Vector3(22.9+sg*1.08,82.39,z),Vector3(.19,.78,.22),dark)
		_solid("ScootBeam",Vector3(22.9,82.89,z),Vector3(2.35,.20,.40),wood)
		batch.box(Vector3(22.9,83.04,z),Vector3(2.42,.12,.46),snow)
	_sign(Vector3(23.0,82,-487.8),"LARRY: HOLD ACTION")

	# Weaving posts are solid; clear 1.8m lanes alternate on each side.
	for i in 5:
		var p:=Vector3(18.0+float(i%2)*2.4,82.0,-499.0-float(i)*2.75)
		_solid("SlalomPost",p+Vector3.UP*.75,Vector3(.55,1.50,.55),lacquer)
		batch.box(p+Vector3.UP*1.55,Vector3(.60,.13,.60),snow)
		batch.box(p+Vector3.UP*.52,Vector3(.59,.22,.59),gold)
	_sign(Vector3(16.2,82,-497.5),"WEAVE THE POSTS")
	# Balance beam with actual entry/exit surfaces and a safe 1m fall.
	_ramp("BalanceUp",PLAN.BALANCE_START,PLAN.BALANCE_TOP_A,1.32)
	_ramp("BalanceBeam",PLAN.BALANCE_TOP_A,PLAN.BALANCE_TOP_B,1.32)
	_ramp("BalanceDown",PLAN.BALANCE_TOP_B,PLAN.BALANCE_END,1.32)
	_sign(Vector3(28.8,82,-485),"BALANCE BEAM")
	for z:float in [-486.,-493.,-500.,-510.]:
		_lamp(_seat(Vector2(11.8,z)))
	# Rest area outside all obstacle lines.
	_rest(Vector3(14,82,-481))
	_shelter(Vector3(14,82,-481),"grey")

func _east()->void:
	_sign(Vector3(103,86,-467.2),"EAST • JUMP & BRIDGE")
	for i in PLAN.HURDLES.size():
		var z:float=PLAN.HURDLES[i]
		_solid("JumpLog%d"%i,Vector3(107.,86.26,z),Vector3(4.0,.52,.57),dark)
		batch.box(Vector3(107.,86.49,z),Vector3(3.85,.10,.46),snow)
		for x in [104.82,109.18]:
			_solid("HurdleRest",Vector3(x,86.22,z),Vector3(.41,.44,.70),stone)
	# A genuine rope bridge over the shallow native ditch, with easy
	# walk-out shoulders and an uninterrupted western bypass.
	var bridge:=RopeBridge.new().build(PLAN.BRIDGE_FROM,PLAN.BRIDGE_TO,.62,true)
	bridge.name="TrainingRopeBridge"
	add_child(bridge)
	_bridge=bridge
	_bridge.set_process(false)
	_bridge_tread(bridge)
	_sign(Vector3(111,86,-480),"ROPE CROSSING")
	_sign(Vector3(99,86,-489),"SKIP OBSTACLES • PATH")
	# Long climb and a deck high enough to overlook the training ground,
	# followed by a gently sloping descent. Rail geometry is real.
	_ramp("ObservationClimb",PLAN.CLIMB_START,PLAN.CLIMB_TOP,2.4,true,true)
	_observation_landing()
	_ramp("ObservationDescent",PLAN.CLIMB_DESCENT_START,PLAN.CLIMB_EXIT,2.4,true,true)
	_sign(Vector3(101,86,-507.2),"CLIMB TO THE LOOKOUT")
	for z:float in [-467.,-483.,-498.,-517.]:
		_lamp(_seat(Vector2(115.,z)))
	_rest(Vector3(114.,86,-474.))
	_shelter(Vector3(114.,86,-474.),"green")
	_trial_gate(Vector3(107.,86,-468.3),0)
	_trial_gate(Vector3(107.,86,-472.2),1)
	_trial_gate(Vector3(107.,86,-475.9),2)
	_trial_gate(Vector3(107.,86,-480.0),3)
	_timeboard=Label3D.new()
	_timeboard.text="HURDLE TRIAL\nCROSS ALL THREE LOGS"
	_timeboard.font_size=42
	_timeboard.pixel_size=.011
	_timeboard.position=Vector3(111.5,88.2,-467.8)
	_timeboard.modulate=Color("#ffe0ac")
	_timeboard.outline_size=6
	add_child(_timeboard)

func _observation_landing()->void:
	# One continuous flat turning platform with no overlapping solid box
	# edges. The descent starts at the open north edge, not beneath it.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3(110.,88.3,-508.8)
	var b:=Vector3(114.6,88.3,-508.8)
	var c:=Vector3(110.,88.3,-511.2)
	var d:=Vector3(114.6,88.3,-511.2)
	for p in [a,d,b,a,c,d]:st.add_vertex(p)
	st.generate_normals()
	var body:=StaticBody3D.new();body.name="ObservationLandingTread"
	var coll:=CollisionShape3D.new()
	var shape:=st.commit().create_trimesh_shape();shape.backface_collision=true
	coll.shape=shape;body.add_child(coll);add_child(body)
	batch.box(Vector3(112.3,88.21,-510.),Vector3(4.60,.18,2.4),wood)
	_collision("ObservationSouthRail",Vector3(112.3,88.77,-508.86),Vector3(4.6,.92,.12))
	batch.beam(Vector3(110.,88.82,-508.86),Vector3(114.6,88.82,-508.86),.13,dark)
	_collision("ObservationEastRail",Vector3(114.54,88.77,-510.),Vector3(.12,.92,2.40))
	batch.beam(Vector3(114.54,88.82,-508.8),Vector3(114.54,88.82,-511.2),.13,dark)
	_collision("ObservationNorthRail",Vector3(111.1,88.77,-511.14),Vector3(2.2,.92,.12))
	batch.beam(Vector3(110.,88.82,-511.14),Vector3(112.2,88.82,-511.14),.13,dark)
	for x:float in [110.2,113.5]:
		for z:float in [-509.1,-510.9]:
			var ground_y:float=terrain.land_face_y(x,z)
			batch.box(Vector3(x,(88.21+ground_y)*.5,z),Vector3(.28,88.21-ground_y,.28),dark)


func _bridge_tread(bridge:Node3D)->void:
	# Preserve the visual animated planks and original side rails, but
	# weld the floor into a continuous sheet. The art's individual tilted
	# box ends otherwise expose a small vertical lip at the native toe.
	for i in range(0,bridge.body.get_child_count(),3):
		(bridge.body.get_child(i) as CollisionShape3D).disabled=true
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array[PackedVector3Array]=[]
	var count:=37
	for i in count+1:
		var z:=lerpf(-479.65,-498.35,float(i)/count)
		var t:=clampf((z-PLAN.BRIDGE_FROM.z)/(PLAN.BRIDGE_TO.z-PLAN.BRIDGE_FROM.z),0.,1.)
		var deck:Vector3=bridge.point(t)
		var row:=PackedVector3Array()
		for x in [106.05,107.95]:
			var ground_y:float=terrain.land_face_y(x,z)
			var blend:float=smoothstep(-479.65,-481.2,z)*(1.-smoothstep(-496.8,-498.35,z))
			var y:=maxf(ground_y+.004,lerpf(ground_y+.004,deck.y-.028,blend))
			row.append(Vector3(x,y,z))
		rows.append(row)
	for i in count:
		var a:=rows[i]
		var b:=rows[i+1]
		for p in [a[0],b[1],a[1],a[0],b[0],b[1]]:st.add_vertex(p)
	st.generate_normals()
	var tread:=StaticBody3D.new();tread.name="WeldedTrainingBridgeTread"
	var collision:=CollisionShape3D.new()
	var shape:=st.commit().create_trimesh_shape()
	shape.backface_collision=true
	collision.shape=shape;tread.add_child(collision)
	add_child(tread)

func _north()->void:
	_sign(Vector3(77,92,-534),"NORTH • RANGE & FIELD")
	# Room for future expansion and troop exercise on actual native land.
	# Target practice sticks to the outside edge, away from the arrival.
	for i in 5:
		var p:=Vector3(62.+float(i)*4.1,92.,-544.)
		_solid("PracticeDummy",p+Vector3.UP*.38,Vector3(.78,.76,.78),stone)
		batch.box(p+Vector3.UP*1.30,Vector3(.22,1.9,.22),dark)
		batch.box(p+Vector3(0,1.69,.16),Vector3(.97,.92,.18),gold)
		batch.box(p+Vector3(0,1.69,.28),Vector3(.45,.42,.06),lacquer)
		batch.box(p+Vector3.UP*2.22,Vector3(.61,.12,.42),snow)
	for p in [Vector3(64.,92.,-529.),Vector3(80.,92.,-529.),Vector3(82.,92.,-547.)]:
		_rest(p)
		_lamp(p+Vector3(1.8,0,0))
	_shelter(Vector3(64.,92.,-529.),"red")
	# Open parade strip offers safe instructor/spectator locations.
	for i in 5:
		batch.box(Vector3(64.+float(i)*2.2,92.02,-537.),Vector3(.9,.04,.15),gold)

func _approach_details()->void:
	for i in range(1,PLAN.EAST_ACCESS.size(),2):
		var p:Vector3=PLAN.EAST_ACCESS[i]
		_lamp(_seat(Vector2(p.x+4.2,p.z)))
	for i in range(1,PLAN.WEST_ACCESS.size(),2):
		var p:Vector3=PLAN.WEST_ACCESS[i]
		_lamp(_seat(Vector2(p.x-4.1,p.z)))
	# Split-rail perimeter segments at the exposed shoulders.
	for e:Vector4 in [Vector4(10,-515,10,-479),Vector4(117,-517,117,-466),Vector4(59,-549,85,-549)]:
		var a:=Vector2(e.x,e.y)
		var b:=Vector2(e.z,e.w)
		var n:=ceili(a.distance_to(b)/2.1)
		var prior:=_seat(a)
		for i in n+1:
			var p:=_seat(a.lerp(b,float(i)/n))
			batch.box(p+Vector3.UP*.72,Vector3(.19,1.44,.19),dark)
			if i>0:
				for h in [.39,1.02]:batch.beam(prior+Vector3.UP*h,p+Vector3.UP*h,.12,wood)
				var direction:Vector3=(p-prior).normalized()
				_collision("ShoulderGuard",(prior+p)*.5+Vector3.UP*.51,Vector3(.13,1.02,prior.distance_to(p)+.035),Basis.looking_at(direction,Vector3.UP))
			prior=p

func _windbreak()->void:
	for kind in ["pines","bush_snow","rocks_b"]:
		var kit:Array=Terrain.kit_mesh(kind)
		if kit.is_empty():continue
		var points:Array[Vector2]=[Vector2(8,-479),Vector2(8,-487),Vector2(8,-496),Vector2(8,-506),Vector2(9,-518),Vector2(21,-519),Vector2(31,-518),
			Vector2(119,-468),Vector2(119,-477),Vector2(119,-488),Vector2(119,-499),Vector2(119,-509),Vector2(116,-520),Vector2(107,-524),
			Vector2(56,-528),Vector2(56,-537),Vector2(56,-545),Vector2(61,-552),Vector2(72,-553),Vector2(84,-552),Vector2(88,-545)]
		var transforms:Array[Transform3D]=[]
		for i in points.size():
			var p:Vector2=points[i]
			if kind=="bush_snow":p+=Vector2(.8,2.0)
			if kind=="rocks_b":
				if i%3!=0:continue
				p+=Vector2(1.4,-1.7)
			if PLAN.nearest(p).x<6.8:continue
			var y:float=terrain.land_face_y(p.x,p.y)
			var lo:=y
			var hi:=y
			for d:Vector2 in [Vector2(.8,.8),Vector2(-.8,.8),Vector2(.8,-.8),Vector2(-.8,-.8)]:
				var surface:float=terrain.land_face_y(p.x+d.x,p.y+d.y)
				lo=minf(lo,surface);hi=maxf(hi,surface)
			if hi-lo>1.15 or hi-y>.72:continue
			var h:float=5.+float(i%3)*.8 if kind=="pines" else (1.0+float(i%3)*.23 if kind=="bush_snow" else 1.6+float(i%4)*.4)
			var ratio:float=kit[1]*h
			var base:float=y-(kit[0] as Mesh).get_aabb().position.y*ratio-.07
			transforms.append(Transform3D(Basis(Vector3.UP,i*1.47).scaled(Vector3.ONE*ratio),Vector3(p.x,base,p.y)))
		if transforms.is_empty():continue
		var forest:=MultiMesh.new();forest.mesh=kit[0]
		forest.transform_format=MultiMesh.TRANSFORM_3D;forest.instance_count=transforms.size()
		for i in transforms.size():forest.set_instance_transform(i,transforms[i])
		var node:=MultiMeshInstance3D.new();node.name="TrainingWindbreak_"+kind;node.multimesh=forest
		add_child(node)


func _rest(p:Vector3)->void:
	for dx:float in [-.92,.92]:
		_solid("RestFoot",p+Vector3(dx,.28,0),Vector3(.30,.56,.71),stone)
	_solid("RestSeat",p+Vector3.UP*.60,Vector3(2.5,.12,.75),wood)
	batch.box(p+Vector3(0,.91,-.38),Vector3(2.5,.35,.13),dark)

func _shelter(p:Vector3,tile:String)->void:
	# Small separate warming pavilions mark the three terraces. Their
	# centers stay open; the posts sit clear of the actual obstacle lanes.
	for dx:float in [-1.65,1.65]:
		for dz:float in [-1.05,1.05]:
			var foot:=p+Vector3(dx,0,dz)
			var y:float=terrain.land_face_y(foot.x,foot.z)
			batch.box(Vector3(foot.x,y+.14,foot.z),Vector3(.40,.32,.40),stone)
			batch.box(Vector3(foot.x,(p.y+2.65+y)*.5,foot.z),Vector3(.23,p.y+2.65-y,.23),dark)
	var roof:=Mats.roof(tile)
	var xs:=[0.,.65,1.]
	var ys:=[.81,.19,.0]
	for side:float in [-1.,1.]:
		for i in 2:
			var a:=p+Vector3(side*2.05*xs[i],2.72+ys[i],0)
			var b:=p+Vector3(side*2.05*xs[i+1],2.72+ys[i+1],0)
			var dir:Vector3=(b-a).normalized()*side
			var basis:=Basis(dir,Vector3(-dir.y,dir.x,0),Vector3.BACK)
			batch.box((a+b)*.5,Vector3(a.distance_to(b)+.04,.16,3.15),roof,basis)
			batch.box((a+b)*.5+basis.y*.11,Vector3(a.distance_to(b)*.84,.10,2.75),snow,basis)
		batch.box(p+Vector3(side*2.04,2.73,0),Vector3(.14,.14,3.25),lacquer)
		batch.box(p+Vector3(side*1.65,2.38,1.02),Vector3(.32,.42,.32),glow)
	batch.box(p+Vector3.UP*3.56,Vector3(.22,.15,3.25),roof)

func _lamp(p:Vector3)->void:
	batch.box(p+Vector3.UP*1.0,Vector3(.15,2.0,.15),dark)
	batch.box(p+Vector3(0,1.85,.25),Vector3(.15,.13,.50),dark)
	batch.box(p+Vector3(0,1.53,.48),Vector3(.38,.43,.38),glow)
	batch.box(p+Vector3(0,1.82,.48),Vector3(.47,.11,.47),lacquer)

func _sign(p:Vector3,words:String)->void:
	for x:float in [-1.15,1.15]:
		batch.box(p+Vector3(x,1.02,0),Vector3(.14,2.04,.14),dark)
	batch.box(p+Vector3.UP*1.83,Vector3(2.8,.62,.18),wood)
	var label:=Label3D.new()
	label.text=words
	label.font_size=42
	label.pixel_size=.0058
	label.modulate=Color("#ffd782")
	label.outline_size=7
	label.position=p+Vector3(0,1.83,.13)
	add_child(label)

func _trial_gate(p:Vector3,index:int)->void:
	var area:=Area3D.new()
	area.name="HurdleGate%d"%index
	area.position=p+Vector3.UP*1.45
	area.collision_layer=0
	area.collision_mask=1
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(3.8,3.40,.6)
	shape.shape=box;area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_gate_entered.bind(index))
	for x:float in [-2.12,2.12]:
		batch.box(p+Vector3(x,.85,0),Vector3(.17,1.7,.17),lacquer)
		batch.box(p+Vector3(x,1.74,0),Vector3(.22,.10,.22),gold)

func _gate_entered(body:Node3D,index:int)->void:
	if not body is Pet or not body.controlled or body.puppet:return
	var id:int=body.get_instance_id()
	if index==0:
		_runs[id]={"next":1,"start":_clock}
		trial_started.emit(body)
		return
	if not _runs.has(id):return
	var data:Dictionary=_runs[id]
	if int(data["next"])!=index:
		_runs.erase(id);return
	if index<3:
		data["next"]=index+1;return
	var elapsed:float=_clock-float(data["start"])
	_runs.erase(id)
	if elapsed<.5 or elapsed>90.:return
	var seat:int=int(body.prefix.trim_prefix("p").trim_suffix("_"))
	scores[seat]=minf(float(scores.get(seat,INF)),elapsed)
	trial_finished.emit(body,elapsed)
	_timeboard.text="HURDLE TRIAL\nP%d  %.2fs  BEST %.2fs"%[seat,elapsed,scores[seat]]

func _process(delta:float)->void:
	_clock+=delta
	_wake_timer-=delta
	if _wake_timer<=0.:
		_wake_timer=.28
		var nearby:=false
		for pet in get_tree().get_nodes_in_group(&"pet"):
			if is_instance_valid(pet) and pet.global_position.distance_squared_to(Vector3(107.,86.,-489.))<24.*24.:
				nearby=true;break
		if is_instance_valid(_bridge):_bridge.set_process(nearby)
	for id in _runs.keys():
		if _clock-float(_runs[id]["start"])>90.:_runs.erase(id)
