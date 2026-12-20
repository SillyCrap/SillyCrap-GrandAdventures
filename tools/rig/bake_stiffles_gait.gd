extends SceneTree
const DIR := "res://animations/walk"
const FEET := ["FL","FR","BL","BR"]
func _initialize(): call_deferred(&"run")

func run() -> void:
	var model := (load("res://assets/models/stiffles.glb") as PackedScene).instantiate()
	root.add_child(model)
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(ap,"stiffles")
	var source := ap.get_animation("walk")
	var clip := source.duplicate() as Animation
	var ids := {}
	var tracks := {}
	for foot in FEET:
		var chain := PackedInt32Array()
		var channel := PackedInt32Array()
		for joint in ["upper","lower","hoof"]:
			var bone_name: String = foot+"_"+joint
			var id := sk.find_bone(bone_name)
			var at := clip.find_track(NodePath("stiffles_rig/Skeleton3D:"+bone_name),Animation.TYPE_ROTATION_3D)
			if at<0:
				clip.track_set_path(clip.add_track(Animation.TYPE_ROTATION_3D),NodePath("stiffles_rig/Skeleton3D:"+bone_name))
				at=clip.get_track_count()-1
			for n in range(clip.track_get_key_count(at)-1,-1,-1):
				clip.track_remove_key(at,n)
			clip.track_set_interpolation_type(at,Animation.INTERPOLATION_LINEAR)
			chain.append(id)
			channel.append(at)
		ids[foot]=chain
		tracks[foot]=channel
	ap.play("walk",0.0)
	var old_shift := 0.0
	var shift := 0.0
	var max_err := 0.0
	var max_drift := 0.0
	var sample_count := 0
	for step in 97:
		var t := float(step)/96.0*source.length
		ap.seek(t,true)
		ap.advance(0)
		for foot in FEET:
			var chain: PackedInt32Array = ids[foot]
			var upper: Transform3D=sk.get_bone_global_pose(chain[0])
			var knee: Transform3D=sk.get_bone_global_pose(chain[1])
			var toe: Transform3D=sk.get_bone_global_pose(chain[2])
			var neutral := sk.get_bone_global_rest(chain[2]).origin
			var lock := 1.0-smoothstep(.004,.040,toe.origin.y-neutral.y)
			if lock>.001:
				var target := toe.origin
				target.x=lerpf(target.x,neutral.x,lock*.94)
				solve(sk,chain,upper.origin,knee.origin,toe,target)
				var revised := sk.get_bone_global_pose(chain[2]).origin
				var rest_effect := Vector2(revised.y-toe.origin.y,revised.z-toe.origin.z).length()
				max_drift=maxf(max_drift,rest_effect)
				max_err=maxf(max_err,revised.distance_to(target))
				if lock>.995:
					old_shift=maxf(old_shift,absf(toe.origin.x-neutral.x))
					shift=maxf(shift,absf(revised.x-neutral.x))
					sample_count+=1
			for k in 3:
				clip.rotation_track_insert_key(tracks[foot][k],t,sk.get_bone_pose_rotation(chain[k]))
	clip.loop_mode=Animation.LOOP_LINEAR
	var err := ResourceSaver.save(clip,DIR+"/stiffles_player_contact.res")
	print("STIFFLES BAKE stance samples ",sample_count," old lateral max m ",old_shift," new ",shift," sagittal drift ",max_drift," target error ",max_err," save ",err)
	model.queue_free()
	await process_frame
	quit(0 if err==OK and sample_count>180 and shift<old_shift*.25 and max_drift<.015 else 1)

func aim(sk: Skeleton3D, joint: int, child: int, goal: Vector3) -> void:
	var p := sk.get_bone_global_pose(sk.get_bone_parent(joint)).basis.orthonormalized()
	var at := sk.get_bone_global_pose(joint).origin
	var prev := sk.get_bone_global_pose(child).origin-at
	var correction := Quaternion((p.inverse()*prev).normalized(),(p.inverse()*(goal-at)).normalized())
	sk.set_bone_pose_rotation(joint,(correction*sk.get_bone_pose_rotation(joint)).normalized())

func solve(sk: Skeleton3D, chain: PackedInt32Array, shoulder: Vector3, knee: Vector3, end: Transform3D, target: Vector3) -> void:
	var a := shoulder.distance_to(knee)
	var b := knee.distance_to(end.origin)
	var dir := (target-shoulder).normalized()
	var reach := clampf(target.distance_to(shoulder),absf(a-b)+.0003,a+b-.0002)
	var off := knee-shoulder
	var direction := (off-dir*off.dot(dir)).normalized()
	if direction.is_zero_approx(): return
	var proj := (a*a-b*b+reach*reach)/(2.0*reach)
	var bend := sqrt(maxf(0.0,a*a-proj*proj))
	aim(sk,chain[0],chain[1],shoulder+dir*proj+direction*bend)
	aim(sk,chain[1],chain[2],shoulder+dir*reach)
	var p := sk.get_bone_global_pose(chain[1]).basis.orthonormalized()
	sk.set_bone_pose_rotation(chain[2],(p.inverse()*end.basis.orthonormalized()).get_rotation_quaternion().normalized())
