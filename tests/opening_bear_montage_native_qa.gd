extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("BEAR ARCHIVE ","PASS " if ok else "FAIL ",label)
func ring_occluded(ring:Node3D,eye:Vector3,point:Vector3)->bool:
	for m in ring.find_children("*","MeshInstance3D",true,false):
		var faces:PackedVector3Array=m.mesh.get_faces()
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(eye,point,m.global_transform*faces[i],m.global_transform*faces[i+1],m.global_transform*faces[i+2])!=null:return true
	return false
func run()->void:
	var script=load("res://scripts/story/opening_bear_montage.gd")
	script.warm()
	for i in 500:
		if script.ready():break
		await create_timer(.015).timeout
	check(script.ready(),"actual three source assets asynchronously available")
	var c=script.new()
	root.add_child(c);c.size=Vector2(800,450)
	if not c.setup():quit(1);return
	await process_frame
	check(c.print_material!=null and c.print_material.shader.resource_path=="res://scripts/story/opening_archive_print.gdshader" and c.get_node("PrintedNewspaper/ArchiveImage").material==c.print_material,"actual private live archive has original print filter")
	check(c.stage_vp.own_world_3d and c.stage_vp.world_3d!=root.world_3d and not c.stage_vp.audio_listener_enable_3d,"isolated private archive, no extra audio listener")
	check(c.bear.scene_file_path=="res://assets/models/folk/bear.glb" and c.ring.scene_file_path=="res://assets/models/kit/boxing_ring.glb" and c.belt.scene_file_path=="res://assets/models/kit/champ_belt.glb","authentic normal Bear/ring/belt, no Tarot substitution")
	check(c.stage.find_children("*","AudioStreamPlayer",true,false).is_empty() and c.stage.find_children("*","PhysicsBody3D",true,false).is_empty(),"no gameplay actors, collisions or music in scene")
	check(absf(c.bear.position.y-script.MAT_HEIGHT)<.001 and c.bear.scale.is_equal_approx(Vector3.ONE*3.),"actual source ring mat feet and canonical Bear height")
	var sk:Skeleton3D=c.bear.find_child("Skeleton3D",true,false)
	check(is_instance_valid(sk) and sk.find_bone("head")>=0 and sk.find_bone("forearm.R")>=0,"actual fitted normal Bear skeleton")
	var frames:Array=[["champion",0.,4.],["champion",2.9,4.],["boxing",.4,4.7],["boxing",2.0,4.7],["boxing",4.0,4.7],["change",4.0,5.3]]
	var cuts:={}
	for row in frames:
		c.present(row[0],row[1],row[2])
		sk.force_update_all_bone_transforms();await process_frame
		var head:Vector3=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head")).origin
		var hp:Vector2=c.cam.unproject_position(head)
		var view:Vector2=Vector2(c.stage_vp.size)
		var core:Vector2=c.cam.unproject_position(c.bear.global_position+Vector3.UP*1.5)
		var crown:Vector2=c.cam.unproject_position(head+Vector3.UP*.48)
		cuts[c.current_cut]=true
		print("ARCHIVE SHOT ",c.current_cut," clip ",c.active_clip," camera ",c.cam.global_position," head ",hp," core ",core," native bounds ",view)
		check(not c.cam.is_position_behind(head) and Rect2(view*.07,view*.86).has_point(hp) and Rect2(view*.06,view*.88).has_point(core),"actual head/core framed cut "+str(c.current_cut))
		var blocked:=ring_occluded(c.ring,c.cam.global_position,head+Vector3.UP*.2)
		var body_blocked:=ring_occluded(c.ring,c.cam.global_position,c.bear.global_position+Vector3.UP*1.5)
		check(Rect2(view*.025,view*.95).has_point(crown),"authored Bear crown within safe crop "+str(c.current_cut))
		check(not blocked and (c.current_cut==0 or not body_blocked),"actual source rope/post clear head and close core cut "+str(c.current_cut))
	check(c.print_material.get_shader_parameter("change_ink")==1. and absf(c.print_material.get_shader_parameter("panel_inset")-.042)<.001,"red news palette and inset tied to real change cut")
	check(cuts.size()==6,"six distinct actual camera cuts")
	c.present("boxing",.20,4.7);sk.force_update_all_bone_transforms()
	check(c.print_material.get_shader_parameter("change_ink")==0.,"ordinary archive returns to warm ink")
	var before:=sk.get_bone_pose_rotation(sk.find_bone("forearm.R"))
	c.present("boxing",.51,4.7);sk.force_update_all_bone_transforms()
	var delta:=before.angle_to(sk.get_bone_pose_rotation(sk.find_bone("forearm.R")))
	print("ACTUAL BOXING ARM DELTA ",delta)
	check(delta>.025,"actual native boxing arm movement, not static picture")
	c.size=Vector2(450,680);await process_frame;c.present("change",3.8,5.3)
	var head:Vector3=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head")).origin
	var view:Vector2=Vector2(c.stage_vp.size)
	var pt:Vector2=c.cam.unproject_position(head)
	check(view.x<=800 and view.y<=480 and Rect2(view*.04,view*.92).has_point(pt),"portrait seat resolution capped and actual head visible")
	check(c.bear.scene_file_path=="res://assets/models/folk/bear.glb","same normal source remains after change")
	c.queue_free();await process_frame
	check(not is_instance_valid(c),"archive scene and private viewport freed")
	print("BEAR ARCHIVE QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
