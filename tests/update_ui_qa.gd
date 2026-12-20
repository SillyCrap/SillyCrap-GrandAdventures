extends SceneTree

class MockUpdater extends "res://scripts/updater.gd":
	func _exe() -> String:
		return OS.get_environment("UPDATE_QA_ROOT").path_join("test-game")
	func _gh_path() -> String:
		return OS.get_environment("UPDATE_QA_ROOT").path_join("fake-gh")
	func can_update() -> bool:
		return true

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	if not ok:
		printerr("UPDATE UI FAIL: ",message)
		quit(1)
	return ok

func wait_for(updater: Node, goal: String) -> bool:
	var until := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < until:
		if updater.state == goal: return true
		await process_frame
	return false

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	var fixture:=OS.get_environment("UPDATE_QA_ROOT")
	if not check(FileAccess.file_exists(fixture.path_join("fake-gh")), "run tests/run_update_ui_mock.sh"):return
	game.updater=MockUpdater.new()
	root.add_child(game)
	current_scene=game
	for i in 420:
		if game.pause != null and game.is_processing(): break
		await process_frame
	if not check(game.pause != null and game.updater != null,"Main and real pause menu"):return
	game.start(0,0)
	var p = game.pause
	p.open()
	p._show("game")
	var button: Button = p.find_child("UpdateButton",true,false)
	var status: Label = p.find_child("UpdateStatus",true,false)
	var bar: ProgressBar = p.find_child("UpdateProgress",true,false)
	var updater: Node = game.updater
	if not check(button!=null and status!=null and bar!=null and button.visible,"actual Game page named controls"):return
	if not check(await wait_for(updater,"none") and status.text.contains("no Linux/Steam Deck download") and not bar.visible,"reported missing v0.3.4 through actual status label"):return
	FileAccess.open(OS.get_environment("UPDATE_QA_ROOT").path_join("mode"),FileAccess.WRITE).store_string("good")
	button.pressed.emit()
	if not check(await wait_for(updater,"available") and button.text.contains("0.3.4"),"actual Check button reaches offer while paused"):return
	button.pressed.emit()
	if not check(button.disabled and bar.visible,"actual download disables button and shows progress bar"): return
	if not check(await wait_for(updater,"ready") and button.text=="Save and Restart" and not button.disabled and bar.value==1.0 and status.text.contains("verified"),"would restart only on explicit actual UI action"):return
	print("UPDATE UI PASS: actual Main/Pause > Game button, missing asset status, paused check/download, bar and explicit ready CTA.")
	quit()
