extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var floor := StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(12,1,100)
	col.shape=box
	col.position.y=-.50
	floor.add_child(col)
	root.add_child(floor)
	var p=load("res://scripts/pet.gd").new()
	p.setup(Characters.named("Casey"),"p1")
	p.controlled=true
	root.add_child(p)
	p.global_position=Vector3(0,.12,-30)
	p.facing=Vector3.BACK
	p.model_root.rotation.y=0.0
	p.prev_yaw=0.0
	var sk:Skeleton3D=p._casey_overdrive.get_skeleton()
	var ids:=PackedInt32Array()
	for name in ["forecoffin.L","forecoffin.R","hindcoffin.L","hindcoffin.R"]:
		ids.append(sk.find_bone(name))
	var local: Array[Vector3] = []
	for i in 4:
		var r:=sk.get_bone_global_rest(ids[i])
		local.append(r.affine_inverse()*Vector3(r.origin.x,.003,r.origin.z+.015))
	print("CASEY YZ SCALE ",sk.global_basis.z.length()," speed ",p.speed)
	var last:=PackedFloat32Array([0.,0.,0.,0.])
	var prev_active:=[false,false,false,false]
	var ok := true
	for speed in [.34,.89]:
		p.forced={"move":Vector3.BACK*float(speed)}
		var total:=0.0
		var signed:=0.0
		var person:=0.0
		var count:=0
		var max_gap:=0.0
		for i in 156:
			await physics_frame
			await process_frame
			var len:float=maxf(.01,p.anim.current_animation_length)
			var t:float=p.anim.current_animation_position/len
			var vx:float=p.velocity.length()
			for j in 4:
				var onset:float=(.25 if j<2 else 0.0)+(.50 if j%2==1 else 0.0)
				var f:=fposmod(t-onset,1.0)
				var current:Vector3=sk.to_global(sk.get_bone_global_pose(ids[j])*local[j])
				var active: bool=i>38 and f>.16 and f<.42 and p.is_on_floor()
				if active and prev_active[j]:
					var d:=absf(current.z-last[j])*60.0
					total+=d
					signed+=(current.z-last[j])*60.0
					max_gap=maxf(d,max_gap)
					person+=vx
					count+=1
				last[j]=current.z
				prev_active[j]=active
		var ratio := total/maxf(.001,person)
		print("CASEY STANCE WORLD input ",speed," gait ",p.cur_anim," scale ",sk.global_basis.z.length()," rate ",p.anim.speed_scale," body mps ",person/maxi(count,1)," slip mps ",total/maxi(count,1)," max ",max_gap," samples ",count," slip ratio ",ratio," signed world slip ",signed/maxi(count,1))
		ok = ok and count>=65 and ratio<(.26 if speed<.50 else .15)
	print("CASEY GROUND PACE PASS" if ok else "CASEY GROUND PACE FAILED")
	quit(0 if ok else 1)
