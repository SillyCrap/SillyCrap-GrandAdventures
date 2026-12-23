extends SceneTree
## Actual Pet, native imported Stiffles fore-knee source: ±25° along all world
## axes converted to rest-local rotation, all mesh vertices/same-shell mates.
## A separate two-Pet floor-only gate tests charge and animation roles without world.
var passed:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	if ok:passed+=1;print("PASS ",what)
	else:failures+=1;push_error(what)
func ticks(n:int)->void:
	for i in n:await physics_frame
func run()->void:
	var goat=load("res://scripts/pet.gd").new()
	goat.setup(Characters.named("Stiffles"),"p1_")
	goat.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(goat)
	var sk:=goat.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	check(sk.get_bone_count()==31,"Original 31 imported source controls")
	var bodies:Array=[]
	for part in goat.model.find_children("*","MeshInstance3D",true,false):
		if part.skin==null or str(part.name).begins_with("Glove") or part.get_node_or_null(part.skeleton)!=sk:continue
		for i in part.mesh.get_surface_count():
			var a:Array=part.mesh.surface_get_arrays(i)
			if a[Mesh.ARRAY_BONES]!=null and a[Mesh.ARRAY_INDEX]!=null:bodies.append(prep(sk,part.skin,a))
	check(not bodies.is_empty(),"Real source weighted mesh present")
	for side in ["FL_lower","FR_lower"]:
		var id:=sk.find_bone(side)
		for axis:Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			for angle:float in [-25.,25.]:
				sk.reset_bone_poses()
				var base:=sk.get_bone_global_rest(id).basis.orthonormalized()
				sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(base.inverse()*axis,deg_to_rad(angle)))
				sk.force_update_all_bone_transforms()
				var worst:=1.;var stretched:=0;var split:=0
				for body:Dictionary in bodies:
					var defo:=skin(sk,body)
					for e:Vector2i in body.edges:
						var before:float=body.v[e.x].distance_to(body.v[e.y])
						if before<.008:continue
						var ratio:=defo[e.x].distance_to(defo[e.y])/before
						worst=maxf(worst,ratio)
						if ratio>1.6:stretched+=1
					for pair:Vector2i in body.splits:
						if defo[pair.x].distance_to(defo[pair.y])>.004:split+=1
				check(stretched==0 and split==0 and worst<=1.6,"%s axis %s %+.0f max %.4f high %d splits %d" % [side,axis,angle,worst,stretched,split])
	sk.reset_bone_poses();goat.free()
	await process_frame
	var floor:=StaticBody3D.new();var cs:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(100,1,100);cs.shape=box;floor.add_child(cs);root.add_child(floor)
	var a=load("res://scripts/pet.gd").new();a.setup(Characters.named("Stiffles"),"p1_");root.add_child(a);a.global_position=Vector3(-5,1.2,-4)
	var b=load("res://scripts/pet.gd").new();b.setup(Characters.named("Stiffles"),"p2_");root.add_child(b);b.global_position=Vector3(-5,1.2,4)
	a.controlled=true;b.controlled=true;a.forced={"move":Vector3.ZERO};b.forced={"move":Vector3.ZERO}
	await ticks(50)
	check(a.is_on_floor() and b.is_on_floor(),"Two actual Pet seats stand on the local real floor")
	check(a.anim.has_animation("walk") and a.anim.has_animation("run") and a.anim.has_animation("headbutt"),"Original contact walk/run/headbutt clips available")
	a.forced={"move":Vector3.RIGHT*.30};await ticks(28)
	check(a.cur_anim=="walk" and b.cur_anim!="walk","Independent actual walk clip selection")
	a.forced={"move":Vector3.RIGHT,"sprint":true};await ticks(35)
	check(a.cur_anim=="run" and b.cur_anim!="run","Independent actual run clip selection")
	a.forced={"move":Vector3.ZERO};await ticks(15)
	a.forced={"move":Vector3.ZERO,"action":true,"action_held":true};await ticks(2)
	a.forced={"move":Vector3.ZERO,"action_held":true};await ticks(20)
	check(a.winding and not b.winding and b.charging<=0.,"Real charge wind-up remains per-seat")
	a.forced={"move":Vector3.ZERO};await ticks(5)
	check(a.charging>.05 and b.charging<=0.,"Original charge releases independently")
	await ticks(90)
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true};await ticks(12)
	check(not a.is_on_floor() and b.is_on_floor() and a.cur_anim=="air","Original airborne animation remains independent")
	check(a.model.find_child("HeroEarMotion",true,false)!=null and b.model.find_child("HeroEarMotion",true,false)!=null,"Existing ear role modifiers mounted")
	print("STIFFLES FORELEG QA ",passed," passed / ",failures," failed")
	a.queue_free();b.queue_free();floor.queue_free();await process_frame;quit(1 if failures else 0)

func prep(sk: Skeleton3D, binding: Skin, a: Array) -> Dictionary:
	var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var bones:=PackedInt32Array()
	var rest: Array[Transform3D]=[]
	for bind in binding.get_bind_count():
		var b:=sk.find_bone(binding.get_bind_name(bind))
		bones.append(b if b>=0 else binding.get_bind_bone(bind))
		rest.append(binding.get_bind_pose(bind))
	var edges: Dictionary={}
	for t in range(0,idx.size()-2,3):
		for i in 3:
			var x:=idx[t+i]
			var y:=idx[t+(i+1)%3]
			edges[Vector2i(mini(x,y),maxi(x,y))]=true
	var clusters: Dictionary={}
	for i in v.size():
		var at:=Vector3i(roundi(v[i].x*100000.),roundi(v[i].y*100000.),roundi(v[i].z*100000.))
		if not clusters.has(at):clusters[at]=PackedInt32Array()
		clusters[at].append(i)
	var splits: Array[Vector2i]=[]
	for group: PackedInt32Array in clusters.values():
		if group.size()<2 or group.size()>12:continue
		for i in group.size()-1:
			for j in range(i+1,group.size()):
				if n[group[i]].dot(n[group[j]])>.89:
					splits.append(Vector2i(group[i],group[j]))
	return {"v":v,"j":a[Mesh.ARRAY_BONES],"w":a[Mesh.ARRAY_WEIGHTS],"rest":rest,"bones":bones,"edges":edges.keys(),"splits":splits}

func skin(sk: Skeleton3D, r: Dictionary) -> PackedVector3Array:
	var v: PackedVector3Array=r.v
	var j: PackedInt32Array=r.j
	var w: PackedFloat32Array=r.w
	var matrices: Array[Transform3D]=[]
	for i in r.bones.size():
		var index: int=r.bones[i]
		matrices.append(sk.get_bone_global_pose(index)*r.rest[i] if index>=0 and index<sk.get_bone_count() else Transform3D.IDENTITY)
	@warning_ignore("integer_division")
	var width:=j.size()/v.size()
	var out:=PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		var on:=Vector3.ZERO
		var total:=0.0
		for offset in width:
			var p:=i*width+offset
			var influence:=w[p]
			if influence>.0001 and j[p]<matrices.size():
				on+=(matrices[j[p]]*v[i])*influence
				total+=influence
		out[i]=on/total if total>.0 else v[i]
	return out
