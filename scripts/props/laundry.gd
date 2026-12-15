extends Node3D
class_name Laundry
## A washing line strung between two posts, with clothes pegged on it. The clothes are real cloth
## (soft bodies) pinned along their top edge, and the wind pushes on them, so they billow and flap.

var cloths: Array[SoftBody3D] = []
var colours := [Color(0.85, 0.2, 0.15), Color(0.2, 0.4, 0.8), Color(0.95, 0.9, 0.75), Color(0.25, 0.6, 0.35), Color(0.9, 0.75, 0.2)]
var a := Vector3.ZERO
var b := Vector3.ZERO
var started := false
var free_points := {}               # cloth -> the points the wind can push (not the pegged ones)


func build(from: Vector3, to: Vector3, count := 4) -> Laundry:
	a = from; b = to
	var rope := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.012; cm.bottom_radius = 0.012; cm.height = a.distance_to(b)
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.75, 0.68, 0.55); cm.material = rmat
	rope.mesh = cm
	add_child(rope)
	rope.position = (a + b) * 0.5
	var d := (b - a).normalized()
	rope.basis = Basis(Quaternion(Vector3.UP, d))
	for side in [a, b]:                                             # the posts
		var post := MeshInstance3D.new(); var pm := CylinderMesh.new()
		pm.top_radius = 0.06; pm.bottom_radius = 0.08; pm.height = side.y; pm.material = Mats.wood()
		post.mesh = pm; post.position = Vector3(side.x, side.y * 0.5, side.z)
		add_child(post)
	for k in count:
		var t := (k + 0.6) / (count + 0.2)
		var at := a.lerp(b, t) - Vector3(0, 0.05, 0)
		var sb := SoftBody3D.new()
		var pm := PlaneMesh.new()
		var w := randf_range(0.6, 0.95); var h := randf_range(0.7, 1.1)
		pm.size = Vector2(w, h); pm.subdivide_width = 5; pm.subdivide_depth = 6
		pm.orientation = PlaneMesh.FACE_Z                         # hanging straight down
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colours[k % colours.size()]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.95
		mat.backlight_enabled = true; mat.backlight = mat.albedo_color * 0.6   # thin: the light comes through
		pm.material = mat
		sb.mesh = pm
		sb.position = at - Vector3(0, h * 0.5, 0)
		sb.rotation.y = atan2(d.x, d.z) - PI * 0.5
		sb.total_mass = 0.25
		sb.linear_stiffness = 0.7
		sb.damping_coefficient = 0.04
		sb.drag_coefficient = 0.02
		sb.simulation_precision = 6
		sb.collision_layer = 0
		sb.collision_mask = 0
		add_child(sb)
		cloths.append(sb)
	return self


## Peg each cloth along its top edge (done once they're in the world).
func _pin() -> void:
	for sb in cloths:
		var top := -1e9
		for i in sb.get_point_count():
			top = maxf(top, sb.get_point_transform(i).y)
		var loose := []
		for i in sb.get_point_count():
			if absf(sb.get_point_transform(i).y - top) < 0.02:
				sb.set_point_pinned(i, true)
			else:
				loose.append(i)
		free_points[sb] = loose
	started = true


func _physics_process(_dt: float) -> void:
	if not started:
		if is_inside_tree():
			_pin()
		return
	var wind = get_node_or_null("/root/Wind")
	if wind == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for sb in cloths:
		var w: Vector3 = wind.at(sb.global_position)
		for i in free_points.get(sb, []):
			var flutter := 1.0 + 0.6 * sin(t * 6.0 + i * 0.9)
			sb.apply_force(i, w * 0.012 * flutter)


## How far the cloth's bottom has blown out (tests).
func billow() -> float:
	var most := 0.0
	for sb in cloths:
		for i in sb.get_point_count():
			var p := sb.get_point_transform(i)
			most = maxf(most, Vector2(p.x - sb.global_position.x, p.z - sb.global_position.z).length())
	return most
