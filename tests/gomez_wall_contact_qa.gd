extends SceneTree
const CONTACT:=preload("res://scripts/visual/gomez_wall_contact.gd")
class HeroBody extends CharacterBody3D:
	var anim:AnimationPlayer
class Observe extends SkeletonModifier3D:
	var adapter:SkeletonModifier3D
	var before:Array=[]
	func _process_modification_with_delta(_dt:float)->void:
		before.clear()
		var sk:=get_skeleton()
		for side in 2:
			var points:Array=[]
			for i in adapter._samples[side].size():points.append(sk.to_global(adapter._skin_point(sk,side,i)))
			before.append(points)
var body:CharacterBody3D
var brace:SkeletonModifier3D
var sk:Skeleton3D
var anim:AnimationPlayer
var probe:Observe
var corrected:=0
var baseline_penetration:=0.0
var corrected_penetration:=0.0
var wrong:=0
var checking:=false
var wall:StaticBody3D
var frames:=0
var checks:=0
var failures:=0
func _initialize():call_deferred("go")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func box(p:Vector3,size:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	var shape:=BoxShape3D.new();shape.size=size;c.shape=shape;b.add_child(c);root.add_child(b);b.position=p;return b
func go()->void:
	box(Vector3(0,-.10,0),Vector3(6,.2,6))
	wall=box(Vector3(0,1,1.05),Vector3(4,2,.1))
	body=HeroBody.new()
	var c:=CollisionShape3D.new()
	var shape:=BoxShape3D.new();shape.size=Vector3(.75,1.25*.9,.75)
	c.shape=shape;c.position.y=1.25*.45;body.add_child(c);root.add_child(body)
	var model=load("res://assets/models/folk/gomez.glb").instantiate()
	body.add_child(model);model.scale=Vector3.ONE*1.25
	# The production Pet fit uses the measured original AABB, centered at x/z=0.
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	anim=model.find_children("*","AnimationPlayer",true,false)[0]
	body.anim=anim
	if OS.get_environment("RAW_GOMEZ")!="1":
		check(preload("res://scripts/visual/cast_material_motion.gd").install(model,body,"gomez"),"actual production hide-and-coat installed")
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	preload("res://scripts/visual/frog_dog_gait.gd").apply(anim,sk,"gomez")
	anim.play("walk");anim.advance(0)
	brace=CONTACT.new()
	var pass_=brace.setup(sk)
	check(pass_,"authentic mesh/skin sample bind")
	if not pass_:quit(1);return
	probe=Observe.new();probe.adapter=brace;sk.add_child(probe);sk.add_child(brace);brace.modification_processed.connect(measure)
	var contact:=0
	var stopped:=false
	for tick in 130:
		await physics_frame
		brace.begin_tick()
		body.velocity=Vector3(0,-1,1.2)
		body.move_and_slide()
		if body.is_on_wall():
			contact+=1
			if not stopped:
				anim.play("idle",.22)
				stopped=true
		anim.advance(1./60.)
		brace.physics_sample(body,Vector3.BACK,1./60.,true)
		if tick>60:checking=true
	checking=false
	print("body ",body.global_position," contact ",contact," frames ",frames," corrected ",corrected," before ",baseline_penetration," after ",corrected_penetration)
	check(contact>50,"actual full-size actor hits full wall")
	check(corrected>20,"Gomez actual right paw is actively corrected")
	check(baseline_penetration>0 and corrected_penetration<baseline_penetration*.6,"weighted paw skin penetration lowered rather than bone marker only")
	check(wrong==0,"unreachable left paw not stretched")
	brace.begin_tick();await physics_frame;await process_frame
	check(brace._arms.all(func(a):return a._weight==0.0),"skipped physics tick clears former wall targets")
	for tick in 5:
		await physics_frame
		brace.begin_tick();body.velocity=Vector3(0,-1,1.2);body.move_and_slide();anim.advance(1./60.)
		brace.physics_sample(body,Vector3.BACK,1./60.,true,false)
	check(brace._arms[1]._weight==0.0,"right-hand prop gate clears right brace")
	await physics_frame;brace.begin_tick();body.velocity=Vector3(0,-1,-1.2);body.move_and_slide();brace.physics_sample(body,Vector3.FORWARD,1./60.,true)
	check(brace._arms[0]._lease.read().is_empty() and brace._arms[1]._lease.read().is_empty(),"mid-motion reversal no wall lease")
	anim.play("walk",.22)
	for tick in 30:
		await physics_frame
		brace.begin_tick();body.velocity=Vector3(0,-1,-1.2);body.move_and_slide();anim.advance(1./60.)
		brace.physics_sample(body,Vector3.FORWARD,1./60.,true)
	check(brace._arms.all(func(a):return a._weight==0.0),"gait resumes unaided after real reversal")
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func measure()->void:
	if not checking or probe.before.size()!=2:return
	frames+=1
	if brace.applied[0]:wrong+=1
	if not brace.applied[1]:return
	corrected+=1
	var p0:float=-INF
	var p1:float=-INF
	for i in brace._samples[1].size():
		p0=maxf(p0,probe.before[1][i].z)
		p1=maxf(p1,sk.to_global(brace._skin_point(sk,1,i)).z)
	baseline_penetration+=maxf(0.,p0-1.)
	corrected_penetration+=maxf(0.,p1-1.)
