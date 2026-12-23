extends SceneTree
## Verify live unlock and compare the same city with and without the
## backdrop from independently positioned render cameras.
const ORIGIN := Vector3(0.0,2.1,-17.0)
const TURN_TARGET := Vector3(.2,25.0,70.0)
const BEE_VIEW := preload("res://scripts/bee_latis_view_access.gd")
const PATH := preload("res://scripts/bee_latis_path.gd")
const ROAD := "res://scripts/bee_latis_road.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		await campaign()
	else:
		await view_check(args[0])
	quit()

func campaign() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	game.start(1)
	var gate: Node=game.level.find_child("GrandBeeLatisGate",true,false)
	assert(gate and not gate.has_node("RoyalAscent"))
	game.story.beaten=true
	for i in 30:
		if gate.has_node("RoyalAscent/GrandBeeLatis/InsideTheBowl"):
			break
		await process_frame
	var city:=gate.get_node("RoyalAscent/GrandBeeLatis") as Node3D
	var massif:=city.get_node("InsideTheBowl") as Node3D
	var wrap:=city.get_node("HoneyCloudWrap") as MeshInstance3D
	assert(not city.has_node("HoneyDomeSquare"))
	assert(game.player(1) and game.player(2) and wrap and massif)
	var p1=game.player(1)
	var p2=game.player(2)
	var saved_a:Vector3=p1.pet.global_position
	var saved_b:Vector3=p2.pet.global_position
	p1.pet.global_position=city.to_global(Vector3(0.,-.67,-13.))
	# (The sky's there from well down the keepers' stair, so it never changes in front of anybody: only who's deep in the mountain hasn't got it.)
	p2.pet.global_position=city.to_global(Vector3(0.,0.,1.65))
	p2.cam.sync_bee_latis_view()
	assert(p2.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER))
	p2.pet.global_position=city.to_global(Vector3(0.,-29.,61.))
	p1.cam.sync_bee_latis_view()
	p2.cam.sync_bee_latis_view()
	assert(p1.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER))
	assert(not p2.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER))
	# A third person camera can see beyond the door before feet cross it.
	p1.cam.cam.global_position=city.to_global(ORIGIN)
	p2.cam.cam.global_position=p1.cam.cam.global_position
	assert(p2.cam.cam.global_position.is_equal_approx(city.to_global(ORIGIN)))
	p2.cam.sync_bee_latis_view()
	assert(not p2.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER))
	p1.pet.global_position=p2.pet.global_position
	p1.cam.sync_bee_latis_view()
	assert(not p1.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER),"Backdrop did not leave the exiting player's screen.")
	# Being near isn't enough: whoever's climbed round the outside, or tumbles in off the rim, sees nothing of it. Whoever walked in goes on seeing it.
	p1.pet.global_position=city.to_global(Vector3(-55.,-20.,-70.))
	p1.cam.sync_bee_latis_view()
	assert(not p1.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER),"Seen from the rim.")
	p1.pet.global_position=city.to_global(Vector3(0.,-.67,-13.))
	p1.cam.sync_bee_latis_view()
	p1.pet.global_position=city.to_global(Vector3(-55.,-20.,-70.))
	p1.cam.sync_bee_latis_view()
	assert(p1.cam.cam.get_cull_mask_value(BEE_VIEW.LAYER))
	for node: GeometryInstance3D in city.find_children("*","GeometryInstance3D",true,false):
		assert(node.layers==(BEE_VIEW.CLIFFS if massif.is_ancestor_of(node) else BEE_VIEW.MASK),"You can see it from outside: "+str(node.get_path()))
	# And whoever isn't in sees a ring of cold peaks with cloud in it, never the warm side of them.
	var bowl:=game.level.find_child("BeeBowl",true,false) as Node3D
	var bank:=game.level.find_child("HollowCloud",true,false) as Node3D
	assert(bowl and bank and bank.has_node("GoldenTip") and bowl.global_transform.is_equal_approx(city.global_transform))
	for node: GeometryInstance3D in bank.find_children("*","GeometryInstance3D",true,false):
		assert(node.layers==BEE_VIEW.OUTSIDE)
	assert(p1.cam.cam.get_cull_mask_value(BEE_VIEW.CLIFFS_LAYER) and not p1.cam.cam.get_cull_mask_value(BEE_VIEW.OUTSIDE_LAYER))
	p1.pet.global_position=bowl.to_global(Vector3(100.,70.,-99.))
	p1.cam.sync_bee_latis_view()
	assert(not p1.cam.cam.get_cull_mask_value(BEE_VIEW.CLIFFS_LAYER) and p1.cam.cam.get_cull_mask_value(BEE_VIEW.OUTSIDE_LAYER))
	p1.pet.global_position=saved_a
	p2.pet.global_position=saved_b
	assert(massif.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(massif.has_node("FirstQueen") and massif.find_children("*","MeshInstance3D",true,false).size()>20)
	assert(city.get_node("CliffHoney").get_child_count()>=15,"The springs in the cliffs have run dry.")
	await physics_frame
	var floor_start:=city.to_global(Vector3(0,.37,-.34))
	var floor:=city.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(floor_start,floor_start-Vector3.UP*1.0))
	assert(not floor.is_empty(),"Missing the original threshold deck.")
	print("HONEYCLIFF CAMPAIGN PASS: two seats, existing unlock and approach, only the seat that came in gets the city, the queen and the honey; everybody else sees peaks, cloud and a golden tip")
	game.queue_free()
	await process_frame

func view_check(out: String) -> void:
	Engine.time_scale=.00001
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1080)
	var game=load("res://scripts/main.gd").new()
	game._environment()
	var art:=Node3D.new()
	root.add_child(art)
	for node in game.get_children():
		game.remove_child(node)
		art.add_child(node)
	game.env.background_mode=Environment.BG_COLOR
	game.env.background_color=Color("#8a94af")
	game.sun.rotation_degrees=Vector3(-34,-32,0)
	game.sun.light_color=Color("#ffe3a9")
	game.sun.light_energy=1.0
	var road:=load(ROAD).new() as Node3D
	road.position=-PATH.point(PATH.CREST+4.0)
	road.process_mode=Node.PROCESS_MODE_DISABLED
	art.add_child(road)
	var city:=road.get_node("GrandBeeLatis") as Node3D
	var mountain: Node3D=city.get_node("InsideTheBowl")
	var wrap: MeshInstance3D=city.get_node("HoneyCloudWrap")
	var eyes: Array[Vector3]=[ORIGIN,Vector3(.0,2.,.45),Vector3(90,4.,-6.),Vector3(0,42.,-18.),Vector3(.0,2.0,-5.1),Vector3(9.0,2.7,3.0),ORIGIN]
	var shots:Array[SubViewport]=[]
	for i in eyes.size():
		var view:=SubViewport.new()
		view.size=Vector2i(560,315)
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		art.add_child(view)
		var cam:=Camera3D.new()
		cam.fov=55.
		cam.far=140.
		cam.set_cull_mask_value(BEE_VIEW.LAYER,i!=6)
		cam.set_cull_mask_value(BEE_VIEW.CLIFFS_LAYER,i not in [2,3,6])
		view.add_child(cam)
		cam.look_at_from_position(eyes[i],TURN_TARGET if i in [0,4,6] else Vector3(1.5,5,-18))
		cam.make_current()
		shots.append(view)
	await frames()
	var with_backdrop:Array[Image]=[]
	for view in shots:
		with_backdrop.append(view.get_texture().get_image())
	mountain.hide()
	wrap.hide()
	await frames()
	var active:=0
	for i in shots.size():
		var count:=changed(with_backdrop[i],shots[i].get_texture().get_image())
		if i in [0,1,4]:
			assert(count>2000,"No entrance reveal from camera "+str(i))
			active+=count
		else:
			assert(count==0,"Leaked into tunnel/side/overhead camera "+str(i)+" with "+str(count)+" pixels")
	print("HONEYCLIFF VIEW PASS: ",active," changed entrance pixels; 0 two side angles, 0 overhead and 0 for a player whose camera only peeked in")
	mountain.show()
	wrap.show()
	game.env.background_mode=Environment.BG_SKY
	for view in shots:
		view.queue_free()
	var shot:=Camera3D.new()
	shot.fov=61.
	shot.far=140.
	art.add_child(shot)
	shot.make_current()
	shot.look_at_from_position(Vector3(0.3,2.45,-20.8), Vector3(.0,40.,70.))
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Turn Back to Honeycliff.jpg"),.95)==OK)
	shot.look_at_from_position(Vector3(3.,1.65,-8.2),Vector3(0.,8.,-64.))
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Sea of Honey Clouds.jpg"),.95)==OK)
	game.free()

func frames() -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw

func changed(a:Image,b:Image)->int:
	var count:=0
	for y in a.get_height():
		for x in a.get_width():
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b)>.088:
				count+=1
	return count
