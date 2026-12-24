extends SceneTree
func _initialize()->void:
	call_deferred("run")
func find_kind(node:Node,kind:String)->Node:
	if node.is_class(kind):return node
	for child in node.get_children():
		var n:=find_kind(child,kind)
		if n!=null:return n
	return null
func fail(s:String)->void:
	print("GUIDE FACE QA FAIL ",s);quit(2)
func skin_pose(mi:MeshInstance3D,sk:Skeleton3D,ap:AnimationPlayer,t:float,v:PackedVector3Array,b:PackedInt32Array,w:PackedFloat32Array)->PackedVector3Array:
	ap.seek(t,true);sk.force_update_all_bone_transforms()
	var skin:=mi.skin
	var tf:Array[Transform3D]=[]
	for i in skin.get_bind_count():
		var bone:int=skin.get_bind_bone(i)
		if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
		if bone<0:return PackedVector3Array()
		tf.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var influences:int=b.size()/v.size()
	var out:=PackedVector3Array();out.resize(v.size())
	for i in v.size():
		var p:=Vector3.ZERO
		for j in influences:
			var k:=i*influences+j
			if w[k]>0.000001:
				p+=tf[b[k]]*v[i]*w[k]
		out[i]=p
	return out
func edge_gate(v:PackedVector3Array,q:PackedVector3Array,idx:PackedInt32Array)->Array:
	var lo:=1.
	var hi:=1.
	var severe:=0
	for i in range(0,idx.size(),3):
		for j in 3:
			var a:=idx[i+j];var b:=idx[i+(j+1)%3]
			var l:=v[a].distance_to(v[b])
			if l<=.00001:continue
			var r:=q[a].distance_to(q[b])/l
			lo=minf(lo,r);hi=maxf(hi,r)
			if r<.6 or r>1.6:severe+=1
	return [lo,hi,severe]
func delta(a:Image,b:Image)->Array:
	var p:=a.get_data();var q:=b.get_data();var s:=0;var pixels:=0
	for i in range(0,p.size(),3):
		var d:=absi(int(p[i])-int(q[i]))+absi(int(p[i+1])-int(q[i+1]))+absi(int(p[i+2])-int(q[i+2]))
		s+=d
		if d>6:pixels+=1
	return [float(s)/p.size(),pixels]
func capture(name:String)->Image:
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);im.save_png("user://"+name+".png");return im
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var stem:String=args[0] if not args.is_empty() else "marty_mcfly_temporal_drifter"
	var prof:=stem.begins_with("professor")
	var path:="res://assets/models/folk/"+stem
	var static_scene:=load(path+".gltf") as PackedScene
	var variant:=load(path+"_face_fidget.gltf") as PackedScene
	if static_scene==null or variant==null:fail("asset unavailable");return
	var world:=Node3D.new();root.add_child(world)
	var camera:=Camera3D.new();world.add_child(camera);camera.position=Vector3(.72,.65,1.9);camera.look_at(Vector3(0,.53,0),Vector3.UP);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=1.25;camera.current=true
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#33333c");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.65;world.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,35,0);sun.light_energy=1.;world.add_child(sun)
	var static_model:=static_scene.instantiate();world.add_child(static_model)
	var static_image:Image
	if DisplayServer.get_name()!="headless":static_image=await capture(stem+"_face_static")
	world.remove_child(static_model);static_model.queue_free();await process_frame
	var model:=variant.instantiate();world.add_child(model)
	var mi:=find_kind(model,"MeshInstance3D") as MeshInstance3D;var sk:=find_kind(model,"Skeleton3D") as Skeleton3D;var ap:=find_kind(model,"AnimationPlayer") as AnimationPlayer
	if mi==null or sk==null or ap==null or mi.skin==null:fail("native skin unavailable");return
	var expected:Array=["jaw"] if prof else ["mandible.L","mandible.R","mandible_tip.L","mandible_tip.R"]
	for nm:String in expected:
		if sk.find_bone(nm)<0:fail("mouth control "+nm);return
	for clip:String in ["idle","fidget","mouth_gesture"]:
		if not ap.has_animation(clip):fail("missing actual authored "+clip);return
	var a:=mi.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];var b:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	if idx.size()!=540000 or b.size()!=w.size() or b.size()!=v.size()*8:fail("source weighted arrays");return
	var eye:=PackedInt32Array();var mouth:=PackedInt32Array()
	for i in v.size():
		var p:=v[i]
		if p.y>(.78 if prof else .825) and absf(p.x)>(.065 if prof else .05) and p.z>(.115 if prof else .07):eye.append(i)
		if p.y>(.668 if prof else .737) and p.y<(.737 if prof else .823) and absf(p.x)<(.074 if prof else .078) and p.z>(.115 if prof else .084):mouth.append(i)
	if eye.size()<100 or mouth.size()<100:fail("protected/source mouth region absent");return
	print("FACE NATIVE ",stem," bones=",sk.get_bone_count()," protected eye vertices=",eye.size()," mouth vertices=",mouth.size())
	for clip:String in ["idle","mouth_gesture","fidget"]:
		ap.play(clip);ap.pause()
		var duration:=ap.get_animation(clip).length
		var neutral:=skin_pose(mi,sk,ap,0.,v,b,w)
		if neutral.size()!=v.size():fail("native bind mapping");return
		var rest_delta:=0.
		for i in v.size():rest_delta=maxf(rest_delta,neutral[i].distance_to(v[i]))
		if rest_delta>.0002:fail("native neutral source changed "+str(rest_delta));return
		var peak_eye:=0.
		var peak_mouth:=0.
		var maxmove:=0.
		var worst_hi:=1.
		var worst_lo:=1.
		for step in 13:
			var t:=duration*step/12.
			var q:=skin_pose(mi,sk,ap,t,v,b,w)
			if q.size()!=v.size():fail("pose empty");return
			var r:=edge_gate(v,q,idx)
			if r[2]>0:fail(clip+" severe skin edge "+str([t,r]));return
			worst_lo=minf(worst_lo,r[0]);worst_hi=maxf(worst_hi,r[1])
			for i in mouth:peak_mouth=maxf(peak_mouth,q[i].distance_to(neutral[i]))
			for i in eye:peak_eye=maxf(peak_eye,q[i].distance_to(neutral[i]))
			for i in v.size():maxmove=maxf(maxmove,q[i].distance_to(neutral[i]))
		if maxmove<.0005:fail(clip+" no actual animation");return
		if clip=="mouth_gesture" and (peak_eye>.00008 or peak_mouth<.0005):fail("isolated mouth/eyes "+str([peak_eye,peak_mouth]));return
		print("FACE NATIVE CLIP ",clip," samples=13 edge range=",worst_lo,"..",worst_hi," source rest max=",rest_delta," max actual motion=",maxmove," mouth=",peak_mouth," protected eye=",peak_eye)
	if DisplayServer.get_name()!="headless":
		ap.play("idle");ap.pause();ap.seek(0.,true);sk.force_update_all_bone_transforms()
		var neutral_body:=await capture(stem+"_face_neutral_body")
		var source_diff:=delta(static_image,neutral_body);print("FACE NATIVE SOURCE DELTA ",source_diff)
		if source_diff[0]>.15:fail("neutral silhouette changed");return
		ap.play("fidget");ap.pause();ap.seek(.5,true);sk.force_update_all_bone_transforms()
		var fidget:=await capture(stem+"_face_fidget_pose")
		var fidget_diff:=delta(neutral_body,fidget);print("FACE NATIVE FIDGET PIXELS ",fidget_diff)
		if fidget_diff[1]<50:fail("fidget invisible");return
		camera.position=Vector3(.08,.82 if prof else .85,1.7)
		camera.look_at(Vector3(0,.80 if prof else .85,.05),Vector3.UP);camera.size=.42 if prof else .33
		ap.play("mouth_gesture");ap.pause();ap.seek(0.,true);sk.force_update_all_bone_transforms()
		var close_neutral:=await capture(stem+"_mouth_neutral_close")
		ap.seek(5./24.,true);sk.force_update_all_bone_transforms()
		var close_pose:=await capture(stem+"_mouth_pose_close")
		var face_delta:=delta(close_neutral,close_pose);print("FACE NATIVE MOUTH PIXELS ",face_delta)
		if face_delta[1]<30:fail("source mouth movement invisible");return
	print("GUIDE NATIVE FACE FIDGET PASS ",stem)
	world.queue_free();await process_frame;quit()
