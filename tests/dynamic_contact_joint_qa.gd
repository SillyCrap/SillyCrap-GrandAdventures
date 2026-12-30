extends SceneTree
## Exercise original idle/walk/run animations with the controller's phase-
## preserving .22-second stride blend, native movement and abrupt reversal.
## Isolated rig/physics fixture, not a complete Pet controller or campaign.
class PrePose extends SkeletonModifier3D:
	var legs:Array[Vector3i]=[]
	var snapshots:Array[Array]=[]
	func _process_modification_with_delta(_dt:float)->void:
		snapshots.clear()
		var sk:=get_skeleton()
		for leg in legs:
			snapshots.append([sk.get_bone_global_pose(leg.x),sk.get_bone_global_pose(leg.y),sk.get_bone_global_pose(leg.z)])

const OVERDRIVE=preload("res://scripts/visual/casey_overdrive.gd")
var actors:Array[Dictionary]=[]
var decks:Array[AnimatableBody3D]=[]
var penetration:=[0.0,0.0]
var max_penetration:=[0.0,0.0]
var phase_jumps:=0
var transitions:=0
var turn_peak:=0.0
var stage_label:="idle"
var pole_min:=1.0
var flips:=0
var flex_max:=[0.0,0.0,0.0,0.0]
var length_error:=0.0
var pose_count:=0
var max_delta_angle:=0.0
var errors:=[0.0,0.0]
var counts:=[0,0]
var measuring:=false
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:
		failures+=1
		printerr("FAIL ",label)

func deck(x:float)->AnimatableBody3D:
	var d:=AnimatableBody3D.new()
	d.sync_to_physics=false
	var shape:=CollisionShape3D.new()
	var bounds:=BoxShape3D.new()
	bounds.size=Vector3(4.0,.14,6.0)
	shape.shape=bounds
	d.add_child(shape)
	root.add_child(d)
	d.position=Vector3(x,-.07,0)
	return d

func actor(x:float)->Dictionary:
	var body:=CharacterBody3D.new()
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.16
	capsule.height=.5
	shape.shape=capsule
	shape.position.y=.25
	body.add_child(shape)
	root.add_child(body)
	body.position=Vector3(x,.16,0)
	var model=load("res://assets/models/folk/casey_overdrive.glb").instantiate()
	body.add_child(model)
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	anim.advance(0)
	var probe:=PrePose.new()
	probe.legs=preload("res://scripts/visual/jui_acting.gd").legs_for(sk)
	sk.add_child(probe)
	var od=OVERDRIVE.new()
	od.footing.animator=anim
	sk.add_child(od)
	return {"body":body,"sk":sk,"anim":anim,"od":od,"model":model,"probe":probe}

func run()->void:
	for i in 2:
		var x:float=-2.25+i*4.5
		decks.append(deck(x))
		var a:=actor(x)
		actors.append(a)
		a.od.modification_processed.connect(measure.bind(i))
	check(actors.all(func(a):return a.sk.get_bone_count()==78 and a.od.footing._tips.size()==4),"both authentic Casey rigs mapped")
	for i in 50:
		await physics_frame
		for a in actors:
			a.body.velocity.y=-1.0
			a.body.move_and_slide()
	var valid:=0
	var grounded:=0
	var max_root_delta:=0.0
	var max_velocity_delta:=0.0
	var movement:=Vector3.ZERO
	var last_yaw:=0.0
	var reversal_progress:=0.0
	measuring=true
	for i in 360:
		var t:=float(i)/60.0
		var intent:=Vector3.FORWARD if i>=180 else Vector3.BACK
		var speed:=0.0 if i<30 or i>=300 else (.656 if i<108 or i>=225 else 1.025)
		var wanted:=intent*speed
		movement=movement.move_toward(wanted,3.5/60.0)
		var want:="idle" if movement.length()<.08 else ("run" if speed>1.0 and movement.length()>.84 else "walk")
		stage_label=want
		for d in decks:
			d.rotation=Vector3(.11*sin(t*1.34),0,.13*sin(t*1.15))
			d.position.y=-.07+.025*sin(t*.9)
		await physics_frame
		for index in 2:
			var a:=actors[index]
			var body:CharacterBody3D=a.body
			body.velocity=Vector3(movement.x,-1.0,movement.z)
			body.move_and_slide()
			var anim:AnimationPlayer=a.anim
			var was:=anim.current_animation
			if was!=want:
				var stride:=was in ["walk","run"] and want in ["walk","run"]
				var phase:=fposmod(anim.current_animation_position/maxf(.01,anim.current_animation_length),1.0)
				anim.play(want,.22 if stride else .25)
				if stride:
					anim.seek(phase*anim.get_animation(want).length,false)
					if index==1:
						transitions+=1
						if absf(phase-anim.current_animation_position/anim.current_animation_length)>.0001:phase_jumps+=1
			anim.advance(1.0/60.0)
			a.od.footing.active=false
			if index==1:
				a.od.footing.sample(body,a.sk,intent if speed>0.0 else Vector3.ZERO,1.0/60.0,false)
				if a.od.footing._valid==15:valid+=1
				if body.is_on_floor():grounded+=1
				var yaw_goal:=atan2(intent.x,intent.z)
				var yaw:float=a.od.footing.turn(last_yaw,yaw_goal,1.0-exp(-10.0/60.0),1.0/60.0)
				turn_peak=maxf(turn_peak,absf(wrapf(yaw-last_yaw,-PI,PI)))
				last_yaw=yaw
				if i==210:reversal_progress=absf(wrapf(yaw_goal-yaw,-PI,PI))
				for b in actors:b.model.rotation.y=yaw
		max_root_delta=maxf(max_root_delta,absf(actors[0].body.position.y-actors[1].body.position.y))
		max_velocity_delta=maxf(max_velocity_delta,(actors[0].body.velocity-actors[1].body.velocity).length())
	measuring=false
	var means:=[penetration[0]/maxi(1,counts[0]),penetration[1]/maxi(1,counts[1])]
	print("automatic samples ",counts," mean summed below-deck rim penetration ",means," max ",max_penetration," full leases ",valid," grounded ",grounded," stride blends ",transitions," phase jumps ",phase_jumps," max yaw/tick ",turn_peak," reversal remaining ",reversal_progress," root Y difference ",max_root_delta," velocity difference ",max_velocity_delta)
	check(valid>=310 and grounded>=350,"keeps moving deck support through motion")
	check(counts[0]>20 and counts[1]>20,"engine actually invoked both modifier callbacks")
	check(absi(counts[0]-counts[1])<=1,"matched render callback counts")
	check(transitions>=2 and phase_jumps==0,"walk/run blend preserves authored stride phase on each threshold")
	check(turn_peak<=.20001 and reversal_progress<.35,"direction change turns smoothly and resolves")
	check(means[1]<means[0]*.7,"adaptive pose reduces below-deck penetration while moving")
	check(max_root_delta<.005 and max_velocity_delta<.1,"independent physics stays equivalent")
	print("joint sample count ",pose_count," minimum bend side dot ",pole_min," wrong-way poles ",flips," max effective flex angles ",flex_max," max length delta ",length_error," max source-to-solved link angle ",max_delta_angle)
	check(pose_count>300,"actual modifier sampled authentic pre/post joints")
	check(flips==0,"no reversed authored bend pole")
	check(length_error<.001,"effective limb links do not stretch")
	check(flex_max[0]<=98.01 and flex_max[1]<=98.01 and flex_max[2]<=105.01 and flex_max[3]<=105.01,"ordinary movement stays inside Casey-only flex limits")
	var a:=actors[1]
	a.od.active=false
	a.anim.stop()
	var sk:Skeleton3D=a.sk
	var ft=a.od.footing
	# Force four genuine chains to their near-straight numerical singularity
	# to exercise the bind-pole fallback and exaggerated contact requests.
	for i in 4:
		sk.reset_bone_poses()
		var leg:Vector3i=ft._legs[i]
		var hip:=sk.get_bone_global_rest(leg.x)
		var knee:=sk.get_bone_global_rest(leg.y)
		var ankle:=sk.get_bone_global_rest(leg.z)
		var ax:Vector3=(ankle.origin-hip.origin).normalized()
		var length_a:=hip.origin.distance_to(knee.origin)
		var length_b:=ankle.origin.distance_to(knee.origin)
		var expected:Vector3=(knee.origin-hip.origin).slide(ax).normalized()
		knee.origin=hip.origin+ax*length_a
		ankle.origin=knee.origin+ax*length_b
		sk.set_bone_global_pose(leg.x,hip)
		sk.set_bone_global_pose(leg.y,knee)
		sk.set_bone_global_pose(leg.z,ankle)
		ft._place(sk,leg,-ax*(length_a+length_b)*.82)
		var new_a:=sk.get_bone_global_pose(leg.y).origin-sk.get_bone_global_pose(leg.x).origin
		var new_b:=sk.get_bone_global_pose(leg.z).origin-sk.get_bone_global_pose(leg.y).origin
		var actual:=new_a.slide((new_a+new_b).normalized()).normalized()
		var flex:=rad_to_deg(new_a.angle_to(new_b))
		print("singular ",sk.get_bone_name(leg.x)," pole agreement ",expected.dot(actual)," flex ",flex)
		check(expected.dot(actual)>.999,"singular "+sk.get_bone_name(leg.x)+" retains its authored mirrored bind pole")
		check(flex<=(98.01 if i<2 else 105.01) and absf(new_a.length()-length_a)<.001 and absf(new_b.length()-length_b)<.001,"extreme correction "+sk.get_bone_name(leg.x)+" respects flex and link lengths")
	print("RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func measure(index:int)->void:
	if not measuring:return
	var a:=actors[index]
	var ft=a.od.footing
	if index==1:
		var probe:PrePose=a.probe
		if probe.snapshots.size()==4:
			for i in 4:
				var leg:Vector3i=probe.legs[i]
				var before:Array=probe.snapshots[i]
				var aa:Vector3=before[1].origin-before[0].origin
				var bb:Vector3=before[2].origin-before[1].origin
				var hip:Transform3D=a.sk.get_bone_global_pose(leg.x)
				var knee:Transform3D=a.sk.get_bone_global_pose(leg.y)
				var ankle:Transform3D=a.sk.get_bone_global_pose(leg.z)
				var x:=knee.origin-hip.origin
				var y:=ankle.origin-knee.origin
				var axis:Vector3=(x+y).normalized()
				var orig:=aa.slide((aa+bb).normalized()).slide(axis)
				var actual:=x.slide(axis)
				if orig.length()>.001 and actual.length()>.001:
					var dot:=orig.normalized().dot(actual.normalized())
					pole_min=minf(pole_min,dot)
					if dot<0.0:flips+=1
				length_error=maxf(length_error,maxf(absf(aa.length()-x.length()),absf(bb.length()-y.length())))
				max_delta_angle=maxf(max_delta_angle,rad_to_deg(aa.angle_to(x)))
				flex_max[i]=maxf(flex_max[i],rad_to_deg(x.angle_to(y)))
				pose_count+=1
	var plane:=Plane(decks[index].global_basis.y,decks[index].to_global(Vector3(0,.07,0)))
	var err:=0.0
	for j in 4:
		var lo:=INF
		for v in ft._soles[j]:
			var p:Vector3=a.sk.global_transform*(a.sk.get_bone_global_pose(ft._tips[j])*v)
			lo=minf(lo,plane.distance_to(p))
		err+=absf(lo)
		penetration[index]+=maxf(0.0,-lo)
		max_penetration[index]=maxf(max_penetration[index],-lo)
	errors[index]+=err
	counts[index]+=1
