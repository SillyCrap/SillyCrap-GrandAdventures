extends SceneTree
## What the dressing pass put down, and what found no room.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	await physics_frame
	print("PLACED ", main.dressing.placed)
	for s in main.dressing.skipped:
		print("SKIP ", s)
	quit()
