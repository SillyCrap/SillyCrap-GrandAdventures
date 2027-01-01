extends SkeletonModifier3D
## Secondary motion after a strike, or on a verified counter-hit during
## the windup. The native clip and the combat clock retain the strike.
var clock:AnimationPlayer
var actor:Node
var markers:Dictionary={}
var parts:Array[Dictionary]=[]

static func attach(driver:Node, card:int, attacks:Array, cues:Dictionary) -> SkeletonModifier3D:
	var skeletons:Array=driver.model.find_children("*","Skeleton3D",true,false)
	if skeletons.size()!=1:return null
	var sk:Skeleton3D=skeletons[0]
	if sk.has_node("TarotImpact"):return sk.get_node("TarotImpact")
	var layer=new()
	layer.name="TarotImpact"
	layer.actor=driver
	layer.clock=driver.anim
	for row in attacks:
		var clip:StringName=driver._clip(row.motion)
		if clip!=&"" and cues.has(row.id):layer.markers[clip]=cues[row.id]
	layer._fit(sk,card)
	sk.add_child(layer)
	return layer

func _part(sk:Skeleton3D, key:String, axis:Vector3, amount:float, delay:float) -> void:
	var id:=sk.find_bone(key)
	if id<0:return
	var local:=sk.get_bone_global_rest(id).basis.inverse()*axis
	parts.append({"id":id,"axis":local.normalized(),"amount":amount,"delay":delay})

func _fit(sk:Skeleton3D, card:int) -> void:
	for side in [".L",".R"]:
		var sign_:=1. if side==".L" else -1.
		match card:
			1:
				_part(sk,"Ear"+side,Vector3.BACK,-sign_*.42,.024+.018*sign_)
			2:
				# Ripple from temple to crown. Leave the striking heads,
				# the gaze and the coiled support untouched.
				_part(sk,"CrownCurl"+side,Vector3.BACK,sign_*.31,.035+.017*sign_)
				_part(sk,"CrownHead"+side,Vector3.RIGHT,.25,.074)
				for i in range(1,4):
					_part(sk,"Serpent%d"%i+side+"Jaw",Vector3.RIGHT,.31,.018*i)
			3:
				_part(sk,"Mandible"+side,Vector3.UP,sign_*.21,.0)
				_part(sk,"AntennaBase"+side,Vector3.RIGHT,.31,.008)
				_part(sk,"AntennaMid"+side,Vector3.BACK,sign_*.42,.045)
				_part(sk,"AntennaTip"+side,Vector3.RIGHT,-.34,.086)
	if card==1:
		_part(sk,"SporePack",Vector3.BACK,.25,.045)
		_part(sk,"Jaw",Vector3.RIGHT,.23,.0)
		_part(sk,"TailMid3",Vector3.UP,.20,.071)
		_part(sk,"TailTip",Vector3.UP,.31,.10)

func _process_modification_with_delta(_dt:float) -> void:
	if not is_instance_valid(actor) or actor.defeated or not is_instance_valid(clock):return
	var key:=clock.assigned_animation
	if not markers.has(key) and key!=&"Duel/Brace":return
	var t:=clock.current_animation_position
	var elapsed:=t-float(markers.get(key,INF))
	var hit:=.27-float(actor.hit_time)
	if (elapsed<0. or elapsed>.52) and hit>=.27:return
	var sk:=get_skeleton()
	var blend:=smoothstep(0.,.085,t)*smoothstep(0.,.13,clock.current_animation_length-t)
	for part in parts:
		var u:float=clampf(elapsed-part.delay,0.,.42)
		var v:float=clampf((hit-part.delay*.58)/(.27-part.delay*.58),0.,1.)
		# The pack lags behind the outgoing swing and kicks in the
		# opposite direction when struck. Bound simultaneous impulses.
		var follow:=sin(25.*u)*exp(-6.8*u)*(1.-smoothstep(.30,.42,u))
		var recoil:=sin(TAU*v)*(1.-v)
		var angle:float=part.amount*blend*clampf(follow-recoil,-1.,1.)
		if absf(angle)<.0001:continue
		var rot:=sk.get_bone_pose_rotation(part.id)*Quaternion(part.axis,angle)
		sk.set_bone_pose_rotation(part.id,rot.normalized())
