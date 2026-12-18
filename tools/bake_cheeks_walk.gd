extends SceneTree
## Offline Cheeks-only two-bone plant bake. Keeps clip timing and all other tracks.
## godot --headless --path . --script res://bake_cheeks_walk.gd
const COUNT := 52
const STANCE := 0.54
const REACH := 0.091
const LIFT := 0.048

func _initialize()->void: run.call_deferred()
func run()->void:
	var actor:= (load("res://assets/models/folk/cheeks.glb") as PackedScene).instantiate()
	root.add_child(actor)
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play("walk")
	ap.advance(0.)
	var src:=ap.get_animation("walk")
	var dst:=src.duplicate() as Animation
	dst.loop_mode=Animation.LOOP_LINEAR
	var ids:Array[PackedInt32Array]=[]
	var channels:Array[PackedInt32Array]=[]
	var samples:Array=[]
	for side in ["L","R"]:
		var limbs:PackedInt32Array=[]
		var tracks:PackedInt32Array=[]
		for tag in ["thigh.","shin.","foot."]:
			var bone:String=tag+side;var ix:=sk.find_bone(bone)
			assert(ix>=0);limbs.append(ix)
			var found:=-1
			for j in dst.get_track_count():
				if dst.track_get_type(j)==Animation.TYPE_ROTATION_3D and dst.track_get_path(j).get_concatenated_subnames()==bone:found=j;break
			assert(found>=0)
			tracks.append(found)
			while dst.track_get_key_count(found)>0:dst.track_remove_key(found,0)
		ids.append(limbs);channels.append(tracks);samples.append([])
	for i in COUNT:
		var u:=float(i)/COUNT
		var t:=src.length*u
		ap.seek(t,true);sk.force_update_all_bone_transforms()
		for leg in 2:
			var joints:PackedInt32Array=ids[leg]
			var top:=sk.get_bone_global_pose(joints[0])
			var knee:=sk.get_bone_global_pose(joints[1])
			var ankle:=sk.get_bone_global_pose(joints[2])
			var l1:=top.origin.distance_to(knee.origin);var l2:=knee.origin.distance_to(ankle.origin)
			var phase:=fposmod(u+(0.75 if leg==0 else 0.25),1.)
			var out:=phase<STANCE
			var k:=phase/STANCE if out else (phase-STANCE)/(1.-STANCE)
			# Near-linear footprint sweep in stance, continuous curve across liftoff.
			var sweep:=lerpf(REACH,-REACH,k) if out else lerpf(-REACH,REACH,smoothstep(0.,1.,k))
			var arc:=0. if out else LIFT*pow(sin(PI*k),1.35)
			var neutral_x:float = (-0.110 if leg==0 else 0.110)
			var target:=Vector3(neutral_x,0.125+arc,0.014+sweep)
			# Do not stretch a bone. Reach is bounded by rigid segment lengths.
			var ray:=target-top.origin
			var easy_reach:=l1+l2-.013
			var over:=maxf(0.,ray.length()-easy_reach)
			var d:=maxf(absf(l1-l2)+.001,minf(ray.length(),easy_reach)+.012*(1.-exp(-over/.012)))
			var dir:=ray.normalized()
			target=top.origin+dir*d
			var pole:=Vector3(0.,0.,1.)
			pole=(pole-dir*pole.dot(dir)).normalized()
			var leg_along:=(l1*l1+d*d-l2*l2)/(2.*d)
			var leg_perp:=sqrt(maxf(0.,l1*l1-leg_along*leg_along))
			var solved_knee:=top.origin+dir*leg_along+pole*leg_perp
			var hip_new:=Basis(Quaternion((knee.origin-top.origin).normalized(),(solved_knee-top.origin).normalized()))*top.basis
			var shin_new:=Basis(Quaternion((ankle.origin-knee.origin).normalized(),(target-solved_knee).normalized()))*knee.basis
			var hip_parent:=sk.get_bone_global_pose(sk.get_bone_parent(joints[0])).basis
			var keys:Array[Quaternion]=[
				(hip_parent.inverse()*hip_new).get_rotation_quaternion(),
				(hip_new.inverse()*shin_new).get_rotation_quaternion(),
				(shin_new.inverse()*ankle.basis).get_rotation_quaternion(),
			]
			if i==0:print("CHEEKS_RIG ",leg," lower/upper=",l1,"/",l2," pos=",top.origin," ",knee.origin," ",ankle.origin)
			samples[leg].append(keys)
	for leg in 2:
		# Near maximum reach the knee has less leverage. A wrapped quaternion
		# filter softens those short high-angle moments; do not filter the body.
		for pass_i in 5:
			var filtered:Array=[]
			for i in COUNT:
				var p:Array=samples[leg][posmod(i-1,COUNT)]
				var q:Array=samples[leg][i]
				var r:Array=samples[leg][(i+1)%COUNT]
				var frame:Array[Quaternion]=[]
				for k in 3:
					var turn:float=rad_to_deg(maxf(q[k].angle_to(p[k]),q[k].angle_to(r[k])))
					var weight:=0.75*smoothstep(4.0,18.0,turn)
					frame.append(q[k].slerp(p[k].slerp(r[k],0.5),weight).normalized())
				filtered.append(frame)
			samples[leg]=filtered
		for i in COUNT+1:
			for k in 3:
				dst.rotation_track_insert_key(channels[leg][k],src.length*float(i)/COUNT,samples[leg][i%COUNT][k])
	assert(ResourceSaver.save(dst,"res://animations/walk/cheeks.res",ResourceSaver.FLAG_COMPRESS)==OK)
	actor.free()
	quit()
