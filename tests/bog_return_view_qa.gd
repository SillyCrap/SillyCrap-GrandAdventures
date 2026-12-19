extends SceneTree
## Diagnostic: use a fresh XDG_DATA_HOME and set BOG_VIEW_DIR to an existing output folder.
## godot --rendering-method gl_compatibility --fixed-fps 60 --script tests/bog_return_view_qa.gd
## Check the captured terrain visually; a positive draw count alone does not prove terrain rendered.
var game:Node
const BOG := [Vector2(-171,-114),Vector2(-172,-121),Vector2(-176,-127),Vector2(-178.7,-131),Vector2(-181,-134.8)]
func _initialize()->void:
	call_deferred("run")
func walk(p:CharacterBody3D,dest:Vector2,label_:String)->bool:
	var best:=INF
	var when:=0
	for i in 1900:
		await physics_frame
		var d:=dest-Vector2(p.position.x,p.position.z)
		if d.length()<.17:
			p.set("forced",{"move":Vector3.ZERO})
			print(label_, " reached ", dest, " y=",p.position.y)
			return true
		var stride:=clampf(d.length()*.52,.22,.92)
		var aim:=d.normalized()*stride
		p.set("forced",{"move":Vector3(aim.x,0,aim.y)})
		if d.length()<best-.02:
			best=d.length()
			when=i
		if i-when>65:
			var cs:Array[String]=[]
			for j in p.get_slide_collision_count():
				var obj:=p.get_slide_collision(j).get_collider() as Node
				if obj:cs.append(str(obj.get_path()))
			print(label_," STALL target=",dest," at=",p.position," floor=",p.is_on_floor()," contacts=",cs)
			return false
	return false
func place(p:CharacterBody3D,at:Vector3)->void:
	p.position=at
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
func ground(xz:Vector2,height:float,mask:int=1)->Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,height+3.2,xz.y),Vector3(xz.x,height-4.0,xz.y),mask)
	return game.get_world_3d().direct_space_state.intersect_ray(ray)

var perspective
var scene_view: SubViewport
var sample_y := 0.0
const MEET := 2

func run() -> void:
	root.disable_3d = true
	game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while not game.is_processing():
		await process_frame
	RenderingServer.render_loop_enabled = false
	var saves = load("res://scripts/save_game.gd")
	saves.set_setting("render_scale", 75)
	saves.set_setting("material_quality", 0)
	saves.set_setting("texture_detail", 0)
	saves.set_setting("shadow_quality", 0)
	game.start(0)
	game.apply_graphics_settings()
	perspective = game.player(1)
	var pet: CharacterBody3D = perspective.pet
	scene_view = perspective.vp
	perspective.view.stretch = false
	scene_view.size = Vector2i(800,450)
	scene_view.scaling_3d_scale = .75
	var initial := ground(BOG[0], -31.0)
	if initial.is_empty():
		push_error("No Jade-side approach floor")
		quit(1)
		return
	place(pet,initial.position + Vector3.UP*.08)
	await physics_frame
	for i in range(1,BOG.size()):
		if not await walk(pet, BOG[i], "Jade to hive"):
			quit(2)
			return
		if i == MEET and not await record_view(pet,"Jade approach"):
			quit(3)
			return
	# Walk far enough down the sloped beehive entrance to exercise the
	# shortened underground camera before returning to the identical bog spot.
	var hive = load("res://scripts/bee_cave_passage.gd")
	for i in range(1,6):
		var wp: Vector3 = hive.ROUTE[i]
		if not await walk(pet,Vector2(wp.x,wp.z),"Hive ramp inward"):
			quit(4)
			return
	for i in range(4,-1,-1):
		var wp: Vector3 = hive.ROUTE[i]
		if not await walk(pet,Vector2(wp.x,wp.z),"Hive ramp outward"):
			quit(5)
			return
	for i in range(BOG.size()-1,MEET-1,-1):
		if not await walk(pet,BOG[i],"Hive to bog"):
			quit(6)
			return
	if not await record_view(pet,"Cave return"):
		quit(7)
		return
	print("BOG_VIEW_CHECK complete")
	game.queue_free()
	await process_frame
	quit(0)

func record_view(pet: CharacterBody3D, label: String) -> bool:
	# A long ray from the sky can hit the rail or lantern overhang.
	# Measure the player's actual support immediately under their feet.
	var feet := pet.global_position
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP*.25, feet - Vector3.UP*.75, 1)
	var hit := pet.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		push_error(label + " has no walkable floor at the comparison point")
		return false
	# Match framing at the comparison point, using the ordinary follow
	# camera/spring arm and preserving its route history and local fog state.
	pet.set("facing", Vector3(-.38,0,.925))
	perspective.cam.snap()
	for i in 18:
		await physics_frame
	var cam: Camera3D = perspective.cam.cam
	var eye := cam.global_position
	var support_delta: float = pet.global_position.y - hit.position.y
	if label == "Jade approach":
		sample_y = hit.position.y
	var viewport_draws := 0
	var output_ok := false
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		viewport_draws = scene_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var file := OS.get_environment("BOG_VIEW_DIR").path_join(label + ".png")
		output_ok = scene_view.get_texture().get_image().save_png(file) == OK
		RenderingServer.render_loop_enabled = false
	else:
		output_ok = true
	print("BOG_VIEW ",label," floor=",hit.position.y," feet=",pet.global_position," eye=",eye," far=",cam.far," draws=",viewport_draws)
	return output_ok and pet.is_on_floor() and absf(support_delta)<.45 and eye.y>hit.position.y+.25 and absf(sample_y-hit.position.y)<.15
