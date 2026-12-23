extends SkeletonModifier3D
## The live turtle has a solid belly court. Only its neck, head and four
## anatomically weighted limbs move here; never scale or move the Shell bone.
var clock := 0.0
var _joints := {}

static func attach(turtle: Node3D) -> void:
	var rigs := turtle.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():
		return
	var rig := rigs[0] as Skeleton3D
	if rig.find_bone("NeckBase") < 0 or rig.find_bone("Shell") < 0:
		return
	var motion: SkeletonModifier3D = load("res://scripts/visual/sleeping_turtle_motion.gd").new()
	motion.name = "SleepingTurtleMotion"
	rig.add_child(motion)

func _ready() -> void:
	var sk := get_skeleton()
	for i in sk.get_bone_count():
		_joints[sk.get_bone_name(i)] = i

func _turn(sk: Skeleton3D, bone: String, euler: Vector3) -> void:
	var ix: int = _joints.get(bone,-1)
	if ix >= 0:
		sk.set_bone_pose_rotation(ix,Quaternion.from_euler(euler))

func _process_modification_with_delta(dt: float) -> void:
	clock = fposmod(clock + dt, 900.0)
	var sk := get_skeleton()
	var breathe := sin(clock*.31)
	var twitch := sin(clock*.47 + .5)
	_turn(sk,"NeckBase",Vector3(.035*breathe,0,0))
	_turn(sk,"NeckMid",Vector3(-.022*breathe,0,0))
	_turn(sk,"Head",Vector3(.025*breathe,0,.03*twitch))
	_turn(sk,"Jaw",Vector3(.025*breathe,0,0))
	_turn(sk,"Fore_LLower",Vector3(.03*breathe,0,.04*twitch))
	_turn(sk,"Fore_RLower",Vector3(.025*breathe,0,-.04*twitch))
	_turn(sk,"Hind_LLower",Vector3(-.03*breathe,0,.025*twitch))
	_turn(sk,"Hind_RLower",Vector3(-.025*breathe,0,-.025*twitch))
	_turn(sk,"Fore_LClaw",Vector3(.03*twitch,0,0))
	_turn(sk,"Fore_RClaw",Vector3(.03*twitch,0,0))
	_turn(sk,"Hind_LClaw",Vector3(.024*breathe,0,0))
	_turn(sk,"Hind_RClaw",Vector3(.024*breathe,0,0))
