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
	# A lateral nudge near one end and above the center couples yaw and roll.
	var peak_tilt := 0.0
	var peak_yaw := 0.0
	var base_z: float = lab.wood.position.z
	var peak_lateral := 0.0
	lab.wood.apply_impulse(Vector3(0,0,.23),Vector3(.18,.07,0))
	for i in 144:
		await physics_frame
		var tilt := acos(clampf(lab.wood.global_basis.y.dot(Vector3.UP),-1.0,1.0))
		peak_tilt = maxf(peak_tilt,tilt)
		peak_yaw = maxf(peak_yaw,absf(lab.wood.rotation.y))
		peak_lateral = maxf(peak_lateral,absf(lab.wood.position.z-base_z))
	var settled_tilt := acos(clampf(lab.wood.global_basis.y.dot(Vector3.UP),-1.0,1.0))
	if not check(peak_tilt>.026 and peak_yaw>.08 and peak_lateral>.05,"off-center nudge did not produce free roll, yaw and lateral movement"):return
	if not check(settled_tilt<peak_tilt*.45 and lab.wood.angular_velocity.length()<.11 and lab.wet_samples>=2,"buoyancy did not settle the float after the nudge"):return
	# Exercise the interactive entry point, not just the solver setting.
	if not check(lab.stream.wet_reach<.02 and not lab.stream.gate_sheet,"dry downstream reach rendered under a closed gate"):return
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	Input.parse_input_event(event)
	var held: float = model.volume[0]
	var peak := 0.0
	var drift := 0.0
	var error := 0.0
	var minimum := INF
	var visual_peak := 0.0
	var showed_gate := false
	for i in 570:
		await physics_frame
		var actual: float = model.mass()
		error = maxf(error,absf(actual-(initial+model.inlet_total-model.outlet_total)))
		minimum = minf(minimum,model.volume[0])
		for amount: float in model.volume:
			minimum = minf(minimum,amount)
		peak = maxf(peak,model.flow[0])
		visual_peak=maxf(visual_peak,lab.stream.wet_reach)
		showed_gate=showed_gate or lab.stream.gate_sheet
		drift = maxf(drift,lab.wood.position.x-start_x)
	if not check(lab.gate_is_open and lab.gate_body.position.y>lab.GATE_CLOSED_Y+1.90,"public key input did not lift gate"):return
	if not check(peak>.90 and model.volume[0]<held-1.0 and model.volume[5]>.025 and model.outlet_total>.005,"downhill transfer did not reach the outfall"):return
	if not check(drift>1.25 and lab.wood.position.x>lab.GATE_X,"wood did not drift through the lifted gate"):return
	if not check(error<.000001 and minimum>=0.0,"non-conservative transfer or negative water"):return
	if not check(showed_gate and visual_peak>9.6 and lab.stream.reach_surface.mesh.get_surface_count()==1,"visible surge did not traverse one connected downstream surface"):return
	lab.toggle_gate()
	for i in 60:
		await physics_frame
	if not check(model.gate<.001 and absf(model.flow[0])<.00001 and not lab.stream.gate_sheet,"closing did not stop the transfer"):return
	print("SLUICE VISUAL PASS reach_m=",visual_peak," one downstream surface; closed gate draw isolated")
	print("SLUICE PASS cells=",model.N," peak_m3s=",peak," outflow_m3=",model.outlet_total,
		" drift_m=",drift," lateral_m=",peak_lateral," peak_roll_deg=",rad_to_deg(peak_tilt),
		" settled_tilt_deg=",rad_to_deg(settled_tilt)," peak_yaw_deg=",rad_to_deg(peak_yaw)," max_mass_error_m3=",error)
	quit()
