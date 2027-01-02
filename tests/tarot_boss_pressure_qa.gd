extends SceneTree
## Headless timing, imported skeletons, world effects and remote seeking.
## The actual mansion collision and ownership suites cover the live seal.
const Battle:=preload("res://scripts/tarot_boss_battle.gd")
const Catalog:=preload("res://scripts/tarot_boss_catalog.gd")
const Motion:=preload("res://scripts/visual/tarot_boss_motion.gd")
const Light:=preload("res://scripts/visual/tarot_ascension.gd")
const Reward:=preload("res://scripts/tarot_reward_popup.gd")
const Replica:=preload("res://scripts/tarot_mansion_replica.gd")
var passed:=0
var failed:=0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, what:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(what)

func duel(card:int, fps:int) -> void:
	var obs:={"boss_pos":Vector2.ZERO,"player_pos":Vector2(2.,0.),"player_facing":Vector2.LEFT,"clear_sight":true}
	var battle:=Battle.new()
	battle.configure(card)
	var step:=1./fps
	var stages:=[]
	var attacks:=[]
	var resolves:=0
	var last:={}
	var locked:=0
	var opening:=0.
	var hits:=0
	var timings:=true
	for frame in fps*29:
		for e in battle.step(step,obs):
			match e.kind:
				"rally":
					check(resolves==attacks.size(),"no rally during committed warning")
					stages.append(e.stage)
				"telegraph":
					last=e
					locked=frame
					attacks.append(e.attack)
					check(e.windup>=.72 and e.target==obs.player_pos,"reaction window and current target")
					if attacks.size()==1:battle.receive_verified_hit(40.)
					if attacks.size()==3:battle.receive_verified_hit(30.)
					# Run behind the boss and turn away before the impact.
					obs.player_pos=Vector2.RIGHT.rotated(deg_to_rad(100.*attacks.size()))*4.6
					obs.player_facing=obs.player_pos.normalized()
				"resolve":
					resolves+=1
					var duration:=(frame-locked)*step
					if resolves==1:opening=duration
					var phase:=int(last.stage)
					var index:int=Battle.ATTACKS[card].find_custom(func(a):return a.id==e.attack)
					var config:Dictionary=Battle.ATTACKS[card][index]
					var wind:=maxf(.72,config.windup*[1.,.94,.85][phase])
					var recovery:float=float(config.recovery)*[1.,.68,1.05,.51,.51,1.05,.51][resolves-1]
					timings=timings and is_equal_approx(last.windup,wind) and is_equal_approx(last.recovery,recovery)
					check(e.attack==last.attack and absf(duration-last.windup)<=step+.0001,"locked attack timing")
				"player_hit_request":hits+=1
		if resolves>=7:break
	check(stages==[1,2] and resolves==7,"two phase changes at 60 and 30 percent")
	check(absf(opening-Battle.ATTACKS[card][0].windup)<=step+.0001,"first warning survives threshold")
	check(timings,"correct phase cadence and full recovery after each combination")
	check(hits==0,"dodges and looking away work across phases")
	for i in range(2,attacks.size()):
		check(not (attacks[i-2]==attacks[i] and attacks[i-1]==attacks[i]),"no endless attack repeat")
	check(battle.receive_verified_hit(30.) and not battle.receive_verified_hit(30.),"one terminal contact")
	check(battle.step(step,obs).is_empty() and battle.snapshot().pools.is_empty(),"no hazards on ascent")

func hazards() -> void:
	var b:=Battle.new()
	b.configure(1)
	var obs:={"boss_pos":Vector2.ZERO,"player_pos":Vector2(2.,0.),"player_facing":Vector2.LEFT,"clear_sight":true}
	b.step(0.,obs)
	for i in 5:b.step(.25,obs)
	obs.ground_contact=false
	check(b.step_persistent(.1,obs).is_empty(),"no contact above the pool")
	obs.ground_contact=true
	var hits:=0
	for i in 20:hits+=b.step_persistent(.25,obs).size()
	check(hits==1 and b.snapshot().pools.is_empty(),"pool continues during guard and hits only once")
	b.configure(1)
	b.receive_verified_hit(71.)
	var first:=b.step(.01,obs)
	check(first.size()==1 and first[0].kind=="rally" and first[0].stage==2,"crossing both thresholds plays only one rally")

# Joint positions alone missed the hem behind Moldfang's legs and the
# outer half of the Wasp's membrane. Sample the actual imported skin, using
# the nearest vertex to each known extremity as well as a distributed set.
func skin_floor(actor:Node3D, sk:Skeleton3D, anim:AnimationPlayer, card:int) -> void:
	var mesh:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
	var skin:=mesh.skin
	var arrays:=mesh.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var stride:=int(bones.size()/vertices.size())
	var probes:=PackedInt32Array()
	for i in range(0,vertices.size(),601):probes.append(i)
	var targets:Array[Vector3]=[]
	match card:
		1:targets=[Vector3(.037,.039,-.459),Vector3(.358,.019,-.19),Vector3(.11,.711,.907)]
		2:targets=[Vector3(.05,0.,.51),Vector3(-.581,.466,-.733)]
		3:targets=[Vector3(.815,1.888,-.337),Vector3(.659,.949,-.181),Vector3(.005,.148,.033),Vector3(.817,1.273,.139)]
	for point in targets:
		var near:=-1
		var d:=INF
		for i in vertices.size():
			var sq:=vertices[i].distance_squared_to(point)
			if sq<d:
				near=i
				d=sq
		check(d<.001,"source landmark "+str(point))
		probes.append(near)
	var ids:=PackedInt32Array()
	var matrices:Array[Transform3D]=[]
	for k in skin.get_bind_count():
		var key:=skin.get_bind_name(k)
		ids.append(sk.find_bone(key) if key!=&"" else skin.get_bind_bone(k))
		matrices.append(Transform3D.IDENTITY)
	var minimum:=INF
	var pivot:=sk.find_bone("CoiledBody" if card==2 else "Pelvis")
	# Include halfway samples between the 40 Hz ragdoll keys.
	anim.play("Duel/Ascension")
	for frame in 121:
		anim.seek(frame/80.,true)
		sk.force_update_all_bone_transforms()
		for k in ids.size():
			matrices[k]=sk.get_bone_global_pose(ids[k])*skin.get_bind_pose(k)
		for v in probes:
			var y:=0.
			for j in range(v*stride,(v+1)*stride):
				if weights[j]>0.:y+=(matrices[bones[j]]*vertices[v]).y*weights[j]
			minimum=minf(minimum,y)
	check(minimum>=-.006,"costume and wing floor "+str(minimum))
	anim.seek(2.36,true)
	sk.force_update_all_bone_transforms()
	var centre:=sk.get_bone_global_pose(pivot).origin.slide(Vector3.UP)
	check(centre.length()<.10,"body centred in the opening "+str(centre))
	print("Card ",card," skin Y ",minimum," across ",probes.size()," probes, lift offset ",centre.length())

func light_motion(sk:Skeleton3D, anim:AnimationPlayer, card:int) -> void:
	if card==2:
		# The two claws share cloth. The queen opens her fan through the
		# waist instead of pulling the joined wrists apart.
		var waist:=sk.find_bone("Waist")
		var left:=sk.find_bone("Hand.L")
		var right:=sk.find_bone("Hand.R")
		var clasp:=sk.get_bone_global_rest(left).origin.distance_to(sk.get_bone_global_rest(right).origin)
		anim.seek(1.30,true)
		var initial:=sk.get_bone_pose_rotation(waist)
		anim.seek(2.,true)
		check(initial.angle_to(sk.get_bone_pose_rotation(waist))>.40,"queen unwinds into the lift")
		var spread:=0.
		for n in 100:
			anim.seek(n/40.,true)
			sk.force_update_all_bone_transforms()
			var span:=sk.get_bone_global_pose(left).origin.distance_to(sk.get_bone_global_pose(right).origin)
			spread=maxf(spread,absf(span-clasp))
		check(spread<.065,"clasp holds through collapse and lift")
		anim.seek(1.30,true)
		check(initial.angle_to(sk.get_bone_pose_rotation(waist))<.002,"rewind the coil")
		return
	for side in [".L",".R"]:
		var joint:=sk.find_bone(("UpperShoulder" if card==3 else "Shoulder")+side)
		var bind:=sk.get_bone_rest(joint)
		anim.seek(1.30,true)
		var start:=sk.get_bone_pose_rotation(joint)
		anim.seek(2.,true)
		var spread:=sk.get_bone_pose_rotation(joint)
		check(start.angle_to(spread)>.40 and start.angle_to(spread)<.80,"shoulders open within the lift")
		check(sk.get_bone_pose_position(joint).distance_to(bind.origin)<.001,"preserve shoulder length")
		anim.seek(1.30,true)
		check(sk.get_bone_pose_rotation(joint).angle_to(start)<.002,"rewind to the limp pose")

func wake() -> void:
	var gone:=Light.FALL.CLOUD
	var valid:=true
	for i in Light.WAKE:
		var impact:=Light._wake_sample(.75,i)
		var draw_in:=Light._wake_sample(gone-.36,i)
		var pause:=Light._wake_sample(gone,i)
		var burst:=Light._wake_sample(gone+.37,i)
		valid=valid and impact.w>.15 and Light._wake_sample(1.3,i).w==0.
		valid=valid and draw_in.x>2. and pause.x<.36 and burst.x>2.6
		valid=valid and burst.w>.21 and Light._wake_sample(Light.DURATION,i).w==0.
		valid=valid and Light._wake_sample(gone-.36,i)==draw_in
	check(valid,"ground impact, quiet interval, vacuum and low pressure front")
	var popup:=Reward.new()
	for size_:Vector2 in [Vector2(280,480),Vector2(920,340),Vector2(320,240)]:
		popup.size=size_
		popup.opening_uv=Vector2(.17,.19)
		var span:=minf(size_.x,size_.y)
		var end:=popup._card_center(1.95)
		var poly:=popup._card_polygon(end,Vector2(.44,.59)*span,TAU*2.,-.014)
		for j in 2:
			var side:=1. if j==0 else -1.
			var tip:=popup._spark_tip(1.95,side,span,poly[j])
			check(tip.distance_to(poly[j])<.01 and Rect2(Vector2.ZERO,size_).has_point(tip),"descent glints meet both corners inside this seat")
	popup.free()

func rig(card:int) -> void:
	var actor:Node3D=load(Catalog.source_for(card).path).instantiate()
	root.add_child(actor)
	var sk:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=actor.find_children("*","AnimationPlayer",true,false)[0]
	var original:=anim.get_animation_list()
	Motion.install(actor,anim,card)
	Motion.install(actor,anim,card)
	for key in original:check(anim.has_animation(key),"preserved "+key)
	for key in ["Duel/Rally","Duel/LastStand"]:
		check(is_equal_approx(anim.get_animation(key).length,Battle.RALLY_TIME),"matching rally length")
	var feet:=[]
	if card==1:
		for key in ["Duel/Brace","Duel/Rally","Duel/LastStand","Duel/Defeat_Preview"]:
			anim.play(key)
			var worst:=0.
			for frame in 61:
				anim.seek(anim.current_animation_length*frame/60.,true)
				sk.force_update_all_bone_transforms()
				for side in ["Foot.L","Foot.R"]:
					var i:=sk.find_bone(side)
					worst=maxf(worst,sk.get_bone_global_pose(i).origin.distance_to(sk.get_bone_global_rest(i).origin))
			feet.append(worst)
			check(worst<.004,"planted ankles "+key)
	skin_floor(actor,sk,anim,card)
	light_motion(sk,anim,card)
	var head:=sk.find_bone("Head")
	var base:=sk.get_bone_global_rest(head).origin.y
	var lowest:=100.
	var fastest:=0.
	var last:={}
	var height:=0.
	var slump:=0.
	var detail:=sk.find_bone(["","TailMid1","Serpent2.LHead","Wing2Root.L"][card])
	var rest:=sk.get_bone_rest(detail).basis.get_rotation_quaternion()
	var swing:=0.
	anim.play("Duel/Ascension")
	var effect:=Light.new()
	root.add_child(effect)
	effect.begin(actor,anim)
	for frame in 129:
		var t:=frame/40.
		anim.seek(t,true)
		sk.force_update_all_bone_transforms()
		effect._process(0.)
		for j in sk.get_bone_count():
			var pt:=sk.get_bone_global_pose(j).origin
			var q:=sk.get_bone_pose_rotation(j)
			if not pt.is_finite() or not q.is_normalized():check(false,"invalid bone pose")
			lowest=minf(lowest,pt.y)
			if frame:fastest=maxf(fastest,q.angle_to(last[j]))
			last[j]=q
		if frame==40:slump=sk.get_bone_global_pose(head).origin.y
		if frame<55:swing=maxf(swing,rest.angle_to(sk.get_bone_pose_rotation(detail)))
		if frame==30 or frame==102:
			check(effect.crown.visible_instance_count==Light.PUFFS+Light.WAKE,"shared batch includes the ground wake")
		if frame==70:
			check(effect.crown.visible_instance_count==Light.PUFFS,"wake rests between impact and pull")
			check(actor.visible and effect.visible,"boss remains present in shaft")
			check(effect.petals.instance_count==24 and effect.petals.mesh.get_surface_count()==1,"single shared lotus mesh")
			check(effect.crest.position.y>2.8 and effect.crest.position.y<3.6,"card starts at the halo")
		if frame==86:
			check(effect.air.visible and effect.refraction.get_shader_parameter("pressure")<-.30,"inward suction")
			check(effect.robes[0].emission.g>effect.robes[0].emission.r*3.,"jade silhouette")
		if frame==94:
			height=sk.get_bone_global_pose(head).origin.y
			check(not effect.robes.is_empty() and effect.robes[0].albedo_color.a<.4,"local material dissolve")
		if frame==103:
			check(not actor.visible and effect.visible and t<Reward.DROP,"departure gets its own beat")
			check(effect.air.visible and effect.refraction.get_shader_parameter("pressure")>.85,"outward air pulse")
		if frame==115:
			check(t>=Reward.DROP and effect.refraction.get_shader_parameter("front")>.65,"card follows the wave")
		if frame==124:
			check(effect.refraction.get_shader_parameter("pressure")<.1,"refraction has settled")
	check(slump<base-.30 and height>base+2.65,"head buckles then rises")
	check(lowest>=-.005 and fastest<deg_to_rad(29.),"floor and joint velocity")
	check(swing>.09,"rig-specific secondary motion")
	check(not actor.visible and not effect.visible and not effect.is_processing() and not effect.air.visible,"effect cleanly rests")
	print("Card ",card," head Y ",base," -> ",slump," -> ",height,", min Y ",lowest,", max step degrees ",rad_to_deg(fastest),", ankle error ",feet)
	effect.free()
	actor.free()

func remote() -> void:
	var actor:=Replica.new()
	check(actor.setup_replica(),"replica source")
	root.add_child(actor)
	var row:=[8,1,Vector3.ZERO,0.,"Duel/Ascension",1.8,1.,true,Vector3.ONE,0.,-1,0.,-1.,Vector3.BACK,true,[],"",0.]
	check(actor.apply_row(row,11) and not actor.apply_row(row,10),"late seek, no stale replay")
	var effect=actor.ascent
	check(is_instance_valid(effect) and effect.visible and actor.collision_layer==0,"spectator ascent is visual only")
	row[5]=2.66
	check(actor.apply_row(row,12) and actor.ascent==effect,"no duplicate light")
	effect._process(0.)
	check(not actor.model.visible and not actor.label.visible,"remote cloud handoff")
	actor.free()

func run() -> void:
	for card in [1,2,3]:
		for fps in [30,60,120]:duel(card,fps)
		rig(card)
	hazards()
	wake()
	remote()
	print("TAROT PRESSURE ",passed,"/",passed+failed)
	quit(1 if failed else 0)
