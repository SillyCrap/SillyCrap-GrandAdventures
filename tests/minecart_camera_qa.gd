extends SceneTree
## Actual minecart, authored track/tunnel meshes & collisions, real player
## and the camera used by Main in a shared SubViewport. No full world build.
## godot --headless --path . --fixed-fps 60 --script res://tests/minecart_camera_qa.gd
var fails := 0
var passes := 0
var pet
var camera
var wagon
var world: Node3D
var route_name := ""
var max_eye_step := 0.0
var max_eye_relative_step := 0.0
var max_origin_lag := 0.0
var max_pivot_error := 0.0
var blocked_eye_samples := 0
var eye_samples := 0
var dock_a := Vector3.INF
var dock_b := Vector3.INF
var rail_contact_gaps := 0
var max_fov_step := 0.0
var yaw_max_step := 0.0
var high_speed_frame_count := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
		print("CART CAMERA PASS ",route_name," ",label)
	else:
		fails += 1
		printerr("CART CAMERA FAIL ",route_name," ",label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func make_player(where: Vector3) -> void:
	pet = load("res://scripts/pet.gd").new()
	pet.setup("stiffles","p1_")
	pet.position = where
	pet.forced = {"move":Vector3.ZERO}
	world.add_child(pet)
	var vp := SubViewport.new()
	vp.size = Vector2i(640,360)
	vp.world_3d = world.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.add_child(vp)
	camera = load("res://scripts/pet_camera.gd").new().setup(pet,"p1_")
	vp.add_child(camera)
	camera.cam.current = true
	camera.set_view(1)
	camera.snap()

func station_position(cart: AnimatableBody3D, sign_: float) -> Vector3:
	var side := cart.global_basis.x.normalized()
	var where := cart.global_position+side*2.18*sign_
	var q := PhysicsRayQueryParameters3D.create(where+Vector3.UP*1.3,where-Vector3.UP*2,1,[cart.get_rid()])
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else Vector3.INF

func hop(where:Vector3,mounting:bool,cart:AnimatableBody3D)->bool:
	# Set the one-shot press inside a physics_frame callback, then leave
	# it held for one actual Pet physics update before replacing steering.
	await physics_frame
	pet.forced={"move":Vector3.ZERO,"jump":true,"hold":false}
	await physics_frame
	for tick in 140:
		var delta:Vector3=(where-pet.global_position).slide(Vector3.UP)
		var vel:Vector3=pet.velocity.slide(Vector3.UP)
		var steer:Vector3=(delta*.85-vel*.075).limit_length(.82)
		pet.forced={"move":steer,"hold":false}
		if tick>16 and pet.is_on_floor() and delta.length()<(.105 if mounting else .43) and (pet.global_position.y<where.y+.87 if mounting else absf(pet.global_position.y-where.y)<.42 and pet.global_position.distance_to(cart.global_position)>1.72):
			pet.forced={"move":Vector3.ZERO}
			await frames(2)
			return true
		await physics_frame
	pet.forced={"move":Vector3.ZERO}
	return false

func ride() -> bool:
	var cart: AnimatableBody3D = wagon._cart
	var where := dock_a if dock_a.is_finite() else station_position(cart,1.)
	if not where.is_finite():
		check(false,"physical boarding platform not found")
		return false
	make_player(where+Vector3.UP*.08)
	await frames(12)
	if not pet.is_on_floor():
		check(false,"real player grounded on platform")
		return false
	if not await hop(cart.global_position,true,cart):
		check(false,"physical jump aboard failed at %s to %s" % [pet.global_position,cart.global_position])
		return false
	check(true,"real player physically hopped aboard")
	var previous_eye:Vector3 = camera.cam.global_position
	var previous_relative:Vector3 = previous_eye-pet.global_position
	var previous_fov:float = camera.cam.fov
	var previous_yaw:float = camera.yaw
	var previous_rider:Vector3=pet.global_position
	var peak_rider_step:=0.
	var peak_rider_dist:=0.
	var worst_dist:=0.
	var clearance:=PhysicsShapeQueryParameters3D.new()
	var sphere:=SphereShape3D.new();sphere.radius=.20
	clearance.shape=sphere
	clearance.exclude=[pet.get_rid()]
	clearance.collision_mask=camera.arm.collision_mask
	var manual_start:=false
	var manual_at:float=0.0
	var manual_done:=false
	var manual_after:=0.0
	for tick in 10000:
		await process_frame
		var eye:Vector3 = camera.cam.global_position
		var relative:Vector3 = eye-pet.global_position
		# Exercise the real manual camera action during the shorter
		# rail journey; unlike scripted tracking it must keep the chosen
		# angle after the right stick/button is released.
		if route_name=="falls" and wagon.is_traveling and wagon._distance>90. and not manual_start:
			manual_start=true
			manual_at=camera.yaw
			Input.action_press("p1_look_right")
		if manual_start and not manual_done and absf(angle_difference(manual_at,camera.yaw))>.35:
			Input.action_release("p1_look_right")
			manual_after=camera.yaw
			manual_done=true
		if wagon.is_traveling and wagon._speed>9.5:
			high_speed_frame_count+=1
			var rail:float = camera._rail_burst
			if rail<=.01 and wagon.anime_intensity()>.1:
				rail_contact_gaps+=1
			var step:=eye.distance_to(previous_eye)
			max_eye_step=maxf(max_eye_step,step)
			var rel_step:=relative.distance_to(previous_relative)
			if rel_step>max_eye_relative_step:
				max_eye_relative_step=rel_step
				worst_dist=wagon._distance
			max_origin_lag=maxf(max_origin_lag,camera.global_position.distance_to(pet.global_position+Vector3.UP*camera.pivot_h))
			# process_frame is emitted before camera._process. The live raw
			# Pet can already be one/two ticks ahead; distinguish that expected
			# sampling latency from residual offset at the rendered anchor.
			if camera._rail_follow_at.is_finite():
				var wanted:Vector3=camera._rail_follow_at+Vector3.UP*(camera.pivot_h+camera._rail_mix*.24)+camera.ahead
				max_pivot_error=maxf(max_pivot_error,camera.global_position.distance_to(wanted))
			if tick%12==0:
				clearance.transform=Transform3D(Basis.IDENTITY,eye)
				eye_samples+=1
				if not world.get_world_3d().direct_space_state.intersect_shape(clearance,1).is_empty():
					blocked_eye_samples+=1
			max_fov_step=maxf(max_fov_step,absf(camera.cam.fov-previous_fov))
			yaw_max_step=maxf(yaw_max_step,absf(angle_difference(camera.yaw,previous_yaw)))
			peak_rider_step=maxf(peak_rider_step,pet.global_position.distance_to(previous_rider))
		previous_eye=eye
		previous_relative=relative
		previous_fov=camera.cam.fov
		previous_yaw=camera.yaw
		previous_rider=pet.global_position
		peak_rider_dist=maxf(peak_rider_dist,pet.global_position.distance_to(cart.global_position))
		if pet.global_position.distance_to(cart.global_position)>2.25 or pet.fainted:
			check(false,"rider lost at distance %.2f, pet %s wagon %s" % [wagon._distance,pet.global_position,cart.global_position])
			return false
		if wagon.trips>0 and wagon.current_stop==1:
			check(true,"entire native ridden route arrived, length %.2f m" % wagon._len)
			break
		if tick==9999:
			check(false,"cart arrived before timeout")
			return false
	Input.action_release("p1_look_right")
	print("CART CAMERA METRICS ",route_name," high_frames=",high_speed_frame_count," contact_gaps=",rail_contact_gaps," max_origin_lag=",max_origin_lag," render_pivot_error=",max_pivot_error," blocked_eye_samples=",blocked_eye_samples,"/",eye_samples," max_eye_step=",max_eye_step," max_relative_step=",max_eye_relative_step," worst_dist=",worst_dist," max_fov_step=",max_fov_step," yaw_max_step=",yaw_max_step," rider_step=",peak_rider_step," rider_dist=",peak_rider_dist)
	check(high_speed_frame_count>60,"express speed with natural rider physics exercised")
	check(rail_contact_gaps<=2,"no false rail contact dropouts in express movement")
	check(max_origin_lag<1.20 and max_pivot_error<.18,"camera origin stays at the rider's rendered anchor (not metres behind)")
	check(eye_samples>5 and blocked_eye_samples==0,"native lens clearance sphere stays outside actual tunnel colliders")
	check(max_eye_relative_step<.75,"no large camera-only step relative to the ridden character")
	check(max_eye_step<1.0,"absolute eye displacement is continuous")
	check(max_fov_step<1.5,"lens changes continuously at speed")
	check(yaw_max_step<.12,"automatic shot changes smoothly at curves")
	if route_name=="falls":
		check(manual_done and absf(angle_difference(camera.yaw,manual_after))<.025,"real rail manual look remains fixed after release rather than fighting it")
	await frames(15)
	where=dock_b if dock_b.is_finite() else station_position(cart,1.)
	if not where.is_finite():
		check(false,"physical destination platform not found")
		return false
	if not await hop(where,false,cart):
		check(false,"physical dismount failed at %s to %s" % [pet.global_position,where])
		return false
	check(true,"real player physically dismounted")
	await frames(20)
	return true

func run() -> void:
	world=Node3D.new()
	root.add_child(world)
	route_name=OS.get_environment("CART_CAMERA_ROUTE")
	if route_name=="falls":
		var rail=load("res://scripts/high_lake_rail_crossing.gd").new().build()
		world.add_child(rail)
		wagon=rail.shuttle
		# Exact boarding platform, wider than the narrow rail deck.
		dock_a=rail.boards[0]
		dock_b=rail.boards[1]
		await frames(3)
	else:
		route_name="descent"
		var bores=load("res://scripts/jade_bores.gd")
		var descent=load("res://scripts/jade_long_line.gd").new().build(bores.DESCENT,Color("6af4bf"),3)
		world.add_child(descent)
		var points:PackedVector3Array=descent.track.duplicate()
		for j in points.size():
			points[j].y+=.065
		wagon=load("res://scripts/jade_shuttle_cart.gd").new().build(points,Vector3.INF,Vector3.INF,true)
		world.add_child(wagon)
		wagon.enable_dispatch()
		await frames(3)
	await ride()
	world.queue_free()
	await process_frame
	print("CART CAMERA QA ",passes," passed ",fails," failed")
	quit(int(fails>0))
