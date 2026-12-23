extends SkeletonModifier3D
## Walter's source face was molded permanently wide open. Two weighed joints
## now close the bill, retract the tongue into the mouth in the jaw's rotated
## local frame, and retain his original goofy open face while speaking/flapping.
## Other characters' FacePose and all collision/locomotion remain unchanged.
var actor: Node3D
var voice_pose: SkeletonModifier3D
var closed := 0.0
var _jaw := -1
var _tongue := -1
var _open_jaw := Quaternion.IDENTITY
var _open_tongue := Quaternion.IDENTITY
var _tongue_origin := Vector3.ZERO

static func attach(sk: Skeleton3D, who: Node3D, voice: SkeletonModifier3D) -> void:
	var mod: SkeletonModifier3D = load("res://scripts/visual/walter_beak_motion.gd").new()
	mod.name = "WalterBeakMotion"
	mod.actor = who
	mod.voice_pose = voice
	sk.add_child(mod)

func _ready() -> void:
	var sk := get_skeleton()
	_jaw = sk.find_bone("walter_jaw")
	_tongue = sk.find_bone("walter_tongue")
	if mini(_jaw,_tongue)<0:
		active = false
		return
	_open_jaw = sk.get_bone_rest(_jaw).basis.get_rotation_quaternion()
	_open_tongue = sk.get_bone_rest(_tongue).basis.get_rotation_quaternion()
	_tongue_origin = sk.get_bone_rest(_tongue).origin

func _process_modification_with_delta(dt: float) -> void:
	if mini(_jaw,_tongue)<0:
		return
	var opening := clampf(float(voice_pose.get("mouth_amount")),0,1) if is_instance_valid(voice_pose) else 0.0
	if is_instance_valid(actor) and "anim" in actor:
		var animation: AnimationPlayer = actor.get("anim")
		if animation and animation.current_animation in ["flap","act","special","yawn","shout"]:
			opening = maxf(opening,.78)
	closed = move_toward(closed,1.0-opening,maxf(0,dt)*7.5)
	var sk := get_skeleton()
	sk.set_bone_pose_rotation(_jaw,_open_jaw.slerp(Quaternion(Vector3.RIGHT,-.85),closed))
	sk.set_bone_pose_rotation(_tongue,_open_tongue.slerp(Quaternion(Vector3.RIGHT,.10),closed))
	# This is jaw-relative, not a backwards world-space tongue move. Moving
	# along local -Z alone made the tip drop through the chin in a closed pose.
	sk.set_bone_pose_position(_tongue,_tongue_origin+Vector3(.035,.12,-.04)*closed)
