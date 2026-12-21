extends SceneTree
## Real-world context views of the two custom window treatments. The
## camera is temporarily free for capture; no gameplay cameras are changed.
var main
var view
var actor
var folder:String

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.is_empty():
		quit(2)
		return
	folder=args[0] if not args.is_empty() else ""
	seed(49)
	main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main)
	current_scene=main
	while main.pause==null or not main.is_processing():
		await process_frame
	main.start(0)
	for i in 10:
		await physics_frame
	view=main.players[0]
	actor=main.stiffles
	var windows=load("res://scripts/visual/window_rooms.gd")
	var dock:=main.find_child("GoldRoofDispatchHall",true,false) as Node3D
	var bear:=main.find_child("BearWharf",true,false) as Node3D
	if dock==null or bear==null:
		push_error("Live harbors not loaded")
		quit(3)
		return
	var monitor:=dock.get_node("RecessedClosedGlass") as MeshInstance3D
	var shell:=monitor.mesh.surface_get_arrays(0)
	assert(shell[Mesh.ARRAY_VERTEX].size()==12 and dock.has_node("SharedClosedInterior"))
	assert(shell[Mesh.ARRAY_NORMAL][0].dot(shell[Mesh.ARRAY_NORMAL][6])<-.999)
	var office:=dock.get_node("ParallaxRoomPanes") as MeshInstance3D
	var refuge:=bear.find_child("ParallaxRoomPanes",true,false) as MeshInstance3D
	for row in [[office,2,"Cloud Dock"],[refuge,3,"Bear Wharf"]]:
		var panes:MeshInstance3D=row[0]
		if panes==null:
			quit(4)
			return
		var arr:=panes.mesh.surface_get_arrays(0)
		var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
		var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		assert(colors.size()==12 and points.size()==12)
		for color:Color in colors:
			assert(absf(color.g*4.-float(row[1]))<.03)
		assert(panes.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var right:Vector3=Vector3.UP.cross(arr[Mesh.ARRAY_NORMAL][0])
		var delta:Vector3=points[6]-points[0]
		var span:float=windows.CONNECTED_SPANS[row[1]-2]
		assert(absf((colors[6].a-colors[0].a)*span-right.dot(delta))<.024)
		assert(is_equal_approx(colors[6].r,colors[0].r),"Both windows must show the same actor clock.")
		for p:Vector3 in points:
			if row[1]==2:
				assert(absf(p.x-2.225)<.001,"Cloud glass must sit behind the trim and mullions.")
			else:
				assert(absf(p.z-1.512)<.001,"Bear refuge glass must sit inside the reveal.")
		print("HARBOR ROOM PASS ",row[2]," 2 recessed panes, variant ",row[1]," at ",panes.global_position)
	var camp:=main.find_child("CheeksChickCamp",true,false) as Node3D
	assert(camp and camp.has_node("ParallaxRoomPanes") and camp.has_node("RoostLamplight"))
	var roost:=camp.get_node("ParallaxRoomPanes") as MeshInstance3D
	var roost_data:=roost.mesh.surface_get_arrays(0)
	var roost_colors:PackedColorArray=roost_data[Mesh.ARRAY_COLOR]
	assert(roost_colors.size()==12 and roost_colors[0].g>.99)
	assert(absf((roost_colors[6].a-roost_colors[0].a)*windows.CONNECTED_SPANS.z-3.92)<.024)
	assert(is_equal_approx(roost_colors[6].r,roost_colors[0].r))
	var loft:=main.find_child("BrassworksClosedLoft",true,false) as Node3D
	assert(loft and loft.has_node("SharedClosedInterior"))
	var upper:=loft.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(upper.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==72)
	assert(loft.find_children("*","CollisionShape3D",true,false).is_empty())
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(folder)
		main.day.set_process(false)
		main.day.t=.42
		main.day._apply()
		var label:="Cloud Dock"
		await shot(label+" - Dispatch Hall",Vector3(59.7,32.2,-65.0),Vector3(57.65,35.0,-67.25),
			dock.global_position+Vector3(.45,1.88,-.77),56.)
		await pane_view(label+" - Ferry Chart Window",office,Vector3(59.7,32.2,-65.0))
		label="Bear Wharf"
		var b:=refuge.global_position
		var center:=b+Vector3(-.37,1.65,.55)
		await shot(label+" - Summit Refuge",Vector3(-46.3,192.9,-945.1),b+Vector3(-3.95,3.35,-5.46),center,55.)
		await pane_view(label+" - Refuge Window",refuge,Vector3(-46.3,192.9,-945.1))
	print("HARBOR WINDOW QA COMPLETE")
	main.queue_free()
	await process_frame
	quit()

func pane_view(label:String,pane:MeshInstance3D,feet:Vector3)->void:
	var data:=pane.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var target:=Vector3.ZERO
	for i in 6:
		target+=pane.to_global(points[i])/6.
	var outward:Vector3=pane.global_basis*normals[0]
	var eye:=target+outward*1.56+outward.cross(Vector3.UP)*.25+Vector3.UP*.045
	await shot(label,feet,eye,target,48.)

func shot(label:String,feet:Vector3,eye:Vector3,target:Vector3,lens:float)->void:
	RenderingServer.render_loop_enabled=false
	var cam:Camera3D=view.cam.cam
	view.cam.process_mode=Node.PROCESS_MODE_INHERIT
	cam.top_level=false
	actor.global_position=feet
	actor.velocity=Vector3.ZERO
	view.cam.snap()
	for i in 14:
		await physics_frame
	view.cam.process_mode=Node.PROCESS_MODE_DISABLED
	cam.top_level=true
	cam.look_at_from_position(eye,target)
	cam.fov=lens
	RenderingServer.render_loop_enabled=true
	for i in 4:
		await RenderingServer.frame_post_draw
	var vp:Viewport=view.vp
	assert(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)>0)
	assert(vp.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)
	print("HARBOR SCREEN ",label)
