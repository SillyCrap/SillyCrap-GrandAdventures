extends RefCounted
## Add the combat poses to private copies of the six imported takes.
## Rotations below are offsets in model space, in radians. Timings are
## fractions of the existing cue and recovery, never gameplay timers.
const ZERO:=Vector3.ZERO
var sk:Skeleton3D
var path:NodePath
var native:Animation
var take:Animation
var cue:float

static func install(skeleton:Skeleton3D, skeleton_path:NodePath, player:AnimationPlayer,
		library:AnimationLibrary, attacks:Array, cues:Dictionary) -> void:
	var builder=new()
	builder.sk=skeleton
	builder.path=skeleton_path
	for row in attacks:
		if not cues.has(row.id) or not player.has_animation(row.motion):continue
		builder.native=player.get_animation(row.motion)
		builder.cue=cues[row.id]
		builder.take=builder.native.duplicate()
		match row.id:
			"toxic_brew":builder._brew()
			"caustic_fumigation":builder._exhale()
			"venomous_gaze":builder._gaze()
			"toxic_serpent_strike":builder._bite()
			"six_wing_razor_surge":builder._sweep()
			"venom_stinger_dive":builder._dive()
			_:continue
		library.add_animation(row.motion,builder.take)

# Keep the native travel, scale, cue and loop boundaries. Each action
# starts and ends at its exact source pose. The last few joints can
# follow the strike through the early recovery while the body brakes.
func _pose(bone:String, gather:Vector3, strike:Vector3, recover:Vector3=ZERO, lag:=0.) -> void:
	var id:=sk.find_bone(bone)
	if id<0:return
	var track_path:=NodePath(str(path)+":"+bone)
	var src:=native.find_track(track_path,Animation.TYPE_ROTATION_3D)
	var track:=take.find_track(track_path,Animation.TYPE_ROTATION_3D)
	if track>=0:take.remove_track(track)
	track=take.add_track(Animation.TYPE_ROTATION_3D)
	take.track_set_path(track,track_path)
	var rest:=sk.get_bone_rest(id).basis.get_rotation_quaternion()
	var axes:=sk.get_bone_global_rest(id).basis.get_rotation_quaternion()
	var peak:=cue+lag
	var ready:=cue*.58+lag*.5
	var settle:=peak+(native.length-peak)*.34
	var ticks:=ceili(native.length*24.)
	for frame in ticks+1:
		var at:=minf(frame/24.,native.length)
		var original:=native.rotation_track_interpolate(src,at) if src>=0 else rest
		var offset:Vector3
		if at<ready:offset=gather*smoothstep(0.,ready,at)
		elif at<peak:offset=gather.lerp(strike,smoothstep(ready,peak,at))
		elif at<settle:offset=strike.lerp(recover,smoothstep(peak,settle,at))
		else:offset=recover*(1.-smoothstep(settle,native.length,at))
		var q:=original*axes.inverse()*Quaternion.from_euler(offset)*axes
		take.rotation_track_insert_key(track,at,q.normalized())

# Gather at the belly, heave the right hand up, counterbalance
# with the free hand and let the weight of the pack drag the torso back.
func _brew() -> void:
	_pose("Spine",Vector3(.22,-.10,0.),Vector3(-.12,.13,.04),Vector3(.10,.12,0.))
	_pose("Chest",Vector3(.14,-.12,-.08),Vector3(-.12,.07,.07),Vector3(.15,.05,-.08))
	_pose("Head",Vector3(.10,.15,.08),Vector3(-.04,-.18,-.09),Vector3(.14,-.09,0.))
	_pose("UpperArm.R",Vector3(.08,.18,.08),Vector3(-.39,-.19,-.15),Vector3(-.17,-.08,-.08))
	_pose("Forearm.R",Vector3(-.55,.28,0.),Vector3(-.57,-.08,.13),Vector3(.09,-.26,0.),.035)
	_pose("Hand.R",Vector3(.20,0.,.16),Vector3(.33,.05,-.13),Vector3(-.27,0.,0.),.08)
	_pose("UpperArm.L",Vector3(-.08,-.14,-.08),Vector3(.08,.23,.25),Vector3(-.25,.10,.25))
	_pose("Forearm.L",Vector3(-.37,-.21,0.),Vector3(.22,.13,0.),Vector3(-.19,0.,0.),.04)
	_pose("SporePack",Vector3(.17,0.,.13),Vector3(-.22,.16,-.14),Vector3(.18,0.,.08),.09)
	_pose("TailBase",Vector3(-.17,.51,0.),Vector3(.08,-.44,0.),Vector3(-.07,.29,0.),.07)
	_pose("Jaw",Vector3(.09,0.,0.),Vector3(.25,0.,0.),Vector3(.12,0.,0.))

# Inflate, then drive the shoulders and muzzle into the marked cone.
func _exhale() -> void:
	_pose("Spine",Vector3(-.22,0.,0.),Vector3(.38,0.,0.),Vector3(.17,0.,0.))
	_pose("Chest",Vector3(-.15,0.,-.07),Vector3(.27,0.,.04),Vector3(.06,0.,0.))
	_pose("Head",Vector3(-.07,0.,.06),Vector3(-.51,0.,0.),Vector3(-.11,0.,0.))
	_pose("Jaw",Vector3(.21,0.,0.),Vector3(.32,0.,0.),Vector3(.24,0.,0.))
	_pose("TailBase",Vector3(-.28,.24,0.),Vector3(.24,-.32,0.),Vector3(-.14,.14,0.),.06)
	for s:float in [1.,-1.]:
		var side:=".L" if s>0. else ".R"
		_pose("UpperArm"+side,Vector3(.09,.21*s,.15*s),Vector3(-.73,-.23*s,-.11*s),Vector3(-.32,.22*s,.11*s))
		_pose("Forearm"+side,Vector3(-.41,0.,0.),Vector3(-.15,0.,.12*s),Vector3(-.32,0.,0.),.04)
		_pose("Ear"+side,Vector3(.14,0.,.13*s),Vector3(-.31,0.,-.22*s),ZERO,.05)

# The fixed centre of the stare contrasts with two widening fans.
func _gaze() -> void:
	_pose("Waist",Vector3(.24,0.,0.),Vector3(-.18,0.,0.),Vector3(-.06,0.,0.))
	_pose("Head",Vector3(.03,0.,0.),Vector3(.17,0.,0.),Vector3(.06,0.,0.))
	_pose("Jaw",ZERO,Vector3(.32,0.,0.),Vector3(.13,0.,0.))
	_pose("Tongue",Vector3(.14,0.,0.),Vector3(-.26,.13,0.),Vector3(.11,-.09,0.),.04)
	for s:float in [1.,-1.]:
		var side:=".L" if s>0. else ".R"
		_pose("UpperArm"+side,Vector3(.08,0.,0.),Vector3(-.08,0.,.045*s),Vector3(.03,0.,0.))
		_pose("Forearm"+side,Vector3(.05,0.,0.),Vector3(-.10,0.,0.),Vector3(.04,0.,0.),.03)
		for j in range(1,5):
			var strand:="Serpent%d"%j+side
			_pose(strand,Vector3(.16,.10*s,.17*s),Vector3(-.15,.19*s,-.35*s),Vector3(.04,0.,-.17*s),.03*j)
			_pose(strand+"Head",Vector3(-.13,0.,0.),Vector3(.20,-.31*s,.21*s),ZERO,.04*j)
			if j<4:_pose(strand+"Jaw",ZERO,Vector3(.41,0.,0.),Vector3(.11,0.,0.),.03*j)

# The coil holds the ground. Drive a travelling snap through the necks.
func _bite() -> void:
	_pose("Abdomen",Vector3(-.21,-.13,0.),Vector3(.28,.09,0.),Vector3(.11,.13,0.))
	_pose("Waist",Vector3(-.14,-.15,.14),Vector3(.31,0.,-.06),Vector3(.12,0.,0.))
	_pose("Chest",Vector3(.14,0.,0.),Vector3(.20,0.,0.),Vector3(-.12,0.,0.))
	_pose("Head",Vector3(.12,.21,0.),Vector3(-.34,-.07,0.),Vector3(-.04,-.11,0.))
	_pose("Jaw",Vector3(.11,0.,0.),Vector3(.22,0.,0.),ZERO)
	for s:float in [1.,-1.]:
		var side:=".L" if s>0. else ".R"
		_pose("UpperArm"+side,Vector3(.05,0.,.02*s),Vector3(-.11,0.,-.01*s),Vector3(.06,0.,0.))
		for j in range(1,5):
			var strand:="Serpent%d"%j+side
			var lag:=.027*(j-1)+.016*s
			_pose(strand,Vector3(-.37,.23*s,-.18*s),Vector3(.48,-.19*s,.07*s),Vector3(-.18,.08*s,0.),lag)
			_pose(strand+"Head",Vector3(.24,0.,0.),Vector3(-.59,-.12*s,0.),Vector3(.08,0.,0.),lag+.02)
			if j<4:_pose(strand+"Jaw",Vector3(.17,0.,0.),Vector3(.53,0.,0.),ZERO,lag-.03)

func _sweep() -> void:
	_pose("Thorax",Vector3(-.06,-.51,-.22),Vector3(.23,.36,.17),Vector3(.10,.49,.04))
	_pose("Head",Vector3(.09,.31,.16),Vector3(-.28,-.35,-.19),Vector3(-.13,-.22,0.))
	_pose("AbdomenBase",Vector3(.08,.22,0.),Vector3(-.13,-.34,0.),Vector3(.06,-.14,0.),.09)
	for s:float in [1.,-1.]:
		var side:=".L" if s>0. else ".R"
		_pose("UpperArm"+side,Vector3(.14,.22*s,.49*s),Vector3(-.32,-.80*s,.11*s),Vector3(-.13,-.14*s,.22*s))
		_pose("LowerArm"+side,Vector3(-.19,.18*s,-.31*s),Vector3(-.45,-.53*s,-.15*s),Vector3(.10,.24*s,-.20*s),.095)
		for j in range(1,4):
			var wing:="Wing%d"%j
			_pose(wing+"Root"+side,Vector3(0.,.22*s,.11*s),Vector3(.09,-.38*s,-.12*s),Vector3(-.08,.16*s,.07*s),.03*(j-1))
			_pose(wing+"Tip"+side,ZERO,Vector3(0.,-.17*s,-.10*s),Vector3(0.,.11*s,.06*s),.03*j)

# Curl the abdomen forward underneath the chest on the descent. The
# native root still supplies all the height and travel of the dive.
func _dive() -> void:
	_pose("Thorax",Vector3(.23,0.,0.),Vector3(-.37,0.,0.),Vector3(.16,0.,0.))
	_pose("Head",Vector3(.14,0.,0.),Vector3(.24,0.,0.),Vector3(-.20,0.,0.))
	for j in 4:
		var segment:String=["AbdomenBase","Abdomen2","Abdomen3","Abdomen4"][j]
		_pose(segment,Vector3(.27,0.,0.),Vector3(-.48,0.,0.),Vector3(-.12,0.,0.),.018*(j-3))
	_pose("Stinger",Vector3(.20,0.,0.),Vector3(-.35,0.,0.),Vector3(.05,0.,0.))
	for s:float in [1.,-1.]:
		var side:=".L" if s>0. else ".R"
		_pose("UpperArm"+side,Vector3(-.19,-.51*s,-.24*s),Vector3(.17,.41*s,.63*s),Vector3(.08,.21*s,.16*s))
		_pose("LowerArm"+side,Vector3(-.28,-.26*s,.20*s),Vector3(.18,.54*s,-.19*s),ZERO,.04)
		_pose("Thigh"+side,Vector3(.24,0.,.18*s),Vector3(.38,0.,.27*s),Vector3(.13,0.,.10*s))
