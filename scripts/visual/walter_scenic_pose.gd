extends RefCounted
## A few close scenic Walters are not Npc bodies. Pose the imported skeletal
## anatomy directly while their existing visual path owns translation. No
## collision, route, wake or authored flight clip changes.
var sk: Skeleton3D
var joints := {}
var bases := {}
var axes := {}
var blend_rate := 10.0

func setup(model:Node3D)->void:
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return
	sk=rigs[0]
	for i in sk.get_bone_count():
		var name_:=sk.get_bone_name(i)
		joints[name_]=i
		bases[name_]=sk.get_bone_rest(i).basis.get_rotation_quaternion()
		axes[name_]=sk.get_bone_global_rest(i).basis.orthonormalized().inverse()

func _aim(name_:String,euler:Vector3,blend:float)->void:
	if not joints.has(name_):return
	var i:int=joints[name_]
	var axis_space:Basis=axes[name_]
	var local:Basis=axis_space*Basis.from_euler(euler)*axis_space.inverse()
	var target:Quaternion=(bases[name_] as Quaternion)*local.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(target.normalized(),blend))

func step(mode:String,t:float,dt:float)->void:
	if not is_instance_valid(sk):return
	var blend:=1.-exp(-maxf(0.,dt)*blend_rate)
	var gait:=TAU*t*2.2
	var paddle:=TAU*t*3.2
	for i in 2:
		var side:="L" if i==0 else "R"
		var sign_:=-1. if i==0 else 1.
		var alt:=gait+i*PI
		var water:=paddle+i*PI
		var arm:=Vector3.ZERO
		var forearm:=Vector3.ZERO
		var tip:=Vector3.ZERO
		var hip:=Vector3.ZERO
		var knee:=Vector3.ZERO
		var ankle:=Vector3.ZERO
		var toe:=Vector3.ZERO
		match mode:
			"waddle":
				arm=Vector3(.12*sin(alt),0.,sign_*.12)
				forearm=Vector3(.09*sin(alt-.45),0.,sign_*.12*cos(alt-.45))
				hip.x=.25*sin(alt)
				knee.x=.16*maxf(0.,-sin(alt+.12))
				ankle.x=-.12*sin(alt)
				toe.x=-.13*maxf(0.,sin(alt))
			"paddle":
				# Symmetric sculling with a delayed, tapered distal stroke;
				# counter-beating knees/feet keep the single body from sliding.
				arm=Vector3(.11*cos(paddle),sign_*.12*sin(paddle),sign_*(.27+.27*sin(paddle)))
				forearm=Vector3(.09*cos(paddle-.5),sign_*.12*sin(paddle-.5),sign_*.19*sin(paddle-.5))
				tip.z=sign_*.14*sin(paddle-.9)
				hip.x=.20*sin(water)
				knee.x=-.19*cos(water)
				ankle.x=.14*sin(water-.8)
				toe.x=.12*sin(water-1.2)
			"slide":
				# Outstretched steering fins, little trailing recovery kicks.
				arm=Vector3(.15,sign_*.13,sign_*(.30+.08*sin(t*12.+i*.7)))
				forearm=Vector3(.08,sign_*.13,sign_*.16)
				tip.z=sign_*.10*sin(t*12.-.55)
				hip.x=.19+.07*sin(water)
				knee.x=-.15
				ankle.x=.12*sin(water-.8)
			"dazed":
				var shake:=sin(t*24.)*exp(-t*1.6)
				arm=Vector3(.12,sign_*.09,sign_*(.21+.08*shake))
				forearm.z=sign_*.12*shake
				tip.z=sign_*.08*shake
				hip.x=.09+.08*sin(water)*exp(-t*2.)
				knee.x=-.12
				ankle.x=.08*sin(water)
			_: # a stationary bird breathes and lets its flippers hang
				arm.z=sign_*.035*sin(t*2.+i)
				forearm.z=sign_*.035*sin(t*2.-.5+i)
		_aim("upperarm."+side,arm,blend)
		_aim("forearm."+side,forearm,blend)
		_aim("walter_flipper_tip."+side,tip,blend)
		_aim("thigh."+side,hip,blend)
		_aim("shin."+side,knee,blend)
		_aim("foot."+side,ankle,blend)
		_aim("walter_web_toes."+side,toe,blend)
	var glance:=Vector3(.045*sin(t*3.2),.055*sin(t*1.6),0.)
	if mode=="dazed":glance=Vector3(.13,.23*sin(t*24.)*exp(-t*1.5),.06*sin(t*17.))
	elif mode=="slide":glance=Vector3(-.09,.06*sin(t*6.),0.)
	elif mode=="paddle":glance=Vector3(-.08,.04*sin(t*3.),0.)
	_aim("head",glance,blend)
	_aim("walter_scarf_tail",Vector3(.04*sin(t*7.),0.,.09*sin(t*5.)),blend)
	_aim("walter_scarf_tip",Vector3(.035*sin(t*7.-.8),0.,.08*sin(t*5.-.6)),blend)
	# Exact tested jaw shape; jaw-relative tongue tuck preserves the mouth.
	if joints.has("walter_jaw") and joints.has("walter_tongue"):
		var jaw:int=joints["walter_jaw"]
		var tongue:int=joints["walter_tongue"]
		var closed:=.10 if mode in ["slide","dazed"] else .84
		var q:Quaternion=bases["walter_jaw"]
		var tq:Quaternion=bases["walter_tongue"]
		sk.set_bone_pose_rotation(jaw,sk.get_bone_pose_rotation(jaw).slerp(q.slerp(Quaternion(Vector3.RIGHT,-.85),closed),blend))
		sk.set_bone_pose_rotation(tongue,sk.get_bone_pose_rotation(tongue).slerp(tq.slerp(Quaternion(Vector3.RIGHT,.10),closed),blend))
		var target:=sk.get_bone_rest(tongue).origin+Vector3(.035,.12,-.04)*closed
		sk.set_bone_pose_position(tongue,sk.get_bone_pose_position(tongue).lerp(target,blend))

	# The shore model intentionally has Node processing disabled; still flush its
	# authored skin matrices when we have explicitly produced a visible pose.
	sk.force_update_all_bone_transforms()
