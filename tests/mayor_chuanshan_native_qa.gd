extends SceneTree
# Native imported owner-sourced normal Mayor, actual Folk enrollment and
# opening/ferry identity gates; not the separately corrupted Tarot asset.
class WorldFixture extends Node3D:
	var folk
	var guest:=false
	var net
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1
	print("MAYOR ","PASS " if ok else "FAIL ",what)
func run()->void:
	var path:="res://assets/models/folk/mayor_chuanshan.glb" if ResourceLoader.exists("res://assets/models/folk/mayor_chuanshan.glb") else "res://assets/models/folk/mayor_chuanshan.gltf"
	check(ResourceLoader.exists(path) and load(path) is PackedScene,"real imported GLB PackedScene")
	var board:=WorldFixture.new();root.add_child(board)
	# Invoke the exact production Folk helper before entering Folk's full-world
	# _ready; keep all the other town residents out of this focused fixture.
	var folk:Node3D=load("res://scripts/folk.gd").new()
	board.folk=folk
	var mayor:Node3D=folk._add_jade_mayor(Vector3(-123,0,-99.4))
	check(folk.by_name.get("Mayor Chuanshan")==mayor and folk.all.size()==1 and not folk.by_name.has("Mayor Ping"),"one actual named canonical registry actor; no ram substitute")
	check(mayor.char_name=="Mayor Chuanshan" and mayor.role=="mayor_chuanshan" and mayor.get_meta("owner_source_id","")=="mayor_chuanshan" and mayor.authentic_visual_available() and mayor.visual_path()==path,"exact source role/identity and authentic path")
	folk.remove_child(mayor);board.add_child(mayor);mayor.set_process(false);mayor.set_physics_process(false)
	await process_frame
	check(mayor.has_visual() and is_instance_valid(mayor.model) and is_instance_valid(mayor.anim),"actual normal NPC visual/AnimationPlayer mounts")
	if not mayor.has_visual():quit(1);return
	var sk:Skeleton3D=mayor._find_skeleton(mayor.model)
	check(is_instance_valid(sk) and sk.get_bone_count()==30 and sk.find_bone("staff")>=0 and sk.find_bone("hand_r")>=0 and sk.get_bone_parent(sk.find_bone("staff"))==sk.find_bone("hand_r"),"actual imported 30 anatomical bones; cane attached to actual grip")
	var meshes:Array=mayor.model.find_children("*","MeshInstance3D",true,false)
	var triangles:=0;var textures=[]
	for mi:MeshInstance3D in meshes:
		for s in mi.mesh.get_surface_count():
			var arr:=mi.mesh.surface_get_arrays(s)
			triangles+=arr[Mesh.ARRAY_INDEX].size()/3
			var mat:=mi.mesh.surface_get_material(s) as BaseMaterial3D
			if mat and mat.albedo_texture:textures.append(mat.albedo_texture.get_size())
	check(triangles==140000 and textures.has(Vector2(2048,2048)),"native optimized actual mesh and original-resolution texture")
	var bounds:Array=[null];mayor._kin_bounds(mayor.model,Transform3D.IDENTITY,bounds)
	var a:AABB=bounds[0]
	print("MAYOR ACTUAL BOUNDS ",a," height=",mayor.height," turn=",mayor.model.rotation.y)
	check(a.has_volume() and a.size.y>1.10 and a.size.y<1.30 and maxf(a.size.x,a.size.z)<2.0 and absf(a.position.y)<.05 and absf(mayor.model.rotation.y)<.01,"grounded 1.15m original runtime envelope and facing")
	for clip in ["idle","walk","staff_swing"]:
		check(mayor.anim.has_animation(clip) and mayor.anim.get_animation(clip).length>.15,"actual named clip "+clip)
		if not mayor.anim.has_animation(clip):continue
		mayor.anim.play(clip);mayor.anim.seek(0,true);sk.force_update_all_bone_transforms()
		var before:Transform3D=sk.get_bone_global_pose(sk.find_bone("hand_r"))
		mayor.anim.seek(mayor.anim.get_animation(clip).length*.46,true);sk.force_update_all_bone_transforms()
		var after:Transform3D=sk.get_bone_global_pose(sk.find_bone("hand_r"))
		check(not before.is_equal_approx(after),"native visible articulated motion in "+clip)
	var cast:Node3D=load("res://scripts/opening_story_cast.gd").new()
	cast.main=board
	check(cast._mayor()==mayor,"actual opening-cast lookup accepts only canonical real NPC")
	var ferry:Node3D=load("res://scripts/props/dolphin_ferry.gd").new()
	ferry.main=board
	var spec:Dictionary=ferry._denial_spec()
	print("MAYOR ACTUAL FERRY SPEC ",spec)
	check(spec.get("path")==path and spec.get("identity")=="Mayor Chuanshan" and absf(float(spec.get("turn",1.)))<.01 and absf(float(spec.get("height",0.))-1.15)<.001,"actual ferry denial provider recognizes original rig and orientation")
	mayor.set_meta("owner_source_id","tarot_16")
	check(cast._mayor()==null and ferry._denial_spec().is_empty(),"wrong or Tarot identity cannot substitute")
	ferry.free();cast.free();folk.free();board.queue_free()
	await process_frame
	print("NORMAL MAYOR QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
