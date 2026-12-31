extends SceneTree
## Authentic original cloud turtle and High Lake photos under the real
## existing gameplay viewport manager, with no modified source shader.
const RES=preload("res://scripts/photo_vista_residency.gd")
const TURTLE=preload("res://scripts/props/cloud_turtle.gd")
const LAKE=preload("res://scripts/high_lake_photo_backdrop.gd")
const VIEW:=Vector3(204.,119.,-624.)
const LAKE_VIEW:=Vector3(-45.,166.,-813.)
const OUT:=Vector3(-320.,-28.,75.)
const FULL:=[TURTLE.ATLAS,LAKE.NEAR,LAKE.FAR]
var checks:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func view(at:Vector3)->SubViewport:
	var vp:=SubViewport.new();root.add_child(vp)
	var cam:=Camera3D.new();vp.add_child(cam);cam.global_position=at;cam.make_current()
	return vp
func tex(node:MeshInstance3D,channel:StringName)->Texture2D:
	return node.material_override.get_shader_parameter(channel)
func wait_for(condition:Callable,mgr)->bool:
	for i in 240:
		mgr.poll(0.)
		if condition.call():return true
		await create_timer(.01).timeout
	return false
func rig(stream:bool):
	var level:=Node3D.new()
	var actor:=TURTLE.new().build(Vector3(355.45,55.6,-480.13),Vector3(.690,0.,-.724),VIEW,53.5,.47,stream)
	level.add_child(actor)
	var near:=LAKE.install(level,stream)
	var far:=level.get_node("HighLakeDistantSnowrange") as MeshInstance3D
	var mgr=RES.for_level(level,true,true) if stream else null
	root.add_child(level)
	actor.set_process(false)
	if mgr!=null:mgr.set_process(false)
	return [level,actor,actor.get_node("WeatheredTurtleSprite"),near,far,mgr]

func _run():
	var mobile:bool="--mobile-profile" in OS.get_cmdline_user_args()
	load("res://scripts/visual/how_fine.gd").lite=mobile;load("res://scripts/mats.gd").set_handheld_materials(mobile)
	var eager:bool="--eager-baseline" in OS.get_cmdline_user_args()
	var memory_before:float=Performance.get_monitor(Performance.MEMORY_STATIC)
	var fixture=rig(not eager)
	var level:Node3D=fixture[0];var actor:Node3D=fixture[1];var turtle:MeshInstance3D=fixture[2]
	var near:MeshInstance3D=fixture[3];var far:MeshInstance3D=fixture[4];var mgr=fixture[5]
	await process_frame
	var memory_after:float=Performance.get_monitor(Performance.MEMORY_STATIC)
	print("VISTA STATIC ",{"mobile":mobile,"eager":eager,"before":memory_before,"after":memory_after,"delta":memory_after-memory_before,"sizes":[tex(turtle,&"frame_atlas").get_size(),tex(near,&"winter_massif").get_size(),tex(far,&"winter_massif").get_size()]})
	if eager:
		check(tex(turtle,&"frame_atlas").get_size()==Vector2(4096,2048) and tex(near,&"winter_massif").get_size()==Vector2(1536,1024) and tex(far,&"winter_massif").get_size()==Vector2(4096,942),"original eager full texture baseline")
		level.free();quit(int(bad>0));return
	check(mgr._zones.size()==3 and mgr._jobs.is_empty() and FULL.all(func(p):return not ResourceLoader.has_cached(p)),"actual cold viewport owner registers no high texture reads")
	check(tex(turtle,&"frame_atlas").get_size()==Vector2(2048,1024) and tex(near,&"winter_massif").get_size()==Vector2(768,512) and tex(far,&"winter_massif").get_size()==Vector2(2048,471),"exact derived fallback inputs")
	check(actor.scene_triangles==2 and turtle.mesh is QuadMesh and actor.find_children("*","CollisionObject3D",true,false).is_empty() and near.mesh is QuadMesh and far.mesh is QuadMesh,"original geometry and no collision changes")
	var initial_turtle:=tex(turtle,&"frame_atlas")
	var seats:Array[SubViewport]=[]
	for i in 5:
		var vp:=view(OUT);seats.append(vp);mgr.watch(vp)
	mgr.poll(0.)
	check(mgr._jobs.is_empty() and turtle.visible and near.visible and far.visible,"five distant viewports no high decode; actual fallback remains")
	# Camera approaching but still outside the shader's original visible gate.
	seats[0].get_camera_3d().global_position=VIEW+Vector3(70.,0,0)
	seats[1].get_camera_3d().global_position=Vector3(-195.,166.,-813.)
	seats[3].get_camera_3d().global_position=LAKE_VIEW
	check(tex(near,&"winter_massif")!=null and tex(far,&"winter_massif")!=null and not mgr.is_resident(near),"instant visible-area teleport still has exact derived art before the first resource poll")
	seats[3].get_camera_3d().global_position=OUT
	var begin:=Time.get_ticks_msec()
	mgr.poll(0.)
	check(tex(turtle,&"frame_atlas")!=null and tex(near,&"winter_massif")!=null,"instant travel is never a missing sampler")
	var arrived:=await wait_for(func():return mgr.is_resident(turtle) and mgr.is_resident(near) and mgr.is_resident(far),mgr)
	check(arrived and tex(turtle,&"frame_atlas").get_size()==Vector2(4096,2048) and tex(near,&"winter_massif").get_size()==Vector2(1536,1024) and tex(far,&"winter_massif").get_size()==Vector2(4096,942),"authentic full original inputs acquired before visibility corridor")
	if not arrived:quit(1);return
	print("VISTA FULL PREFETCH BEFORE VISIBLE GATE ms ",Time.get_ticks_msec()-begin)
	seats[0].get_camera_3d().global_position=VIEW+Vector3(29.,0,0)
	seats[1].get_camera_3d().global_position=Vector3(-142.,166.,-813.)
	mgr.poll(0.)
	check(mgr.is_resident(turtle) and mgr.is_resident(near) and mgr.is_resident(far),"source quality in original first-visible camera gate after approach prefetch")
	var weak_turtle:WeakRef=weakref(tex(turtle,&"frame_atlas"));var weak_near:WeakRef=weakref(tex(near,&"winter_massif"));var weak_far:WeakRef=weakref(tex(far,&"winter_massif"))
	# Fifth local player retains the existing high resource after first departs.
	seats[4].get_camera_3d().global_position=VIEW
	seats[0].get_camera_3d().global_position=OUT
	mgr.poll(2.)
	check(mgr.is_resident(turtle) and mgr.is_resident(near),"independent fifth and second camera hold both distant regions")
	seats[4].get_camera_3d().global_position=OUT
	mgr.poll(.8)
	check(mgr.is_resident(turtle),"departure grace prevents oscillation")
	mgr.poll(1.0);await process_frame
	check(not mgr.is_resident(turtle) and tex(turtle,&"frame_atlas")==initial_turtle and weak_turtle.get_ref()==null and mgr.is_resident(near),"last cloud observer releases original high texture and restores fallback")
	# Actual viewport changes current camera (cutscene or ride).
	var cut:=Camera3D.new();seats[1].add_child(cut);cut.global_position=OUT;cut.make_current()
	mgr.poll(2.);await process_frame
	check(not mgr.is_resident(near) and weak_near.get_ref()==null and weak_far.get_ref()==null and mgr._jobs.is_empty(),"actual active camera change releases both lake originals")
	# Native read abandoned during a level teardown; no blocking get or stale
	# material. New real owner may adopt same request.
	seats[0].get_camera_3d().global_position=VIEW
	mgr.poll(0.)
	check(mgr._jobs.has(TURTLE.ATLAS),"native threaded request initiated")
	level.free();await process_frame
	var second=rig(true)
	var next_manager=second[5];var next_turtle:MeshInstance3D=second[2]
	next_manager.watch(seats[0])
	arrived=await wait_for(func():return next_manager.is_resident(next_turtle),next_manager)
	check(arrived and tex(next_turtle,&"frame_atlas").get_size()==Vector2(4096,2048),"new real world owner recovers abandoned native read")
	if not arrived:quit(1);return
	var weak_last:WeakRef=weakref(tex(next_turtle,&"frame_atlas"))
	seats[0].queue_free();await process_frame
	next_manager.poll(2.);await process_frame
	check(weak_last.get_ref()==null and not next_manager.is_resident(next_turtle) and RES._request_owners.is_empty(),"destroyed viewport and retired request release full texture")
	# Genuine native threaded failure in a disposable QA-user .tres; no
	# authored game texture is changed, and the low image must remain.
	var extra:=MeshInstance3D.new();extra.mesh=QuadMesh.new()
	var mat:=ShaderMaterial.new();mat.shader=TURTLE.IMPOSTOR
	extra.material_override=mat;second[0].add_child(extra)
	var low:=tex(next_turtle,&"frame_atlas")
	mat.set_shader_parameter("frame_atlas",low)
	var box:=AABB(VIEW-Vector3.ONE*20.,Vector3.ONE*40.)
	check(not next_manager.register_sampler(extra,mat,&"frame_atlas","res://invalid-vista-file.webp",low,box,box) and tex(extra,&"frame_atlas")==low,"unavailable full input preserves fallback")
	var temp_path:="user://far-vista-disposable-failure-qa.tres"
	var tiny:=ImageTexture.create_from_image(Image.create(4,4,false,Image.FORMAT_RGBA8))
	check(ResourceSaver.save(tiny,temp_path)==OK and next_manager.register_sampler(extra,mat,&"frame_atlas",temp_path,low,box,box),"register actual disposable source for native failure simulation")
	var file:=FileAccess.open(temp_path,FileAccess.WRITE);file.store_string("intentional invalid QA fixture");file.close()
	seats[2].get_camera_3d().global_position=VIEW
	next_manager.watch(seats[2])
	var failed:=await wait_for(func():return next_manager._jobs.get(temp_path,{}).get("state")=="failed",next_manager)
	check(failed and not next_manager.is_resident(extra) and tex(extra,&"frame_atlas")==low and extra.visible,"native failed read does not remove fallback")
	check(ResourceSaver.save(tiny,temp_path)==OK,"restore disposable source")
	if failed:next_manager._jobs[temp_path].retry_at=0
	var retried:=await wait_for(func():return next_manager.is_resident(extra),next_manager)
	check(retried and tex(extra,&"frame_atlas").get_size()==Vector2(4.,4.),"bounded retry acquires restored exact native texture")
	second[0].free()
	for i in range(1,5):
		if is_instance_valid(seats[i]):seats[i].queue_free()
	print("VISTA RESIDENCY SOURCE QA ",checks-bad,"/",checks)
	quit(int(bad>0))
