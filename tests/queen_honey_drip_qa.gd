extends SceneTree
const HONEY := preload("res://scripts/queen_honey_drip.gd")
class Seat extends Node3D:
	var controlled:=true
func _initialize() -> void: call_deferred(&"run")
func check(ok: bool, detail: String) -> bool:
	if not ok:
		printerr("QUEEN HONEY DRIP FAIL: ",detail)
		quit(1)
	return ok
func run() -> void:
	var model:=Node3D.new()
	model.scale=Vector3.ONE*.38
	root.add_child(model)
	model.position=Vector3(0,1.3,0)
	HONEY.add_to(model)
	var fx = model.get_node("QueenHoneyDrip")
	fx.set_process(false)
	var seat:=Seat.new()
	root.add_child(seat)
	seat.add_to_group(&"pet")
	seat.global_position=model.global_position+Vector3(.3,0,2.)
	var had_strand:=false
	var had_bead:=false
	for j in 120:
		fx._process(1./60.)
		for row in fx._drops:
			if row.strand.visible:
				had_strand=true
			if row.bead.visible:
				had_bead=true
				var old: Vector3=row.bead.global_position
				model.position.x+=.22
				fx._process(.012)
				if row.bead.visible:
					var newer: Vector3=row.bead.global_position
					if not check(absf(old.x-newer.x)<.001 and newer.y<old.y,"detached bead follows body or does not fall"):return
				model.position.x-=.22
				break
		if had_strand and had_bead:
			break
	if not check(had_strand and had_bead,"honey did not stretch and detach"):return
	seat.position=Vector3(0,0,20.)
	for j in 30:fx._process(1./60.)
	for row in fx._drops:
		if not check(not row.strand.visible and not row.bead.visible,"distant drip not culled"):return
	print("QUEEN HONEY DRIP PASS: pinned source, free bead gravity, distance cull")
	quit()
