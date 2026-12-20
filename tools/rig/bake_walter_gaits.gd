extends SceneTree
## Offline only; run on the project with the rebuilt Walter mesh imported.
const MODEL := "res://assets/models/folk/walter_playable.glb"
const OUT := "res://animations/walk/"
const CYCLE_SAMPLES := 64

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var rig := (load(MODEL) as PackedScene).instantiate()
	root.add_child(rig)
	var sk := rig.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var anim := rig.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var ok := true
	for fast: bool in [false,true]:
		var key := "run" if fast else "walk"
		var clip := bake(sk,anim.get_animation(key),fast)
		ok = ResourceSaver.save(clip,OUT+"walter_playable_"+key+".res")==OK and ok
	quit(0 if ok else 1)

func bake(sk: Skeleton3D, stock: Animation, fast: bool) -> Animation:
	var clip := stock.duplicate() as Animation
	var original_length := clip.length
	clip.length = 0.58 if fast else 0.78
	clip.loop_mode = Animation.LOOP_LINEAR
	var base_path := String(clip.track_get_path(0)).get_slice(":",0)
	var authored := [&"hips",&"spine",&"chest",&"head",&"thigh.L",&"shin.L",&"foot.L",&"thigh.R",&"shin.R",&"foot.R"]
	for i in range(clip.get_track_count()-1,-1,-1):
		var path := clip.track_get_path(i)
		if path.get_subname_count()==1 and path.get_subname(0) in authored:
			clip.remove_track(i)
		else:
			for k in clip.track_get_key_count(i):
				clip.track_set_key_time(i,k,clip.track_get_key_time(i,k)*clip.length/original_length)
	var bones := {}
	var rotation_tracks := {}
	for label: StringName in authored:
		bones[label] = sk.find_bone(label)
		assert(bones[label]>=0)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(base_path+":"+String(label)))
		rotation_tracks[label]=track
	var position_track := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(position_track,NodePath(base_path+":hips"))
	var hips: int = bones[&"hips"]
	for sample in CYCLE_SAMPLES+1:
		var phase := float(sample)/CYCLE_SAMPLES
		var support := cos(TAU*(phase-.28))
		var lift := cos(2.0*TAU*(phase-(.12 if fast else .24)))
		sk.reset_bone_poses()
		sk.set_bone_pose_position(hips,sk.get_bone_rest(hips).origin+Vector3(
			-(.035 if fast else .047)*support,(-.052 if fast else -.042)+.015*lift,
			.021*sin(2.0*TAU*(phase-.19))))
		rotate_scene(sk,hips,Vector3.BACK,-.075*support)
		rotate_scene(sk,bones[&"spine"],Vector3.BACK,.032*support)
		rotate_scene(sk,bones[&"chest"],Vector3.BACK,.027*cos(TAU*(phase-.32)))
		rotate_scene(sk,bones[&"head"],Vector3.BACK,.024*cos(TAU*(phase-.36)))
		rotate_scene(sk,bones[&"head"],Vector3.RIGHT,.029*cos(2.0*TAU*(phase-.32)))
		for side: String in ["L","R"]:
			var offset := 0.0 if side=="L" else .5
			var t := fposmod(phase-offset,1.0)
			var stance := .27 if fast else .62
			var reach := .169 if fast else .141
			var u := clampf((t-stance)/(1.0-stance),0.0,1.0)
			var blend := u*u*u*(10.+u*(-15.+6.*u))
			var tangent := -2.0*reach*(1.0-stance)/stance
			var z := reach-2.0*reach*t/stance if t<stance else -reach+tangent*u+(2.0*reach-tangent)*blend
			var foot: int=bones[StringName("foot."+side)]
			var upper: int=bones[StringName("thigh."+side)]
			var knee: int=bones[StringName("shin."+side)]
			var target := sk.get_bone_global_rest(foot).origin + Vector3(0.0,
				(.086 if fast else .066)*pow(sin(PI*u),2.),z)
			var roll := -.22*pow(sin(PI*u),2.)*cos(PI*u)
			place_web(sk,upper,knee,foot,target,roll)
		for label: StringName in authored:
			clip.rotation_track_insert_key(rotation_tracks[label],phase*clip.length,sk.get_bone_pose_rotation(bones[label]))
		clip.position_track_insert_key(position_track,phase*clip.length,sk.get_bone_pose_position(hips))
	return clip

func pose(sk: Skeleton3D, bone: int) -> Transform3D:
	var result := Transform3D.IDENTITY
	while bone>=0:
		result=Transform3D(Basis(sk.get_bone_pose_rotation(bone)).scaled_local(sk.get_bone_pose_scale(bone)),sk.get_bone_pose_position(bone))*result
		bone=sk.get_bone_parent(bone)
	return result

func rotate_scene(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	var orient := pose(sk,bone).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(orient.inverse()*axis,angle))

func aim(sk: Skeleton3D, joint: int, next: int, direction: Vector3) -> void:
	var a:=pose(sk,joint)
	var inverse:=a.basis.orthonormalized().inverse()
	var old:=inverse*(pose(sk,next).origin-a.origin)
	sk.set_bone_pose_rotation(joint,(sk.get_bone_pose_rotation(joint)*Quaternion(old.normalized(),(inverse*direction).normalized())).normalized())

func place_web(sk: Skeleton3D, thigh: int, knee: int, foot: int, target: Vector3, roll: float) -> void:
	var anchor := pose(sk,thigh).origin
	var a := sk.get_bone_rest(knee).origin.length()
	var b := sk.get_bone_rest(foot).origin.length()
	var distance := clampf(anchor.distance_to(target),absf(a-b)+.001,a+b-.001)
	var forward := (target-anchor).normalized()
	var pole := (Vector3.BACK-forward*forward.dot(Vector3.BACK)).normalized()
	var along := (a*a-b*b+distance*distance)/(2.0*distance)
	var bend := sqrt(maxf(.0,a*a-along*along))
	var point := anchor + forward*along+pole*bend
	aim(sk,thigh,knee,point-anchor)
	aim(sk,knee,foot,anchor+forward*distance-point)
	var parent_basis := pose(sk,knee).basis.orthonormalized()
	var flat := Basis(Vector3.RIGHT,roll)*sk.get_bone_global_rest(foot).basis.orthonormalized()
	sk.set_bone_pose_rotation(foot,(parent_basis.inverse()*flat).get_rotation_quaternion())
