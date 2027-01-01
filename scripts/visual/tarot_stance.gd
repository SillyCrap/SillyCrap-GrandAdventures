extends SkeletonModifier3D
## The actor commits its aim immediately. Wind the rig out of the previous
## pose on the clip clock so a dodge cannot pull the warning around with it.
var clock:AnimationPlayer
var rig:int
var actor:Node
var ids:Dictionary={}
var frames:Array[Quaternion]=[]
var turn_clip:StringName
var yaw:=0.
var span:=0.
var phase:=1.
var bank:=0.
var entry_bank:=0.
var travel:=0.

static func attach(sk:Skeleton3D, driver:Node, card:int) -> SkeletonModifier3D:
	if sk.has_node("TarotStance"):return sk.get_node("TarotStance")
	var layer=new()
	layer.name="TarotStance"
	layer.clock=driver.anim
	layer.rig=card
	layer.actor=driver
	for j in sk.get_bone_count():
		layer.ids[String(sk.get_bone_name(j))]=j
		layer.frames.append(sk.get_bone_global_rest(j).basis.get_rotation_quaternion())
	sk.add_child(layer)
	return layer

# Flight follows the actual change of heading. Smooth a reversal so the
# abdomen can keep drifting after the wing bank changes sides.
func steer(error:float, dt:float) -> void:
	var target:=clampf(error*1.35,-1.,1.)
	bank=lerpf(bank,target,1.-exp(-12.*dt))
	travel=lerpf(travel,bank,1.-exp(-6.*dt))

func _sweep(u:float) -> float:
	# Moldfang pushes off before pivoting and lands after the turn.
	return smoothstep(.14,.86,u) if rig==1 else smoothstep(0.,1.,u)

func commit(delta_yaw:float) -> void:
	var residual:=yaw*(1.-_sweep(phase))
	yaw=wrapf(residual+delta_yaw,-PI,PI)
	entry_bank=bank
	bank=0.
	travel=0.
	turn_clip=clock.assigned_animation
	var duration:=.22+.21*minf(1.,absf(yaw)/PI)
	if turn_clip==&"Duel/Brace":duration=minf(.285,duration)
	span=duration*maxf(.01,clock.speed_scale)
	phase=0. if absf(yaw)>.002 or absf(entry_bank)>.002 else 1.

# Rotate in the imported bind axes. Every non-root joint keeps its
# translation and scale, including asymmetric hind legs and wing hinges.
func _bend(sk:Skeleton3D, key:String, x:float, y:float, z:float) -> void:
	var i:int=ids.get(key,-1)
	if i<0:return
	var basis:=frames[i]
	var q:=basis.inverse()*Quaternion.from_euler(Vector3(x,y,z))*basis
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*q).normalized())

func _pivot(sk:Skeleton3D, u:float) -> void:
	var root:int=ids["Root"]
	var correction:=Quaternion(Vector3.UP,-yaw*(1.-_sweep(u)))
	var pos:=correction*sk.get_bone_pose_position(root)
	var power:=clampf(yaw/1.65,-1.,1.)
	var arc:=sin(PI*u)
	var lead:=power*arc*arc
	if rig==1:
		# A low skipping turn. The potion pack lags behind the shoulders
		# and the hind paws tuck and release a fraction apart.
		var hop:=absf(power)*arc*arc
		pos.y+=.109*hop
		_bend(sk,"Chest",.09*hop,.32*lead,-.13*lead)
		_bend(sk,"Head",-.09*hop,.25*lead,.08*lead)
		_bend(sk,"SporePack",.09*hop,-.35*lead,.16*lead)
		_bend(sk,"TailBase",-.12*hop,-.46*lead,0.)
		_bend(sk,"TailMid2",0.,-.23*lead,0.)
		for side:String in [".L",".R"]:
			var sign_:=1. if side==".L" else -1.
			var tuck:=hop*(.86+sign_*power*.27*cos(PI*u))
			_bend(sk,"Thigh"+side,-.25*tuck,0.,0.)
			_bend(sk,"Shin"+side,.42*tuck,0.,0.)
			_bend(sk,"Foot"+side,-.17*tuck,0.,0.)
	elif rig==2:
		_bend(sk,"Waist",.08*absf(lead),.31*lead,-.11*lead)
		_bend(sk,"Chest",0.,.22*lead,.08*lead)
		_bend(sk,"Head",-.06*absf(lead),.16*lead,0.)
		_bend(sk,"TailCurl1",0.,-.29*lead,0.)
		for side:String in [".L",".R"]:
			var sign_:=1. if side==".L" else -1.
			for j in range(1,5):
				var strand:="Serpent%d"%j+side
				var delay:=.046*j+sign_*power*.035
				var fan:=sin(PI*smoothstep(delay,.99,u))*power
				_bend(sk,strand,.12*absf(fan),-.34*fan,.13*sign_*fan)
				_bend(sk,strand+"Head",-.10*absf(fan),.19*fan,0.)
				if j<=3:_bend(sk,strand+"Jaw",.27*absf(fan),0.,0.)
	elif rig==3:
		_bank_pose(sk,lead+entry_bank*(1.-_sweep(u)),lead*cos(PI*u)+entry_bank*(1.-u))
	sk.set_bone_pose_position(root,pos)
	sk.set_bone_pose_rotation(root,(correction*sk.get_bone_pose_rotation(root)).normalized())

func _bank_pose(sk:Skeleton3D, lean:float, follow:float) -> void:
	lean=clampf(lean,-1.,1.)
	follow=clampf(follow,-1.,1.)
	_bend(sk,"Thorax",.06*absf(lean),.14*lean,-.32*lean)
	_bend(sk,"Head",0.,.12*lean,.21*lean)
	_bend(sk,"AbdomenBase",-.10*absf(follow),-.33*follow,.20*follow)
	_bend(sk,"Abdomen3",0.,-.21*follow,.14*follow)
	for side:String in [".L",".R"]:
		_bend(sk,"UpperArm"+side,.12*lean,0.,-.15*lean)
		_bend(sk,"LowerArm"+side,-.12*follow,0.,.16*follow)
		for j in range(1,4):
			var pair:="Wing%d"%j
			_bend(sk,pair+"Root"+side,0.,.08*lean,(.27-.045*j)*lean)
			_bend(sk,pair+"Tip"+side,0.,0.,-.14*follow)

# Only a confirmed front block drives the arms back. The flanking hit
# still gets ordinary impact feedback and never triggers a false catch.
func _block(sk:Skeleton3D, time_left:float) -> void:
	var t:=.27-time_left
	var catch:=smoothstep(.0,.055,t)*(1.-smoothstep(.055,.175,t))
	var push:=smoothstep(.09,.175,t)*(1.-smoothstep(.175,.27,t))
	var recoil:=catch-.33*push
	_bend(sk,"Chest",-.16*recoil,.065*recoil,0.)
	_bend(sk,"Head",.20*recoil,0.,0.)
	for side:String in [".L",".R"]:
		var sign_:=1. if side==".L" else -1.
		_bend(sk,"UpperArm"+side,.23*recoil,-sign_*.14*recoil,0.)
		_bend(sk,"Forearm"+side,-.33*recoil,0.,sign_*.10*recoil)
		_bend(sk,"Hand"+side,.14*recoil,0.,0.)

func _process_modification_with_delta(dt:float) -> void:
	if not is_instance_valid(clock) or not is_instance_valid(actor):return
	var sk:=get_skeleton()
	var key:=clock.assigned_animation
	if phase<1.:
		if key==turn_clip:
			phase=clampf(clock.current_animation_position/span,0.,1.)
		elif clock.is_playing():
			# A stagger or defeat can interrupt a turn. Carry the existing
			# momentum into the blend without rewinding on the new clock.
			phase=minf(1.,phase+dt/.28)
		if phase<1.:_pivot(sk,phase)
	if actor.defeated:return
	if key==&"Duel/Advance":_bank_pose(sk,bank,travel)
	if key==&"Duel/Brace" and actor.hit_time>0. and is_instance_valid(actor.hit_popup) and actor.hit_popup.text=="BLOCKED":
		_block(sk,actor.hit_time)
