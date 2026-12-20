extends SceneTree
const DIR := "res://animations/walk"
func _initialize(): call_deferred(&"run")

func run() -> void:
	var model = load("res://assets/models/folk/cat_frantic.glb").instantiate()
	root.add_child(model)
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(ap,"cat_frantic")
	for name_ in [&"walk",&"run"]:
		var run_: bool = name_ == &"run"
		var source: Animation = ap.get_animation(name_)
		var result := source.duplicate(true) as Animation
		var changes := {}
		for bone in ["thigh.L","thigh.R","shin.L","shin.R","foot.L","foot.R","tail"]:
			changes[bone] = reset_track(result,bone,Animation.TYPE_ROTATION_3D)
		var hips := reset_track(result,"hips",Animation.TYPE_POSITION_3D)
		var duration: float = result.length
		var h := sk.find_bone("hips")
		var tail := sk.find_bone("tail")
		var sweep := .151 if run_ else .121
		var foot_lift := .103 if run_ else .068
		var duty := .482 if run_ else .565
		var max_err := 0.0
		var min_knee := INF
		ap.play(name_,0.0)
		for index in 81:
			var phase := float(index)/80.0
			var t := phase * duration
			ap.seek(t,true)
			ap.advance(0.0)
			var waist := sk.get_bone_rest(h).origin
			# glTF-to-Godot reorients the root and hip; convert the world correction
			# into the hip parent's local vector so the skin keeps its bind.
			var world_delta := Vector3(-.008*sin(TAU*phase),-.031-.003*cos(TAU*2.0*phase),.0)
			waist += sk.get_bone_global_pose(sk.get_bone_parent(h)).basis.inverse()*world_delta
			sk.set_bone_pose_position(h,waist)
			result.position_track_insert_key(hips,t,waist)
			for side in ["L","R"]:
				var f := fposmod(phase+(.5 if side=="L" else 0.0),1.0)
				var y := .041
				var z := sweep-2.0*sweep*f/duty
				if f>=duty:
					var u := (f-duty)/(1.0-duty)
					z=lerpf(-sweep,sweep,smoothstep(0.0,1.0,u))
					y+=foot_lift*pow(sin(PI*u),1.8)
				var target := Vector3(-.100 if side=="L" else .100,y,z)
				var ids := PackedInt32Array([sk.find_bone("thigh."+side),sk.find_bone("shin."+side),sk.find_bone("foot."+side)])
				for id in ids:
					sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion())
				fit_leg(sk,ids,target)
				max_err=maxf(max_err,sk.get_bone_global_pose(ids[2]).origin.distance_to(target))
				for idx in 3:
					var id := ids[idx]
					result.rotation_track_insert_key(changes[String(sk.get_bone_name(id))],t,sk.get_bone_pose_rotation(id))
			var neutral := sk.get_bone_rest(tail).basis.get_rotation_quaternion()
			var p := sk.get_bone_global_pose(sk.get_bone_parent(tail)).basis.orthonormalized()
			var sway := Quaternion(p.inverse()*Vector3.UP,.14*sin(TAU*phase-.85))
			result.rotation_track_insert_key(changes["tail"],t,(sway*neutral).normalized())
		result.loop_mode=Animation.LOOP_LINEAR
		var save_error := ResourceSaver.save(result,DIR+"/chef_whiskers_player_"+String(name_)+".res")
		print("CAT BAKE ",name_," target max ",max_err," save ",save_error)
		if save_error!=OK or max_err>.006:
			quit(1)
			return
	quit(0)


func reset_track(clip: Animation, bone: String, kind: Animation.TrackType) -> int:
	var path := NodePath("rig/Skeleton3D:"+bone)
	var track := clip.find_track(path,kind)
	if track < 0:
		track=clip.add_track(kind)
		clip.track_set_path(track,path)
	for index in range(clip.track_get_key_count(track)-1,-1,-1):
		clip.track_remove_key(track,index)
	clip.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
	return track


func aim(sk: Skeleton3D, joint: int, child: int, goal: Vector3) -> void:
	var at := sk.get_bone_global_pose(joint).origin
	var prior := sk.get_bone_global_pose(child).origin-at
	var p := sk.get_bone_global_pose(sk.get_bone_parent(joint)).basis.orthonormalized()
	var correction := Quaternion((p.inverse()*prior).normalized(),(p.inverse()*(goal-at)).normalized())
	sk.set_bone_pose_rotation(joint,(correction*sk.get_bone_pose_rotation(joint)).normalized())


func fit_leg(sk: Skeleton3D, ids: PackedInt32Array, target: Vector3) -> void:
	var hip := sk.get_bone_global_pose(ids[0]).origin
	var upper := sk.get_bone_rest(ids[1]).origin.length()
	var lower := sk.get_bone_rest(ids[2]).origin.length()
	var along := (target-hip).normalized()
	var length := clampf(hip.distance_to(target),absf(upper-lower)+.005,upper+lower-.002)
	var forward := (Vector3.BACK-along*Vector3.BACK.dot(along)).normalized()
	var slide := (upper*upper-lower*lower+length*length)/(2.0*length)
	var bend := sqrt(maxf(.0,upper*upper-slide*slide))
	aim(sk,ids[0],ids[1],hip+along*slide+forward*bend)
	aim(sk,ids[1],ids[2],hip+along*length)
	var shin := sk.get_bone_global_pose(ids[1]).basis.orthonormalized()
	var neutral := sk.get_bone_global_rest(ids[2]).basis.orthonormalized()
	sk.set_bone_pose_rotation(ids[2],(shin.inverse()*neutral).get_rotation_quaternion().normalized())
