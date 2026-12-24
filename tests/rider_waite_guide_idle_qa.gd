extends SceneTree
func _initialize()->void:
	call_deferred("run")
func find_kind(node:Node,kind:String)->Node:
	if node.is_class(kind):
		return node
	for child in node.get_children():
		var found:=find_kind(child,kind)
		if found!=null:return found
	return null
func fail(what:String)->void:
	print("GUIDE NATIVE RIG FAIL ",what);quit(2)
func sample(mesh:MeshInstance3D,skeleton:Skeleton3D,ap:AnimationPlayer,at:float,verts:PackedVector3Array,indices:PackedInt32Array,bones:PackedInt32Array,weights:PackedFloat32Array)->Array:
	ap.seek(at,true)
	skeleton.force_update_all_bone_transforms()
	var skin:Skin=mesh.skin
	var transforms:Array[Transform3D]=[]
	for i in skin.get_bind_count():
		var bone:int=skin.get_bind_bone(i)
		if bone<0:
			bone=skeleton.find_bone(skin.get_bind_name(i))
		if bone<0:
			print("MISSING BIND ",i," ",skin.get_bind_name(i))
			return []
		transforms.append(skeleton.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var influence:int=bones.size()/verts.size()
	var out:=PackedVector3Array();out.resize(verts.size())
	var max_delta:=0.0
	var sum_error:=0.0
	for i in verts.size():
		var q:=Vector3.ZERO
		var sum:=0.0
		for j in influence:
			var k:int=i*influence+j
			if weights[k]>0.000001:
				if bones[k]>=transforms.size():return []
				q+=transforms[bones[k]]*verts[i]*weights[k]
				sum+=weights[k]
		out[i]=q
		max_delta=maxf(max_delta,q.distance_to(verts[i]))
		sum_error=maxf(sum_error,absf(sum-1.0))
	var hi:=1.0
	var lo:=1.0
	var severe:=0
	for tri in range(0,indices.size(),3):
		for e in 3:
			var a:int=indices[tri+e];var b:int=indices[tri+(e+1)%3]
			var before:=verts[a].distance_to(verts[b])
			if before<=0.00001:continue
			var ratio:=out[a].distance_to(out[b])/before
			hi=maxf(hi,ratio);lo=minf(lo,ratio)
			if ratio>1.6 or ratio<.6:severe+=1
	return [max_delta,sum_error,hi,lo,severe]
func capture(name:String)->Image:
	for f in 4:await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("user://"+name+".png")
	return im
func delta(a:Image,b:Image)->Array:
	var p:=a.get_data();var q:=b.get_data()
	var total:=0;var changed:=0;var maxdiff:=0
	for i in range(0,p.size(),3):
		var d:=absi(int(p[i])-int(q[i]))+absi(int(p[i+1])-int(q[i+1]))+absi(int(p[i+2])-int(q[i+2]))
		total+=d;maxdiff=maxi(maxdiff,d)
		if d>6:changed+=1
	return [float(total)/float(p.size()),changed,maxdiff]
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var stem:String=args[0] if not args.is_empty() else "marty_mcfly_temporal_drifter"
	var path:="res://assets/models/folk/"+stem
	var static_scene=load(path+".gltf") as PackedScene
	var rig_scene=load(path+"_rigged.gltf") as PackedScene
	if static_scene==null or rig_scene==null:fail("asset load");return
	var w:=Node3D.new();root.add_child(w)
	var camera:=Camera3D.new();w.add_child(camera)
	camera.position=Vector3(.72,.65,1.9);camera.look_at(Vector3(0,.53,0),Vector3.UP);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=1.25;camera.current=true
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#33333c")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.65;w.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,35,0);sun.light_energy=1.0;w.add_child(sun)
	var static_model=static_scene.instantiate();w.add_child(static_model)
	var static_image:Image
	if DisplayServer.get_name()!="headless":static_image=await capture(stem+"_static")
	w.remove_child(static_model);static_model.queue_free();await process_frame
	var model=rig_scene.instantiate();w.add_child(model)
	var mi:=find_kind(model,"MeshInstance3D") as MeshInstance3D
	var sk:=find_kind(model,"Skeleton3D") as Skeleton3D
	var ap:=find_kind(model,"AnimationPlayer") as AnimationPlayer
	if mi==null or sk==null or ap==null or mi.skin==null or not ap.has_animation("idle"):
		fail("missing native skin/animation");return
	var must:Array=["upper_wing.L","upper_wing.R","lower_wing.L","lower_wing.R","upper_arm.L","upper_arm.R","forearm.L","forearm.R","hand.L","hand.R","head","thigh.L","thigh.R","shin.L","shin.R","foot.L","foot.R"]
	if stem.begins_with("professor"):
		must=["upper_arm.L","upper_arm.R","upper_forearm.L","upper_forearm.R","upper_hand.L","upper_hand.R","lower_arm.L","lower_arm.R","lower_forearm.L","lower_forearm.R","lower_hand.L","lower_hand.R","antenna.L","antenna.R","antenna_tip.L","antenna_tip.R","scanner.R","scroll.L","coat_tail.L","coat_tail.R","abdomen","wing.L","wing.R","head","thigh.L","thigh.R","shin.L","shin.R","foot.L","foot.R"]
	for n:String in must:
		if sk.find_bone(n)<0:fail("missing anatomical bone "+n);return
	var arrays:=mi.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	if idx.size()!=540000 or bones.size()!=weights.size() or bones.size()==0 or bones.size()%verts.size()!=0:fail("native weighted arrays");return
	print("NATIVE SKELETON ",stem," bones=",sk.get_bone_count()," influences=",bones.size()/verts.size()," clip seconds=",ap.get_animation("idle").length)
	ap.play("idle");ap.pause()
	var times:Array=[0., .5+1./24., 1.+1./24., 1.5+1./24., 2.+1./24., 2.5+1./24., 3.+1./24., 3.5+1./24., ap.get_animation("idle").length]
	for t:float in times:
		var r:=sample(mi,sk,ap,t,verts,idx,bones,weights)
		if r.is_empty() or r[1]>.001 or r[4]>0:fail("native pose "+str(t)+" "+str(r));return
		if (is_equal_approx(t,0.) or is_equal_approx(t,2.+1./24.) or is_equal_approx(t,ap.get_animation("idle").length)) and r[0]>.0002:fail("rest source alignment "+str(r));return
		if is_equal_approx(t,1.+1./24.) and r[0]<.001:fail("idle not actually changing skeleton");return
		print("NATIVE POSE ",t," max movement=",r[0]," weight error=",r[1]," stretch=",r[2]," compression=",r[3]," severe=",r[4])
	if DisplayServer.get_name()!="headless":
		ap.seek(0.0,true);sk.force_update_all_bone_transforms()
		var neutral:=await capture(stem+"_rig_neutral")
		var diff:=delta(static_image,neutral)
		print("NATIVE RENDER neutral source delta ",diff)
		if diff[0]>.15:fail("neutral render changed source appearance");return
		for t:float in [1.,3.]:
			ap.seek(t,true);sk.force_update_all_bone_transforms()
			var pose:=await capture(stem+"_rig_pose_"+str(int(t)))
			var moving:=delta(neutral,pose)
			print("NATIVE RENDER pose delta ",t," ",moving)
			if moving[1]<50:fail("bone animation invisible");return
	print("GUIDE NATIVE RIG PASS ",stem," actual source mesh with tested idle bone poses, no claim for walk/facial/finger/extreme deformation")
	w.queue_free();await process_frame;quit()
