extends SceneTree
## Run three fresh Godot processes (QA_PHASE=take, finish, replay) with
## the same isolated XDG_DATA_HOME. Real quests, pets and SaveGame I/O.

func _initialize() -> void:
	call_deferred("run")


func need(ok: bool, label: String) -> bool:
	if not ok:
		printerr("SIDE_QUEST_SAVE_FAIL ", label)
		quit(1)
	return ok


func press(q, p, target: Node3D) -> void:
	p.global_position = target.global_position + Vector3(.2, 0, 0)
	p.power_t += 1.0
	p.last_interact_t = p.power_t
	q._process(.65)


func run() -> void:
	var phase := OS.get_environment("QA_PHASE")
	var saver: Script = load("res://scripts/save_game.gd")
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var game = main_scene.instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 480:
		if game.is_processing() and game.pause != null and game.quests.props.has("hat") and is_instance_valid(game.quests.rocco_job.cache):
			break
		await process_frame
	var q = game.quests
	if not need(game.is_processing() and game.pause != null and q.props.has("hat") and is_instance_valid(q.rocco_job.cache), "world and quest props built"): return
	var rocco = q.rocco_job
	var wen = game.folk.by_name.get("Old Wen")
	var bo = game.folk.by_name.get("Innkeeper Bo")
	var abbot = game.folk.by_name.get("Abbot Gyal")
	if not need(wen != null and bo != null and abbot != null, "real quest NPCs"): return
	game.start(0,0)
	var balance: int = root.get_node("Game").gold
	q.set_process(false)
	var p1 = game.player(1).pet
	if phase == "finish":
		q._process(.0)
		if not need(q.carrier["delivery"] == p1 and rocco.carrier == p1, "solo resume of a saved split job"): return
	var p = game.join(2,1).pet
	match phase:
		"take":
			if not need(not saver.exists() and q.state["delivery"] == "" and q.state["hat"] == "" and rocco.stage == 0 and q.props["hat"].get_child_count()==0,
					"clean adventure starts from offers"): return
			press(q,p,bo)
			press(q,p,wen)
			if not need(q.state["delivery"] == "on" and q.state["hat"] == "on" and q.props["hat"].visible and q.props["hat"].get_child_count()==0,
					"both jobs accepted from real offers"): return
			p.global_position = q.props["hat"].global_position+Vector3(0,0,5)
			q._process(.05)
			if not need(is_instance_valid(q._hat_visual) and is_instance_valid(q._hat_visual.cat) and not q.hat_delivered,
					"actual nearby thief visual starts with unreleased hat"): return
			p.global_position = q.props["hat"].global_position+Vector3(0,0,30)
			q._process(.05)
			if not need(not is_instance_valid(q._hat_visual) and q.props["hat"].get_child_count()==0 and not q.hat_delivered,
					"moving away before drop removes real art/courier without advancing quest"): return
			p.global_position=q.props["hat"].global_position+Vector3(0,0,5)
			q._process(.65)
			q._process(.65)
			if not need(q.hat_delivered and not q.hat_recovered, "nearby drop completes independently of pickup"): return
			p.global_position=q.props["hat"].global_position+Vector3(0,0,30)
			q._process(.05)
			if not need(q.props["hat"].get_child_count()==0 and q.hat_delivered,
					"leaving after drop removes resolved visual only"): return
			p.global_position = q.props["hat"].global_position
			q._process(.65)
			for i in 256:
				if rocco.offer_available():break
				q.schedule._seed=i+1
			press(q,p,rocco.referee)
			if not need(rocco.stage==1 and rocco.cache.get_child_count()==1 and not rocco.cache_delivered and rocco.clapper==null,"Rocco logical anchor and empty bell only after distant offer"):return
			p.global_position=rocco.cache.global_position+Vector3(0,0,5)
			q._process(.05)
			if not need(is_instance_valid(rocco._cache_drop) and is_instance_valid(rocco._cache_drop.cat) and not rocco.cache_delivered,"actual summit courier carrying clapper"):return
			p.global_position=rocco.cache.global_position+Vector3(0,0,30)
			q._process(.05)
			if not need(rocco._cache_drop==null and rocco.cache.get_child_count()==1 and not rocco.cache_delivered,"early departure clears undelivered clapper visuals"):return
			p.global_position=rocco.cache.global_position+Vector3(0,0,5)
			q._process(.65);q._process(.65)
			if not need(rocco.cache_delivered and not rocco._cache_drop.can_pick_up(),"drop persisted before cat exits"):return
			p.global_position=rocco.cache.global_position+Vector3(0,0,30)
			q._process(.05)
			if not need(rocco.cache_delivered and rocco._cache_drop==null,"delivered clapper clears art when far"):return
			p.global_position=rocco.cache.global_position
			q._process(.1)
			if not need(rocco._cache_drop.can_pick_up() and rocco._cache_drop.cat==null,"return after drop does not repeat courier"):return
			press(q,p,rocco.cache)
			if not need(q.hat_recovered and not q.props["hat"].visible and rocco.stage == 2 and not rocco.cache.visible
					and q.props["delivery"].get_parent() == p.model_root and rocco.carried_prop.get_parent() == p.model_root,
					"hat recovered and crate/clapper visible on P2"): return
			if not need(saver.save(game), "save with all three items held"): return
			var saved = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
			if not need(saved.side_jobs.hat.recovered and saved.side_jobs.hat.delivered and saved.side_jobs.hat.seat == 2 and saved.side_jobs.delivery.seat == 2
					and saved.rocco_bell_quest == 2 and saved.rocco_bell_carrier == 2 and saved.rocco_bell_delivered
					and saved.side_jobs._schedule.accepted.delivery.seat == 2 and saved.side_jobs._schedule.accepted.hat.seat == 2,
					"json persisted exact dispositions and seats"): return
		"finish":
			q._process(.0)
			if not need(game.loaded and q.state["delivery"] == "on" and q.state["hat"] == "on" and q.hat_recovered
					and not q.props["hat"].visible and q.props["delivery"].get_parent() == p.model_root
					and rocco.stage == 2 and not rocco.cache.visible and rocco.carried_prop.get_parent() == p.model_root
					and q.schedule.accepted("delivery").seat == 2 and q.schedule.accepted("hat").seat == 2,
					"clean reload reconstructs held items and moves provisional props back to original seat"): return
			if not need(p1.model_root.get_node_or_null("QuestCrate") == null and p1.model_root.get_node_or_null("RoccosClapperCarried") == null,
					"seat reassignment didn't duplicate props"): return
			var original_pet = p
			if not need(game.play_as(game.player(2), "Chef Whiskers"), "switch current P2 character"): return
			p = game.player(2).pet
			q._process(.0)
			if not need(p != original_pet and q.props["delivery"].get_parent() == p.model_root and rocco.carried_prop.get_parent() == p.model_root,
					"same seat owns items after changing characters"): return
			press(q,p,abbot)
			if not need(q.state["delivery"] == "done" and q.hat_recovered and root.get_node("Game").gold == balance+4,
					"Bo paid four without dropping Wen's hat"): return
			press(q,p,wen)
			press(q,p,rocco.referee)
			if not need(q.state["hat"] == "done" and q.done_count == 2 and rocco.stage == 3 and rocco.clapper.visible
					and root.get_node("Game").gold == balance+9 and not q.props.has("delivery") and rocco.carried_prop == null,
					"one payout for each returned item"): return
			if not need(saver.save(game), "save completed rewards"): return
		"replay":
			if not need(game.loaded and balance == 9 and q.done_count == 2 and rocco.stage == 3 and rocco.clapper.visible,
					"fresh reload restores both completed jobs and bell"): return
			for target in [bo, abbot, wen, q.props["hat"], rocco.cache, rocco.referee]:
				press(q,p,target)
			if not need(root.get_node("Game").gold == balance and not q.props.has("delivery") and not q.props["hat"].visible
					and not rocco.cache.visible and rocco.carried_prop == null and rocco.reward_count == 0,
					"interacting again neither respawns nor pays again"): return
		_:
			if not need(false, "set QA_PHASE"): return
	print("SIDE_QUEST_SAVE_PASS ", phase, " balance=", root.get_node("Game").gold)
	quit()
