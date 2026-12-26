extends SceneTree
## Actual native scenery helper, exact source identity/placement and conservative
## bounds. Dummy renderer cannot read MultiMesh transforms; full driver checks
## them when this test is run with a real display/renderer.
const CHUNKS=preload("res://scripts/pine_render_chunks.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:
	call_deferred("run")
func union(xfs:Array,mesh:Mesh)->AABB:
	var box:AABB=xfs[0]*mesh.get_aabb()
	for xf:Transform3D in xfs:
		box=box.merge(xf*mesh.get_aabb())
	return box.grow(CHUNKS.BOUNDS_PAD)
func intersects(box:AABB,planes:Array)->bool:
	for plane:Plane in planes:
		var corner:=box.position
		for axis in 3:
			if plane.normal[axis]<0.0:corner[axis]+=box.size[axis]
		if plane.distance_to(corner)>0.0:return false
	return true
func potential(cells:Array,views:Array)->int:
	var count:=0
	for row in cells:
		for planes in views:
			if intersects(row[0],planes):
				count+=row[1];break
	return count
func run()->void:
	var p:=Node3D.new();root.add_child(p)
	var mesh:=BoxMesh.new();mesh.size=Vector3(4.0,10.0,4.0)
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true
	var xfs:Array=[]
	var rng:=RandomNumberGenerator.new();rng.seed=33
	# Dense synthetic mountain vegetation on separated shelf elevations.
	for y in 4:
		for z in 6:
			for x in 4:
				for i in 12:
					var at:=Vector3((x-2)*48.0+12+rng.randf_range(-5,5),y*96.0+18+rng.randf_range(-3,3),-z*48.0-18+rng.randf_range(-5,5))
					xfs.append(Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*rng.randf_range(.7,1.2)),at))
	var cells:=CHUNKS.partition(xfs)
	var g:=CHUNKS.add_to(p,mesh,xfs,"Foliage",48,48,mat)
	check(cells.size()==96,"24 horizontal cells, four vertical layers")
	check(g.get_child_count()==cells.size(),"one native MultiMesh per cell")
	check(CHUNKS.instance_count(g)==xfs.size(),"all instance counts exactly preserved")
	var seen:Dictionary={}
	var three_d:Array=[]
	var flat:Dictionary={}
	for key:Vector3i in cells:
		var list:Array=cells[key]
		var node:MultiMeshInstance3D=g.get_node("Grove_%d_%d_%d"%[key.x,key.y,key.z])
		check(node.multimesh.mesh==mesh and node.material_override==mat,"original mesh and material")
		check(node.multimesh.instance_count==list.size(),"cell counts")
		check(node.custom_aabb.is_equal_approx(union(list,mesh)),"exact conservative world bounds")
		for i in list.size():
			var xf:Transform3D=list[i]
			check(CHUNKS.cell_key(xf.origin)==key and not seen.has(xf),"exact unique transform, correct layer")
			seen[xf]=true
			check(node.custom_aabb.encloses(xf*mesh.get_aabb()),"entire rotated/scaled tree inside bounds")
			if DisplayServer.get_name()!="headless":check(node.multimesh.get_instance_transform(i).is_equal_approx(xf),"real render buffer transform")
			var k:=Vector2i(key.x,key.z)
			if not flat.has(k):flat[k]=[]
			flat[k].append(xf)
		three_d.append([node.custom_aabb,list.size()])
	check(seen.size()==xfs.size() and xfs.all(func(x):return seen.has(x)),"no missing transforms")
	check(CHUNKS.cell_key(Vector3(-0.1,-48.1,-48.0))==Vector3i(-1,-2,-1),"negative coordinate floor")
	check(CHUNKS.instance_count(CHUNKS.add_to(p,mesh,[],"Empty"))==0,"empty safe")
	var old:Array=[]
	for list:Array in flat.values():old.append([union(list,mesh),list.size()])
	var broad:Array=[[union(xfs,mesh),xfs.size()]]
	var cams:Array=[]
	for i in 5:
		var cam:=Camera3D.new();cam.fov=40;cam.far=500
		root.add_child(cam);cam.position=Vector3(-24.0+12*(i%3),18+96*(i%4),50)
		cams.append(cam)
	await process_frame
	var views:Array=[]
	for cam:Camera3D in cams:views.append(cam.get_frustum())
	for i in views.size():
		var view:Array=[views[i]]
		var n1:=potential(broad,view);var n2:=potential(old,view);var n3:=potential(three_d,view)
		check(n3>0 and n3<n2 and n2<=n1,"native Camera3D frustum reduces conservative submitted instances")
		print("view ",i+1,": broad=",n1," horizontal=",n2," xyz=",n3)
	check(potential(three_d,views)<=potential(old,views),"five-view union no added potential instances")
	print("five-view union: broad=",potential(broad,views)," horizontal=",potential(old,views)," xyz=",potential(three_d,views))
	print("FOLIAGE 3D QA ",checks-failures,"/",checks," driver=",DisplayServer.get_name()," (frustum estimate, not GPU timings)")
	p.queue_free()
	for cam in cams:cam.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
