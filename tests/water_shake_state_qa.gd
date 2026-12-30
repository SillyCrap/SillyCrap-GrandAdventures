extends SceneTree
## Lightweight finite-state checks, no assets or full world needed.
const STATE:=preload("res://scripts/visual/water_shake_state.gd")
const CONTACT:=preload("res://scripts/visual/water_shake_contact.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func advance(s,secs:float,hz:int,wet:bool,mist:bool,permit:bool,idle:bool,running:bool)->int:
	var events:=0
	for i in roundi(secs*hz):
		if s.step(1.0/hz,wet,mist,permit,idle,running)!=STATE.NONE:events+=1
	return events
func trial(hz:int)->void:
	var label:=" @%d"%hz
	var s=STATE.new()
	advance(s,.09,hz,true,false,true,false,false)
	check(advance(s,.5,hz,false,false,true,true,false)==0 and s.pending==0.0,"brief wet touch not an exit"+label)
	advance(s,.33,hz,true,false,true,false,false)
	check(s.water_seen and s.mode==STATE.NONE,"real confirmed wet contact, no shake while wading"+label)
	check(advance(s,.40,hz,false,false,true,false,false)==0 and s.pending>0.0,"dry exit waits until ordinary idle"+label)
	check(advance(s,.20,hz,false,false,true,true,false)==1 and s.mode==STATE.FULL and s.serial==1,"one full reaction on later idle"+label)
	s.step(1.0/hz,false,false,true,false,false)
	check(s.mode==STATE.NONE and advance(s,3.0,hz,false,false,true,true,false)==0,"movement cancels without restart"+label)
	advance(s,.35,hz,true,false,true,false,false)
	advance(s,.12,hz,false,false,true,true,false)
	advance(s,.08,hz,true,false,true,false,false)
	check(advance(s,.5,hz,false,false,true,true,false)==1 and s.serial==2,"shore jitter preserves one wet episode"+label)
	s.step(1.0/hz,false,false,false,true,false)
	check(s.mode==STATE.NONE and s.pending==0.0 and advance(s,2.5,hz,false,false,true,true,false)==0,"authored action interrupts and clears pending"+label)
	var mist=STATE.new()
	check(advance(mist,.40,hz,false,true,true,true,false)==0,"standing in mist does not trigger run reaction"+label)
	check(advance(mist,.24,hz,false,true,true,false,true)==1 and mist.mode==STATE.MIST,"run in actual mist yields one micro reaction"+label)
	check(advance(mist,3.0,hz,false,true,true,false,true)==0 and mist.serial==1,"continuous plume never loops"+label)
	advance(mist,.8,hz,false,true,false,false,false)
	check(advance(mist,.4,hz,false,true,true,false,true)==0,"interruption still requires real exit to rearm"+label)
	advance(mist,.8,hz,false,false,true,false,true)
	check(advance(mist,.25,hz,false,true,true,false,true)==1 and mist.serial==2,"new plume contact rearms after real exit"+label)
	check(advance(mist,1.0,hz,true,true,true,false,true)==0 and mist.mode==STATE.NONE,"wading never combines with mist shake"+label)
	var second=STATE.new()
	check(second.serial==0 and second.mode==STATE.NONE and mist.serial==2,"each actor owns independent serial/state"+label)
func run()->void:
	for hz in [30,60,120]:trial(hz)
	# Actual particle-property geometry, no guessed radial proximity.
	var m:=CPUParticles3D.new()
	m.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(.4,.3,.7)
	m.direction=Vector3.RIGHT
	m.gravity=Vector3.ZERO
	m.initial_velocity_min=3.8;m.initial_velocity_max=4.2
	m.lifetime=2.0;m.spread=15.0
	var q:=QuadMesh.new();q.size=Vector2(1.0,1.0);m.mesh=q
	check(not CONTACT.local_plume_sample(m,Vector3(4.0,0.0,0.0)).is_empty(),"directional real plume admits travelled particle core")
	check(CONTACT.local_plume_sample(m,Vector3(-4.0,0.0,0.0)).is_empty(),"same distance upstream is not mist")
	check(CONTACT.local_plume_sample(m,Vector3(4.0,0.0,9.0)).is_empty(),"sideways outsider is not mist")
	m.free()
	print("WATER SHAKE STATE QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
