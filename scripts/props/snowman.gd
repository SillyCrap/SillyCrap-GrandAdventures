extends Node3D
class_name Snowman
## The rat kids' snowman: three balls that grow as they work at it (bottom, then middle, then head), a
## carrot nose and coal eyes once it's done; then, sooner or later, somebody knocks it down and they
## start again.

var progress := 0.0                 # 0 nothing .. 1 finished
var built := 0                      # snowmen finished (tests)
var knocked := 0
var balls: Array = []
var face: Node3D
var body: StaticBody3D


func build(at: Vector3) -> Snowman:
	position = at
	name = "Snowman"
	var snow := StandardMaterial3D.new(); snow.albedo_color = Color(0.93, 0.95, 1.0); snow.roughness = 0.9
	snow.rim_enabled = true; snow.rim = 0.3
	for r in [0.42, 0.3, 0.21]:
		var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0
		sm.material = snow; m.mesh = sm
		add_child(m)
		balls.append(m)
	face = Node3D.new()
	add_child(face)
	var coal := StandardMaterial3D.new(); coal.albedo_color = Color(0.05, 0.05, 0.06)
	for x in [-0.07, 0.07]:
		var e := MeshInstance3D.new(); var em := SphereMesh.new(); em.radius = 0.03; em.height = 0.06; em.material = coal
		e.mesh = em; e.position = Vector3(x, 0.05, 0.18); face.add_child(e)
	var nose := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.0; nm.bottom_radius = 0.035; nm.height = 0.18
	var orange := StandardMaterial3D.new(); orange.albedo_color = Color(1.0, 0.5, 0.1); nm.material = orange
	nose.mesh = nm; nose.rotation.x = PI * 0.5; nose.position = Vector3(0, 0.0, 0.26); face.add_child(nose)
	body = StaticBody3D.new()
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.38; sh.height = 1.3; cs.shape = sh; cs.position.y = 0.65
	body.add_child(cs)
	add_child(body)
	_shape()
	return self


## More snow on it (the kids patting it into shape).
func work(amount: float) -> void:
	if progress >= 1.0:
		return
	progress = minf(1.0, progress + amount)
	if progress >= 1.0:
		built += 1
	_shape()


## Knocked down: a puff, and back to nothing.
func knock_down() -> void:
	if progress <= 0.05:
		return
	knocked += 1
	var fx := get_tree().get_first_node_in_group("snowfx") if is_inside_tree() else null
	if fx:
		fx.puff(global_position + Vector3.UP * 0.5, 1.4)
	progress = 0.0
	_shape()


func _shape() -> void:
	var y := 0.0
	for i in balls.size():
		var k := clampf(progress * 3.0 - i, 0.0, 1.0)                # each ball grows in turn
		var m: MeshInstance3D = balls[i]
		var r: float = (m.mesh as SphereMesh).radius
		m.visible = k > 0.02
		m.scale = Vector3.ONE * maxf(k, 0.02)
		m.position.y = y + r * k * 0.9
		y += r * k * 1.75
	face.visible = progress >= 1.0
	face.position.y = (balls[2] as MeshInstance3D).position.y
	(body.get_child(0) as CollisionShape3D).disabled = progress < 0.4
