extends SceneTree
## Compare the real automatic SkeletonModifier3D pass, not repeated manual
## callbacks (which would accumulate changes instead of restoring base poses).
const OVERDRIVE=preload("res://scripts/visual/casey_overdrive.gd")
var actors:Array[Dictionary]=[]
var decks:Array[AnimatableBody3D]=[]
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
	bounds.size=Vector3(1.08,.14,1.30)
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
	var od=OVERDRIVE.new()
	od.footing.animator=anim
	sk.add_child(od)
	return {"body":body,"sk":sk,"anim":anim,"od":od}

func run()->void:
	for i in 2:
		var x:float=-.77+i*1.54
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
	var max_root_delta:=0.0
	var max_velocity_delta:=0.0
	measuring=true
	for i in 360:
		var t:=float(i)/60.0
		var amount:=clampf(t/.6,0,1)
		for d in decks:
			d.rotation=Vector3(.17*sin(t*1.34)*amount,0,.24*sin(t*1.15)*amount)
			d.position.y=-.07+.025*sin(t*.9)*amount
		await physics_frame
		for index in 2:
			var a:=actors[index]
			var body:CharacterBody3D=a.body
			body.velocity.y=-1.0
			body.move_and_slide()
			a.anim.advance(1.0/60.0)
			a.od.footing.active=false
			if index==1:
				a.od.footing.sample(body,a.sk,Vector3.ZERO,1.0/60.0,false)
				if a.od.footing._valid==15:valid+=1
		max_root_delta=maxf(max_root_delta,absf(actors[0].body.position.y-actors[1].body.position.y))
		max_velocity_delta=maxf(max_velocity_delta,(actors[0].body.velocity-actors[1].body.velocity).length())
	measuring=false
	var means:=[errors[0]/maxi(1,counts[0]),errors[1]/maxi(1,counts[1])]
	print("automatic samples ",counts," mean summed rim error ",means," root Y difference ",max_root_delta," velocity difference ",max_velocity_delta)
	check(valid>=350,"at least 350/360 full four-hoof physics samples")
	check(counts[0]>20 and counts[1]>20,"engine actually invoked both modifier callbacks")
	check(absi(counts[0]-counts[1])<=1,"matched render callback counts")
	check(means[0]>.01 and means[1]<means[0]*.5,"adaptive pose halves measured absolute rim clearance error")
	check(max_root_delta<.005 and max_velocity_delta<.1,"independent physical bodies track same deck motion")
	print("RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func measure(index:int)->void:
	if not measuring:return
	var a:=actors[index]
	var ft=a.od.footing
	var plane:=Plane(decks[index].global_basis.y,decks[index].to_global(Vector3(0,.07,0)))
	var err:=0.0
	for j in 4:
		var lo:=INF
		for v in ft._soles[j]:
			var p:Vector3=a.sk.global_transform*(a.sk.get_bone_global_pose(ft._tips[j])*v)
			lo=minf(lo,plane.distance_to(p))
		err+=absf(lo)
	errors[index]+=err
	counts[index]+=1
