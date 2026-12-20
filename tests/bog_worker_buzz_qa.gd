extends SceneTree
const BEES := preload("res://scripts/bog_reed_bees.gd")
class Probe extends Node3D:
	var controlled:=true
func _initialize() -> void: call_deferred(&"run")
func verify(ok: bool, msg: String) -> bool:
	if not ok:
		printerr("BOG WORKER BUZZ FAIL: ",msg)
		quit(1)
	return ok
func run() -> void:
	var bog:=Node3D.new()
	root.add_child(bog)
	BEES.add_to(bog,[Transform3D(Basis.IDENTITY,Vector3(-159.5,0,-90.5)),Transform3D(Basis.IDENTITY,Vector3(-178,0,-113))])
	var worker=bog.get_node("BogReedBees")
	var p:=Probe.new()
	root.add_child(p)
	p.add_to_group(&"pet")
	var f: Dictionary=worker.flights[0]
	p.global_position=f.perch+Vector3.RIGHT
	worker.set_process(false)
	for j in 15:worker._process(1./60.)
	if not verify(f.active and f.streak.visible and f.wing.size()==2,"near flight and wing roots"):return
	var count:=0
	var sign_old:=0
	var peak:=0.0
	var pivot: Vector3=f.wing[0].position
	for j in 60:
		worker._process(1./60.)
		var a: float=f.wing[0].rotation.z
		var sign_now:=1 if a>.03 else (-1 if a<-.03 else sign_old)
		peak=maxf(peak,absf(a))
		if sign_now!=0 and sign_old!=0 and sign_old!=sign_now:count+=1
		sign_old=sign_now
	if not verify(count>=26 and count<=29 and peak>.60 and f.wing[0].position==pivot,"normal-speed beat, amplitude and pinned root"):return
	p.global_position=f.perch+Vector3(0,0,14.)
	for j in 20:worker._process(1./60.)
	if not verify(f.active and not f.streak.visible,"motion marks disabled at distance"):return
	p.global_position=f.perch+Vector3.RIGHT
	f.t=float(f.duration)+.10
	for j in 20:worker._process(1./60.)
	if not verify(f.active and f.resting and not f.streak.visible and absf(f.wing[0].rotation.z+.17)<.002,"marks off for natural perch"):return
	print("BOG WORKER BUZZ PASS: ",count," half strokes/second, fixed hinge, close-only marks")
	quit()
