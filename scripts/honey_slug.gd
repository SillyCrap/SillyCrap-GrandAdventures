extends Node3D
## Owner-supplied model meshes with explicit anatomical skeletons. Geometry,
## UVs and color remain the actual originals. The cave form uses a muscular
## snail foot and arms; the grown form has its own biped limbs and baked milk.
const SMALL_PATH := "res://assets/models/folk/mountain_snail.glb"
const SUPER_PATH := "res://assets/models/folk/super_slug.glb"
const Ribbon := preload("res://scripts/visual/motion_ribbon.gd")
var wake: Array[Ribbon] = []
var actual: Node3D
var rig: Skeleton3D
var elbows: Array[Node3D] = []
var bone_ids := {}
var swig := 0.
var age := 0.
var grown := false

# Real idle show-off: use the existing rig's flex strength, never move the body.
const IDLE_VOICE_GATE := preload("res://scripts/story/voice_scene_gate.gd")
# Owner rejected the first and later audition takes; play no voice until a real approved performance arrives.
const GRUNT_PATHS: Array[String] = []
var _idle_flex_clock := 0.0
var _idle_flex_latched := false
var _idle_grunt_next := 0
var _idle_grunts: Array[AudioStream] = []

func _idle_scene_ready() -> bool:
	if not is_inside_tree() or get_tree().paused:return false
	var main := get_tree().root.get_node_or_null("Main")
	return is_instance_valid(main) and main.has_method("is_playing") and main.is_playing() \
		and not IDLE_VOICE_GATE.cinematic(main)

func idle_flex(dt: float, eligible: bool) -> float:
	if not grown or not eligible or not _idle_scene_ready():
		_idle_flex_clock = 0.0
		return 0.0
	if dt > 0.0 and is_finite(dt):
		_idle_flex_clock = fposmod(_idle_flex_clock + minf(dt,.15),22.0)
	return sin(PI * clampf((_idle_flex_clock - 8.0) / 5.0,0.0,1.0))

# One short voice at the rising flex, not on the descending side. The caller
# opts in only from real game actors (never roster previews or generic poses).
# Consume silent/cinematic edges too, so a resumed pose cannot replay a grunt.
func idle_flex_voice(dt: float, strength: float, eligible: bool) -> void:
	if strength < .08:
		_idle_flex_latched = false
	if strength < .35 or _idle_flex_latched:return
	_idle_flex_latched = true
	if dt <= 0.0 or not is_finite(dt) or not eligible or not grown or not is_instance_valid(rig) \
		or not is_visible_in_tree() or not _idle_scene_ready():return
	var sfx := get_node_or_null("/root/Sfx")
	if not is_instance_valid(sfx) or not sfx.has_method("play_stream"):return
	if _idle_grunts.is_empty():
		for path in GRUNT_PATHS:
			if ResourceLoader.exists(path):
				var take := load(path) as AudioStream
				if take:_idle_grunts.append(take)
	if _idle_grunts.is_empty():return
	var at := rig.to_global(rig.get_bone_global_pose(bone_ids["head"]).origin) if bone_ids.has("head") else global_position
	if not at.is_finite():return
	var take := _idle_grunts[_idle_grunt_next % _idle_grunts.size()]
	_idle_grunt_next += 1
	sfx.play_stream(take,at,-12.0,1.0,"Voice",18.0,2.5)


func build(super_form: bool) -> Node3D:
	if is_instance_valid(actual):return self
	grown=super_form
	var pack:PackedScene=load(SUPER_PATH if grown else SMALL_PATH)
	actual=pack.instantiate()
	actual.name="OriginalGoldenRingSlug" if grown else "OriginalMountainSnail"
	add_child(actual)
	for shape: MeshInstance3D in actual.find_children("*","MeshInstance3D",true,false):
		shape.extra_cull_margin=.27
		# The imported original color/roughness and UV layout remain intact.
	var found:=actual.find_children("*","Skeleton3D",true,false)
	if found.is_empty():
		push_error("Original slug model is missing its authored skeleton")
		return self
	rig=found[0] as Skeleton3D
	for i in rig.get_bone_count():
		bone_ids[rig.get_bone_name(i)]=i
	if grown:
		for hand in ["hand.L","hand.R"]:
			var attached:=BoneAttachment3D.new()
			attached.name="RealSlugHand_"+hand
			rig.add_child(attached)
			attached.bone_name=hand
			var mount:=Node3D.new()
			attached.add_child(mount)
			# Gloves have an existing 0.337-m local shaft offset in Powers.
			mount.position=Vector3(0,-.337,0)
			elbows.append(mount)
	return self

# The sculpt joins the hem to the hip, the tail and even the right shin.
# A turn has to travel through the whole silhouette. Twisting each side
# independently pulls the folds apart. The loose motion stays on the trim.
var _wind: Node
var _anchor := Vector3.INF
var _heading := Vector3.ZERO
var _motion := Vector3.ZERO
var _cloth := Vector2.ZERO
var _cloth_speed := Vector2.ZERO
var _air := 0.
var _flight := 0.
var _steer := 0.
var _stride := 0.
var _bank := 0.
var _step := 0.

func _wake(dt: float, emit: bool) -> void:
	if emit and wake.is_empty():
		for i in 2:
			var streak := Ribbon.new(.21,.023,.26*i)
			streak.name = "GoldWake"+str(i)
			add_child(streak)
			wake.append(streak)
	for i in wake.size():
		if emit:
			var j: int = bone_ids["capeHem.L" if i==0 else "capeHem.R"]
			var at := rig.get_bone_global_pose(j)*Vector3(-.052 if i==0 else .052,-.047,-.04)
			wake[i].follow(dt,true,rig.to_global(at))
		else:
			wake[i].follow(dt,false)


func _clear_motion() -> void:
	for streak in wake:streak.clear()
	_anchor = Vector3.INF
	_motion = Vector3.ZERO
	_cloth = Vector2.ZERO
	_cloth_speed = Vector2.ZERO
	_air = 0.
	_flight = 0.
	_steer = 0.
	_stride = 0.
	_bank = 0.
	_step = 0.

# Sample the parent frame before the cosmetic lean. This also works on
# RingKeeper's patrol, which has no player velocity or physics body.
func _follow(dt: float, speed: float, airborne: bool, powered: bool, bank: float) -> void:
	var world := global_transform if is_inside_tree() else transform
	var axes := world.basis.orthonormalized()
	var now := world.origin
	var jump := now - _anchor
	var reset := not _anchor.is_finite() or jump.length_squared() > 6.25 or dt > .15 or not is_visible_in_tree()
	var thrust := float(airborne and powered)
	if reset:
		_clear_motion()
		_air = float(airborne)
		_flight = thrust
		_stride = speed
		_bank = bank
		_heading = axes.z
	var turn := 0.
	var velocity := Vector3.ZERO
	if dt > 0. and not reset:
		velocity = (jump / dt).limit_length(16.)
		turn = clampf(_heading.signed_angle_to(axes.z,axes.y) / dt,-8.,8.)
	_anchor = now
	_heading = axes.z
	if dt <= 0.:
		_bank = bank
		_stride = speed
		_air = float(airborne)
		_flight = thrust
		return
	var h := minf(dt,.1)
	var wind := Vector3.ZERO
	if is_inside_tree():
		if not is_instance_valid(_wind):
			_wind = get_tree().root.get_node_or_null("Wind")
		if is_instance_valid(_wind):
			wind = _wind.at(now)
	var flow := axes.transposed() * (wind-velocity)
	var impulse := axes.transposed() * (velocity-_motion).limit_length(8.)
	_motion = velocity
	_air = move_toward(_air,float(airborne),h*8.)
	_flight = move_toward(_flight,thrust,h*5.5)
	_steer = lerpf(_steer,turn/8.,1.-exp(-12.*h))
	_stride = move_toward(_stride,speed,h*8.)
	_bank = move_toward(_bank,bank,h*8.)
	_step = fposmod(_step + h*(6.5+6.*_stride), TAU)
	var target := Vector2(.13*flow.x-.072*turn-.60*_bank, -.11*flow.z+.08*absf(flow.y))
	target = target.clamp(Vector2(-1.,-.35),Vector2.ONE)
	_cloth_speed += Vector2(-impulse.x,absf(impulse.y)+impulse.z*.55)
	var steps := maxi(1,ceili(h*120.))
	var step := h/steps
	for i in steps:
		_cloth_speed += ((target-_cloth)*289.-_cloth_speed*20.)*step
		_cloth = (_cloth+_cloth_speed*step).clamp(Vector2(-1.,-.5),Vector2.ONE)


# Calibrated load points on each broad sole and the underside of the
# trailing foot. Bank around the supporting edge of the actual sculpt.
# Only the visual child moves. The Pet collider and path stay authoritative.
func _support(air: float) -> void:
	var low := INF
	for suffix in [".L",".R"]:
		var left: bool = suffix==".L"
		var foot := rig.get_bone_global_pose(bone_ids["foot"+suffix])
		var toe := rig.get_bone_global_pose(bone_ids["toe"+suffix])
		var heel := Vector3(-.109,-.060,-.004) if left else Vector3(-.027,-.047,-.041)
		var pad := Vector3(-.052,-.023,.004) if left else Vector3(-.048,-.024,.027)
		low = minf(low,(actual.basis*(foot*heel)).y)
		low = minf(low,(actual.basis*(toe*pad)).y)
		if left:
			low = minf(low,(actual.basis*(foot*Vector3(-.015,-.059,-.058))).y)
		else:
			low = minf(low,(actual.basis*(toe*Vector3(.013,-.023,.008))).y)
	var tail := rig.get_bone_global_pose(bone_ids["tailTip"])
	low = minf(low,(actual.basis*(tail*Vector3(.034,-.024,-.019))).y)
	# Ground banks pivot about the load-bearing side. In flight roll
	# around the belt instead, keeping the torso over the collision box.
	var belt := Vector3(0.,.44,0.)
	actual.position = Vector3(0.,-low,0.).lerp(belt-actual.basis*belt,air)


## Ring encounter may drop the visual far away without touching its state.
## The playable form keeps its ordinary lifecycle; no rig data is edited.
func unload_visual()->void:
	for streak in wake:streak.queue_free()
	wake.clear()
	if is_instance_valid(actual):actual.queue_free()
	actual=null
	rig=null
	elbows.clear()
	bone_ids.clear()
	_clear_motion()


func _rotate(bone: String, axis: Vector3, angle:float)->void:
	if bone_ids.has(bone):
		rig.set_bone_pose_rotation(bone_ids[bone],Quaternion(axis,angle))

# A measured local-space compensation keeps the authentic milk rim near the
# mouth while bringing the bottle clear of its own shoulder. The bottle bone
# and original hand/prop geometry remain untouched; zero strength is exact rest.
func _joint_offset(bone: String, local_rotation_vector: Vector3, strength: float) -> void:
	if strength<=0.0 or not bone_ids.has(bone):return
	var angle:=local_rotation_vector.length()
	if angle<=0.00001:return
	var id:int=bone_ids[bone]
	var delta:=Quaternion(local_rotation_vector/angle,angle*strength)
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id)*delta)

func pose(dt: float,speed: float,flex := 0.,flying := false,bank := 0.,powered := true) -> void:
	if rig==null:return
	age+=dt
	swig=maxf(0.,swig-dt)
	var sip:=smoothstep(0.,.43,minf(swig,2.35-swig))
	var stride:=clampf(speed,0.,1.)
	var cycle:=age*4.3
	if grown:
		_follow(dt,stride,flying,powered,clampf(bank,-1.,1.) if swig<=0. else 0.)
		stride = _stride
		cycle = _step if dt>0. else age*(6.5+6.*stride)
		var air := smoothstep(0.,1.,_air)
		var thrust := air*smoothstep(0.,1.,_flight)
		var dive := thrust*stride*(1.-sip)
		var turn := _steer*air*stride*(1.-absf(_bank))
		var lean := _bank
		var tuck := absf(lean)
		var pulse := sin(age*3.)
		# Chest first when steering under power, chin up on a vertical
		# launch. Let the boots drop back underneath on release.
		actual.rotation.x = (-.12*air-.08*thrust)*(1.-.82*sip)+.89*dive-.011*sip-.013*flex
		actual.rotation.z = .009*sin(cycle)*stride-(.29+.16*air)*lean-.028*_cloth.x*air-.32*turn
		_rotate("spine",Vector3.RIGHT,.008*pulse-.045*flex)
		_rotate("chest",Vector3.RIGHT,.009*pulse-.032*flex)
		_rotate("neck",Vector3.RIGHT,.04*sip-.15*dive)
		_rotate("head",Vector3.UP,-.065*sip+.022*sin(age*1.4)+.044*turn*(1.-sip))
		_joint_offset("head",Vector3(-.15,0.,0.),dive)
		_rotate("jaw",Vector3.RIGHT,.09*sip+.014*sin(age*3.5))
		# The drinking arm yields from the competing flex/stride gesture as the
		# bottle rises. The other arm, torso, cape and legs keep their motion.
		var free_left:=1.-sip
		_rotate("shoulder.L",Vector3.BACK,.39*flex*free_left)
		_rotate("upperarm.L",Vector3.BACK,.12*sip+.032*sin(cycle)*stride*free_left)
		_rotate("forearm.L",Vector3.BACK,-.87*sip+.25*flex*free_left)
		_rotate("hand.L",Vector3.BACK,-.13*sip)
		_joint_offset("shoulder.L",Vector3(0.030739801,-0.098579170,-0.019208701),sip)
		_joint_offset("upperarm.L",Vector3(0.163589788,-0.123750541,0.138894752),sip)
		_joint_offset("forearm.L",Vector3(0.500000000,0.153392691,0.250000000),sip)
		_joint_offset("hand.L",Vector3(-0.328618069,0.198822019,-0.313660603),sip)
		_rotate("shoulder.R",Vector3.BACK,.09*flex-.04*air)
		_rotate("forearm.R",Vector3.BACK,-.70*flex+.015*sin(cycle)*stride)
		_rotate("hand.R",Vector3.RIGHT,.05*flex)
		for i in 2:
			var suffix: String=[".L",".R"][i]
			var side:=1. if i==0 else -1.
			var swing := sin(cycle)*side*stride*(1.-.78*air)
			var lift := maxf(0.,cos(cycle)*side)*stride*(1.-.78*air)
			_rotate("thigh"+suffix,Vector3.RIGHT,.088*swing+.045*air+.051*thrust)
			_rotate("shin"+suffix,Vector3.RIGHT,-.099*lift-.065*air-.085*thrust)
			_rotate("foot"+suffix,Vector3.RIGHT,-.09*swing+.07*lift+.07*thrust)
			_rotate("toe"+suffix,Vector3.RIGHT,-.06*lift-.04*thrust)
			# The eyes spot the turn before the tail catches up. On a
			# gulp both stalks curl in towards the bottle.
			_rotate("stalk"+suffix,Vector3.BACK,.04*sin(age*1.9+side)-.17*lean-.10*turn-side*.065*sip)
			_rotate("stalkMid"+suffix,Vector3.RIGHT,.05*sin(age*2.6+side)-.39*tuck-.23*flex-.11*sip-.17*dive)
			_rotate("eye"+suffix,Vector3.UP,.065*sin(age*1.5+side)+.23*lean+.18*turn-.15*sip)
			var ripple := lerpf(sin(age*3.+side),sin(age*7.+side),thrust)
			var cloth := .014*ripple+.021*thrust+.027*flex+.016*_cloth.y
			_rotate("cape"+suffix,Vector3.RIGHT,cloth)
			_rotate("capeHem"+suffix,Vector3.RIGHT,.020*sin(age*4.7+side)+.047*thrust+.029*flex+.019*_cloth.y+.012*side*_cloth.x)
		_rotate("tailBase",Vector3.UP,.024*pulse*(.4+stride)+.019*_cloth.x)
		_rotate("tailMid",Vector3.UP,.053*sin(age*3.-.8)*(.3+stride)+.058*_cloth.x)
		_rotate("tailTip",Vector3.UP,.15*sin(age*3.-1.4)*(.3+stride)+.16*_cloth.x)
		_rotate("shell",Vector3.RIGHT,.009*sin(age*2.2)+.014*flex)
		_support(air)
		_wake(dt,flying and powered and thrust>.2 and dt>0. and is_visible_in_tree())
	else:
		actual.rotation.z=.022*sin(age*2.)*(.5+stride)
		# Grounded crawl: undulate the long ventral foot and move the
		# forelimbs independently; the stone shell stays on the mantle.
		_rotate("footFront",Vector3.RIGHT,.017*sin(cycle)*stride)
		_rotate("footRear",Vector3.UP,.07*sin(cycle)*stride)
		_rotate("footTip",Vector3.UP,-.13*sin(cycle-.65)*stride)
		_rotate("mantle",Vector3.RIGHT,.025*sin(cycle)*stride)
		_rotate("head",Vector3.RIGHT,.025*sin(age*2.1)-.017*stride)
		_rotate("jaw",Vector3.RIGHT,.028*sin(age*1.9))
		_rotate("shell",Vector3.RIGHT,.011*sin(age*2.6))
		for i in 2:
			var suffix: String=[".L",".R"][i]
			var wave:=sin(cycle+i*PI)*stride
			_rotate("stalk"+suffix,Vector3.BACK,.045*sin(age*2.3+i))
			_rotate("stalkMid"+suffix,Vector3.RIGHT,.04*sin(age*2.4+i))
			_rotate("eye"+suffix,Vector3.UP,.045*sin(age*1.6+i))
			_rotate("shoulder"+suffix,Vector3.RIGHT,.05*wave)
			_rotate("forearm"+suffix,Vector3.RIGHT,.13*wave)
			_rotate("hand"+suffix,Vector3.RIGHT,-.055*wave)
			_rotate("digits"+suffix,Vector3.RIGHT,.02*wave)
	rig.force_update_all_bone_transforms()
