extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var model=load("res://assets/models/folk/casey_overdrive.glb").instantiate()
	root.add_child(model)
	var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(ap,"casey",sk)
	ap.play("walk")
	var peak := [0.0,0.0]
	var hoof_peak := [0.0,0.0]
	for i in range(96):
		ap.seek(float(i)/96.0*ap.get_animation("walk").length,true)
		for j in 2:
			var side := ".L" if j==0 else ".R"
			var a := sk.get_bone_global_pose(sk.find_bone("foreelbow"+side)).origin
			var b := sk.get_bone_global_pose(sk.find_bone("frontlower"+side)).origin
			var c := sk.get_bone_global_pose(sk.find_bone("forefetlock"+side)).origin
			var d := sk.find_bone("forecoffin"+side)
			peak[j]=maxf(peak[j],(b-a).angle_to(c-b))
			var base := sk.get_bone_global_rest(d).basis.get_rotation_quaternion()
			var current := sk.get_bone_global_pose(d).basis.get_rotation_quaternion()
			hoof_peak[j]=maxf(hoof_peak[j],base.angle_to(current))
	print("SQUARE WALK FORE FLEX ",peak," HOOF ",hoof_peak)
	quit(0 if peak.max()<.99 and hoof_peak.max()<1.13 else 1)
