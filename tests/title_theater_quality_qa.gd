extends SceneTree
## Exercise actual title theatre; no campaign load or opening-film changes.
var passed := 0
var checked := 0
func _initialize()->void: run.call_deferred()
func expect(ok:bool,description:String)->void:
	checked += 1
	if ok: passed += 1
	else: push_error(description)

func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1080)
	var title=load("res://scripts/cliffside_title.gd").new()
	root.add_child(title)
	await process_frame
	title.set_process(false)
	for dimensions:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160),Vector2i(560,900),Vector2i(1080,1920),Vector2i(1920,1080)]:
		root.size=dimensions
		await process_frame
		await process_frame
		var cap:=Vector2(1920,1080) if dimensions.x>=dimensions.y else Vector2(1080,1920)
		var intended:Vector2i=Vector2i((Vector2(dimensions)*minf(1.0,minf(cap.x/dimensions.x,cap.y/dimensions.y))).round())
		expect(title._stage.size==intended,"native/capped viewport at "+str(dimensions)+" got "+str(title._stage.size))
		expect((title._theater.size*title._theater.scale).distance_to(title.size)<0.01,"viewport fills logical title layout")
		expect(title._theater.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"explicit linear theatre filtering")
		expect(title._landscape_ranges.size()>150,"authored landscape geometry enrolled")
		var selections={}
		var pairs={}
		for entry:Dictionary in title._landscape_ranges:
			var mesh:GeometryInstance3D=entry.mesh
			selections[mesh]=mesh.visible
			expect(mesh.visibility_range_begin==0.0 and mesh.visibility_range_end==0.0,"no frame-dependent range switch")
			# Native paired geometry uses the same custom AABB/center.
			if entry.begin>0.0 or entry.end>0.0:
				var key:=str(mesh.get_parent().get_instance_id())+" "+str(entry.center)
				if not pairs.has(key):pairs[key]=[]
				pairs[key].append(entry)
		for group:Array in pairs.values():
			if group.size()!=2:continue
			var a:Dictionary=group[0]
			var b:Dictionary=group[1]
			if a.begin==0.0 and is_equal_approx(a.end,b.begin) and b.end==0.0:
				expect(int(a.mesh.visible)+int(b.mesh.visible)==1,"exactly one authored hill LOD")
		for clock:int in range(0,36,3):
			title._shot_clock=float(clock)
			for phase:float in [0.0,.5,1.0]:
				title._frame_camera(phase)
				for mesh:GeometryInstance3D in selections:
					expect(mesh.visible==selections[mesh],"stable authored geometry during camera orbit")
	title.skip_intro()
	expect(title._menu.visible and title.play_button.has_focus(),"existing title skip, menu and focus")
	title.release_loading_theater()
	expect(title._stage==null and title._landscape_ranges.is_empty(),"release retains no title range references")
	title.queue_free()
	await process_frame
	print("TITLE THEATER QUALITY QA: ",passed,"/",checked)
	quit(0 if passed==checked else 1)
