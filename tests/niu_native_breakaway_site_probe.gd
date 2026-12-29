extends SceneTree
func _initialize():call_deferred("run")
func run():
	var SITE=load("res://scripts/story/niu_mirror_lantern_site.gd")
	var site=SITE.new();root.add_child(site);site.position=Vector3(1800.,50.,1800.)
	if not site.build():quit(1);return
	await physics_frame;await physics_frame
	var space=site.get_world_3d().direct_space_state
	for name:String in SITE.REVIEW_BREAKABLE:
		var house=site.get_node_or_null(name)
		if house==null:continue
		var body=house.get_node_or_null("Body") as StaticBody3D
		if body==null:continue
		var shapes=body.find_children("*","CollisionShape3D",true,false)
		print("HOUSE ",house.name," pos ",house.global_position," body ",body.global_position," layer ",body.collision_layer," native shapes ",shapes.size())
		for item in shapes:print("  shape ",item.shape," pos ",item.global_position," basis ",item.global_basis)
		var counts=[0,0,0,0,0,0,0];var best=Vector3.INF
		for dx_i:int in range(-20,21):
			for dz_i:int in range(-20,21):
				var dx=float(dx_i)*.4;var dz=float(dz_i)*.4
				var xy=Vector2(dx,dz)
				if xy.length()<2. or xy.length()>8.:continue
				counts[0]+=1
				var at=house.global_position+Vector3(dx,0.,dz)
				var loc=site.to_local(at);at.y=site.position.y+site.ground_y(loc.x,loc.z)
				var floor=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*.5,1))
				if floor.is_empty() or floor.collider!=site.native_ground or floor.normal.y<.98:continue
				counts[1]+=1
				var highest=floor.position.y;var support=true
				for i:int in 8:
					var angle=float(i)*TAU/8.
					var p=floor.position+Vector3(cos(angle),0.,sin(angle))*1.912606
					var f=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p-Vector3.UP*.5,1))
					if f.is_empty() or f.collider!=site.native_ground or f.normal.y<.96:support=false;break
					highest=maxf(highest,f.position.y)
				if not support or highest-floor.position.y>.09:continue
				counts[2]+=1
				var stance=PhysicsShapeQueryParameters3D.new();var cylinder=CylinderShape3D.new();cylinder.radius=1.912606;cylinder.height=2.009409;stance.shape=cylinder;stance.collision_mask=1|8
				stance.transform=Transform3D(Basis.IDENTITY,Vector3(floor.position.x,highest+cylinder.height*.5+.018,floor.position.z))
				if not space.intersect_shape(stance,1).is_empty():continue
				counts[3]+=1
				var paw=floor.position+Vector3(.413,0.,.364)
				var pf=space.intersect_ray(PhysicsRayQueryParameters3D.create(paw+Vector3.UP*.3,paw-Vector3.UP*.3,1))
				if pf.is_empty() or pf.collider!=site.native_ground or absf(pf.position.y-floor.position.y)>.015:continue
				counts[4]+=1
				var q=PhysicsShapeQueryParameters3D.new();var wave=CylinderShape3D.new();wave.radius=3.8;wave.height=.4;q.shape=wave;q.collision_mask=1|8;q.exclude=[site.native_ground.get_rid()];q.transform=Transform3D(Basis.IDENTITY,pf.position+Vector3.UP*.2)
				var overlap=false
				for item in space.intersect_shape(q,32):
					if item.collider==body:overlap=true;break
				if not overlap:continue
				counts[5]+=1
				var clear=false
				for shape in shapes:
					var target=shape.global_position
					var los=space.intersect_ray(PhysicsRayQueryParameters3D.create(pf.position+Vector3.UP*.22,Vector3(target.x,pf.position.y+.22,target.z),1|8,[site.native_ground.get_rid()]))
					if not los.is_empty() and los.collider==body:clear=true;break
				if not clear:continue
				counts[6]+=1
				if not best.is_finite():best=floor.position
		print("NATIVE CANDIDATES ",name," counts grid/floor/footprint/fullshape/paw/overlap/LOS ",counts," FIRST ",best)
	site.queue_free();await process_frame;await physics_frame;SITE.LAND.old=Callable();SITE.LAND._land=null;SITE.LOWER._it=null
	quit(0)
