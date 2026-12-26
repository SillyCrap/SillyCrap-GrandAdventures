extends SceneTree
## Run after the coordinated lethal impact source has been integrated.
var checks:=0
var failures:=0
func _initialize(): run.call_deferred()
func check(ok:bool, msg:String)->void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",msg)
func tick(n:int)->void:
	for _i in n:await physics_frame
func run()->void:
	var game:=root.get_node("Game")
	game.reset()
	var start:=Vector3(100,50.05,-250)
	var checkpoint:=Vector3(110,50.05,-250)
	game.set_checkpoint(checkpoint,1)
	var f:=StaticBody3D.new()
	var s:=CollisionShape3D.new()
	var b:=BoxShape3D.new();b.size=Vector3(100,2,100);s.shape=b
	f.position=start-Vector3.UP*1.05;f.add_child(s);root.add_child(f)
	var p:Node3D=load("res://scripts/pet.gd").new()
	p.setup(load("res://scripts/characters.gd").STARTERS[0],"p1_")
	p.position=start
	p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
	root.add_child(p);p.set_physics_process(false)
	var v:=SubViewport.new();v.size=Vector2i(800,450);root.add_child(v)
	var c:Node3D=load("res://scripts/pet_camera.gd").new().setup(p,"p1_")
	v.add_child(c);c.set_process(false);c.cam.current=true
	await tick(3)
	var fx=c._screen_impact
	var eye:Camera3D=c.cam;eye.reparent(v);eye.current=true
	var torso:Vector3=fx._torso()
	eye.global_position=torso+Vector3(0,.12,.68);eye.look_at(torso);eye.force_update_transform()
	var begun:bool=p.die(Vector3.BACK*1.4,true,"snow")
	check(begun and p.death_active and is_instance_valid(p.death_rig),"real accepted hard death builds complete ragdoll")
	check(fx.pending>0 and not p.death_impact_kind.is_empty(),"hard death arms actual lens and world fallback")
	p.set_physics_process(true)
	await tick(18)
	check(fx.impacts==1 and fx.lethal,"actual death ragdoll sweeps into lens before world impact")
	check(p.death_impact_kind.is_empty() and not p.death_impact_shown,"screen death claims alternate gag and suppresses duplicate world splat")
	var elapsed:=0
	while p.death_active and elapsed<240:
		await tick(1);elapsed+=1
	check(not p.death_active and p.global_position.distance_to(checkpoint)<2.,"actual checkpoint recovery after screen impact")
	await tick(30)
	check(not fx.visible,"real checkpoint rebase fades lens out")
	print("SCREEN IMPACT LETHAL QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
