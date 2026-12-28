extends SceneTree
## Exact baked high mountain and actual authored monastery physical placement
## test, authentic native Pet controls, no substitute terrain or monument.
var good:=0
var bad:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func foot(h,p:Vector2)->Vector3:
	return Vector3(p.x,h.land_face_y(p.x,p.y),p.y)
func overlaps(space,q:PhysicsShapeQueryParameters3D,at:Vector3,body:Node)->bool:
	q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*1.02)
	for hit in space.intersect_shape(q,16):
		if hit.collider==body:return true
	return false
func walk(p,points:Array,label:String)->bool:
	for goal:Vector3 in points:
		var best:=INF;var since:=0
		for f in 700:
			await physics_frame
			var d:Vector3=(goal-p.global_position).slide(Vector3.UP)
			if d.length()<.43 and p.is_on_floor() and absf(p.global_position.y-goal.y)<.9:
				p.forced={"move":Vector3.ZERO};break
			p.forced={"move":d.normalized()*clampf(d.length()*.62,.29,1.)}
			if d.length()<best-.025:best=d.length();since=f
			if f-since>110 or f==699:
				printerr(label," blocked at ",p.global_position," goal ",goal)
				for j in p.get_slide_collision_count():var c=p.get_slide_collision(j);print("CONTACT ",c.get_collider().get_path()," ",c.get_normal())
				return false
	return true
func run()->void:
	var h=load("res://scripts/high_mountain.gd").new()
	var rock=load("res://scripts/world/mountain_rock.gd")
	var plan=load("res://scripts/frostbite_monastery_plan.gd")
	h.w=int((h.X1-h.X0)/h.STEP)+1;h.d=int((h.Z1-h.Z0)/h.STEP)+1
	h.rock=load(rock.FILE)
	rock.put_up(h)
	var towns=load("res://scripts/climb_towns.gd").new()
	h.add_child(towns)
	towns._monastery(towns._pad("monastery"),h)
	root.add_child(h)
	for k in 5:await physics_frame
	var keeper=towns.meditation_guru
	if not is_instance_valid(keeper):printerr("actual new keeper failed placement");quit(1);return
	check(keeper is StaticBody3D and keeper.name=="MeditatingStiffles","actual physical native keeper")
	check(keeper.global_position.distance_to(foot(h,plan.GURU_SPOT))<.02,"native exact terrain seated")
	check(towns.houses.size()==5 and towns.wheels.size()==6 and is_instance_valid(towns.bell),"all original houses/wheels/bell intact")
	var model:Node3D
	for node:Node3D in keeper.find_children("*","Node3D",true,false):
		if node.scene_file_path=="res://assets/models/props/stiffles_guru.glb":model=node
	check(is_instance_valid(model) and model.scale.is_equal_approx(Vector3.ONE*2.4),"sole intact authentic guru art")
	var cols=keeper.find_children("*","CollisionShape3D",true,false)
	check(cols.size()==3 and cols.all(func(c):return c.shape is ConvexPolygonShape3D),"matching two tapered bases + native transformed statue hull")
	var hi:=-INF
	for cs:CollisionShape3D in cols:
		for v:Vector3 in cs.shape.points:hi=maxf(hi,(cs.transform*v).y)
	check(absf(hi-2.95)<.03,"native collision top matches visible model top")
	var space:=root.world_3d.direct_space_state
	var samples:=0;var support:=true
	for k in 9:
		var p:Vector2=plan.GURU_SPOT if k==8 else plan.GURU_SPOT+Vector2.from_angle(TAU*float(k)/8.)*1.15
		var y:float=h.land_face_y(p.x,p.y)
		var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.55,p.y),Vector3(p.x,y-.6,p.y),1,[keeper.get_rid()]))
		support=support and not hit.is_empty() and hit.normal.y>.92 and absf(hit.position.y-keeper.global_position.y)<.02;samples+=1
	check(support and samples==9,"all nine native grounded footing samples")
	var caps:=CapsuleShape3D.new();caps.radius=.53;caps.height=1.9
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=caps;q.collision_mask=1|8
	var blocked:=0;var count:=0
	for i in plan.ROAD.size()-1:
		var a:Vector3=plan.ROAD[i];var b:Vector3=plan.ROAD[i+1]
		var steps:=ceili(a.distance_to(b)/.45)
		for j in steps+1:
			var p:=a.lerp(b,float(j)/steps)
			for x in [-1.2,0.,1.2]:
				var at:=foot(h,Vector2(p.x+x,p.z))
				blocked+=int(overlaps(space,q,at,keeper));count+=1
	check(blocked==0 and count>200,"primary signed road swept clearance "+str(count))
	var npc_conflict:=0
	for at:Vector2 in plan.RESIDENTS:
		for offset in [Vector2.ZERO,Vector2(.7,.6),Vector2(-.6,.8)]:
			npc_conflict+=int(overlaps(space,q,foot(h,at+offset),keeper))
		for i in 12:
			npc_conflict+=int(overlaps(space,q,foot(h,at+Vector2.from_angle(TAU*i/12.)*1.15),keeper))
	check(npc_conflict==0,"all 5 fixed monk routine and roam footprints clear")
	var cp=load("res://scripts/upper_route_checkpoints.gd")
	var pads=cp._seat_pads(space,Vector3(-84.,185.,-759.),{})
	check(pads.size()==5,"actual same Frostbite Court five-seat checkpoint pads")
	var route:Array=[foot(h,Vector2(-77.8,-764.0)),foot(h,Vector2(-75.8,-764.2)),foot(h,Vector2(-74.18,-764.1))]
	for i in 2:
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};root.add_child(p)
		p.global_position=route[0]+Vector3.UP*.15
		for f in 12:await physics_frame
		check(await walk(p,route,"native hero %d approach"%(i+1)),"native actual hero %d walks to viewing shoulder"%(i+1))
		var back:=route.duplicate();back.reverse()
		check(await walk(p,back,"native hero %d return"%(i+1)),"native actual hero %d walks back to court"%(i+1))
		p.queue_free();await process_frame
	print("GURU MONASTERY NATIVE ",good,"/",good+bad)
	h.queue_free();await process_frame;quit(int(bad>0))
