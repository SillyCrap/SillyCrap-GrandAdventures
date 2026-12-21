extends SceneTree
## Bake only player walk/run. Start with the fitted Cheeks foot skin; preserve
## the stock clips, actual megaphone/wing poses, bone lengths and mesh bind.
const MODEL := preload("res://assets/models/folk/cheeks.glb")
const DIR := "res://animations/walk/cheeks_player_"

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var bird := MODEL.instantiate()
	root.add_child(bird)
	var sk := bird.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var player := bird.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	preload("res://scripts/character_walk.gd").apply(player,"cheeks")
	for mode in [&"walk",&"run"]:
		var fast: bool = mode==&"run"
		var clip := player.get_animation(mode).duplicate(true) as Animation
		var source_length := clip.length
		var duration := .42 if fast else .66
		# Scale the original upper-wing/megaphone timing without changing its pose.
		for track in clip.get_track_count():
			for key in clip.track_get_key_count(track):
				clip.track_set_key_time(track,key,clip.track_get_key_time(track,key)*duration/source_length)
		clip.length=duration
		clip.loop_mode=Animation.LOOP_LINEAR
		var replace := {}
		for k in ["thigh.L","shin.L","foot.L","thigh.R","shin.R","foot.R","head","chest","hips"]:
			replace[k]=clear_track(clip,k,Animation.TYPE_ROTATION_3D)
		var pelvis_pos := clear_track(clip,"hips",Animation.TYPE_POSITION_3D)
		var head_pos := clear_track(clip,"head",Animation.TYPE_POSITION_3D)
		var hip := sk.find_bone("hips")
		var head := sk.find_bone("head")
		var chest := sk.find_bone("chest")
		var duty := .52 if fast else .60
		var stride := .091 if fast else .083
		var lift := .042 if fast else .043
		var worst := 0.0
		for sample in 73:
			var phase := float(sample)/72.0
			var t := duration*phase
			var pace := TAU*phase
			sk.reset_bone_poses()
			var parent_global := sk.get_bone_global_rest(sk.get_bone_parent(hip)).basis
			# Biped settles onto the supporting foot instead of lifting the
			# whole model to fake a step. Scale and collision are unchanged.
			var settle := (-.042 if fast else -.032) + (.004 if fast else .005)*cos(2.0*pace)
			var hip_shift := Vector3((.008 if fast else .015)*sin(pace),settle,0)
			var hips := sk.get_bone_rest(hip).origin+parent_global.inverse()*hip_shift
			sk.set_bone_pose_position(hip,hips)
			clip.position_track_insert_key(pelvis_pos,t,hips)
			for side in ["L","R"]:
				var ids := PackedInt32Array([sk.find_bone("thigh."+side),sk.find_bone("shin."+side),sk.find_bone("foot."+side)])
				var f := fposmod(phase+(.5 if side=="L" else 0.0),1.0)
				var step := stride-2.0*stride*f/duty
				var rise := 0.0
				var toe := 0.0
				if f>=duty:
					var u := (f-duty)/(1.0-duty)
					step=lerpf(-stride,stride,smoothstep(0.0,1.0,u))
					rise=lift*pow(sin(PI*u),1.25)
					toe=.24*sin(TAU*u)
				var contact := sk.get_bone_global_rest(ids[2]).origin+Vector3((-1.0 if side=="L" else 1.0)*rise*.53,rise,step)
				fit_leg(sk,ids,contact,toe)
				worst=maxf(worst,sk.get_bone_global_pose(ids[2]).origin.distance_to(contact))
				for id in ids:
					clip.rotation_track_insert_key(replace[String(sk.get_bone_name(id))],t,sk.get_bone_pose_rotation(id))
			# Chicken-like hold-and-catch-up head action (twice per stride),
			# plus small compensating rotations. Keep the wing/hand action tracks.
			var walking_head := fposmod(phase*2.0,1.0)
			var step_plateau := smoothstep(.62,.98,walking_head)-walking_head
			var neck_fore := step_plateau*(.047 if fast else .059)
			var head_in_parent := sk.get_bone_global_rest(sk.get_bone_parent(head)).basis.inverse()*Vector3(0,0,neck_fore)
			clip.position_track_insert_key(head_pos,t,sk.get_bone_rest(head).origin+head_in_parent)
			clip.rotation_track_insert_key(replace["hips"],t,sk.get_bone_rest(hip).basis.get_rotation_quaternion())
			clip.rotation_track_insert_key(replace["chest"],t,offset_rotation(sk,chest,Vector3.RIGHT,-.055 if fast else .015*cos(2.0*pace)))
			clip.rotation_track_insert_key(replace["head"],t,offset_rotation(sk,head,Vector3.RIGHT,.021*cos(2.0*pace+.2)))
		var err := ResourceSaver.save(clip,DIR+String(mode)+".res",ResourceSaver.FLAG_COMPRESS)
		print("CHEEKS BAKE ",mode," peak contact target error ",worst," result ",err)
		if err!=OK or worst>.007:
			quit(1)
			return
	bird.free()
	quit()

func clear_track(clip: Animation, bone: String, type: Animation.TrackType) -> int:
	var path := NodePath("rig/Skeleton3D:"+bone)
	var id := clip.find_track(path,type)
	if id<0:
		id=clip.add_track(type)
		clip.track_set_path(id,path)
	for k in range(clip.track_get_key_count(id)-1,-1,-1):
		clip.track_remove_key(id,k)
	clip.track_set_interpolation_type(id,Animation.INTERPOLATION_LINEAR)
	return id

func offset_rotation(sk: Skeleton3D, id: int, axis: Vector3, angle: float) -> Quaternion:
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(id)).basis.orthonormalized()
	return (Quaternion(parent.inverse()*axis,angle)*sk.get_bone_rest(id).basis.get_rotation_quaternion()).normalized()

func aim(sk: Skeleton3D, id: int, child: int, point: Vector3) -> void:
	var here := sk.get_bone_global_pose(id).origin
	var p := sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized().inverse()
	var a := p*(sk.get_bone_global_pose(child).origin-here)
	var b := p*(point-here)
	sk.set_bone_pose_rotation(id,(Quaternion(a.normalized(),b.normalized())*sk.get_bone_pose_rotation(id)).normalized())

func fit_leg(sk: Skeleton3D, ids: PackedInt32Array, target: Vector3, toe: float) -> void:
	var hip := sk.get_bone_global_pose(ids[0]).origin
	var femur := sk.get_bone_rest(ids[1]).origin.length()
	var leg := sk.get_bone_rest(ids[2]).origin.length()
	var direction := (target-hip).normalized()
	var reach := clampf(hip.distance_to(target),absf(femur-leg)+.003,femur+leg-.001)
	var bend_dir := (Vector3.BACK-direction*Vector3.BACK.dot(direction)).normalized()
	var along := (femur*femur-leg*leg+reach*reach)/(2.0*reach)
	var knee := hip+direction*along+bend_dir*sqrt(maxf(.0,femur*femur-along*along))
	aim(sk,ids[0],ids[1],knee)
	aim(sk,ids[1],ids[2],hip+direction*reach)
	var shin := sk.get_bone_global_pose(ids[1]).basis.orthonormalized()
	var sole := Basis(Vector3.RIGHT,toe)*sk.get_bone_global_rest(ids[2]).basis.orthonormalized()
	sk.set_bone_pose_rotation(ids[2],(shin.inverse()*sole).get_rotation_quaternion().normalized())
