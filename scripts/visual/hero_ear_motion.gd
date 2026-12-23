extends SkeletonModifier3D
## Small, independent cartilage motion only on fitted hero ears.
## Existing animation channels, head look, speech, eyes, tongue, springs and
## ragdoll are untouched. These new ear joints have no stock authored tracks.
var owner_actor: Node3D
var hero := ""
var phase := 0.0
var time := 0.0
var drive := 0.0
var roots := Vector2i(-1,-1)
var tips := Vector2i(-1,-1)

static func attach(sk:Skeleton3D,actor:Node3D,key:String,offset:float)->SkeletonModifier3D:
	if not key in ["stiffles","larry"] or actor==null:
		return null
	if sk.has_node("HeroEarMotion"):
		return sk.get_node("HeroEarMotion") as SkeletonModifier3D
	var left:=sk.find_bone("ear.L")
	var right:=sk.find_bone("ear.R")
	if left<0 or right<0:
		return null
	var motion:SkeletonModifier3D=(load("res://scripts/visual/hero_ear_motion.gd") as Script).new()
	motion.name="HeroEarMotion"
	motion.owner_actor=actor
	motion.hero=key
	motion.phase=offset
	motion.roots=Vector2i(left,right)
	motion.tips=Vector2i(sk.find_bone("ear_tip.L"),sk.find_bone("ear_tip.R"))
	sk.add_child(motion)
	return motion

func _process_modification_with_delta(delta:float)->void:
	if delta<=0.0:return
	time+=delta
	var wanted:=0.
	var can_act:=is_instance_valid(owner_actor) and owner_actor.is_visible_in_tree()
	if can_act and "fainted" in owner_actor and owner_actor.get("fainted"):
		can_act=false
	if can_act and "rig" in owner_actor:
		var rig=owner_actor.get("rig")
		if is_instance_valid(rig) and rig.ragdolling:
			can_act=false
	if can_act and "velocity" in owner_actor:
		var speed:Vector3=owner_actor.get("velocity")
		wanted=smoothstep(1.4,6.0,Vector2(speed.x,speed.z).length())
	drive=move_toward(drive,wanted,delta*3.5)
	for i in 2:
		var side:=1.0 if i==0 else -1.0
		# Offset and unequal recurrence separate ears and different local
		# players. Short eased twitch, no constant high-frequency shaking.
		var cycle:=fposmod(time+phase*.37+float(i)*1.43,3.6+float(i)*.47)
		var twitch:=sin(PI*clampf(cycle/.42,0.,1.))
		twitch=twitch*twitch*(1.0-.65*drive) if can_act and cycle<.42 else 0.
		var roll:=side*deg_to_rad(2.0*drive+8.0*twitch)
		if hero=="stiffles":
			# The goat's horizontal ears trail gently behind the horn line.
			_apply(roots[i],0.,side*deg_to_rad(6.0*drive),roll)
		else:
			# Llama ears are upright flexible cartilage, not goat flaps:
			# backward root tilt plus smaller compliant tip, no goggles move.
			_apply(roots[i],deg_to_rad(-5.0*drive),0.,roll)
			_apply(tips[i],deg_to_rad(-4.0*drive),0.,side*deg_to_rad(4.5*twitch))

func _apply(index:int,pitch:float,yaw:float,roll:float)->void:
	if index<0:return
	var sk:=get_skeleton()
	var rest_global:=sk.get_bone_global_rest(index).basis.orthonormalized().inverse()
	var rest_local:=sk.get_bone_rest(index).basis.orthonormalized().get_rotation_quaternion()
	# Bind-relative on these new, otherwise unanimated controls to prevent
	# accumulated rotation after repeated modifier frames or ragdoll recovery.
	var offset:=Quaternion(rest_global*Vector3.RIGHT,pitch)*Quaternion(rest_global*Vector3.UP,yaw)*Quaternion(rest_global*Vector3.FORWARD,roll)
	sk.set_bone_pose_rotation(index,(rest_local*offset).normalized())
