extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(1920,1080)
	var t=load("res://scripts/cliffside_title.gd").new()
	root.add_child(t)
	await process_frame
	t.set_process(false)
	var checked:=0
	for dimensions:Vector2i in [Vector2i(1920,1080),Vector2i(3840,2160),Vector2i(1280,720),Vector2i(560,900)]:
		root.size=dimensions
		await process_frame
		await process_frame
		print("ROOT=",root.size," LOGICAL=",t.size," STAGE=",t._stage.size," THEATER_LOGICAL=",t._theater.size*t._theater.scale)
		var cap:=Vector2(1920,1080) if dimensions.x>=dimensions.y else Vector2(1080,1920)
		var expected:Vector2i=Vector2i((Vector2(dimensions)*minf(1.0,minf(cap.x/dimensions.x,cap.y/dimensions.y))).round())
		if expected==t._stage.size:checked+=1
	t.queue_free()
	await process_frame
	print("CANVAS SCALE=",checked,"/4")
	quit(0 if checked==4 else 1)
