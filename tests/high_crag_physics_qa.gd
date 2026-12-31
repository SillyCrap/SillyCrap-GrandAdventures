extends SceneTree
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
func _run()->void:
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true
	var source=load("res://assets/land/high_mountain.res");source.ours()
	var land=source.land();var dress=load("res://scripts/land/dress.gd");var holder:=Node3D.new();var things=dress.make_things(land,holder)
	var reference:=StaticBody3D.new();var shapes:Dictionary={};var avoid:=0;var count:=0
	# Exclude shared source mesh generation from both timing samples.
	for k in dress.chosen(land):
		if k.name in ["crag","spire"] and source.strewn.has(k.name):dress.meshes(land,k,k.get("rock",false) and k.has("plain"))
	var t:=Time.get_ticks_usec()
	for k in dress.chosen(land):
		if not k.name in ["crag","spire"] or not source.strewn.has(k.name):continue
		for q in source.strewn[k.name]:
			var mesh:Mesh=dress.meshes(land,k,k.get("rock",false) and k.has("plain"))[q[0]]
			if not shapes.has(mesh):
				shapes[mesh]=mesh.create_convex_shape(true,false)
				avoid+=shapes[mesh].points.size()
			if not shapes.has([mesh]):shapes[[mesh]]=mesh.create_trimesh_shape()
			var preshape:Shape3D=shapes[[mesh]]
			for item in q[2]:
				PhysicsServer3D.body_add_shape(reference.get_rid(),preshape.get_rid(),item[0]);count+=1
	var old_us:=Time.get_ticks_usec()-t;t=Time.get_ticks_usec()
	for k in dress.chosen(land):
		if not k.name in ["crag","spire"] or not source.strewn.has(k.name):continue
		for q in source.strewn[k.name]:
			var mesh:Mesh=dress.meshes(land,k,k.get("rock",false) and k.has("plain"))[q[0]]
			for item in q[2]:things.add(k,null,null,0,item[0],item[1],mesh)
	var new_us:=Time.get_ticks_usec()-t
	check(count>0 and things.list.size()==count and things._next_shape_index==count,"original complete high crag/spire records")
	check(PhysicsServer3D.body_get_shape_count(reference.get_rid())==count and PhysicsServer3D.body_get_shape_count(things.get_rid())==count,"exact original body counts")
	check(things._shapes.size()*2==shapes.size() and avoid>0,"only actual concave shapes retained")
	var exact:=true
	for i in count:
		var a:=PhysicsServer3D.body_get_shape(reference.get_rid(),i);var b:=PhysicsServer3D.body_get_shape(things.get_rid(),i)
		if PhysicsServer3D.shape_get_type(a)!=PhysicsServer3D.shape_get_type(b) or PhysicsServer3D.shape_get_data(a)!=PhysicsServer3D.shape_get_data(b) or PhysicsServer3D.body_get_shape_transform(reference.get_rid(),i)!=PhysicsServer3D.body_get_shape_transform(things.get_rid(),i) or things._by_shape[i]!=i:exact=false
	check(exact,"native exact shape type/data/transform/insertion")
	print("HIGH CRAG PHYSICS ",checks-fails,"/",checks," instances=",count," avoided_unused_convex_points=",avoid," old_us=",old_us," new_us=",new_us)
	holder.free();reference.free();quit(fails)
