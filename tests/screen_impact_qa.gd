extends SceneTree
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok:bool, label:String) -> void:
	checks+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func tick(n:int)->void:
	for i in n: await physics_frame
func run()->void:
	var floor_body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(100,2,100);shape.shape=box
	floor_body.position=Vector3(100,49,-250)
	floor_body.add_child(shape);root.add_child(floor_body)
	var p:Node3D=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").STARTERS[0],"p1_")
	var p2:Node3D=load("res://scripts/pet.gd").new();p2.setup(load("res://scripts/characters.gd").STARTERS[1],"p2_")
	p.position=Vector3(100,50.05,-250);p2.position=Vector3(108,50.05,-250)
	for q in [p,p2]:
		q.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
		root.add_child(q)
		q.set_physics_process(false)
	var v1:=SubViewport.new();v1.size=Vector2i(800,450);root.add_child(v1)
	var v2:=SubViewport.new();v2.size=Vector2i(420,700);root.add_child(v2)
	var c1:Node3D=load("res://scripts/pet_camera.gd").new().setup(p,"p1_");v1.add_child(c1);c1.cam.current=true
	var c2:Node3D=load("res://scripts/pet_camera.gd").new().setup(p2,"p2_");v2.add_child(c2);c2.cam.current=true
	c1.set_process(false);c2.set_process(false)
	await tick(5)
	var fx = c1._screen_impact
	var fx2 = c2._screen_impact
	check(fx.get_viewport()==v1 and fx2.get_viewport()==v2,"separate actual SubViewport canvas layers")
	# A real shoulder camera close behind, constrained by world geometry in production.
	# The fixture holds a known shot to exercise actual native projection and swept physical body.
	var torso:Vector3=fx._torso()
	var eye:Camera3D=c1.cam
	# SpringArm owns its children on physics ticks; detach only the fixture
	# lens to represent a camera braced against geometry.
	eye.reparent(v1)
	eye.current=true
	eye.top_level=true;eye.global_position=torso+Vector3(0,.35,.85);eye.look_at(torso);eye.force_update_transform()
	p.knocked(Vector3.BACK,true)
	check(fx.pending>0 and fx2.pending<=0,"actual hard PvP/knocked arms only the victim lens")
	await tick(16)
	check(fx.impacts==1 and fx.visible and fx2.impacts==0,"native ragdoll movement reaches private camera lens")
	check(not p.death_active,"nonlethal crack does not kill")
	p.hard_screen_impact.emit(Vector3.BACK*15.)
	check(fx.pending<=0 and fx.impacts==1,"cooldown suppresses repeated hard events")
	await tick(60)
	check(not fx.visible,"nonlethal crack clears")
	p.rig.stop_now()
	p.global_position=Vector3(100,50.05,-250);p.velocity=Vector3.ZERO
	fx.cooldown=0.;fx.rebase();await tick(2)
	torso=fx._torso();eye.top_level=true;eye.global_position=torso+Vector3(0,.35,.85);eye.look_at(torso);eye.force_update_transform()
	p.knocked(Vector3.FORWARD,true)
	check(fx.pending<=0,"real hard hit directed away cannot arm crack")
	p.rig.stop_now();p.velocity=Vector3.ZERO
	fx.cooldown=0.;fx.rebase()
	torso=fx._torso();eye.top_level=true;eye.global_position=torso+Vector3(0,.35,.85);eye.look_at(torso);eye.force_update_transform()
	p.knocked(Vector3.BACK,false)
	check(fx.pending<=0,"ordinary topple not a hard impact")
	p.rig.stop_now();p.velocity=Vector3.ZERO
	c1.menu_input_blocked=true
	p.hard_screen_impact.emit(Vector3.BACK*8.)
	check(fx.pending<=0,"menu blocked camera cannot arm")
	c1.menu_input_blocked=false
	p.rig.stop_now();p.velocity=Vector3.ZERO
	var base:Vector3=eye.global_position
	var forward:Vector3=eye.global_basis.z
	fx.initial_eye=eye.global_transform
	fx.initial_impulse=forward*5.
	var depth:=maxf(eye.near+.08,.12)+clampf(p.body_h*.22,.16,.44)
	var a:=base-forward*(depth+.15)
	var b:=base-forward*(depth-.10)
	check(fx.contact_uv(a,b,.025).is_finite(),"actual camera swept plane centered projection accepted")
	check(not fx.contact_uv(a,a,.025).is_finite(),"stationary torso / camera sweep cannot fake hit")
	check(not fx.contact_uv(b,a,.025).is_finite(),"moving away cannot hit")
	check(not fx.contact_uv(a+eye.global_basis.x*4.,b+eye.global_basis.x*4.,.025).is_finite(),"offscreen trajectory excluded")
	check(not fx.contact_uv(a,b+Vector3.BACK*5.,.025).is_finite(),"teleport/correction excluded")
	fx.initial_eye.basis=fx.initial_eye.basis.rotated(Vector3.UP,PI)
	check(not fx.contact_uv(a,b,.025).is_finite(),"camera turn cancels old impact path")
	# Actual door path arms only while directed toward lens; falling sign
	# flatten has no physical throw and must not crack.
	p.rig.stop_now();p.velocity=Vector3.ZERO
	torso=fx._torso();eye.top_level=true;eye.global_position=torso+Vector3(0,.35,.85);eye.look_at(torso);eye.force_update_transform()
	p.swatted(Vector3.BACK,8.)
	check(fx.pending>0,"fast real swatted door branch arms")
	p.rig.stop_now();p.velocity=Vector3.ZERO;fx.rebase();p.flattened()
	check(fx.pending<=0,"flattening sign does not pretend to throw at camera")
	# Verify actual fade state/rebase without manufacturing a gameplay death.
	# Real lethal branch integrated by companion patch; here test visual lifecycle.
	fx._begin(Vector2(.42,.53),true)
	p.death_active=true
	fx._process(1.0)
	check(fx.visible and fx.age==.85 and not fx.rebased,"fatal crack waits dark for actual checkpoint")
	c1.snap()
	fx._process(.40)
	check(not fx.visible and fx.rebased,"actual camera rebase releases fatal blackout")
	p.death_active=false
	check(fx2.impacts==0 and not fx2.visible,"second portrait viewport unaffected throughout")
	print("SCREEN IMPACT QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
