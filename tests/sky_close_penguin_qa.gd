extends SceneTree
const SKY_SCRIPT := preload("res://scripts/sky_life.gd")
class Witness:
	extends Node3D
	var players: Array = []
	func feel(_pos: Vector3,_weight: float,_size: float) -> void: pass
	func all_pets() -> Array: return []
func _initialize() -> void: check_flight.call_deferred()
func check_flight() -> void:
	var witness := Witness.new()
	root.add_child(witness)
	var player := Node3D.new()
	witness.add_child(player)
	witness.players = [{"pet":player}]
	var s := SKY_SCRIPT.new()
	witness.add_child(s)
	s.build()
	s.set_process(false)
	var was := s.penguins.multimesh.instance_count
	if not s.straggle(Vector3(500,0,0),true): quit(1); return
	await physics_frame
	var e := s.straggler
	var n := e.node as Node3D
	n.position = Vector3(150,3,0)
	s._straggler(1./60.)
	if not e.low.visible or e.full.visible or e.wing_cycle.active: quit(2); return
	n.position = Vector3(14,3,0)
	s._straggler(1./60.)
	if e.low.visible or not e.full.visible or not e.wing_cycle.active or e.wing_cycle.current_animation != "flap": quit(3); return
	if e.full.scene_file_path != SKY_SCRIPT.CLOSE_BIRD or s.penguins.multimesh.instance_count != was: quit(4); return
	var rig := e.full.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var wing := rig.find_bone("upperarm.L")
	if wing<0: quit(5); return
	var before := rig.get_bone_pose_rotation(wing)
	var span := 0.0
	for frame in 38:
		await process_frame
		span = maxf(span,before.angle_to(rig.get_bone_pose_rotation(wing)))
	print("Wing span radians ",span)
	if span<.1: quit(6); return
	n.position=Vector3(23.,.4,0.)
	e.target=Vector3(23.,.4,1.)
	e.tumble=0.
	s._straggler(1./60.)
	if e.stage!="slide" or not e.full.visible or e.wing_cycle.active: quit(7); return
	print("CLOSE PENGUIN PASS: %d distant slots, rigged near flyby, moving flipper, authored flap relinquishes belly-slide transition"%was)
	witness.queue_free()
	await process_frame
	quit()
