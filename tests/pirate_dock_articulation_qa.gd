extends SceneTree
class Ground extends Node:
	func land_face_y(_x:float,_z:float)->float:return 41.
class Witness extends Node3D:
	var players:Array=[]
	func _mobile_mode()->bool:return true
var checks:=0
var failed:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,reason:String)->void:
	if ok:
		checks+=1
		print("PIRATE_RIG_PASS ",reason)
	else:
		failed=true
		push_error(reason)
func sk(node:Node3D)->Skeleton3D:
	var rigs:=node.find_children("*","Skeleton3D",true,false)
	return rigs[0] if not rigs.is_empty() else null
func pose_span(rig:Skeleton3D,initial:Array[Quaternion])->float:
	var spread:=0.
	for i in rig.get_bone_count():spread=maxf(spread,rig.get_bone_pose_rotation(i).angle_to(initial[i]))
	return spread
func rotations(rig:Skeleton3D)->Array[Quaternion]:
	var out:Array[Quaternion]=[]
	for i in rig.get_bone_count():out.append(rig.get_bone_pose_rotation(i))
	return out

func run()->void:
	var world:=Witness.new();root.add_child(world);current_scene=world
	var terrain:=Ground.new();world.add_child(terrain)
	var pet:=Node3D.new();world.add_child(pet)
	world.players=[{"remote":false,"leaving":false,"pet":pet}]
	var script=load("res://scripts/pirate_cat_docks.gd")
	var dock:Node3D=script.install(world,terrain)
	dock.set_process(false)
	pet.global_position=dock.global_position-Vector3(70,0,0)
	var dolphin:Node3D=dock.get_node("OutboundFreightDolphin")
	var captain:Node3D=dock.get_node("ReservedBerthCaptain")
	var speech:Node3D=dock.get_node("CaptainDialogue")
	var camera:=Camera3D.new();camera.far=1000.;world.add_child(camera);camera.current=true
	camera.global_position=pet.global_position;camera.look_at(camera.global_position+Vector3.LEFT)
	dock._process(.42)
	check(not dock._watching and sk(dolphin)==null and sk(captain)==null,"cold dock models absent and only freight point present")
	var off_clock:float=dock._launch_time
	dock._process(.5)
	check(dock._launch_time>off_clock,"cold freight schedule keeps running")
	pet.global_position=dock.global_position+Vector3(-22,1.5,0)
	camera.global_position=pet.global_position;camera.look_at(dolphin.global_position)
	dock._process(.42)
	var dr:=sk(dolphin)
	var cr:=sk(captain)
	var source_dolphin:Node3D=(load(script.DOLPHIN) as PackedScene).instantiate()
	var source_cat:Node3D=(load(script.CAPTAIN) as PackedScene).instantiate()
	var ds:=sk(source_dolphin);var cs:=sk(source_cat)
	check(dr!=null and cr!=null and ds!=null and cs!=null and dr.get_bone_count()==ds.get_bone_count() and cr.get_bone_count()==cs.get_bone_count() and dr.get_bone_count()>=15 and cr.get_bone_count()>=28,"actual production dock imports the source Seraphic and captain rigs with exact current bone counts")
	print("CURRENT SOURCE RIG COUNTS ",dr.get_bone_count()," ",cr.get_bone_count())
	source_dolphin.free();source_cat.free()
	check(dock._freight_anim.has_animation("fly") and dock._freight_anim.get_animation("fly").loop_mode==Animation.LOOP_LINEAR and dock._captain_idle.get_animation("idle").loop_mode==Animation.LOOP_LINEAR,"private authored loops installed")
	var fresh:Node3D=(load(script.DOLPHIN) as PackedScene).instantiate()
	var fresh_anim:AnimationPlayer=fresh.find_children("*","AnimationPlayer",true,false)[0]
	check(fresh_anim.get_animation("fly")!=dock._freight_anim.get_animation("fly"),"clip not globally mutated")
	fresh.free()
	check(dock._watching and dock._freight_anim.active and dock._captain_idle.active and captain.visible and dock.has_node("FreightWatchCat"),"actual local wake and crew appear")
	var old:=rotations(dr);var old_cat:=rotations(cr)
	var wing:=0.;var cap:=0.
	for frame in 240:
		dock._process(1./60.)
		wing=maxf(wing,pose_span(dr,old))
		cap=maxf(cap,pose_span(cr,old_cat))
	check(wing>.15,"waiting dolphin uses visible weighted flight motion")
	check(cap>.025 and dock._captain_idle.is_playing(),"captain keeps animated idle past one-shot duration")
	dock._launch_time=6.0
	dock._process(.01)
	var from:=dolphin.position
	old=rotations(dr)
	var launch:=0.
	var wing_tip:=dr.find_bone("wingtip.L")
	var fluke:=dr.find_bone("fluke_tip.L")
	var tip_span:=0.
	var fluke_span:=0.
	for frame in 78:
		dock._process(1./60.)
		launch=maxf(launch,pose_span(dr,old))
		tip_span=maxf(tip_span,old[wing_tip].angle_to(dr.get_bone_pose_rotation(wing_tip)))
		fluke_span=maxf(fluke_span,old[fluke].angle_to(dr.get_bone_pose_rotation(fluke)))
	check(tip_span>.07 and fluke_span>.02,"actual weighted distal wing and fluke cycle during takeoff")
	check(launch>.15 and dolphin.position.x>from.x and dock._crew_action==&"special" and dock._signal.visible,"weighted departure remains synced to real pennant")
	dock._move_dolphin(21.)
	var to:=dolphin.position
	dock._move_dolphin(32.)
	check(from.distance_to(to)>40. and not dolphin.visible and not dock._freight_anim.active,"original flight clears dock and hides without animating")
	dock._launch_time=9.
	dock._process(.02)
	var old_body:WeakRef=weakref(dr)
	pet.global_position=dock.global_position-Vector3(70,0,0)
	camera.global_position=pet.global_position;camera.look_at(camera.global_position+Vector3.LEFT)
	dock._process(.5)
	var off:float=dock._launch_time
	dock._process(1.2)
	check(dock._freight_anim==null and dock._captain_idle==null and dock._launch_time>off and old_body.get_ref()==null,"freight schedule advances with original imported rig released")
	pet.global_position=dock.global_position+script.CAPTAIN_FEET
	camera.global_position=pet.global_position;camera.look_at(dolphin.global_position)
	dock._process(.42)
	check(dock._watching and dock._launch_time>off and speech.text=="Another time Meowtee" and speech.revision==1,"reserved captain line unchanged and scheduled flight continues")
	dock._process(.5)
	check(speech.revision==1 and dock.find_children("*","Area3D",true,false).is_empty() and dolphin.find_children("*","CollisionObject3D",true,false).is_empty(),"no repeated dialogue or passenger trigger; freight remains unboardable")
	check(dock.has_node("ReservedPartIIPirateShip") and dock.get_node("ReservedPartIIPirateShip").find_children("*","CollisionObject3D",true,false).is_empty(),"Part II ship stays reserved and nonboardable")
	print("PIRATE_DOCK_ARTICULATION_QA ","FAIL" if failed else "PASS"," ",checks," waiting ",wing," captain ",cap," outbound ",launch," wingtip ",tip_span," fluke ",fluke_span)
	current_scene=null
	world.queue_free()
	await process_frame
	quit(1 if failed else 0)
