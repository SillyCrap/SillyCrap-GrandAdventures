extends SceneTree
## Uses public R input. Asset-driven visual FX are allowed; water level must
## also rise from occupied volume while reported fluid mass stays unchanged.
func _initialize() -> void: go.call_deferred()
func need(ok: bool, tag: String) -> bool:
	if not ok:
		printerr("SLUICE DROP FAIL: "+tag)
		quit(1)
	return ok
func go() -> void:
	var lab = load("res://lab.tscn").instantiate()
	root.add_child(lab)
	lab.model.inlet_rate=0.0
	for i in 25: await physics_frame
	var initial: float = lab.model.head(0)
	var initial_volume: float = lab.model.mass()
	var event:=InputEventKey.new()
	event.keycode=KEY_R
	event.pressed=true
	Input.parse_input_event(event)
	var ripple_seen:=false
	var height_delta:=0.0
	var conservation:=0.0
	for i in 195:
		await physics_frame
		height_delta=maxf(height_delta,lab.model.head(0)-initial)
		ripple_seen=ripple_seen or (lab.stream.impact_age<.30 and lab.stream.impact_gain>.0 and is_instance_valid(lab.drops.splash))
		conservation=maxf(conservation,absf(lab.model.mass()-initial_volume))
	if not need(lab.drops.drops==1 and lab.drops.impact_count==1 and ripple_seen,
			"no splash/ripple from the actual rigid body impact"):return
	if not need(height_delta>.062 and lab.model.occupied[0]>.27 and conservation<1e-8,
			"stone did not displace fluid without creating or deleting it"):return
	if not need(absf(lab.model.flow[0])<.000001,"closed gate leaked under the added pressure"):return
	lab.drops.reset(lab.model)
	await physics_frame
	if not need(absf(lab.model.head(0)-initial)<.001 and lab.model.occupied[0]==0.0,
		"removing the stone didn't release the displacement"):return
	print("SLUICE DROP PASS rise_m=",height_delta," conserved_m3_error=",conservation,
		" one impact ripple and splash; water returned to its initial height")
	quit()
