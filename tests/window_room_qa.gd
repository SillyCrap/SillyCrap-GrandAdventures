extends SceneTree
## Regression over three actual exterior building templates; optional
## close-up follows two camera positions and the real DayCycle control.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var house_script=load("res://scripts/jade_quay_joinery.gd")
	var town=load("res://scripts/town_ext.gd")
	var houses=load("res://scripts/architecture.gd")
	var art=load("res://scripts/visual/window_rooms.gd")
	var finish_material:ShaderMaterial=art.material()
	var walls:=finish_material.get_shader_parameter("painted_rooms") as Texture2D
	var cast:=finish_material.get_shader_parameter("room_occupants") as Texture2D
	assert(walls!=null and walls.get_size()==Vector2(1152,768))
	assert(cast!=null and cast.get_size()==Vector2(512,512) and cast.get_image().detect_alpha()!=Image.ALPHA_NONE)
	var room=load("res://scripts/visual/closed_room.gd")
	var holes:Array[Rect2]=[Rect2(-2.,.7,1.02,1.08),Rect2(.63,.91,1.22,1.09)]
	var wall:=Rect2(-3.,.21,6.,2.9)
	var parts:Array[Rect2]=room.wall_panels(wall,holes)
	var total:=0.
	for panel in parts:
		assert(wall.encloses(panel))
		for aperture in holes:
			assert(panel.intersection(aperture).get_area()<.0002)
		total+=panel.get_area()
	assert(is_equal_approx(total,wall.get_area()-holes[0].get_area()-holes[1].get_area()))
	var gallery:Node3D=house_script.house(5.5,4.,1,1,.34)
	root.add_child(gallery)
	var market:Node3D=town.market_house(5.0,"Cookshop",false)
	root.add_child(market)
	market.position.x=10.
	var home:Node3D=houses.house(4.,3.2,1,"grey",true,false,false,0,false)
	root.add_child(home)
	home.position.x=-10.
	var enclosed:Node3D=houses.house(4.,3.2,1,"grey",true,true,false,0,false)
	root.add_child(enclosed)
	enclosed.position.x=-20.
	var pane:=gallery.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(pane!=null and pane.material_override==home.get_node("RecessedClosedGlass").material_override)
	assert(home.has_node("RecessedClosedGlass") and not enclosed.has_node("RecessedClosedGlass"))
	assert(home.has_node("SharedClosedInterior") and home.has_node("HouseShellWithOpenings"))
	assert(gallery.find_children("*","CollisionShape3D",true,false).size()==1)
	var new_glass:=market.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(new_glass!=null and market.has_node("SharedClosedInterior"))
	assert(new_glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==6)
	var shop_tint:PackedColorArray=new_glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for flag in shop_tint:
		assert(flag.r>.99,"Cookshop glass retains local honey residue.")
	var arr:=pane.mesh.surface_get_arrays(0)
	assert(arr[Mesh.ARRAY_VERTEX].size()==24 and arr[Mesh.ARRAY_NORMAL][0].length()>.99)
	var honey_vertices:=0
	for tint:Color in arr[Mesh.ARRAY_COLOR]:
		if tint.r>.5:
			honey_vertices+=1
	assert(honey_vertices==6,"Only the selected gallery pane shows honey residue.")
	var main=load("res://scripts/main.gd").new()
	main._environment()
	var hud:=CanvasLayer.new()
	var day=load("res://scripts/day_cycle.gd").new().setup(main,hud)
	root.add_child(day)
	day.process_mode=Node.PROCESS_MODE_DISABLED
	day.t=0.
	day._apply()
	assert(day._last_glass<.18)
	var dark_before:float=day._last_glass
	var lit:=gallery.get_node("WindowLightOnSnow") as SpotLight3D
	assert(gallery.find_children("*","SpotLight3D",true,false).size()==1)
	var day_energy:=lit.light_energy
	day.t=.50
	day._apply()
	assert(day._last_glass>.98 and lit.light_energy>day_energy and not lit.shadow_enabled)
	day.t=.75
	day._apply()
	assert(absf(day._last_glass-dark_before)<.02 and is_equal_approx(lit.light_energy,day_energy))
	print("WINDOW ROOMS PASS: shared home, market, Jade gallery; matched sun cycle, one small spill, original house collision")
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
		root.size=Vector2i(960,540)
		var cam:=Camera3D.new()
		root.add_child(cam)
		cam.fov=49.
		var scene:=WorldEnvironment.new()
		scene.environment=Environment.new()
		scene.environment.background_mode=Environment.BG_COLOR
		scene.environment.background_color=Color("#9bb3c8")
		scene.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		scene.environment.ambient_light_sky_contribution=0.
		scene.environment.ambient_light_energy=.64
		root.add_child(scene)
		var sun:=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(-33.,-23.,0.)
		sun.light_energy=1.05
		root.add_child(sun)
		var finish:ShaderMaterial=art.material()
		finish.set_shader_parameter("activity_preview",0.0)
		var at:=Vector3(1.32,1.92,1.98)
		var eye:=Vector3(1.32,1.93,3.28)
		cam.look_at_from_position(eye,at)
		await shot(args[0],"jade-windows-day")
		day.t=.5
		day._apply()
		await shot(args[0],"jade-windows-dusk")
		finish.set_shader_parameter("activity_preview",9.0)
		await shot(args[0],"jade-windows-dusk-active")
		finish.set_shader_parameter("activity_preview",0.0)
		cam.look_at_from_position(eye+Vector3(.68,0.,-.12),at)
		await shot(args[0],"jade-windows-side")
		cam.look_at_from_position(Vector3(9.49,1.68,2.65),Vector3(9.45,1.67,1.26))
		await shot(args[0],"market-windows-dusk")
		day.t=0.
		day._apply()
		cam.look_at_from_position(eye,at)
		await shot(args[0],"weather-lowland")
		# Move the real window and camera together to the Frostbite height;
		# the art/camera are identical, only the world weather mask changes.
		gallery.position.y+=152.
		cam.look_at_from_position(eye+Vector3.UP*152.,at+Vector3.UP*152.)
		await shot(args[0],"weather-alpine")
		finish.set_shader_parameter("activity_preview",-1.0)
	day.free()
	hud.free()
	main.free()
	quit()

func shot(path:String,id:String)->void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path.path_join(id+".png"))==OK)
	print("WINDOW VIEW ",id)
