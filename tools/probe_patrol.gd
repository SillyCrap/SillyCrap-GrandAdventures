extends SceneTree
## Where the Honey Patrol's loop is too narrow for the wagon.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	for i in 10: await physics_frame
	var pt = main.folk.patrol
	var last := ""
	for h in pt.blocked():
		var k := "%s" % h[1]
		print("BLOCK %5.1f  %s  %s" % [h[0], h[1], h[2]])
	print("TOTAL ", pt.total())
	quit()
