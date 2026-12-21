extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var title = load("res://scripts/cliffside_title.gd").new()
	root.add_child(title)
	var seen := {}
	var proper_gloves := false
	var giant_larry := false
	var berry_in_flight := false
	for frame in 1245:
		await process_frame
		berry_in_flight=berry_in_flight or title._jui_berry.visible
		if not title._buff.is_empty():
			seen[title._buff]=title._jui_seat
		proper_gloves=proper_gloves or title._stiffles.has_meta("power_glove_anchors")
		giant_larry=giant_larry or title._larry.scale.x>1.45
	var passed: bool = (
		title.find_children("SummitJuiJuiBush","Node3D",true,false).size()==1
		and berry_in_flight and seen=={"honey":0,"giant":1,"gloves":0}
		and title._prank_count==3 and title._tipped_once
		and proper_gloves and giant_larry and title._buff.is_empty()
		and not title._stiffles.has_meta("power_glove_anchors")
		and title._stiffles.scale.is_equal_approx(Vector3.ONE)
		and title._larry.scale.is_equal_approx(Vector3.ONE)
	)
	if passed:
		print("TITLE JUI QA PASS: one bush, airborne berry, both performers collect, three pranks, fitted gloves and temporary giant scale reset")
	else:
		push_error("Title jui vignette failed: %s, pranks: %s" % [seen,title._prank_count])
	title.queue_free()
	await process_frame
	quit(0 if passed else 1)
