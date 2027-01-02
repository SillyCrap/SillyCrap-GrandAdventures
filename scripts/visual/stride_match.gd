extends RefCounted
## Choose an entry point in this actor's installed gait from the current
## blended skeleton. Sample only the required chains, without a second
## AnimationPlayer, seeking the live clip, or firing method/audio tracks.
const LEGS := preload("res://scripts/visual/jui_acting.gd")
const STEPS := 32

# Each foot is a weighted sum of local markers. The centroids come from
# the lowest 15 mm of the actual deployed skin in legs_for order. Keep
# the toes, separate hooves and even the asymmetric webbing on Ralph.
# Each row is [bone, bind-local centroid, total skin weight / vertex count].
const PATCHES := {
	"stiffles": [
		[["FL_hoof", Vector3(0.00469, 0.04415, -0.02865), 1.0]],
		[["FR_hoof", Vector3(-0.00349, 0.04357, -0.02656), 1.0]],
		[["BR_hoof", Vector3(-0.00441, 0.04394, -0.03202), 1.0]],
		[["BL_hoof", Vector3(0.00782, 0.04398, -0.03045), 1.0]],
	],
	"larry": [
		[["FL_hoof", Vector3(0.00474, 0.06379, -0.02388), 1.0]],
		[["FR_hoof", Vector3(-0.00642, 0.06331, -0.02478), 1.0]],
		[["BR_hoof", Vector3(-0.00659, 0.06359, -0.02484), 1.0]],
		[["BL_hoof", Vector3(0.00745, 0.06378, -0.02746), 1.0]],
	],
	"carl": [
		[["frontfetlock.L", Vector3(0.00989, 0.06224, -0.06539), 1.0]],
		[["frontfetlock.R", Vector3(0.01639, 0.0611, -0.05604), 1.0]],
		[["backfetlock.R", Vector3(0.02473, 0.04911, -0.05423), 1.0]],
		[["backfetlock.L", Vector3(-0.00579, 0.04837, -0.05425), 1.0]],
	],
	"belton": [
		[["rear_hoof.L", Vector3(-0.04641, -0.04064, 0.06268), 1.0]],
		[["rear_hoof.R", Vector3(0.00927, -0.03884, 0.00091), 1.0]],
	],
	"alf": [
		[["frontfetlock.L", Vector3(-0.0003, 0.0655, -0.04452), 1.0]],
		[["frontfetlock.R", Vector3(0.01835, 0.06538, -0.02087), 1.0]],
		[["backfetlock.R", Vector3(0.02448, 0.05931, -0.03641), 1.0]],
		[["backfetlock.L", Vector3(0.00346, 0.05889, -0.03883), 1.0]],
	],
	"casey": [
		[["forecoffin.L", Vector3(0.01236, 0.01507, 0.00414), 1.0]],
		[["forecoffin.R", Vector3(-0.00921, 0.02083, 0.01585), 1.0]],
		[
			["hindcoffin.R", Vector3(-0.00353, 0.00839, -0.03088), 0.99654],
			["root", Vector3(0.08757, 0.28729, 0.00547), 0.00346],
		],
		[
			["hindcoffin.L", Vector3(-0.0044, 0.00596, -0.04309), 0.98124],
			["hindpastern.L", Vector3(-0.03648, 0.01695, -0.01259), 0.01876],
		],
	],
	"cheeks": [
		[
			["foot.L", Vector3(-0.13214, -0.00266, 0.1067), 0.12482],
			["toe_fan.L", Vector3(-0.04257, 0.0642, -0.00576), 0.87518],
		],
		[
			["foot.R", Vector3(-0.05758, 0.01282, 0.10574), 0.14014],
			["toe_fan.R", Vector3(0.01472, 0.04596, 0.00243), 0.85986],
		],
	],
	"walter": [
		[
			["foot.L", Vector3(-0.00316, -0.02509, 0.04113), 0.35357],
			["walter_web_toes.L", Vector3(-0.0552, -0.01931, 0.03276), 0.64642],
		],
		[
			["foot.R", Vector3(-0.00606, -0.05816, 0.05923), 0.36956],
			["walter_web_toes.R", Vector3(0.04254, -0.02012, 0.0587), 0.63043],
		],
	],
	"ram": [
		[
			["foot.L", Vector3(0.0075, -0.00174, 0.04265), 0.00374],
			["hoof.L", Vector3(-0.01585, -0.04645, 0.01426), 0.98529],
			["root", Vector3(-0.09249, 0.04659, 0.00067), 0.00691],
			["shin.L", Vector3(0.00909, 0.20215, 0.01135), 0.00406],
		],
		[["hoof.R", Vector3(-0.00116, -0.05271, 0.04295), 1.0]],
	],
	"ralph": [
		[
			["foot.L", Vector3(-0.02572, -0.07389, 0.06306), 0.69153],
			["hips", Vector3(-0.19147, -0.32274, -0.09584), 0.00496],
			["root", Vector3(-0.18409, 0.07588, 0.00721), 0.00446],
			["shin.L", Vector3(-0.01368, 0.17565, 0.09028), 0.00397],
			["spine", Vector3(-0.19152, -0.38976, -0.1396), 0.00081],
			["thigh.L", Vector3(0.00299, 0.31477, 0.13532), 0.03367],
			["thigh.R", Vector3(-0.37717, 0.26003, 0.07426), 0.00317],
			["webbed_toes.L", Vector3(0.0032, -0.03129, 0.01876), 0.25737],
		],
		[
			["foot.R", Vector3(0.01663, -0.01018, 0.03927), 0.65785],
			["hips", Vector3(0.17698, -0.32333, -0.02435), 0.01348],
			["shin.R", Vector3(0.01373, 0.16458, 0.01937), 0.02291],
			["spine", Vector3(0.17702, -0.39823, -0.06842), 0.01291],
			["thigh.L", Vector3(0.35293, 0.2712, 0.00638), 0.00932],
			["thigh.R", Vector3(-0.00712, 0.32181, 0.0628), 0.12262],
			["webbed_toes.R", Vector3(-0.04144, -0.03245, -0.09319), 0.16086],
		],
	],
	"gomez": [
		[
			["foot.L", Vector3(-0.01426, 0.06671, 0.00874), 0.51407],
			["toe_pad.L", Vector3(0.0046, -0.03708, 0.03741), 0.48591],
		],
		[
			["foot.R", Vector3(0.0685, -0.01672, 0.03855), 0.56112],
			["toe_pad.R", Vector3(0.00912, -0.03353, 0.00018), 0.43887],
		],
	],
	"cat_frantic": [
		[
			["foot.L", Vector3(-0.01522, 0.03301, 0.01995), 0.46564],
			["shin.L", Vector3(0.04448, 0.15867, -0.09367), 0.01233],
			["thigh.L", Vector3(0.05231, 0.35614, -0.05786), 0.00082],
			["toe_pad.L", Vector3(0.02842, -0.02966, 0.05162), 0.52083],
		],
		[
			["foot.R", Vector3(0.03574, -0.05256, 0.05116), 0.55545],
			["toe_pad.R", Vector3(0.04198, -0.02905, -0.00095), 0.44445],
		],
	],
}
const BEAR_GAITS := ["bear_boxing_shuffle", "bear_gorilla_run"]
const OTHER := {
	"bear": ["toe_pad.L", "toe_pad.R", "glove.L", "glove.R"],
	"pom_eye": ["toe.L", "toe.R"],
	"general_pom_kai": ["toe_2.L", "toe_2.R"],
	"medusa": ["spine1", "tail.mid", "tail.tip"],
	"mayor_chuanshan": ["foot_l", "foot_r"],
}

var _joints := PackedInt32Array()
var _local := PackedVector3Array()
var _weights := PackedFloat32Array()
var _ends := PackedInt32Array()
var _paths := {}
var _clips := {}
var _rig := 0
var _version := -1


func _bind(sk: Skeleton3D, key: String) -> void:
	_rig = sk.get_instance_id()
	_version = sk.get_version()
	_paths.clear()
	_clips.clear()
	_joints.clear()
	_local.clear()
	_weights.clear()
	_ends.clear()
	if PATCHES.has(key):
		for patch in PATCHES[key]:
			for link in patch:
				_joints.append(sk.find_bone(link[0]))
				_local.append(link[1])
				_weights.append(link[2])
			_ends.append(_joints.size())
		if not _joints.has(-1):
			return
		# A town variant may have a different set of toe joints.
		_joints.clear()
		_local.clear()
		_weights.clear()
		_ends.clear()
	if OTHER.has(key):
		for bone in OTHER[key]:
			_joints.append(sk.find_bone(bone))
	else:
		for leg in LEGS.legs_for(sk):
			_joints.append(leg.z)
	if _joints.has(-1) or _joints.size() < 2:
		_joints.clear()
		return
	for j in _joints.size():
		_local.append(Vector3.ZERO)
		_weights.append(1.)
		_ends.append(j + 1)


func points(sk: Skeleton3D, poses: Array[Transform3D] = []) -> PackedVector3Array:
	var result := PackedVector3Array()
	var start := 0
	for end in _ends:
		var point := Vector3.ZERO
		for j in range(start, end):
			var b := _joints[j]
			var pose := sk.get_bone_global_pose(b) if poses.is_empty() else poses[b]
			point += (pose * _local[j]) * _weights[j]
		result.append(point)
		start = end
	return result


func _sample(sk: Skeleton3D, root: Node, clip: Animation) -> PackedVector3Array:
	var chain: Array[int] = []
	for joint in _joints:
		var b := joint
		var branch: Array[int] = []
		while b >= 0 and not chain.has(b):
			branch.push_front(b)
			b = sk.get_bone_parent(b)
		chain.append_array(branch)
	var tracks: Array[Vector3i] = []
	var prefix := String(root.get_path_to(sk)) + ":"
	for b in chain:
		var path := NodePath(prefix + String(sk.get_bone_name(b)))
		var ids := Vector3i(-1, -1, -1)
		for kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			var i := clip.find_track(path, kind)
			if i >= 0 and clip.track_is_enabled(i) and clip.track_get_key_count(i) > 0:
				ids[kind - Animation.TYPE_POSITION_3D] = i
		tracks.append(ids)
	var result := PackedVector3Array()
	var poses: Array[Transform3D] = []
	poses.resize(sk.get_bone_count())
	for frame in STEPS:
		var t := clip.length * frame / STEPS
		for k in chain.size():
			var b := chain[k]
			var ids := tracks[k]
			var pose := sk.get_bone_rest(b)
			if ids.x >= 0:
				pose.origin = clip.position_track_interpolate(ids.x, t)
			if ids.y >= 0 or ids.z >= 0:
				var q := clip.rotation_track_interpolate(ids.y, t) if ids.y >= 0 else pose.basis.get_rotation_quaternion()
				var scale := clip.scale_track_interpolate(ids.z, t) if ids.z >= 0 else pose.basis.get_scale()
				pose.basis = Basis(q) * Basis.from_scale(scale)
			var parent := sk.get_bone_parent(b)
			poses[b] = poses[parent] * pose if parent >= 0 else pose
		result.append_array(points(sk, poses))
	return result


# Only called when starting a new gait. Two small paths at most per actor.
# Pose data is per mounted skeleton and per installed Animation resource.
func entry(sk: Skeleton3D, key: String, player: AnimationPlayer, want: String) -> float:
	var allowed := want in BEAR_GAITS if key == "bear" else want in ["walk", "run"]
	if not sk or not allowed or not player.has_animation(want):
		return 0.
	var clip := player.get_animation(want)
	if clip.loop_mode != Animation.LOOP_LINEAR or clip.length <= .01:
		return 0.
	if _rig != sk.get_instance_id() or _version != sk.get_version():
		_bind(sk, key)
	if _joints.is_empty():
		return 0.
	if _clips.get(want) != clip:
		var root := player.get_node_or_null(player.root_node)
		if not root or (root != sk and not root.is_ancestor_of(sk)):
			return 0.
		_paths[want] = _sample(sk, root, clip)
		_clips[want] = clip
	var path: PackedVector3Array = _paths[want]
	var live := points(sk)
	var best := INF
	var phase := 0.
	for frame in STEPS:
		var cost := 0.
		for j in live.size():
			cost += live[j].distance_squared_to(path[frame * live.size() + j])
		if cost < best:
			best = cost
			phase = float(frame) / STEPS
	return phase
