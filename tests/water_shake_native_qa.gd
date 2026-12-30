extends SceneTree
## Actual shipped Pet setup and native forced-input path on a scoped physical
## floor/pool and actual WaterFx mist source; not a full world/device test.
const STATE:=preload("res://scripts/visual/water_shake_state.gd")
const CONTACT:=preload("res://scripts/visual/water_shake_contact.gd")
const MOTION:=preload("res://scripts/visual/water_shake_motion.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func solid(parent:Node3D,at:Vector3,size_:Vector3)->StaticBody3D:
	var s:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	var b:=BoxShape3D.new();b.size=size_;c.shape=b
	s.add_child(c);s.position=at;parent.add_child(s)
	return s
func make(parent:Node3D,spec:Dictionary,at:Vector3,seat:int):
	var p=load("res://scripts/pet.gd").new()
	p.setup(spec,"p%d_"%seat)
	parent.add_child(p)
	p.global_position=at
	p.controlled=true
	p.next_fidget=10000.;p.next_idle_fart=10000.
	p.forced={"move":Vector3.ZERO}
	return p

func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	solid(stage,Vector3(0,-.5,0),Vector3(45,1,30))
	var defs:Array=Characters.STARTERS.duplicate()
	defs.append(Characters.SLUG)
	# Each authentic actual Pet mount must independently enroll; inspect
	# the real imported runtime skeleton rather than a dummy assumed rig.
	for d:Dictionary in defs:
		var p=make(stage,d,Vector3(-5,.20,-10),1)
		p.set_physics_process(false)
		var m=p._water_shake_motion
		var valid:=is_instance_valid(m)
		check(valid,d.name+" actual Pet attaches exact water motion")
		if valid:
			var sk:Skeleton3D=m.get_skeleton()
			check(m.profile==d.model and sk.get_bone_count()==MOTION.COUNTS[d.model] and m._rows.size()==MOTION.PROFILE[d.model].size(),d.name+" actual named imported joints fit")
			check(m.uses_authored==(d.model in ["stiffles","larry"]),d.name+" original native clip ownership")
			# One explicit peak pose sample: unchanged physical actor/collider,
			# no modification to any support bone local rotation or translation.
			var before:Array=[]
			for i in sk.get_bone_count():before.append([sk.get_bone_pose_rotation(i),sk.get_bone_pose_position(i)])
			var at:Vector3=p.global_position
			var velocity_before:Vector3=p.velocity
			m.state.mode=STATE.MIST
			m.state.age=.10
			m._last_frame=Engine.get_physics_frames()
			m._process_modification_with_delta(1.0/60.0)
			var head:=sk.find_bone("head")
			check(before[head][0].angle_to(sk.get_bone_pose_rotation(head))>.005,d.name+" actual additive head mist response")
			var untouched:=true
			for i in sk.get_bone_count():
				if sk.get_bone_name(i) in MOTION.LEGS or i==0:
					untouched=untouched and before[i][0].is_equal_approx(sk.get_bone_pose_rotation(i))
				untouched=untouched and before[i][1].is_equal_approx(sk.get_bone_pose_position(i))
			check(untouched and at==p.global_position and velocity_before==p.velocity,d.name+" no root, support, joint length or velocity edits")
		p.queue_free()
		await process_frame
	# Real water pool, distinct actual real honey pool, and no arbitrary
	# metadata injected into the actor by the fixture.
	stage.add_child(Liquid.pool({"kind":"water","filled":false,"radius":1.5,"deep":.26,"ragged":0.0,"at":Vector3(0,0,0)}))
	stage.add_child(Liquid.pool({"kind":"honey","radius":1.5,"deep":.26,"ragged":0.0,"at":Vector3(0,0,-5)}))
	var a=make(stage,Characters.STARTERS[0],Vector3(-3,.20,0.0),1)
	var peer=make(stage,Characters.STARTERS[1],Vector3(-3,.20,-5.0),2)
	await frames(30)
	check(a.is_on_floor() and peer.is_on_floor(),"actual Stiffles and Larry on native support")
	for p in [a,peer]:p.forced={"move":Vector3.RIGHT*.8}
	var seen_water:=false
	var seen_honey:=false
	for i in 220:
		await physics_frame
		seen_water=seen_water or a._water_shake_motion.state.water_seen
		seen_honey=seen_honey or (peer.has_meta(&"wading") and peer.global_position.x<1.5 and peer.global_position.x>-1.5)
		if a.global_position.x>2.1:a.forced={"move":Vector3.ZERO}
		if peer.global_position.x>2.1:peer.forced={"move":Vector3.ZERO}
		if a.global_position.x>1.8 and peer.global_position.x>1.8 and a.velocity.length()<.20 and peer.velocity.length()<.20:break
	var authored:=false
	for i in 100:
		await physics_frame
		authored=authored or (a.cur_anim=="shake" and a._water_shake_motion.state.mode==STATE.FULL)
	check(seen_water and seen_honey,"actual mapped actors crossed water and honey")
	check(a._water_shake_motion.state.serial==1 and a._water_shake_motion.droplet_events==1 and authored,"real exiting water triggers one native authored idle shake")
	check(peer._water_shake_motion.state.serial==0 and peer._water_shake_motion.droplet_events==0,"honey doesn't start water shake or affect other seat")
	# Actual live tagged WaterFx emitter without a pool. Two ordinary
	# matched Stiffles, only one runs through its physical mist envelope.
	var emitter:=WaterFx.splash(stage,Vector3(0,0,5),2.8,"water",Vector3.FORWARD,false)
	var second=make(stage,Characters.STARTERS[0],Vector3(-4,.20,10),3)
	a.global_position=Vector3(-4,.20,5.0);a.velocity=Vector3.ZERO
	a.forced={"move":Vector3.ZERO}
	await frames(30)
	var before:int=a._water_shake_motion.state.serial
	a.forced={"move":Vector3.RIGHT*.9,"sprint":true}
	second.forced={"move":Vector3.RIGHT*.9,"sprint":true}
	var mist_seen:=false
	var stride_seen:=false
	var roots:=0.0
	var vels:=0.0
	for i in 95:
		await physics_frame
		mist_seen=mist_seen or a._water_shake_motion.state.mode==STATE.MIST
		stride_seen=stride_seen or (a._water_shake_motion.state.mode==STATE.MIST and a.cur_anim in ["walk","run"])
		roots=maxf(roots,absf(a.global_position.x-second.global_position.x))
		vels=maxf(vels,a.velocity.distance_to(second.velocity))
	check(mist_seen and stride_seen and a._water_shake_motion.state.serial==before+1,"actual running through tagged mist preserves moving gait, one event")
	check(second._water_shake_motion.state.serial==0 and roots<.04 and vels<.04,"same input/physics unaltered, dry matched actor does not shake")
	a.forced={"move":Vector3.ZERO};second.forced={"move":Vector3.ZERO}
	emitter.queue_free()
	# Scoped actual visibility and line of sight, separate from motion.
	var probe=make(stage,Characters.STARTERS[1],Vector3(0,.10,-9),4)
	probe.set_physics_process(false)
	var fx:=WaterFx.splash(stage,Vector3(-1.2,0,-9),4.0,"water",Vector3.FORWARD,false)
	await frames(2)
	check(CONTACT.mist_at(probe,probe.body_h),"genuine source plume contains probe")
	var wall:=solid(stage,Vector3(-.6,.75,-9),Vector3(.15,1.5,2))
	await frames(2)
	check(not CONTACT.mist_at(probe,probe.body_h),"actual native wall blocks visual mist contact")
	wall.queue_free();fx.hide()
	await frames(2)
	check(not CONTACT.mist_at(probe,probe.body_h),"hidden emitter cannot wet probe")
	# Ordinary authenticated snapshot visual row contract only, feed once
	# through real Pet public entry; no guest physics claim or replay.
	probe.puppet=true
	check(probe.apply_water_shake_visual_row([1,STATE.MIST,.08]),"ordinary puppet accepts bounded current visual row")
	check(probe.apply_water_shake_visual_row([1,STATE.MIST,.11]) and probe._water_shake_motion.droplet_events==1,"duplicate row cannot replay droplet burst")
	check(probe.apply_water_shake_visual_row([1,STATE.NONE,0.0]) and not probe.apply_water_shake_visual_row([1,STATE.MIST,.12]),"closed serial not resurrected")
	check(not probe.apply_water_shake_visual_row([2,STATE.MIST,INF]) and not probe.apply_water_shake_visual_row([2,9,.12]),"invalid phase/mode fails closed")
	stage.queue_free();await process_frame
	print("WATER SHAKE NATIVE QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
