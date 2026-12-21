extends SceneTree
## Render reusable alpha sprites using the game's existing architecture and
## materials. This scene is an offline asset tool; no bake runs during a game.
var stage: Node3D
var camera: Camera3D
var mats: GDScript
var rng:=RandomNumberGenerator.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.size=Vector2i(2560,1440)
	mats=load("res://scripts/mats.gd")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.transparent_bg=true
	root.msaa_3d=Viewport.MSAA_4X
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#d1dff3")
	env.environment.ambient_light_energy=.59
	root.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38.,-19.,0.)
	sun.light_energy=1.16
	sun.light_color=Color("#fff1d9")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=77.
	root.add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-18.,120.,0.)
	fill.light_energy=.16
	fill.light_color=Color("#c2d5f3")
	root.add_child(fill)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	root.add_child(camera)
	camera.current=true
	rng.seed=389334
	stage=Node3D.new()
	root.add_child(stage)
	hamlet()
	camera.size=38.4
	camera.look_at_from_position(Vector3(8.,12.8,46.),Vector3(.3,3.0,-1.1))
	await bake(args[0].path_join("Frostfold-Hamlet.webp"))
	stage.queue_free()
	await process_frame
	stage=Node3D.new()
	root.add_child(stage)
	honeyweed()
	camera.size=41.
	camera.look_at_from_position(Vector3(6.,16.5,38.),Vector3(0.,1.1,-.4))
	await bake(args[0].path_join("Honeyweed-Terraces.webp"))
	quit()

func hamlet() -> void:
	ledge(Vector3(0.,-.19,-.80),Vector2(31.4,12.8),.71,true)
	ledge(Vector3(6.7,.89,-3.7),Vector2(16.5,6.8),.60,true)
	for item in [["Lodge",4.65,Vector3(-10.6,.18,-1.65),-.16,false],
			["Teahouse",5.3,Vector3(-3.25,.29,1.7),.074,false],
			["Granary",4.5,Vector3(3.6,1.62,-4.4),.05,false],
			["Inn",5.1,Vector3(10.5,1.62,-2.42),-.27,true],
			["Cookshop",3.55,Vector3(9.14,.23,3.4),.43,false]]:
		var house: Node3D=load("res://scripts/town_ext.gd").market_house(item[1],item[0],item[4])
		house.position=item[2]
		house.rotation.y=item[3]
		var torch: Node=house.find_child("*Lantern*",true,false)
		if torch and torch is Node3D:
			torch.hide()
		stage.add_child(house)
	for i in 24:
		var p:=Vector3(rng.randf_range(-14.2,14.2),.16,rng.randf_range(3.35,4.18))
		stone(p,Vector3(.52,.20,.38)*rng.randf_range(.73,1.54),true,i)
	for i in 21:
		var x:=lerpf(-5.0,4.9,float(i)/20.0)
		var p:=Vector3(x,.21,3.51-.95*sin(float(i)*.11))
		stone(p,Vector3(.66,.083,.92),false,140+i)

func honeyweed() -> void:
	var farm: Node3D=load("res://scripts/town_ext.gd").market_house(4.0,"Granary",false)
	farm.position=Vector3(10.1,2.39,-6.05)
	farm.rotation.y=-.21
	stage.add_child(farm)
	var leaves:=StandardMaterial3D.new()
	leaves.albedo_color=Color.WHITE
	leaves.vertex_color_use_as_albedo=true
	leaves.roughness=.93
	leaves.cull_mode=BaseMaterial3D.CULL_DISABLED
	var plants:=SurfaceTool.new()
	plants.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 5:
		var height:=float(row)*.53+.07
		var z:=float(2-row)*2.74
		var length:=32.1-float(row)*1.43
		var slide:=-1.1+float(row)*.35
		ledge(Vector3(slide,height-.35,z),Vector2(length,2.95),.60,false)
		for col in 36-row*4:
			var u:=float(col)/float(35-row*4)
			var x:=slide+lerpf(-length*.45,length*.45,u)
			var wave:=sin(u*3.6+float(row)*.67)*.57
			for strip in 3:
				var p:=Vector3(x+rng.randf_range(-.12,.12),height,z-.69+float(strip)*.59+wave)
				var h:=rng.randf_range(.32,.62)
				for leaf in 7:
					var a:=float(leaf)*2.40+rng.randf_range(-.22,.22)
					var rad:=Vector3(cos(a),0.,sin(a))
					var at:=p+Vector3.UP*h*lerpf(.23,.86,float(leaf)/6.)
					var width:=h*rng.randf_range(.18,.30)
					var end:=at+rad*h*rng.randf_range(.58,1.0)+Vector3.UP*h*.18
					var across:=Vector3(-rad.z,0.0,rad.x)*width
					var color:=Color("#4f632a").lerp(Color("#a5a14c"),rng.randf_range(0.,.64))
					triangle(plants,at,end.lerp(at,.43)+across,end,color)
					triangle(plants,at,end,end.lerp(at,.41)-across,color.darkened(.14))
				if rng.randf()<.48:
					var color:=Color("#b7903e")
					triangle(plants,p+Vector3(-h*.10,h*.88,0),p+Vector3(h*.11,h*.92,.02),
						p+Vector3(0,h*1.17,-h*.04),color)
		for i in 18:
			var x:=slide+lerpf(-length*.46,length*.46,float(i)/17.)
			stone(Vector3(x,height-.03,z+1.34),Vector3(rng.randf_range(.85,1.6),.36,.52),true,60+row*19+i)
	plants.generate_normals()
	var foliage:=MeshInstance3D.new()
	foliage.mesh=plants.commit()
	foliage.material_override=leaves
	stage.add_child(foliage)

func ledge(at: Vector3, footprint: Vector2, depth: float, snow: bool) -> void:
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.albedo_texture=mats.stone_texture() if snow else load("res://assets/shared/world_detail/stony_dirt_path_color.webp")
	material.roughness=.88
	var slab:=SurfaceTool.new()
	slab.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points:=PackedVector3Array()
	for k in 36:
		var a:=float(k)*TAU/36.
		var x:=signf(cos(a))*pow(absf(cos(a)),.60)
		var z:=signf(sin(a))*pow(absf(sin(a)),.63)
		var jitter:=.94+rng.randf_range(-.012,.044)
		points.append(at+Vector3(x*footprint.x*.5*jitter,depth*.52+rng.randf_range(-.06,.08),z*footprint.y*.5*jitter))
	var top:=at+Vector3.UP*depth*.56
	for k in points.size():
		var p:=points[k]
		var q:=points[(k+1)%points.size()]
		var edge:=Color("#cfd9e5") if snow else Color("#7e6948")
		triangle(slab,top,p,q,edge.lerp(Color("#98948c"),rng.randf_range(.04,.29)),true)
		var pf:=p.lerp(at,.07)-Vector3.UP*depth
		var qf:=q.lerp(at,.07)-Vector3.UP*depth
		var stone_color:=Color("#7d7871").darkened(rng.randf_range(.01,.18))
		triangle(slab,p,pf,q,stone_color,true)
		triangle(slab,q,pf,qf,stone_color,true)
	slab.generate_normals()
	var bed:=MeshInstance3D.new()
	bed.mesh=slab.commit()
	bed.material_override=material
	stage.add_child(bed)

func stone(at: Vector3, size: Vector3, snowy: bool, key: int) -> void:
	var m:=MeshInstance3D.new()
	var box:=SphereMesh.new()
	box.radius=.5
	box.height=1.
	box.radial_segments=7
	box.rings=3
	m.mesh=box
	m.material_override=mats.world_powder_shell() if snowy and key%4==0 else mats.town_footing()
	m.position=at
	m.rotation=Vector3(float(key%9)*.123,float(key%13)*.517,float(key%7)*.135)
	m.scale=size
	stage.add_child(m)

func triangle(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color, uv_world:=false)->void:
	for p in [a,b,c]:
		tool.set_color(color)
		if uv_world:
			tool.set_uv(Vector2(p.x,p.z)*.31+Vector2(0.,p.y*.4))
		tool.add_vertex(p)

func bake(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	assert(image.get_format()==Image.FORMAT_RGBA8)
	var bounds:=image.get_used_rect()
	assert(bounds.size.x>1400 and bounds.size.y>320 and bounds.size.y<1400)
	assert(image.get_pixel(0,0).a<.01)
	# Trim the transparent margins, with a few pixels of gutter for mipmaps.
	bounds=bounds.grow(12).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	var cropped:=image.get_region(bounds)
	assert(cropped.save_webp(path,true,.92)==OK)
	print("EASTERN SPRITE BAKED ",path," ",bounds)
