extends SceneTree
const CHECK = preload("res://scripts/narration_visibility.gd")
var n := 0
var fail := 0
func check(v: bool, label: String) -> void:
	n += 1
	if not v:
		fail += 1
	print(("PASS " if v else "FAIL ") + label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	var character := CharacterBody3D.new()
	stage.add_child(character)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	character.add_child(shape)
	var actor := Node3D.new()
	stage.add_child(actor)
	actor.position = Vector3(0, 0, -30)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	actor.add_child(mesh)
	await physics_frame
	await physics_frame
	check(CHECK.can_see(cam,actor,character), "in-frame actual mesh")
	cam.rotation.y = PI
	check(not CHECK.can_see(cam,actor,character), "facing away")
	cam.rotation.y = 0
	actor.hide()
	check(not CHECK.can_see(cam,actor,character), "hidden model")
	actor.show()
	mesh.layers = 2
	cam.cull_mask = 1
	check(not CHECK.can_see(cam,actor,character), "culled geometry")
	mesh.layers = 1
	actor.position.z = -180
	check(not CHECK.can_see(cam,actor,character), "out of range")
	actor.position.z = -30
	var wall := StaticBody3D.new()
	stage.add_child(wall)
	wall.position = Vector3(0,0,-15)
	var box := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(8,8,1)
	box.shape = slab
	wall.add_child(box)
	await physics_frame
	await physics_frame
	check(not CHECK.can_see(cam,actor,character), "wall occlusion")
	wall.position.x = 20
	await physics_frame
	await physics_frame
	check(CHECK.can_see(cam,actor,character), "clear again")
	var other := Camera3D.new()
	stage.add_child(other)
	other.current = true
	check(not CHECK.can_see(cam,actor,character), "inactive seat camera")
	cam.current = true
	mesh.queue_free()
	await process_frame
	check(not CHECK.can_see(cam,actor,character), "empty wrapper")
	print("%d/%d" % [n-fail,n])
	quit(fail)
