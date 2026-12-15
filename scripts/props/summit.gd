extends Area3D
class_name Summit
## The top. Everyone who's playing has to make it here.

signal reached

var inside := {}
var flag: MeshInstance3D


func build(at: Vector3) -> Summit:
	position = at
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(6, 4, 4)
	col.shape = b; col.position.y = 2
	add_child(col)
	var pole := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.06; pm.bottom_radius = 0.08; pm.height = 4.5
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.55, 0.4, 0.25); pm.material = pmat
	pole.mesh = pm; pole.position = Vector3(0, 2.25, -1.2)
	add_child(pole)
	flag = MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(1.6, 1.0, 0.04)
	var fmat := StandardMaterial3D.new(); fmat.albedo_color = Color(0.85, 0.12, 0.15); fm.material = fmat
	flag.mesh = fm; flag.position = Vector3(0.8, 3.9, -1.2)
	add_child(flag)
	var bell := MeshInstance3D.new(); var bm := SphereMesh.new(); bm.radius = 0.22; bm.height = 0.4
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.95, 0.75, 0.25); bmat.metallic = 0.9; bmat.roughness = 0.25
	bm.material = bmat; bell.mesh = bm; bell.position = Vector3(0.1, 3.2, -1.2)
	add_child(bell)
	body_entered.connect(func(n): if n is Pet: inside[n] = true; reached.emit())
	body_exited.connect(func(n): inside.erase(n))
	return self


func _process(dt: float) -> void:
	flag.rotation.y = sin(Time.get_ticks_msec() / 300.0) * 0.15
