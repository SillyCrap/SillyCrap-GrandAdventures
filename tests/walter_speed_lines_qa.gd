extends SceneTree
## Shared World3D, real player cameras. A close enough neighboring camera
## must not draw another seat's anime quad even though the quad is visible.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var cameras: Array = []
	var walter = load("res://scripts/pet.gd").new()
	walter.who = "walter"
	walter.speed = 7.5
	for slot in range(1, 6):
		var vp := SubViewport.new()
		vp.world_3d = root.world_3d
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(vp)
		var camera = load("res://scripts/pet_camera.gd").new().setup(walter, "p%d_" % slot)
		camera.process_mode = Node.PROCESS_MODE_DISABLED
		vp.add_child(camera)
		camera.cam.current = true
		cameras.append(camera)
	for owner in cameras.size():
		var active = cameras[owner]
		active.rush = 0.0
		active._speed_feel(1.0,walter.speed)
		var lines: MeshInstance3D = active.speed_lines
		if not is_instance_valid(lines) or not lines.visible:
			push_error("Missing Walter sprint lines for owner %d" % (owner+1))
			walter.free()
			quit(2)
			return
		for viewer in cameras.size():
			var camera = cameras[viewer]
			if camera.get_viewport().world_3d != active.get_viewport().world_3d:
				push_error("Test must share the same 3D world")
				walter.free()
				quit(3)
				return
			var sees_lines: bool = (lines.layers & camera.cam.cull_mask) != 0
			if sees_lines != (owner == viewer):
				push_error("Walter P%d sprint lines visible to P%d: %s" % [owner+1,viewer+1,sees_lines])
				walter.free()
				quit(4)
				return
		active._speed_feel(1.0,0.0)
		if lines.visible:
			push_error("Sprint lines didn't clear after Walter stopped")
			walter.free()
			quit(5)
			return
	print("WALTER SPEED LINES PASS: all 5 owners and 20 foreign-camera pairs")
	walter.free()
	quit()
