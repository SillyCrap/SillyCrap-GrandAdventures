extends SceneTree
## Rebuild in Godot with --headless -s tools/rig/author_larry_actions.gd
## Work in imported metres, +Z forward. Only the offline bake solves limbs.
const DEST := "res://animations/basic/larry_actions.res"
const FEET := ["FL", "FR", "BL", "BR"]
const ANGLES := ["hips", "chest", "neck", "head", "jaw", "tail", "mug"]
var sk: Skeleton3D
var path: String


func _initialize() -> void:
	bake.call_deferred()


func absolute(name: String, rotation: Quaternion) -> void:
	var id := sk.find_bone(name)
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
	var rest := sk.get_bone_global_rest(id).basis.orthonormalized()
	var local := parent.get_rotation_quaternion().inverse() * rotation * rest.get_rotation_quaternion()
	sk.set_bone_pose_rotation(id, local.normalized())


func turn(name: String, pitch: float, yaw := 0.0, roll := 0.0) -> void:
	absolute(name, Quaternion.from_euler(Vector3(pitch,yaw,roll) * (PI / 180.0)))


func shift(x: float, y: float, z: float) -> void:
	var root_id := sk.find_bone("root")
	sk.set_bone_pose_position(root_id, sk.get_bone_rest(root_id).origin + Vector3(x,y,z))


func plant(leg: String, offset: Vector3, toe: float) -> void:
	var top := sk.find_bone(leg + "_upper")
	var mid := sk.find_bone(leg + "_lower")
	var ankle := sk.find_bone(leg + "_hoof")
	var line := sk.get_bone_global_rest(ankle).origin + offset - sk.get_bone_global_pose(top).origin
	var first := sk.get_bone_global_rest(mid).origin - sk.get_bone_global_rest(top).origin
	var second := sk.get_bone_global_rest(ankle).origin - sk.get_bone_global_rest(mid).origin
	var a := first.length()
	var b := second.length()
	var reach := clampf(line.length(), absf(a-b)+.003, a+b-.002)
	var axis := line.normalized()
	var bend := (Vector3.BACK if leg.begins_with("F") else Vector3.FORWARD).slide(axis).normalized()
	var along := (a*a-b*b+reach*reach) / (2.0 * reach)
	var knee := axis*along + bend*sqrt(maxf(0, a*a-along*along))
	absolute(leg + "_upper", Quaternion(first.normalized(), knee.normalized()))
	absolute(leg + "_lower", Quaternion(second.normalized(), (axis*reach-knee).normalized()))
	turn(leg + "_hoof", toe)


func scoot(phase: float) -> void:
	var a := phase * TAU
	var pull := sin(2*a)
	var sway := cos(a-.4)
	shift(.014*sway, -.379+.003*pull, .012*sin(2*a-.7))
	turn("hips", -46+.9*pull, 1.5*sin(a), 1.7*sway)
	turn("chest", -27+2.2*sin(2*a-.55), -4.0*sin(a), -2.6*sway)
	turn("neck", 12+3.3*sin(2*a-1.0), 2*sin(a), 2.4*sway)
	turn("head", 1.2+2.8*sin(2*a-1.6), 2.6*sin(a-.5), -3*sway)
	turn("jaw", 6+3*sin(2*a-2.1))
	turn("tail", 12+3*pull, 14*sin(a))
	turn("mug", 43+2*sin(2*a-.9), -5)
	for side: String in ["L","R"]:
		var sign_x := 1.0 if side=="L" else -1.0
		var u := fposmod(phase + (0.0 if side=="L" else .5),1.0)
		# Reach, catch, pull back under the chest, lift and reach again.
		var swing := clampf((u-.56)/.44,0.0,1.0)
		var lift := sin(PI*swing)
		var stroke := 1.0-2.0*smoothstep(0,.56,u)+2.0*smoothstep(0,1,swing)
		plant("F"+side, Vector3(sign_x*.034,.095*lift,.102+.132*stroke), -32*lift)
		# His haunches slide. Neither hind foot participates in the run.
		turn("B"+side+"_upper", -110+4*sign_x*sway, sign_x*30)
		turn("B"+side+"_lower", -86+5*sign_x*sin(a-.5), sign_x*19)
		turn("B"+side+"_hoof", -110+7*sign_x*sin(a-1.2), sign_x*9)


func flight(phase: float) -> void:
	# All four feet out in FRONT. The two back feet project below and
	# wider than the front pair. The pulse starts at the rump and travels
	# through the chest, leaving the legs extended throughout the loop.
	var a := phase*TAU
	var pulse := .75*sin(a)+.25*sin(2*a)
	shift(0, .018*pulse, .012*cos(a))
	turn("hips", -47+3*pulse)
	turn("chest", -7+3.4*sin(a-.6), 0, 2*sin(a))
	turn("neck", 23+3*sin(a-1.2), 1.8*sin(a), -2*sin(a))
	turn("head", -2+2*sin(a-1.65), 2*sin(a-.25), 2*sin(a-.7))
	turn("jaw", 6+4*sin(a-2.1))
	turn("tail", 14+6*sin(a-.4), 16*sin(a-.8))
	turn("mug", 37+5*sin(a-.85), -5)
	for side: String in ["L","R"]:
		var s := 1.0 if side=="L" else -1.0
		for pair: String in ["F","B"]:
			var front := pair == "F"
			var up := (-95.0 if front else -82.0) + 2.2*sin(a-.4*s)
			var out := (3.0 if front else 14.0) * s
			turn(pair+side+"_upper", up+5, out)
			turn(pair+side+"_lower", up-4, out*.6)
			turn(pair+side+"_hoof", up-2+3*sin(a-.9), out)


func punch(p: float) -> void:
	# A quick lead hoof for the existing glove hit. Catch his weight on
	# the opposite planted pad and fold the punching leg on the return.
	var snap := smoothstep(0,.18,p) * (1.0-smoothstep(.27,.84,p))
	var load := sin(PI*p)
	shift(.041*load, -.032-.055*load, .105*snap)
	turn("hips", -2*load, 4*snap)
	turn("chest", -7*snap, 14*snap, 4*load)
	turn("neck", 14*snap, 5*snap)
	turn("head", 8*load, -5*snap, -4*load)
	turn("jaw", 7*snap)
	turn("tail", 13*load,-22*load)
	turn("mug", 12*load)
	for leg: String in ["FL","BL","BR"]:
		plant(leg,Vector3.ZERO,0)
	turn("FR_upper", -14-83*snap,-3)
	turn("FR_lower", 17+25*load-123*snap,-3)
	turn("FR_hoof", -97*snap)


func dodge(p: float, side: float) -> void:
	var dip := sin(PI*p)
	var push := sin(TAU*p)
	shift(-side*.048*push,-.026-.073*dip,.016*dip)
	turn("hips", 4*push,-8*side*dip,-6*side*push)
	turn("chest", 9*dip,11*side*dip,-14*side*push)
	turn("neck", 16*dip,14*side*dip,10*side*push)
	turn("head", -6*dip,15*side*dip,7*side*push)
	turn("jaw", 6*dip)
	turn("tail", 16*dip,30*side*push)
	turn("mug", 14*dip,12*side*push)
	for leg: String in FEET:
		var lead := leg.ends_with("L") == (side>0)
		var start := 0.0 if lead else .32
		var lift := sin(PI*clampf((p-start)/.68,0.0,1.0))
		var reach := (.115 if lead else -.082)*dip+.044*push
		plant(leg,Vector3(side*reach,.088*lift,.038*lift),-18*lift)


func make_clip(name: String, seconds: float, steps: int, loop: bool) -> Animation:
	var clip := Animation.new()
	clip.length = seconds
	clip.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var bones := ["root"] + ANGLES
	for foot: String in FEET:
		for suffix in ["_upper","_lower","_hoof"]:
			bones.append(foot+suffix)
	for bone in bones:
		var track := clip.add_track(Animation.TYPE_POSITION_3D if bone=="root" else Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(path+":"+bone))
	for j in steps+1:
		sk.reset_bone_poses()
		var phase := float(j % steps if loop else j) / steps
		match name:
			"scoot": scoot(phase)
			"leap": flight(phase)
			"larry_jab": punch(phase)
			_: dodge(phase,1.0 if name=="larry_dodge_l" else -1.0)
		for t in bones.size():
			var id := sk.find_bone(bones[t])
			var time := seconds * j / steps
			if t == 0:
				clip.position_track_insert_key(t,time,sk.get_bone_pose_position(id))
			else:
				var q := sk.get_bone_pose_rotation(id)
				if j>0 and q.dot(clip.track_get_key_value(t,j-1)) < 0:
					q = -q
				clip.rotation_track_insert_key(t,time,q)
	return clip


func bake() -> void:
	var model := (load("res://assets/models/larry.glb") as PackedScene).instantiate()
	root.add_child(model)
	sk = model.find_children("*","Skeleton3D",true,false)[0]
	var player := model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	path = str(player.get_node(player.root_node).get_path_to(sk))
	var library := AnimationLibrary.new()
	library.add_animation("scoot",make_clip("scoot",.46,32,true))
	library.add_animation("leap",make_clip("leap",.52,28,true))
	library.add_animation("larry_jab",make_clip("larry_jab",.32,20,false))
	for side: String in ["l","r"]:
		var key := "larry_dodge_"+side
		library.add_animation(key,make_clip(key,.36,22,false))
	var result := ResourceSaver.save(library, DEST, ResourceSaver.FLAG_COMPRESS)
	print(path, " ", library.get_animation_list(), " ", error_string(result))
	model.free()
	quit(result)
