extends SceneTree

class FakeUpdate extends Updater:
	var log: Array[String] = []
	var play := false

	func platform() -> String:
		return "Linux"

	func version() -> String:
		return "0.4.1"

	func uses_play_store() -> bool:
		return play

	func update() -> void:
		log.append("download")

	func install_and_restart(permit: Callable) -> void:
		log.append("restart" if permit.call() else "blocked")

	func open_releases() -> void:
		log.append("release")

var failures := 0
var passed := 0
var commands: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func run() -> void:
	var updater := FakeUpdate.new()
	root.add_child(updater)
	# Resolve scripts only after engine autoloads have been registered.
	# The live controller/menu setup runs without the unrelated 3D backdrop.
	var fixture := GDScript.new()
	fixture.source_code = """extends "res://scripts/cliffside_title.gd"
func _create_theater() -> void:
	pass
func _create_theme() -> void:
	pass
"""
	if fixture.reload() != OK:
		quit(1)
		return
	var title = fixture.new()
	root.add_child(title)
	title.configure(func(): commands.append("new"), func(): commands.append("load"), func(): commands.append("settings"), func(): commands.append("online"), func(): commands.append("quit"))
	title.bind_updater(updater, func(): return true)
	title._intro_done = true
	title.set_menu_active(true)
	title.refresh_menu(true, PackedInt32Array([1]))
	var button: Button = title.get_node("TitleOptions/UpdateButton")
	var progress: ProgressBar = title.get_node("TitleOptions/UpdateProgress")
	var status: Label = title.get_node("TitleOptions/UpdateStatus")
	for state in ["idle", "checking", "current", "none", "store", "unsupported", "manual", "failed"]:
		updater._status(state, "status")
		expect(not button.visible and not progress.visible and not status.visible, "no offer controls from " + state)
	title.settings_button.grab_focus()
	title.navigate(1)
	expect(root.gui_get_focus_owner() == title.quit_button, "controller skips hidden Update and reaches Quit")
	title.activate_focused()
	expect(commands == ["quit"], "Quit invokes configured title action")
	commands.clear()
	title.navigate(1)
	expect(root.gui_get_focus_owner() == title.play_button, "Quit wraps to New Game")
	var release := {"draft": false, "prerelease": false, "tag_name": "v0.5.0",
		"assets": [{"name": "GrandAdventures.x86_64", "state": "uploaded", "size": 123456, "digest": ""}]}
	updater._accept_release(release)
	expect(not button.visible and updater.offer.is_empty(), "unverified checksum cannot advertise an update")
	release.assets[0].digest = "sha256:" + "f".repeat(64)
	release.prerelease = true
	updater._accept_release(release)
	expect(not button.visible and updater.offer.is_empty(), "prereleases cannot advertise an update")
	release.prerelease = false
	release.tag_name = "v0.4.1"
	updater._accept_release(release)
	expect(not button.visible and updater.offer.is_empty(), "installed release cannot advertise an update")
	release.tag_name = "v0.5.0"
	updater._accept_release(release)
	expect(button.visible and not button.disabled and button.text == "Update to v0.5.0", "valid release shows title-only versioned action")
	title.settings_button.grab_focus()
	title.navigate(1)
	expect(root.gui_get_focus_owner() == button, "controller reaches visible Update")
	title.activate_focused()
	expect(updater.log == ["download"], "real title activation calls shared updater")
	updater._status("downloading", "Downloading", .42)
	expect(button.visible and button.disabled and progress.visible and is_equal_approx(progress.value, .42) and status.visible, "download shows percent and non-clickable action")
	expect(root.gui_get_focus_owner() != button, "disabled update does not trap focus")
	updater._status("verifying", "Verifying", 1.)
	expect(button.disabled and progress.visible, "verified download is not installable yet")
	updater._status("failed", "Download failed")
	expect(button.visible and not button.disabled and button.text == "Retry Update" and status.visible, "offered release can retry after download fails")
	button.pressed.emit()
	updater._status("ready", "Restart when ready", 1.)
	expect(button.visible and button.text == "Restart to Update", "verified update requires explicit restart")
	button.pressed.emit()
	updater._status("restarting", "Restarting", 1.)
	expect(button.disabled and status.visible, "restart shows status but cannot be invoked again")
	updater._status("manual", "Get APK from GitHub")
	button.pressed.emit()
	expect(updater.log == ["download", "download", "restart", "release"], "retry, restart and manual actions use the same mocked service")
	updater.play = true
	updater._status("store", "Play handles updates")
	expect(not button.visible, "Play install never displays the GitHub button")
	title.play_button.pressed.emit()
	title.load_button.pressed.emit()
	title.online_button.pressed.emit()
	title.settings_button.pressed.emit()
	expect(commands == ["new", "load", "online", "settings"], "normal title actions are unchanged")
	var main_script: Script = load("res://scripts/main.gd")
	expect(main_script != null and main_script.can_instantiate(), "live Main title binding compiles")
	var pause = load("res://scripts/pause_menu.gd").new().setup(null)
	root.add_child(pause)
	expect(not pause.pages.is_empty() and is_instance_valid(pause.pages.game) and is_instance_valid(pause.pages.settings), "live pause creates Game and Settings pages")
	for name in ["UpdateButton", "UpdateStatus", "UpdateProgress", "UpdateReleases"]:
		expect(pause.find_child(name, true, false) == null, "no " + name + " anywhere in pause")
	pause.queue_free()
	title.queue_free()
	updater.queue_free()
	await process_frame
	print("TITLE UPDATER ", passed, " passed / ", failures, " failed")
	quit(0 if failures == 0 else 1)
