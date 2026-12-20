extends SceneTree

const FEET := ["BL_hoof","FL_hoof","BR_hoof","FR_hoof"]
const STEPS := 160

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("LARRY GAIT FAIL: ",why)
		quit(1)
	return ok

func wait_ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 480:
		if game.is_processing() and game.pause!=null: break
		await process_frame
	if not check(game.pause!=null and game.is_processing(),"Main setup"):return
	game.start(0,0)
	var first = game.player(1)
	var second = game.join(2,1)
	if not check(first and second and game.play_as(first,"Larry") and game.play_as(second,"Stiffles"),"local character setup"):return
	var p=first.pet
	var q=second.pet
	var center := Vector3(75,260.5,65)
	var floor := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size=Vector3(90,1,48)
	collision.shape=slab
	floor.add_child(collision)
	floor.position=center-Vector3.UP*.5
	game.add_child(floor)
	p.global_position=center+Vector3(-22,.15,-4)
	q.global_position=center+Vector3(-22,.15,4)
	p.velocity=Vector3.ZERO
	q.velocity=Vector3.ZERO
	p.facing=Vector3.RIGHT
	q.facing=Vector3.RIGHT
	p.forced={"move":Vector3.ZERO}
	q.forced={"move":Vector3.ZERO}
	await wait_ticks(20)
	if not check(p.is_on_floor() and q.is_on_floor(),"settled floor"):return
	var sk: Skeleton3D = p.rig.sk
	var scarf := p.model.find_child("LarryDetachedScarf",true,false) as MeshInstance3D
	var cloth: Node3D = scarf.get_node_or_null("LarryClothSolver") if scarf else null
	if not check(scarf != null and cloth != null and scarf.skin != null,
			"separate scarf has no live cloth solver on the playable rig"):return
	if not check(q.model.find_child("LarryClothSolver",true,false) == null,
			"cloth solver incorrectly attached to Stiffles"):return
	var resets: int = cloth.reset_count
	var ap: AnimationPlayer = p.anim
	var stock := AnimationLibrary.new()
	stock.add_animation("walk",load("res://animations/walk/larry.res"))
	ap.add_animation_library("stock",stock)
	var pads := pad_samples(p.model,sk)
	if not check(pads[0].size()>20 and pads[1].size()>20 and pads[2].size()>20 and pads[3].size()>20,"weighted-pad geometry missing"):return
	var before := stride(sk,ap,pads,"stock/walk",sk.to_local(p.global_position).y)
	var walk := stride(sk,ap,pads,"walk",sk.to_local(p.global_position).y)
	var pace := stride(sk,ap,pads,"run",sk.to_local(p.global_position).y)
	print("LARRY STOCK WALK ",before)
	print("LARRY NATIVE WALK ",walk)
	print("LARRY NATIVE PACE ",pace)
	if not check(walk.contact_error<.025
			and pace.contact_error<.060 and walk.lift>.041 and pace.lift>.068
			and walk.lag.x>=.05 and walk.lag.x<=.15 and walk.lag.y>=.05 and walk.lag.y<=.15
			and pace.lag.x>.01 and pace.lag.x<.12 and pace.lag.y>.01 and pace.lag.y<.12,
			"weighted pad placement, swing clearance or lateral timing failed"):return
	ap.remove_animation_library("stock")
	var basis: Basis = p.global_transform.basis
	var saved: Transform3D=p.col.transform
	var q_start: Vector3=q.global_position
	p.forced={"move":Vector3.RIGHT*.38}
	var walked:=0
	for i in 54:
		await physics_frame
		if p.cur_anim=="walk":walked+=1
	p.forced={"move":Vector3.RIGHT}
	var ran:=0
	for i in 40:
		await physics_frame
		if p.cur_anim=="run":ran+=1
	if not check(walked>40 and ran>30 and p.global_transform.basis.is_equal_approx(basis)
			and p.col.transform.is_equal_approx(saved) and q.global_position.distance_to(q_start)<.06,
			"normal movement, collider or split-screen isolation changed"):return
	p.forced={"move":Vector3.RIGHT*.28,"action":true,"action_held":true}
	await wait_ticks(18)
	if not check(p.scooting and p.cur_anim=="scoot","stock butt scoot not active"):return
	p.forced={"move":Vector3.ZERO}
	await wait_ticks(18)
	if not check(not p.scooting and p.col.transform.is_equal_approx(saved),"scoot stand-up failed"):return
	p.forced={"move":Vector3.RIGHT,"action":true,"action_held":true}
	await wait_ticks(3)
	p.forced={"move":Vector3.RIGHT,"action_held":false}
	await wait_ticks(6)
	if not check(p.glide>0 and (p.cur_anim=="leap" or p.cur_anim=="air") and scarf.visible and is_instance_valid(cloth),
			"stock fart glide or detached scarf lost"):return
	p.global_position += Vector3(9,0,0)
	await wait_ticks(3)
	if not check(cloth.reset_count > resets,"cloth did not reseat on a world-position reset"):return
	print("LARRY GAIT PASS walk=",walked," run=",ran," butt scoot/glide/scarf retained")
	quit()


func pad_samples(model: Node3D, sk: Skeleton3D) -> Array[Array]:
	var stores: Array[Array] = [[],[],[],[]]
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mesh.skin or mesh.name == &"LarryDetachedScarf":continue
		for i in mesh.mesh.get_surface_count():
			var a:=mesh.mesh.surface_get_arrays(i)
			if a[Mesh.ARRAY_BONES]==null:continue
			var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var joints:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var width:=joints.size()/verts.size()
			var binds:=PackedInt32Array()
			for j in mesh.skin.get_bind_count():
				var k:=sk.find_bone(mesh.skin.get_bind_name(j))
				binds.append(k if k>=0 else mesh.skin.get_bind_bone(j))
			for j in verts.size():
				for k in width:
					var src:=joints[j*width+k]
					var b:=binds[src]
					if b<0 or weights[j*width+k]<.52:continue
					var id:=FEET.find(String(sk.get_bone_name(b)))
					if id<0:continue
					var mark:=mesh.skin.get_bind_pose(src)*verts[j]
					if (sk.get_bone_global_rest(b)*mark).y>sk.get_bone_global_rest(b).origin.y-.018:continue
					stores[id].append([mark,b])
	return stores


func stride(sk: Skeleton3D,ap: AnimationPlayer,pads: Array[Array],key: String, floor_y: float) -> Dictionary:
	var clip:=ap.get_animation(key)
	ap.play(key)
	var low:Array[PackedFloat32Array]=[[],[],[],[]]
	var rest:=PackedFloat32Array([INF,INF,INF,INF])
	for i in 4:
		for p in pads[i]:
			rest[i]=minf(rest[i],(sk.get_bone_global_rest(p[1])*p[0]).y)
	for step in STEPS:
		ap.seek(float(step)/STEPS*clip.length,true)
		for i in 4:
			var y:=INF
			for p in pads[i]:
				y=minf(y,(sk.get_bone_global_pose(p[1])*p[0]).y)
			low[i].append(y)
	var land:=PackedFloat32Array([0,0,0,0])
	var contact_error:=0.0
	var lift:=INF
	for i in 4:
		var lo:=INF
		var hi:=-INF
		for y in low[i]:
			lo=minf(lo,y)
			hi=maxf(hi,y)
		var cut:=lo+.022
		var airborne_peak: int = low[i].find(hi)
		# Only a crossing after the true airborne peak is a touchdown.
		# Do not mistake a short pad tip/release within stance for another step.
		for d in range(1,STEPS):
			var step:=posmod(airborne_peak+d,STEPS)
			if low[i][step]<=cut and low[i][posmod(step-1,STEPS)]>cut:
				land[i]=float(step)/STEPS
				break
		contact_error=maxf(contact_error,absf(lo-floor_y))
		lift=minf(lift,hi-lo)
	return {"contact_error":contact_error,"lift":lift,"land":Array(land),
		"lag":Vector2(fposmod(land[1]-land[0],1),fposmod(land[3]-land[2],1))}
