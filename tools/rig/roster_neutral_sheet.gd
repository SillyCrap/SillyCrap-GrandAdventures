extends SceneTree
## Inspection poses only. Never installs a new gameplay bind pose or clip.
## Run with an imported project and a display, setting ROSTER_NEUTRAL_OUT.
const QUADRUPEDS := ["stiffles","larry","carl","alf","casey"]
var figures: Array[Node3D]=[]

func _initialize() -> void:
	call_deferred(&"run")

func lateral(sk: Skeleton3D, k: int, child: int, sign_: float) -> void:
	var here:=sk.get_bone_global_pose(k)
	var relative:=sk.get_bone_global_pose(child).origin-here.origin
	var inverse:=here.basis.orthonormalized().inverse()
	var current: Vector3=(inverse*relative).normalized()
	var desired: Vector3=(inverse*Vector3(sign_,0,0)).normalized()
	if current.length_squared()>.9 and desired.length_squared()>.9:
		sk.set_bone_pose_rotation(k,(sk.get_bone_pose_rotation(k)*Quaternion(current,desired)).normalized())
		sk.force_update_all_bone_transforms()

func run() -> void:
	var out:=OS.get_environment("ROSTER_NEUTRAL_OUT")
	if out.is_empty():
		printerr("Set ROSTER_NEUTRAL_OUT to a writable capture directory.")
		quit(1)
		return
	var stage:=Node3D.new()
	root.add_child(stage)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#1d2d3d")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#d6e5f2")
	world.environment.ambient_light_energy=.7
	stage.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-35,-22,4)
	light.light_energy=1.2
	stage.add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-18,146,0)
	fill.light_color=Color("#adbfe7")
	fill.light_energy=.55
	stage.add_child(fill)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=6.42
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0,2.72,17),Vector3(0,2.72,0))
	camera.make_current()
	var stage_mat:=StandardMaterial3D.new()
	stage_mat.albedo_color=Color("#405772")
	stage_mat.roughness=1.0
	for id in Characters.ALL.size():
		var d: Dictionary=Characters.ALL[id]
		var x: float=(id%4-1.5)*2.24
		var y: float=(2.0-floorf(id/4.0))*1.96
		var pet = load("res://scripts/pet.gd").new()
		pet.setup(d,"p1_")
		pet.process_mode=Node.PROCESS_MODE_DISABLED
		stage.add_child(pet)
		pet.position=Vector3(x,y,0)
		pet.model_root.scale=Vector3.ONE*(1.25/maxf(.75,pet.body_h))
		var sk:=pet.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		sk.reset_bone_poses()
		sk.force_update_all_bone_transforms()
		var four: bool=d.model in QUADRUPEDS
		var boxer: bool=d.model=="belton"
		if not four and not boxer:
			for side: String in ["L","R"]:
				var upper:=sk.find_bone("upperarm."+side)
				var fore:=sk.find_bone("forearm."+side)
				if mini(upper,fore)<0:continue
				var sign_:=signf(sk.get_bone_global_rest(upper).origin.x)
				lateral(sk,upper,fore,sign_)
				var hand:=sk.find_bone("hand."+side)
				if hand>=0:
					lateral(sk,fore,hand,sign_)
		for modifier in sk.find_children("*","SkeletonModifier3D",true,false):
			modifier.active=false
		for mi in pet.model.find_children("*","MeshInstance3D",true,false):
			if str(mi.name).begins_with("Glove"):
				mi.visible=false
		figures.append(pet.model_root)
		var platform:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(1.88,.025,.98)
		platform.mesh=box
		platform.material_override=stage_mat
		platform.position=Vector3(x,y-.029,-.15)
		stage.add_child(platform)
		var label:=Label3D.new()
		label.text=String(d.name).to_upper()+"\n"+("SQUARE STANCE CHECK" if four else ("SQUARE BOXER CHECK" if boxer else "T-POSE CHECK"))
		label.pixel_size=.0044
		label.font_size=30
		label.outline_size=6
		label.modulate=Color("#d7e7f4")
		label.position=Vector3(x,y-.27,.51)
		stage.add_child(label)
		print("NEUTRAL SHEET ",d.name,": ",sk.get_bone_count()," joints / ",("square rest" if four else ("square boxer reference" if boxer else "T inspection")))
	for i in 4: await process_frame
	for angle: float in [0.0,-37.0]:
		for j in figures.size():
			# The side view of each quadruped also shows all four legs.
			var quadruped: bool=Characters.ALL[j].model in QUADRUPEDS
			figures[j].rotation_degrees.y=angle-((43.0 if angle==0.0 else 3.0) if quadruped else 0.0)
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		var label:="Front" if angle==0.0 else "Three-quarter"
		var result:=root.get_texture().get_image().save_png(out+"/Roster - "+label+".png")
		if result!=OK:
			quit(1)
			return
	quit()
