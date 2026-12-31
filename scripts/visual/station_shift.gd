extends SkeletonModifier3D
## Leased with the original crew. All staging happens on the visual child.
## A seat, wallet, collision body or remote player is never moved here.
const Toss := preload("res://scripts/visual/police_toss.gd")
var counter: Node3D
var art: Node3D
var officer := false
var clock := 0.
var _bones := {}
var _reach := Vector3.ZERO
var _yaw := 0.
var _drink := 0.
var mouth_amount := 0.
var visitor: Node3D

static func start(node: Node3D, service: Node3D) -> void:
	var player := node.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if is_instance_valid(player) and player.has_animation("idle"):
		player.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		player.play("idle")
	var skeletons := node.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty() or not is_instance_valid(service):return
	var sk := skeletons[0] as Skeleton3D
	var shift = new()
	shift.name = "StationShift"
	shift.counter = service
	shift.art = node.get_child(0)
	shift.officer = node.name == &"StationAttendant"
	for index in sk.get_bone_count():
		shift._bones[String(sk.get_bone_name(index))] = index
	sk.add_child(shift)
	if not shift.officer:
		preload("res://scripts/visual/resident_details.gd").attach_draft(shift.art,shift)

# Rotate in model space. The left and right rest frames are mirrored.
func _rotate(sk: Skeleton3D, bone: String, pitch: float, yaw := 0., roll := 0.) -> void:
	var id: int = _bones.get(bone,-1)
	if id<0:return
	var pose := sk.get_bone_global_pose(id)
	pose.basis = Basis.from_euler(Vector3(pitch,yaw,roll)) * pose.basis
	sk.set_bone_global_pose(id,pose)

func _process_modification_with_delta(dt: float) -> void:
	if not is_instance_valid(counter) or dt<=0.:return
	clock = fmod(clock+dt,24.)
	var sk := get_skeleton()
	if not officer:
		# A slow watch, two sniffs, then a drink when the pail arrives.
		var left: float = maxf(counter._left,counter._replica_left)
		var sip := smoothstep(0.,.36,Toss.HOLD-left)*smoothstep(0.,.32,left)
		_drink = lerpf(_drink,sip,1.-exp(-14.*dt))
		var sniff := smoothstep(12.,13.,clock)*(1.-smoothstep(15.,16.,clock))
		mouth_amount = _drink*(.45+.35*sin(left*TAU*1.9))
		_rotate(sk,"neck",.11*_drink+.054*sniff*(1.-cos(clock*TAU*.84)),.084*sin(clock*TAU/12.)*(1.-_drink))
		_rotate(sk,"head",.055*_drink*sin(left*TAU*1.9),.06*sin(clock*TAU/8.)*(1.-_drink))
		return
	var t: float = counter.throw_time()
	# Check the lane, inspect the wagon, turn back to the pump. Carry the
	# last offset home on cancellation instead of popping the model back.
	var glance := smoothstep(4.,5.2,clock)*(1.-smoothstep(8.,9.4,clock))
	var scan := smoothstep(15.,16.4,clock)*(1.-smoothstep(19.,21.,clock))
	var look := -.58 + .82*glance - .60*scan
	if is_instance_valid(visitor) and visitor.is_inside_tree():
		var near: Vector3 = art.get_parent().to_local(visitor.global_position)
		if near.length_squared()<12.:
			look = atan2(near.x,near.z)
	var target := Vector3.ZERO
	var facing := look
	var scoop := 0.
	var heave := 0.
	var speech := 0.
	if t>=0.:
		var base := art.get_parent() as Node3D
		var buyer := base.to_local(counter.throw_origin())
		var step := base.to_local(counter._seat())
		buyer.y=0.
		var weight := smoothstep(0.,.43,t)*(1.-smoothstep(.93,1.67,t))
		var dir := buyer.normalized() if buyer.length_squared()>.001 else Vector3.FORWARD
		target = (buyer-dir*.376)*weight
		var send := smoothstep(Toss.WINDUP-.05,Toss.WINDUP+.41,t)
		var aim := step-target
		facing = lerp_angle(atan2(dir.x,dir.z),atan2(aim.x,aim.z),send)
		scoop = smoothstep(.26,.53,t)*(1.-smoothstep(.53,Toss.WINDUP,t))
		heave = smoothstep(.51,.71,t)*(1.-smoothstep(.77,1.19,t))
		speech = (1.-smoothstep(1.5,2.3,t))*(.52+.36*sin(t*TAU*4.3))
	if counter.dialogue.visible and counter.dialogue.text=="Time's up!":
		speech = (1.-smoothstep(.36,.68,2.4-counter._talk_left))*(.52+.38*sin(counter._talk_left*TAU*3.8))
	var follow := 1.-exp(-minf(dt,.1)*33.)
	var stride := clampf(_reach.distance_to(target)*9.,0.,1.)
	_reach = _reach.lerp(target,follow)
	_yaw = lerp_angle(_yaw,facing,1.-exp(-dt*14.))
	art.position = _reach
	art.rotation.y = _yaw
	var swing := sin(t*TAU*2.5)*stride
	_rotate(sk,"spine",.29*scoop-.22*heave,0.,.046*swing)
	_rotate(sk,"head",-.12*scoop-.14*heave,.18*sin(clock*TAU/6.) if t<0. else 0.)
	_rotate(sk,"jaw",.26*speech)
	for side in [-1.,1.]:
		var suffix := ".L" if side<0. else ".R"
		_rotate(sk,"thigh"+suffix,.55*swing*side+.31*scoop)
		_rotate(sk,"shin"+suffix,-.59*scoop-.48*maxf(0.,side*swing))
		_rotate(sk,"upperarm"+suffix,.20*scoop-.79*heave-.24*swing*side,side*(.30*heave-.16*scoop))
		_rotate(sk,"forearm"+suffix,-.30*scoop-.38*heave)
