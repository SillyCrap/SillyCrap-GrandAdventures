extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var paths=["scripts/story/niu_capture_battle_sequence.gd","scripts/story/niu_native_battle_review.gd","scripts/story/niu_phase_step.gd","scripts/story/niu_mirror_lantern_site.gd","scripts/story/niu_mirror_visit_runtime.gd","scripts/story/marty_disturbance_runtime.gd","scripts/story/marty_disturbance_state.gd","scripts/main.gd","scripts/net_coop.gd","scripts/pause_menu.gd","tests/niu_actual_local_campaign_qa.gd","tests/niu_native_contact_walk_review_qa.gd","tests/niu_mirror_lantern_site_qa.gd","tests/marty_disturbance_main_qa.gd"]
	var failures=0
	for path in paths:
		var script=load("res://"+path) as Script
		var ok=is_instance_valid(script) and script.can_instantiate()
		print("NIU CAMPAIGN PARSE ","PASS " if ok else "FAIL ",path)
		if not ok:failures+=1
	print("NIU CAMPAIGN PARSE ",paths.size()-failures,"/",paths.size());quit(1 if failures else 0)
