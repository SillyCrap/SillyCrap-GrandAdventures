extends SkeletonModifier3D
## Additive acting beat. Never moves the collision body or rewrites a shared clip.

var head := -1
var phase_offset := 0.0
var clock := 0.0
var dolphin := false
var attentive := false
var speech_age := 10.0
var speech_length := 0.0
var lids: MeshInstance3D
var lid_material: ShaderMaterial
var lid_amount := 0.0
var _lid_visible := false


static func on_model(model: Node3D, offset: float) -> SkeletonModifier3D:
	var sk := _skeleton(model)
	if sk == null or sk.find_bone("head") < 0:
		return null
	var pose := (load("res://scripts/face_pose.gd") as Script).new() as SkeletonModifier3D
	pose.name = "FacePose"
	pose.head = sk.find_bone("head")
	pose.phase_offset = offset
	pose.active = false
	sk.add_child(pose)
	return pose


static func _skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var result := _skeleton(child)
		if result:
			return result
	return null


func speaking(line: String) -> void:
	active = true
	speech_age = 0.0
	speech_length = clampf(float(line.length()) * 0.046, 0.48, 2.7)


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0:
		return
	clock += dt
	var pitch := 0.0
	var roll := 0.0
	var yaw := 0.0
	if dolphin:
		var t := clock + phase_offset
		# Blinks are staggered. A short close, tiny hold, slower reopening.
		var b := fposmod(t, 5.7 + fposmod(phase_offset, 1.7))
		lid_amount = smoothstep(0.0, 0.105, b) * (1.0 - smoothstep(0.14, 0.32, b))
		if lids:
			var show_lid := lid_amount > 0.015
			if show_lid != _lid_visible:
				lids.visible = show_lid
				_lid_visible = show_lid
			if show_lid:
				lid_material.set_shader_parameter("close_amount", lid_amount)
		var peek := pow(0.5 + 0.5 * sin(t * 0.79), 3.0)
		pitch = -(0.042 if attentive else 0.024) * peek
		roll = 0.032 * peek * sin(t * 0.52)
		yaw = (0.058 if attentive else 0.024) * peek * sin(t * 0.49)
	else:
		speech_age += dt
		var t := speech_age
		if t >= speech_length:
			_sleep_if_done.call_deferred()
			return
		var env := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(maxf(0.19, speech_length - 0.35), speech_length, t))
		pitch = (0.028 + 0.043 * sin(t * 9.0)) * env
		roll = 0.040 * sin(phase_offset) * env
		yaw = 0.041 * cos(phase_offset) * env
	var sk := get_skeleton()
	var inv := sk.get_bone_global_pose(head).basis.orthonormalized().inverse()
	var offset := Basis.from_euler(Vector3(pitch, yaw, roll)).get_rotation_quaternion()
	var space := inv.get_rotation_quaternion()
	var q := sk.get_bone_pose_rotation(head)
	sk.set_bone_pose_rotation(head, (q * space * offset * space.inverse()).normalized())


func _sleep_if_done() -> void:
	if not dolphin and speech_age >= speech_length:
		active = false
