extends SceneTree
## Real original stump-yard table and standard building pair. Native mesh and
## range geometry validation; headless doesn't certify renderer pixels.
class ScatterLand extends RefCounted:
	var seed_:=7
	var place:Dictionary={}
	var order:Dictionary={}
	var rivers:Array=[]
var checks:=0
var failed:=0
func _initialize():
	run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)
func hit_height(mesh:Mesh,at:Vector3)->float:
	var faces:=mesh.get_faces()
	var best:=-INF
	var from:=at+Vector3.UP*2.0
	for i in range(0,faces.size(),3):
		var hit:Variant=Geometry3D.ray_intersects_triangle(from,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
		if hit is Vector3:best=maxf(best,hit.y)
	return best
func run():
	var HOME=load("res://scripts/world/stump_home.gd")
	var FINE=load("res://scripts/visual/how_fine.gd")
	var MAKER=load("res://scripts/buildings/building_maker.gd")
	var y:Node3D=HOME.yard()
	root.add_child(y)
	var n:MeshInstance3D=y.get_node("Near")
	var f:MeshInstance3D=y.get_node("Far")
	var pot:Vector3=y.get_meta("sockets").pot
	var original_near:=n.mesh.get_aabb()
	var original_far:=f.mesh.get_aabb()
	var shared:=original_near.merge(original_far)
	check(n.custom_aabb.is_equal_approx(shared),"yard near uses union")
	check(f.custom_aabb.is_equal_approx(shared),"yard far uses union")
	check(n.visibility_range_end==f.visibility_range_begin,"same authored cutover")
	if y.has_node("Shade"):
		check(y.get_node("Shade").custom_aabb.is_equal_approx(shared),"shadow distance matches")
	var near_top:=hit_height(n.mesh,pot)
	var far_top:=hit_height(f.mesh,pot)
	check(absf(near_top-pot.y)<.08,"real near table under original honey socket")
	check(absf(far_top-pot.y)<.08,"real far table under original honey socket")
	var gaps:=0
	var fixed_gaps:=0
	var near_pot:=0
	var probes:=0
	for ix in range(-120,121):
		for iz in range(-120,121):
			var p:=Vector3(float(ix)*.5,2.5,float(iz)*.5)
			if p.distance_to(pot)>65.0:continue
			probes+=1
			if p.distance_to(original_near.get_center())>n.visibility_range_end and p.distance_to(original_far.get_center())<f.visibility_range_begin:
				gaps+=1
				if p.distance_to(pot)<12.:near_pot+=1
			if p.distance_to(n.custom_aabb.get_center())>n.visibility_range_end and p.distance_to(f.custom_aabb.get_center())<f.visibility_range_begin:fixed_gaps+=1
	check(gaps>0,"original different bounds reproduce coverage gap")
	check(fixed_gaps==0,"no near/far missing coverage within nearby camera probes")
	print("YARD LOD mobile=",FINE.lite," probes=",probes," original gaps=",gaps," close to table=",near_pot," fixed gaps=",fixed_gaps," actual table top near/far=",near_top,"/",far_top," pot=",pot.y)
	# Standard building (different plan) and physical support remain.
	var b:Node3D=MAKER.make({"style":"house","seed":123,"walk_in":true})
	root.add_child(b)
	var bn:MeshInstance3D=b.get_node("Near")
	var bf:MeshInstance3D=b.get_node("Far")
	check(bn.custom_aabb.is_equal_approx(bf.custom_aabb),"ordinary building pair")
	check(bn.custom_aabb.grow(.001).encloses(bn.mesh.get_aabb()) and bf.custom_aabb.grow(.001).encloses(bf.mesh.get_aabb()),"contains all original geometry")
	check(b.has_node("Body"),"original collision owner")
	await physics_frame
	await physics_frame
	var ray:=PhysicsRayQueryParameters3D.create(pot+Vector3.UP,pot-Vector3.UP*2.0)
	ray.exclude=[b.get_node("Body").get_rid()]
	var hit:=y.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and hit.collider==y.get_node("Body") and absf(hit.position.y-pot.y)<.1,"native table collision remains at socket")
	# Explicit MultiMesh bounds using known, rotated/scaled transforms and
	# two different mesh shapes, without renderer-generated bounds.
	var a:=BoxMesh.new();a.size=Vector3(2,1,1)
	var c:=BoxMesh.new();c.size=Vector3(1,3,2)
	var buf:=PackedFloat32Array([2,0,0,100,0,1,0,2,0,0,1,-40,1,1,1,1,0,0,0,0,0,0,-1,108,0,2,0,3,1,0,0,-34,1,1,1,1,0,0,0,0])
	var bounds:AABB=FINE.multimesh_lod_bounds([a,c],buf)
	var xf1:=Transform3D(Basis(Vector3(2,0,0),Vector3(0,1,0),Vector3(0,0,1)),Vector3(100,2,-40))
	var xf2:=Transform3D(Basis(Vector3(0,0,1),Vector3(0,2,0),Vector3(-1,0,0)),Vector3(108,3,-34))
	for tf in [xf1,xf2]:
		for mesh in [a,c]:
			check(bounds.grow(.001).encloses(tf*mesh.get_aabb()),"exact transformed LOD instance inside common box")
	var lods:Array=[]
	for mesh in [a,c]:
		var node:=MultiMeshInstance3D.new()
		node.multimesh=load("res://scripts/land/dress.gd").many(mesh,buf)
		root.add_child(node)
		lods.append(node)
	FINE.align_lod_bounds(lods,bounds)
	for node in lods:
		check(node.custom_aabb.is_equal_approx(bounds) and node.multimesh.custom_aabb.is_equal_approx(bounds),"explicit multimesh reference is common")
		node.queue_free()
	# Original terrain collision is still the near mesh; even a perfectly
	# flat terrain patch receives one finite shared reference.
	var ground:=Node3D.new()
	var ground_body:=StaticBody3D.new()
	ground.add_child(ground_body)
	var terrain_near:=PlaneMesh.new();terrain_near.size=Vector2(4,4)
	var terrain_far:=PlaneMesh.new();terrain_far.size=Vector2(3.8,3.6)
	load("res://scripts/land/skin.gd").show(ground,ground_body,[terrain_near,terrain_far],StandardMaterial3D.new(),8.0)
	var ground_lods:=ground.get_children().filter(func(node):return node is MeshInstance3D)
	check(ground_lods.size()==2 and ground_lods[0].custom_aabb.has_volume() and ground_lods[0].custom_aabb.is_equal_approx(ground_lods[1].custom_aabb),"flat terrain uses same finite reference")
	check(ground_body.get_child_count()==1 and ground_body.get_child(0).shape.get_faces()==terrain_near.get_faces(),"terrain physical faces unchanged")
	ground.free()
	# Exercise the real original pine source and streaming proxy handoff.
	var dress=load("res://scripts/land/dress.gd")
	dress._start()
	var land:=ScatterLand.new()
	var pine:Dictionary=dress.kinds["pine"].duplicate()
	pine.name="pine"
	var full:=Node3D.new()
	var proxy:=Node3D.new()
	var detached=load("res://scripts/land/things.gd").new()
	# Detached Things avoids incidental world life activation but runs real
	# native collision shape registration with exactly the authored buffer.
	var where:Array=[[xf1,.5],[xf2,.5]]
	var row:Array=[0,buf,where]
	var paint:Material=dress.material(land,pine)
	dress.put_batch(land,full,detached,pine,row,paint)
	var original_meshes:Array=[dress.meshes(land,pine)[0],dress.meshes(land,pine,true)[0],dress.meshes(land,pine,true,"speck")[0]]
	var pine_bounds:AABB=FINE.multimesh_lod_bounds(original_meshes,buf)
	dress.put_far_proxy(land,proxy,pine,row,paint,pine_bounds)
	check(detached.list.size()==2 and PhysicsServer3D.body_get_shape_count(detached.get_rid())==2,"exact original pine collision registration")
	for node in full.get_children()+proxy.get_children():
		if node is MultiMeshInstance3D:
			check(node.custom_aabb.is_equal_approx(pine_bounds) and node.multimesh.custom_aabb.is_equal_approx(pine_bounds),"real pine near/plain/speck/proxy share a reference")
			check(node.multimesh.buffer==buf,"real pine preserves source transforms/colors")
	full.free();proxy.free();detached.free()
	# Sky harbour near/far exports are deliberately shuffled, so actual
	# matching must find the same spatial patches rather than list indices.
	var sky=load("res://scripts/world/sky_harbour.gd")
	for name in ["a","b"]:
		var near_nodes:Array=[];var far_nodes:Array=[]
		for low in [false,true]:
			for block in load("res://assets/models/sky_harbour/"+name+("_light" if low else "")+".res").get_meta("blocks"):
				var node:=MeshInstance3D.new();node.mesh=block[0];root.add_child(node)
				(far_nodes if low else near_nodes).append(node)
		sky._align_rock_lods(near_nodes,far_nodes)
		for node in near_nodes:
			check(node.custom_aabb.has_volume() and node.custom_aabb.grow(.001).encloses(node.mesh.get_aabb()) and far_nodes.any(func(other):return other.custom_aabb.is_equal_approx(node.custom_aabb)),"sky near spatial pair has common bounds")
		for node in far_nodes:
			check(node.custom_aabb.has_volume() and node.custom_aabb.grow(.001).encloses(node.mesh.get_aabb()) and near_nodes.any(func(other):return other.custom_aabb.is_equal_approx(node.custom_aabb)),"sky far spatial pair has common bounds")
		for node in near_nodes+far_nodes:node.queue_free()
	y.queue_free();b.queue_free()
	await process_frame
	print("SHARED LOD BOUNDS ",checks-failed,"/",checks)
	quit(1 if failed else 0)
