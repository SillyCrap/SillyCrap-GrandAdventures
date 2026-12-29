extends SceneTree
const ACTOR=preload("res://scripts/story/niu_native_contact_walk_review.gd")
const SITE=preload("res://scripts/story/niu_mirror_lantern_site.gd")
var checks=0
var failed=0
var weighted_vertices:PackedVector3Array
var weighted_indices:PackedInt32Array
var weighted_values:PackedFloat32Array
var weighted_stride:int
var paw_indices:Array[PackedInt32Array]=[]
var sampled_contacts=0
var worst_slide=0.
var worst_floor_gap=0.
var missed_ground=0
func grid_key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func load_contacts(actor:Node)->Dictionary:
	var mi=actor.model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var mesh=mi.mesh.surface_get_arrays(0)
	weighted_vertices=mesh[Mesh.ARRAY_VERTEX];weighted_indices=mesh[Mesh.ARRAY_BONES];weighted_values=mesh[Mesh.ARRAY_WEIGHTS]
	weighted_stride=weighted_values.size()/weighted_vertices.size()
	var by_point={}
	for i in weighted_vertices.size():
		var key=grid_key(weighted_vertices[i])
		if not by_point.has(key):by_point[key]=[]
		by_point[key].append(i)
	var found=0;var wanted=0
	for foot:Array in actor.contact_data.contacts:
		var indices=PackedInt32Array()
		for point:Array in foot:
			wanted+=1;var target=Vector3(point[0],point[1],point[2]);var key=grid_key(target)
			var nearest=-1;var error=.0000000025
			for x in range(-1,2):
				for y in range(-1,2):
					for z in range(-1,2):
						for idx:int in by_point.get(key+Vector3i(x,y,z),[]):
							var distance=target.distance_squared_to(weighted_vertices[idx])
							if distance<error:error=distance;nearest=idx
			if nearest>=0:indices.append(nearest);found+=1
		paw_indices.append(indices)
	return {"mesh":mi,"found":found,"wanted":wanted}
func sample_contacts(actor:Node,mi:MeshInstance3D,origin:Vector3)->void:
	var skeleton:Skeleton3D=actor.skeleton
	var matrices:Array[Transform3D]=[]
	for i in mi.skin.get_bind_count():
		var b=mi.skin.get_bind_bone(i)
		if b<0:b=skeleton.find_bone(mi.skin.get_bind_name(i))
		matrices.append(skeleton.get_bone_global_pose(b)*mi.skin.get_bind_pose(i))
	var normalized:float=actor.cycle_at/actor.cycle_duration
	for order:int in actor.contact_data.walk_order.size():
		var paw:int=actor.contact_data.walk_order[order]
		var progress:float=clampf((normalized-order*.25)/.25,0.,1.)
		if progress>.00001 and progress<.99999:continue
		var center=Vector3.ZERO;var lowest=Vector3(0.,INF,0.)
		for idx:int in paw_indices[paw]:
			var point=Vector3.ZERO
			for influence:int in weighted_stride:
				var weight:float=weighted_values[idx*weighted_stride+influence]
				if weight>.0000001:point+=matrices[weighted_indices[idx*weighted_stride+influence]]*weighted_vertices[idx]*weight
			var world=skeleton.to_global(point);center+=world
			if world.y<lowest.y:lowest=world
		center/=paw_indices[paw].size()
		var t:Array=actor.contact_data.ready_targets[paw]
		var expected=origin+Vector3(float(t[0]),0.,float(t[2])+actor.authored_stride*(actor.cycles+(1. if progress>=.99999 else 0.)))
		worst_slide=maxf(worst_slide,Vector2(center.x-expected.x,center.z-expected.z).length())
		var hit=actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(lowest+Vector3.UP*.2,lowest-Vector3.UP*.2,1,[actor.get_rid()]))
		if hit.is_empty() or hit.collider!=actor.ground:missed_ground+=1
		else:worst_floor_gap=maxf(worst_floor_gap,absf(lowest.y-hit.position.y))
		sampled_contacts+=1
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1
	print("NIU WALK REVIEW ",("PASS " if ok else "FAIL "),label)
func run():
	var scene=Node3D.new();root.add_child(scene)
	var site=SITE.new();scene.add_child(site);site.position=Vector3(1800.,50.,1800.)
	check(site.build(),"real source-derived mirrored Lantern Town fixture")
	await physics_frame;await physics_frame
	var actor=ACTOR.new();site.add_child(actor)
	actor.global_position=site.arena_center.global_position+Vector3.UP*.15
	check(actor.prepare(site.native_ground),"real 36-bone source, measured root stride and conservative native cylinder")
	if actor.model==null:quit(1);return
	await physics_frame;await physics_frame
	var selected:Vector3=Vector3.INF
	# Seek only within authored central combat reserve, on native floor,
	# fail closed when conservative true model sweep cannot fit.
	for z:float in [0.,-1.,1.,-2.,2.,-3.,3.]:
		for x:float in [0.,-1.,1.,-2.,2.,-3.,3.]:
			var at=site.to_global(Vector3(x,site.ground_y(x,z),z))
			actor.global_position=at+Vector3.UP*.15
			await physics_frame;await physics_frame
			if actor.mount_here():selected=actor.global_position;break
		if selected.is_finite():break
	check(selected.is_finite(),"actual mirrored native reserve supports source foot and full conservative volume "+str(selected))
	if not selected.is_finite():quit(1);return
	print("SOURCE STRIDE ",actor.authored_stride," duration ",actor.cycle_duration)
	var initial=actor.global_position
	var bone0=actor.skeleton.get_bone_pose_position(actor.root_bone)
	var feet=load_contacts(actor)
	check(feet.found==feet.wanted and feet.wanted==848 and weighted_stride==8,"all 848 actual source paw contact vertices map to authentic 8-weight skin")
	if feet.found!=feet.wanted:quit(1);return
	sample_contacts(actor,feet.mesh,initial)
	var steps=0
	for n in 260:
		await physics_frame
		if not actor.advance_review(1./60.):break
		steps+=1
		if n%12==0 or actor.cycles>=2:sample_contacts(actor,feet.mesh,initial)
		if actor.cycles>=2:break
	print("SOURCE REVIEW WALK advanced ",steps," frames / cycles ",actor.cycles," body delta ",actor.global_position-initial)
	check(actor.cycles==2,"two real physical/contact-preview cycles")
	print("NATIVE WEIGHTED WORLD CONTACTS ",sampled_contacts," worst_slide ",worst_slide," worst_floor_gap ",worst_floor_gap," missed_ground ",missed_ground)
	check(sampled_contacts>=60 and missed_ground==0 and worst_slide<.025 and worst_floor_gap<.025,"actual weighted planted-paw contact samples retain world horizontal pose/native floor (<25mm)")
	var delta=actor.global_position-initial
	check(absf(delta.z-actor.authored_stride*2.)<.004 and absf(delta.x)<.002,"actual native body travel equals 2x source stride")
	check(absf(actor.skeleton.get_bone_pose_position(actor.root_bone).z-bone0.z)<.0001,"forward travel removed only from animated root, body applies it")
	var obstruction=StaticBody3D.new();obstruction.collision_layer=1;obstruction.collision_mask=0
	var c=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(.6,2.,.04);c.shape=shape;obstruction.add_child(c);site.add_child(obstruction)
	obstruction.global_position=actor.global_position+Vector3(0.,.8,ACTOR.RESERVE_RADIUS+.022)
	await physics_frame;await physics_frame
	# Advance only until actual obstacle stops the conservative volume,
	# then several more physics frames must retain both body and clip.
	var blocked=false
	for n in 120:
		await physics_frame
		if not actor.advance_review(1./60.):blocked=true;break
	check(blocked,"real external collider refuses movement, not a fabricated AI flag")
	var blocked_pos=actor.global_position;var blocked_phase=actor.cycle_at
	var stable=true
	for i in 10:
		await physics_frame
		if actor.advance_review(1./60.) or actor.global_position.distance_to(blocked_pos)>.00001 or absf(actor.cycle_at-blocked_phase)>.00001:stable=false
	check(stable,"blocked native body and source animation phase both hold")
	obstruction.queue_free();await process_frame;await physics_frame;await physics_frame
	var resumed=false
	for n in 60:
		await physics_frame
		if actor.advance_review(1./60.) and actor.global_position.distance_to(blocked_pos)>.002:resumed=true;break
	check(resumed,"genuine native source/contact body resumes after collider removal")
	check(root.get_node_or_null("Main")==null and site.get_node_or_null("NativeNiuhuBattleReview")==null and not root.get_node("Game").marty_disturbance.has_stabilized_niu(1),"standalone locomotion scope never mounts combat or awards capture")
	scene.queue_free();await process_frame;await physics_frame;await process_frame
	SITE.LAND.old=Callable();SITE.LAND._land=null;SITE.LOWER._it=null
	print("NIU WALK REVIEW SUMMARY ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
