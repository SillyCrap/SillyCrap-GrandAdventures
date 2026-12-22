extends SceneTree
## Native local heightmap + real imported Stiffles and Larry; no full Main.
class LocalMountain extends Node3D:
	var source:Node3D
	var cache:Dictionary={}
	func height(x:float,z:float)->float:
		var p:=Vector2(x,z)
		if not cache.has(p):cache[p]=source.height_at(x,z)
		return cache[p]
	func land_face_y(x:float,z:float)->float:
		var x0:float=floor(x/4.)*4.;var z0:float=floor(z/4.)*4.
		var u:float=(x-x0)/4.;var v:float=(z-z0)/4.
		var a:=height(x0,z0);var b:=height(x0+4,z0);var c:=height(x0,z0+4);var d:=height(x0+4,z0+4)
		if u+v<=1.:return a+(b-a)*u+(c-a)*v
		return d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func make_floor()->void:
		var shape:=HeightMapShape3D.new();shape.map_width=13;shape.map_depth=10
		var h:=PackedFloat32Array()
		for j in 10:
			for i in 13:h.append(height(-180.+4.*i,-548.+4.*j))
		shape.map_data=h
		var body:=StaticBody3D.new();body.name="LocalNativeGround";body.position=Vector3(-156,0,-530)
		var cs:=CollisionShape3D.new();cs.shape=shape;cs.scale=Vector3(4,1,4)
		body.add_child(cs);add_child(body)
	func _exit_tree():source.free()
class Host extends Node3D:
	var guest:=false;var net=null;var players:Array=[]
	func is_playing()->bool:return true
	func local_split_menu_mode()->bool:return false
class Seat extends RefCounted:
	var pet:Node3D;var remote:=false;var leaving:=false
func _initialize():run.call_deferred()
func run():
	var host:=Host.new();host.add_to_group("stiffles_graphics_host");root.add_child(host)
	var high:=LocalMountain.new();host.add_child(high);high.source=load("res://scripts/high_mountain.gd").new();high.make_floor()
	var site=load("res://scripts/snowy_ridge_outpost.gd").new().build(high);high.add_child(site)
	var lane=site.get_node("RidgeSnowPatrolLoop");var yard=site.get_node("RidgeSnowYard")
	lane.set_physics_process(false);yard.set_process(false)
	await physics_frame;await physics_frame
	var space:=root.world_3d.direct_space_state
	var bad:Array=[]
	for i in 180:
		var d:float=i*lane.total()/180.;var p:Vector3=lane.at(d);var f:Vector3=(lane.at(d+.10)-lane.at(d-.10)).normalized()
		var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.4,p-Vector3.UP*.08,1)
		var hit:=space.intersect_ray(q)
		if hit.is_empty() or absf(hit.position.y-p.y)>.09:bad.append(["floor",i,p,hit]);continue
		var box:=BoxShape3D.new();box.size=Vector3(lane.LENGTH,1.18,1.05)
		var sq:=PhysicsShapeQueryParameters3D.new();sq.shape=box;sq.collision_mask=1
		var up:=Vector3(lane.GRADE,1,0).normalized()
		sq.transform=Transform3D(Basis(-f,up,(-f).cross(up)),p+up*.79)
		sq.exclude=[lane._deck.get_rid()]
		var hits=space.intersect_shape(sq,8)
		if not hits.is_empty():bad.append(["collision",i,p,hits[0].collider.name])
	if not bad.is_empty():printerr("PATROL swept body failed ",bad.slice(0,min(12,bad.size())));quit(2);return
	print("PATROL SWEEP PASS 180 poses: real support and full cart body clear")
	for slot in [1,2]:
		var p=load("res://scripts/pet.gd").new()
		var character=load("res://scripts/characters.gd")
		p.setup(character.of(slot),"p%d_"%slot);p.controlled=true;host.add_child(p)
		var pl:=Seat.new();pl.pet=p;host.players=[pl]
		p.revive(lane.approach[0]+Vector3.UP*.13);p.frozen=false;p.set("forced",{"move":Vector3.ZERO})
		for j in 8:await physics_frame
		var way:PackedVector3Array=lane.approach.duplicate()
		var goal:Vector3=yard._seat(yard.CENTER);way.append(goal)
		var back=way.duplicate();back.reverse()
		for dest in way+back.slice(1):
			if not await walk(p,dest):printerr("PATROL COURT WALK FAIL ",slot," ",p.global_position," -> ",dest);quit(3);return
		print("PATROL COURT WALK PASS P",slot," existing street → new court/snowman → street, no jump")
		# Walk the entire pre-existing street and all four workshop thresholds
		# to catch collateral blockage from the new court and its rim.
		var street=lane.street
		for n in range(2,street.road.size()):
			var street_goal:Vector3=street.road[n]
			# Original last deck point is deliberately .43m below terrain.
			if n==street.road.size()-1:street_goal.y=maxf(street_goal.y,high.land_face_y(street_goal.x,street_goal.z))
			if not await walk(p,street_goal):printerr("ORIGINAL STREET FAIL ",slot," at ",p.global_position);quit(4);return
			if n>=3 and n<=6:
				if not await walk(p,street.doors[n-3]) or not await walk(p,street.road[n]):printerr("WORKSHOP FAIL ",slot);quit(5);return
		if not await walk(p,Vector3(-149.,high.land_face_y(-149.,-518.42),-518.42)):printerr("STREET REJOIN FAIL ",slot);quit(6);return
		print("ORIGINAL STREET PASS P",slot," all four doors and full return arm clear")
		host.players.clear();p.queue_free();await process_frame
	# Isolated full motion with a real snowman and kid rigs, no wait on actual seconds.
	yard._wake();yard.snowman.work(1.0)
	lane._wake()
	var first:Vector3=lane.wagon_root.global_position;var saw_motion:=false
	assert(lane.rebuild_safe(yard.snowman.global_position)) # park on the opposite arm, not atop snowman
	var child_margin:=INF;var mule_margin:=INF
	for j in 60*68:
		lane.step(1./60.)
		if yard._reset_left>0.:yard._reset_left=maxf(0.,yard._reset_left-1./60.)
		elif yard.snowman.progress<1. and yard.can_work():yard.snowman.work(.195/60.)
		yard._clock=fposmod(yard._clock+1./60.,30.)
		if lane.wagon_root.global_position.distance_to(first)>3.:saw_motion=true
		for k in yard._kids.size():
			yard._pose(k)
			var child:Vector3=yard._kids[k].global_position
			var wagon:Vector3=lane.wagon_root.global_position;var mule:Vector3=lane.draft.global_position
			child_margin=minf(child_margin,Vector2(child.x-wagon.x,child.z-wagon.z).length())
			mule_margin=minf(mule_margin,Vector2(child.x-mule.x,child.z-mule.z).length())
	assert(saw_motion and lane.crushes>=2 and lane.loops>=2 and lane.refills>=2 and yard.snowman.built>=2)
	assert(child_margin>1.42 and mule_margin>.84)
	print("PATROL LOOP PASS loops=",lane.loops," crushes=",lane.crushes," refills=",lane.refills," built=",yard.snowman.built," kid wagon/mule min center distances=",child_margin," / ",mule_margin)
	lane._sleep();yard._sleep();assert(not lane.active and lane.wagon_root==null)
	print("PATROL actor unload PASS")
	quit()
func walk(p,dest:Vector3)->bool:
	var best:=INF;var since:=0
	for n in 550:
		await physics_frame
		var d:=Vector2(dest.x-p.global_position.x,dest.z-p.global_position.z)
		if d.length()<.33 and absf(p.global_position.y-dest.y)<.50 and p.is_on_floor():
			p.set("forced",{"move":Vector3.ZERO});return true
		var m:=d.normalized()*clampf(d.length()*.59,.27,.72)
		p.set("forced",{"move":Vector3(m.x,0,m.y)})
		if d.length()<best-.013:best=d.length();since=n
		if n-since>120:break
	for i in p.get_slide_collision_count():
		var c=p.get_slide_collision(i)
		var n=c.get_collider()
		var shape=c.get_collider_shape()
		print("COLLIDER ",n," shape ",shape," xform ",shape.global_transform if shape is Node3D else null," size ",shape.shape.size if shape is CollisionShape3D and shape.shape is BoxShape3D else null," normal ",c.get_normal())
	return false
