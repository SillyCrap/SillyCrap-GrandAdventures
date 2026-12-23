extends SceneTree
## Actual Pet face setup attaches a small independent ear modifier.
var passed:=0
var failed:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;push_error(label)
func rig(p:Node3D)->Skeleton3D:
	return p.find_children("*","Skeleton3D",true,false)[0]
func angle(sk:Skeleton3D,id:int)->float:
	return sk.get_bone_rest(id).basis.orthonormalized().get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(id))
func run()->void:
	var actors:Array[Node3D]=[]
	for who in ["Stiffles","Larry","Larry"]:
		var a:Node3D=load("res://scripts/pet.gd").new()
		a.setup(Characters.named(who),"p%d_"%(actors.size()+1))
		a.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(a);actors.append(a)
	var motions:Array=[]
	for actor in actors:
		var sk:=rig(actor.model)
		var motion=sk.get_node_or_null("HeroEarMotion")
		check(motion!=null and motion.owner_actor==actor,"Actual "+str(actor.char_name)+" independent ear motion mount")
		motions.append(motion)
		if motion==null:continue
		var protected:Array[int]=[]
		var bind:Array[Quaternion]=[]
		for id in ["head","jaw","tongue","tongue_3","bell","mug","lid_L","lid_R","brow_L","brow_R"]:
			var bone:=sk.find_bone(id)
			if bone>=0:protected.append(bone);bind.append(sk.get_bone_pose_rotation(bone))
		var max_left:=0.
		var max_right:=0.
		var different:=0
		for i in 300:
			motion._process_modification_with_delta(1./60.)
			var l:=angle(sk,sk.find_bone("ear.L"))
			var r:=angle(sk,sk.find_bone("ear.R"))
			max_left=maxf(max_left,l);max_right=maxf(max_right,r)
			if absf(l-r)>.025:different+=1
		check(max_left>.07 and max_right>.07 and max_left<.18 and max_right<.18 and different>6,"Idle ear twitch restrained and asynchronously independent")
		actor.velocity=Vector3(7.,0.,0.)
		for i in 60:motion._process_modification_with_delta(1./60.)
		check(motion.drive>.95 and angle(sk,sk.find_bone("ear.L"))>.05 and angle(sk,sk.find_bone("ear.R"))>.05,"Running ears trail at actual actor horizontal speed")
		if actor.char_name=="Larry":
			var tip:=sk.find_bone("ear_tip.L")
			check(tip>=0 and angle(sk,tip)>.05,"Larry long ear tip flexes separately under running load")
		var clean:=true
		for i in protected.size():
			var current:=sk.get_bone_pose_rotation(protected[i])
			var err:=minf((bind[i]-current).length(),(bind[i]+current).length())
			if err>.00001:print("PROTECTED DELTA ",sk.get_bone_name(protected[i])," ",err)
			clean=clean and err<.00001
		check(clean,"New ear motion never overwrites head, eye, jaw, tongue or prop control")
		actor.fainted=true
		for i in 60:motion._process_modification_with_delta(1./60.)
		check(motion.drive<.001 and angle(sk,sk.find_bone("ear.L"))<.001 and angle(sk,sk.find_bone("ear.R"))<.001,"Faint state gracefully releases new ears to bind")
		actor.fainted=false
	# A seat's speed and movement clocks never modify another actor's ear state.
	var a=motions[1];var b=motions[2]
	if a!=null and b!=null:
		var btime:float=b.time
		var bdrive:float=b.drive
		actors[1].velocity=Vector3(7.,0.,0.)
		for i in 35:a._process_modification_with_delta(1./60.)
		check(a!=b and a.drive>.9 and b.time==btime and b.drive==bdrive,"Two local Larry seats retain independent clocks and drive")
	for model:String in ["goat","llama"]:
		# Actual Npc.setup resolves the hero model for anonymous kin, rather
		# than a separate toy rig. Their gait/speech still owns the old bones.
		var npc=load("res://scripts/npc.gd").new().setup({"name":"Ear QA Kin","role":"goat" if model=="goat" else "resident","model":model,"height":.8,"at":Vector3.ZERO,"voice":"ram","gait":"waddle","roam":2.0,"speed":1.3},null)
		npc.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(npc)
		var sk:=rig(npc.model);var motion=sk.get_node_or_null("HeroEarMotion")
		check(motion!=null and motion.owner_actor==npc,"Actual "+model+" kin receives same fitted independent ears")
		if motion!=null:
			npc.velocity=Vector3(4.,0.,0.)
			for i in 60:motion._process_modification_with_delta(1./60.)
			check(motion.drive>.3 and motion.drive<.8,"Actual "+model+" kin gait drives restrained ears")
		npc.free()
	for actor in actors:actor.free()
	print("HERO EAR MOTION QA: ",passed," passed / ",failed," failed");quit(1 if failed else 0)
