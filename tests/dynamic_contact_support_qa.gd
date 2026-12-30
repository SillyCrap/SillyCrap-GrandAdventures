extends SceneTree
const CONTACT=preload("res://scripts/visual/motion_contact_lease.gd")
const OVERDRIVE=preload("res://scripts/visual/casey_overdrive.gd")
var checks:=0
var failed:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)
	else:print("PASS ",label)
func _initialize():
	call_deferred("go")
func add_floor(moving:bool,at:Vector3,size:Vector3)->StaticBody3D:
	var floor_body:StaticBody3D=AnimatableBody3D.new() if moving else StaticBody3D.new()
	if moving:floor_body.sync_to_physics=false
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	shape.shape=box
	floor_body.add_child(shape)
	root.add_child(floor_body)
	floor_body.position=at
	return floor_body
func tick(body:CharacterBody3D):
	await physics_frame
	body.velocity.y=-1.0
	body.move_and_slide()
func ray(body:CharacterBody3D,at:Vector3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.4,at-Vector3.UP*.4)
	query.exclude=[body.get_rid()]
	return body.get_world_3d().direct_space_state.intersect_ray(query)
func go():
	var stage:=add_floor(true,Vector3(0,-.1,0),Vector3(4,.2,4))
	var other:=add_floor(true,Vector3(6,-.1,0),Vector3(4,.2,4))
	var stationary:=add_floor(false,Vector3(-6,-.1,0),Vector3(4,.2,4))
	var body:=CharacterBody3D.new()
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.16
	capsule.height=.5
	shape.shape=capsule
	shape.position.y=.25
	body.add_child(shape)
	root.add_child(body)
	body.position.y=.2
	var model=load("res://assets/models/folk/casey_overdrive.glb").instantiate()
	body.add_child(model)
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var overdrive=OVERDRIVE.new()
	overdrive.active=false
	overdrive.footing.animator=anim
	sk.add_child(overdrive)
	var foot=overdrive.footing
	anim.play("idle")
	anim.advance(0.0)
	check(sk.get_bone_count()==78 and foot._tips.size()==4,"authentic Casey 78-bone model and four rim mappings")
	for i in 40:await tick(body)
	var hit=ray(body,body.global_position)
	check(body.is_on_floor() and hit.get("collider")==stage,"native CharacterBody grounded on moving support")
	check(CONTACT.grounded_surface(body,hit),"exact moving support admitted")
	check(not CONTACT.grounded_surface(body,ray(body,Vector3(6,0,0))),"unrelated moving support rejected")
	check(CONTACT.grounded_surface(body,ray(body,Vector3(-6,0,0))),"stationary floor retained")
	var lease=CONTACT.new()
	check(lease.capture(hit),"actual collider contact captured")
	stage.position+=Vector3(.1,.04,0)
	stage.rotation.z=.06
	var live:Dictionary=lease.read()
	check(not live.is_empty() and absf(live.delta.x-.1)<.02 and absf(live.delta.y-.04)<.02,"same transformed contact follows translation")
	check(not live.is_empty() and live.normal.dot(stage.global_basis.y.normalized())>.999,"transformed surface normal follows rotation")
	check(not live.is_empty() and absf(live.plane.distance_to(live.point))<.00001,"live plane contains transformed point")
	stage.rotation.z=.8
	check(lease.read().is_empty(),"unsampled sharp rotation rejected")
	stage.rotation.z=.06
	stage.position.x+=2.0
	check(lease.read().is_empty(),"unsampled teleport rejected")
	stage.position=Vector3(0,-.1,0)
	stage.rotation=Vector3.ZERO
	body.position=Vector3(0,.2,0)
	for i in 40:await tick(body)
	foot.sample(body,sk,Vector3.ZERO,1.0/60,false)
	print("initial ",foot._valid," y ",body.position.y," grounded ",body.is_on_floor())
	check(foot._valid==15 and foot._contacts.all(func(c):return c.moving),"real Casey four feet lease exact support")
	overdrive.blend=.9
	overdrive.supported=false
	overdrive.drive=0.0
	overdrive._process_modification_with_delta(1.0/60)
	check(overdrive.blend==0.0 and overdrive.face_plant==0.0,"existing modifier exits chin skid before ride pose")
	var differences:=0
	var unchanged:=0
	var accepted:=0
	var worst:=0.0
	# Native animated feet plus changing moving deck. Read the contact again
	# during the visual pose after a small independent moving-support transform.
	for i in 90:
		stage.position.y=-.1+.018*sin(i*.09)
		stage.rotation.z=.055*sin(i*.07)
		await tick(body)
		anim.play("walk")
		anim.advance(1.0/60)
		foot.sample(body,sk,Vector3.FORWARD,1.0/60,false)
		if foot._valid==15:accepted+=1
		var before=sk.get_bone_global_pose(foot._tips[0]).origin
		var body_before:=body.global_transform
		var velocity_before:=body.velocity
		overdrive._process_modification_with_delta(1.0/60)
		if body_before==body.global_transform and velocity_before==body.velocity:unchanged+=1
		var after=sk.get_bone_global_pose(foot._tips[0]).origin
		if before.distance_to(after)>.0002:differences+=1
		for h in [foot._height.x,foot._height.y,foot._height.z,foot._height.w]:
			worst=maxf(worst,absf(h))
	print("samples ",accepted," poses adjusted ",differences," max correction ",worst)
	check(accepted>=75,"moving sloped deck leased during native walk")
	check(differences>=20 and worst<=.115001,"adaptive hoof solve changes authentic animation within reach")
	check(unchanged==90,"visual solve never changes gameplay root or velocity")
	body.position=Vector3(0,3,0)
	await tick(body)
	check(not body.is_on_floor() and not CONTACT.grounded_surface(body,hit),"airborne body cannot lease old moving hit")
	foot.active=false
	foot.pose(sk)
	check(foot._valid==0 and foot._contacts.all(func(c):return not c.moving),"inactive animation clears contact targets")
	var other_hit:=ray(body,Vector3(6,0,0))
	check(lease.capture(other_hit),"second independent lease captured")
	other.queue_free()
	check(lease.read().is_empty(),"queued-for-deletion support invalidates before next visual tick")
	await process_frame
	check(lease.read().is_empty(),"freed support stays invalid")
	print("RESULT ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
