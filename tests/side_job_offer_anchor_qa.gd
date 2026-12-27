extends SceneTree
const ART=preload("res://scripts/side_job_offer_art.gd")
class FixtureFolk extends Node:
	var by_name:Dictionary={}
class Host extends Node3D:
	var folk=FixtureFolk.new()
	var in_cutscene:=false
	func is_playing()->bool:return true
class Actor extends Node3D:
	var model=Node3D.new()
	var hidden_for_player:=false
	var height:=1.1
	func has_visual()->bool:return is_instance_valid(model)
var checks:=0
var bad:=0
func check(ok:bool,label:String)->void:
	checks+=1;bad+=int(not ok);print("PASS " if ok else "FAIL ",label)
func _initialize()->void:run.call_deferred()
func run()->void:
	var host:=Host.new();root.add_child(host);host.add_child(host.folk)
	var a:=Actor.new();host.folk.add_child(a);a.add_child(a.model);a.position=Vector3(1,2,3);host.folk.by_name["Fallback"]=a
	var b:=Actor.new();host.folk.add_child(b);b.add_child(b.model);b.position=Vector3(3,2,1);host.folk.by_name["Rigged"]=b
	var sk:=Skeleton3D.new();sk.add_bone("head");sk.set_bone_rest(0,Transform3D(Basis.IDENTITY,Vector3(0,2.,0)));b.model.add_child(sk);sk.set_bone_pose_position(0,Vector3(0,2.,0));sk.force_update_all_bone_transforms()
	var art=ART.new().setup(host);host.add_child(art);art.set_process(false)
	art.apply([["Fallback",1],["Rigged",2]])
	check(art.live.size()==2 and not art.live["Fallback:1"].has_meta("head_skeleton") and art.live["Rigged:2"].has_meta("head_skeleton"),"actual marker path admits headless fallback and real skeleton")
	for i in 60:art._process(1./60.)
	var fallback:Label3D=art.live["Fallback:1"]
	var rigged:Label3D=art.live["Rigged:2"]
	check(fallback.global_position.distance_to(a.model.global_position+Vector3.UP*(a.height+.38))<.11,"fallback anchored on real actor height through 60 frames")
	check(rigged.global_position.is_finite() and rigged.global_position.y>fallback.global_position.y,"actual named head anchor follows live skeleton")
	check(fallback.layers!=rigged.layers,"separate private seat marker visibility")
	art.apply([])
	check(art.live.is_empty() and not fallback.visible and not rigged.visible,"leaving area releases both actual markers")
	print("SIDE OFFER ANCHOR ",checks-bad,"/",checks)
	host.queue_free();await process_frame;quit(int(bad>0))
