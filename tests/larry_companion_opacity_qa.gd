extends SceneTree
var passed:=0
var failed:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;printerr("FAIL ",label)
func actor(name_:String,prefix:String):
	var p=load("res://scripts/pet.gd").new()
	p.setup(Characters.named(name_),prefix)
	p.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(p)
	return p
func all_opacity(p:Node,expected:float)->bool:
	var count:=0
	for mesh in p.model_root.find_children("*","GeometryInstance3D",true,false):
		if not is_equal_approx(mesh.transparency,expected):return false
		count+=1
	return count>0
func run()->void:
	var stiffles=actor("Stiffles","p1_")
	var larry=actor("Larry","p2_")
	stiffles.global_position=Vector3(0,0,-4)
	larry.global_position=Vector3(0,0,-1.5)
	larry.controlled=false
	var camera=load("res://scripts/pet_camera.gd").new()
	camera.setup(stiffles,"p1_")
	camera.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(camera)
	camera.cam.global_transform=Transform3D(Basis.IDENTITY,Vector3(0,.5,0))
	var blink=larry.model.find_child("LarryBlink",true,false)
	var face:=blink.get_parent() as MeshInstance3D
	var material:=face.get_active_material(0) as BaseMaterial3D
	check(material!=null and material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and material.cull_mode==BaseMaterial3D.CULL_DISABLED,"actual imported Larry face is fully opaque and double-sided")
	camera._see_past()
	check(larry.see_through>.5 and all_opacity(larry,larry.see_through),"real camera causes intentional fade of near blocking companion")
	larry.global_position=Vector3(1.4,0,-1.5)
	camera._see_past()
	check(larry.see_through==0 and all_opacity(larry,0),"nonblocking near Larry restored opaque")
	larry.global_position=Vector3(0,0,-1.5)
	camera._see_past()
	check(larry.see_through>.5,"actual camera fade before handoff")
	larry.controlled=true
	camera.follow(larry)
	check(larry.see_through==0 and all_opacity(larry,0),"controlled Larry recovers opaque face immediately on actual follow handoff")
	larry.controlled=false
	camera.target=stiffles
	camera._see_past()
	larry.controlled=true
	camera.target=larry
	camera._see_past()
	check(larry.see_through==0 and all_opacity(larry,0),"camera tick repairs stale fade in any ownership change")
	camera.target=stiffles
	camera._see_past()
	check(larry.see_through==0 and all_opacity(larry,0),"another seat camera leaves controlled Larry opaque")
	larry.set_fade(.6)
	larry.death_active=true
	camera._see_past()
	check(all_opacity(larry,.6),"camera does not cancel death fade")
	larry.death_active=false
	larry.set_fade(0)
	camera.free();larry.free();stiffles.free()
	print("LARRY OPACITY ",passed,"/",passed+failed)
	quit(1 if failed else 0)
