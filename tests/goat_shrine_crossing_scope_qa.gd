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
			if d.length()<.55 and p.is_on_floor() and absf(p.global_position.y-goal.y)<.9:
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
	var plan=load("res://scripts/world/goat_shrine_route.gd")
	var ruin=load("res://scripts/world/goat_temple_ruin.gd")
	if not plan.can_instantiate() or not ruin.can_instantiate():quit(2);return
	h.w=int((h.X1-h.X0)/h.STEP)+1;h.d=int((h.Z1-h.Z0)/h.STEP)+1
	h.rock=load(rock.FILE);rock.put_up(h)
	root.add_child(h)
	for k in 5:await physics_frame
	var space:=root.world_3d.direct_space_state
	check(ruin.site_fits(plan.ALTAR,h.land_face_y,plan.YAW),"native authentic temple footing fits real secluded ridge")
	var r=ruin.build(plan.ALTAR,h.land_face_y,plan.YAW,.67)
	if not is_instance_valid(r):quit(1);return
	h.add_child(r)
	var way=plan.build(h);h.add_child(way)
	var bridge:Node3D=way.get_node("AncientRopeBridge")
	for k in 8:await physics_frame
	var dir:Vector3=(plan.BRIDGE_B-plan.BRIDGE_A).slide(Vector3.UP).normalized()
	var side:=Vector3.UP.cross(dir).normalized()
	var hit_count:=0;var bad_count:=0;var min_clear:=INF;var max_clear:=-INF
	for j in 175:
		var t:=float(j)/174.
		var p:Vector3=bridge.point(t)
		for sx in [-.78,0.,.78]:
			var at=p+side*sx
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.9,at+Vector3.DOWN*1.2,1))
			if hit.is_empty() or hit.normal.y<.76 or absf(hit.position.y-p.y)>.28:bad_count+=1
			else:hit_count+=1
			if j>5 and j<169:
				var ground:float=h.land_face_y(at.x,at.z)
				min_clear=minf(min_clear,at.y-ground);max_clear=maxf(max_clear,at.y-ground)
	print("BRIDGE 3-WIDE NATIVE PROBES ",hit_count," rejected ",bad_count," min natural clearance ",min_clear," max ",max_clear)
	check(bad_count==0 and hit_count==525,"native collision supports all bridge width floor probes")
	check(min_clear>.04 and max_clear>3.,"actual deck clears terrain and crosses actual ravine")
	var route:Array=[]
	for at:Vector2 in plan.INBOUND.slice(0,-1):route.append(foot(h,at))
	for i in range(0,23):route.append(bridge.point(float(i)/22.))
	for at:Vector2 in plan.OUTBOUND.slice(1):route.append(foot(h,at))
	route.append(plan.foot(h,plan.offset(Vector3(0,0,5.25))))
	# Actual two original native leads must cross in both directions, with no
	# positional changes during traversal, only real Pet input.
	for i in 2:
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};root.add_child(p)
		p.global_position=route[0]+Vector3.UP*.15
		for f in 12:await physics_frame
		check(await walk(p,route,"native hero %d approach"%(i+1)),"actual hero %d walks road to temple across bridge"%(i+1))
		var back:=route.duplicate();back.reverse()
		check(await walk(p,back,"native hero %d return"%(i+1)),"actual hero %d walks temple back to road"%(i+1))
		p.queue_free();await process_frame
	print("SHRINE CROSSING NATIVE ",good,"/",good+bad)
	h.queue_free();await process_frame;quit(int(bad>0))
