extends SceneTree
## Bake on the ordinary goat only. Keep the source timing, neck, jaw, tail
## and face tracks. Replace the collapsed foreknees and inverted hooves with
## a continuous gallop, using the actual link lengths and a fixed bend pole.
const SOURCE := preload("res://assets/models/stiffles.glb")
const RUN := "res://animations/stiffles_run.tres"
const STEPS := 96
# Contact centre, push, fold, pass, reach, settle. Millimetres and degrees.
# Two samples per sixteenth of phase, with separate front and rear pasterns.
const FRONT := [
	Vector3(0,0,0), Vector3(-65,0,0), Vector3(-120,4,-3), Vector3(-153,28,-20),
	Vector3(-161,54,-39), Vector3(-144,67,-53), Vector3(-115,74,-58), Vector3(-77,74,-52),
	Vector3(-32,65,-40), Vector3(13,58,-26), Vector3(61,58,-10), Vector3(110,59,4),
	Vector3(150,47,10), Vector3(161,24,6), Vector3(125,4,1), Vector3(65,0,0)]
const REAR := [
	Vector3(0,0,0), Vector3(-65,0,0), Vector3(-122,3,1), Vector3(-157,26,7),
	Vector3(-168,50,15), Vector3(-153,63,22), Vector3(-116,73,31), Vector3(-68,74,39),
	Vector3(-16,68,47), Vector3(34,64,50), Vector3(80,67,46), Vector3(123,64,34),
	Vector3(154,46,22), Vector3(161,25,9), Vector3(124,4,1), Vector3(65,0,0)]
const CONTACT := {"FL": 21.5, "FR": 18.0, "BL": 7.0, "BR": 3.5}


func _initialize() -> void:
	bake.call_deferred()


func curve(keys: Array, phase: float) -> Vector3:
	var x := fposmod(phase * .5, 16.0)
	var i := floori(x)
	return keys[i].cubic_interpolate(keys[(i+1)%16], keys[(i+15)%16], keys[(i+2)%16], x-i)


func write(clip: Animation, bone: String, time: float, value: Variant) -> void:
	var kind := Animation.TYPE_POSITION_3D if value is Vector3 else Animation.TYPE_ROTATION_3D
	var idx := clip.find_track(NodePath("stiffles_rig/Skeleton3D:" + bone), kind)
	if time == 0.0:
		while clip.track_get_key_count(idx):
			clip.track_remove_key(idx, clip.track_get_key_count(idx) - 1)
	if value is Quaternion:
		value = value.normalized()
		if time > 0.0 and value.dot(clip.track_get_key_value(idx, clip.track_get_key_count(idx)-1)) < 0:
			value = -value
	clip.track_insert_key(idx, time, value)


func rest(sk: Skeleton3D, bone: int) -> Quaternion:
	return sk.get_bone_global_rest(bone).basis.orthonormalized().get_rotation_quaternion()


func leg(sk: Skeleton3D, clip: Animation, prefix: String, phase: float, time: float) -> void:
	var front := prefix.begins_with("F")
	var goal := curve(FRONT if front else REAR, phase - CONTACT[prefix])
	var upper := sk.find_bone(prefix + "_upper")
	var lower := sk.find_bone(prefix + "_lower")
	var hoof := sk.find_bone(prefix + "_hoof")
	var start := sk.get_bone_global_pose(upper).origin
	var target := sk.get_bone_global_rest(hoof).origin + Vector3(0, maxf(0, goal.y), goal.x) * .001
	var first := sk.get_bone_rest(lower).origin
	var second := sk.get_bone_rest(hoof).origin
	var a := first.length()
	var b := second.length()
	var line := target - start
	var reach := line.length()
	# Keep a small amount of bend at full extension. Feather the limit to
	# prevent a straight knee snapping back during weight transfer.
	var limit := a + b - .002
	var distance := minf(reach, limit) - .004 * pow(maxf(0, 1.0 - absf(reach - limit)/.016), 2)
	var forward := line.normalized()
	var pole := (Vector3.BACK if front else Vector3.FORWARD).slide(forward).normalized()
	var along := (a*a - b*b + distance*distance) / (2*distance)
	var knee := forward * along + pole * sqrt(maxf(0, a*a - along*along))
	var shin := forward * distance - knee
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(upper)).basis.orthonormalized().get_rotation_quaternion()
	var thigh := Quaternion((rest(sk, upper) * first).normalized(), knee.normalized()) * rest(sk, upper)
	var cannon := Quaternion((rest(sk, lower) * second).normalized(), shin.normalized()) * rest(sk, lower)
	var toe := Quaternion(Vector3.RIGHT, deg_to_rad(-goal.z)) * rest(sk, hoof)
	write(clip, prefix + "_upper", time, parent.inverse() * thigh)
	write(clip, prefix + "_lower", time, thigh.inverse() * cannon)
	write(clip, prefix + "_hoof", time, cannon.inverse() * toe)


func bake() -> void:
	var model := SOURCE.instantiate()
	root.add_child(model)
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var clip := (load(RUN) as Animation).duplicate() as Animation
	var base := sk.get_bone_rest(sk.find_bone("root")).origin
	var hips := sk.find_bone("hips")
	var chest := sk.find_bone("chest")
	for j in STEPS + 1:
		var time := clip.length * float(j) / STEPS
		var phase := 32.0 * (j % STEPS) / STEPS
		var angle := TAU * (phase - 5.25) / 32.0
		# He settles into hind drive and front catch, with a smaller rebound
		# before the next stride. No change to character translation or speed.
		var drop := .056 + .009 * cos(2.0*angle) + .004 * sin(angle)
		var origin := base + Vector3(.006 * sin(angle), -drop, 0)
		sk.set_bone_pose_position(sk.find_bone("root"), origin)
		write(clip, "root", time, origin)
		for bone: int in [hips, chest]:
			var pitch := (-.032 if bone == hips else -.041) * cos(angle)
			var pose := sk.get_bone_rest(bone).basis.orthonormalized().get_rotation_quaternion() * Quaternion(Vector3.RIGHT, pitch)
			sk.set_bone_pose_rotation(bone, pose)
			write(clip, sk.get_bone_name(bone), time, pose)
		for prefix: String in CONTACT:
			leg(sk, clip, prefix, phase, time)
	model.free()
	var output := RUN if OS.get_cmdline_user_args().has("--write") else "user://stiffles_stride.tres"
	quit(0 if ResourceSaver.save(clip, output) == OK else 1)
