extends SceneTree
## Run: godot --headless --path . --fixed-fps 60 --script qa.gd
func _initialize() -> void:
	call_deferred("go")


func check(ok: bool, what: String) -> bool:
	if not ok:
		printerr("SLUICE FAIL: ",what)
		quit(1)
	return ok


func go() -> void:
	var lab = load("res://lab.tscn").instantiate()
	root.add_child(lab)
	var model = lab.model
	var initial: float = model.mass()
	var start_x: float = lab.wood.position.x
	var start_y: float = lab.wood.position.y
	for i in 110:
		await physics_frame
	if not check(model.volume[0]>initial and model.mass()-model.volume[0]<0.000001 and absf(model.flow[0])<.000001, "closed gate leaked into the next cell"):return
	if not check(lab.gate_body.position.y<lab.GATE_CLOSED_Y+.001,"closed gate did not physically seat"):return
	if not check(absf(lab.wood.position.x-start_x)<.17 and lab.last_force.y>0.2 and absf(lab.wood.position.y-start_y)<.16,"held wood did not float in place"):return
	# Exercise the interactive entry point, not just the solver setting.
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	Input.parse_input_event(event)
	var held: float = model.volume[0]
	var peak := 0.0
	var drift := 0.0
	var error := 0.0
	var minimum := INF
	for i in 570:
		await physics_frame
		var actual: float = model.mass()
		error = maxf(error,absf(actual-(initial+model.inlet_total-model.outlet_total)))
		minimum = minf(minimum,model.volume[0])
		for amount: float in model.volume:
			minimum = minf(minimum,amount)
		peak = maxf(peak,model.flow[0])
		drift = maxf(drift,lab.wood.position.x-start_x)
	if not check(lab.gate_is_open and lab.gate_body.position.y>lab.GATE_CLOSED_Y+1.90,"public key input did not lift gate"):return
	if not check(peak>.90 and model.volume[0]<held-1.0 and model.volume[5]>.025 and model.outlet_total>.005,"downhill transfer did not reach the outfall"):return
	if not check(drift>1.25 and lab.wood.position.x>lab.GATE_X,"wood did not drift through the lifted gate"):return
	if not check(error<.000001 and minimum>=0.0,"non-conservative transfer or negative water"):return
	lab.toggle_gate()
	for i in 60:
		await physics_frame
	if not check(model.gate<.001 and absf(model.flow[0])<.00001,"closing did not stop the transfer"):return
	print("SLUICE PASS cells=",model.N," peak_m3s=",peak," outflow_m3=",model.outlet_total,
		" drift_m=",drift," max_mass_error_m3=",error)
	quit()
