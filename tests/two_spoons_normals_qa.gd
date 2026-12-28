extends Node3D
const ASSET="res://assets/scenery/two_spoons/"
var camera:Camera3D
var sun:DirectionalLight3D
var display_model:Node3D
var old_label:Label3D
var checks:=0
var fail:=0
func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:fail+=1
	print("PASS " if ok else "FAIL ",label)
func _ready()->void:
	run.call_deferred()
func material(color:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.88
	return m
func box(parent:Node3D,at:Vector3,size_:Vector3,color:Color)->MeshInstance3D:
	var v:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size_;v.mesh=mesh;v.material_override=material(color);v.position=at;parent.add_child(v);return v
func setup_world()->void:
	var env:=WorldEnvironment.new()
	var settings:=Environment.new();settings.background_mode=Environment.BG_COLOR;settings.background_color=Color("#71897e")
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color("#a6bad2");settings.ambient_light_energy=.30
	env.environment=settings;add_child(env)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-13,-58,0);sun.light_color=Color("#fff2da");sun.light_energy=1.40;sun.shadow_enabled=false;add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-32,150,0);fill.light_color=Color("#cee2f2");fill.light_energy=.16;add_child(fill)
	box(self,Vector3(0,-1.02,0),Vector3(40,.12,40),Color("#5d6458"))
	camera=Camera3D.new();camera.fov=62;camera.near=.05;add_child(camera);camera.current=true
	# The genuine owner's existing poster, exact authored local position and
	# geometry from production script. No invented signage in candidate.
	var poster:=Node3D.new();poster.position=Vector3(-3.67,1.18,1.96);poster.rotation.y=-.17;poster.name="TwoSpoonsPosterBoard";add_child(poster)
	var art:=load(ASSET+"2_spoons_poster.jpg") as Texture2D
	var dims:=Vector2(1.88,1.88*float(art.get_height())/art.get_width())
	box(poster,Vector3.ZERO,Vector3(dims.x+.18,dims.y+.18,.16),Color("#4d3525"))
	var panel:=MeshInstance3D.new();var face:=QuadMesh.new();face.size=dims;panel.mesh=face;var ink:=StandardMaterial3D.new();ink.albedo_texture=art;ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;panel.material_override=ink;panel.position.z=.096;poster.add_child(panel)
	for x in [-1.,1.]:box(poster,Vector3(x*.84,-1.30,-.10),Vector3(.17,3.4,.18),Color("#4d3525"))
	expect(art!=null and art.get_width()>=800,"original roadside poster retained")
func mount(path:String)->MeshInstance3D:
	if is_instance_valid(display_model):display_model.free()
	display_model=(load(path) as PackedScene).instantiate();display_model.name="SuppliedHoneyGasStation";display_model.scale=Vector3.ONE*3.15;display_model.position.y=1.37;add_child(display_model)
	return display_model.find_child("StationInterim",true,false) as MeshInstance3D
func shot(out:String,label:String,at:Vector3,target:Vector3)->void:
	camera.position=at;camera.look_at(to_global(target),Vector3.UP)
	for i in 4:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	expect(img!=null and not img.is_empty() and img.save_png(out.path_join(label+".png"))==OK,"native rendered "+label)
const ROOF=preload("res://scripts/two_spoons_roof_finish.gd")
const DETAIL=preload("res://scripts/two_spoons_surface_detail.gd")
func audit(label:String)->void:
	var nodes=display_model.find_children("*","MeshInstance3D",true,false)
	print("AUDIT ",label," mesh parts ",nodes.size())
	for node:MeshInstance3D in nodes:
		var arrays:=node.mesh.surface_get_arrays(0)
		var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT]
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		expect(tangents.size()==verts.size()*4,label+" tangent frame "+str(node.name))
		var m:=node.get_active_material(0)
		if m is StandardMaterial3D:
			print("MATERIAL ",label," ",node.name," normal_enabled=",m.normal_enabled," strength=",m.normal_scale," texture=",m.normal_texture.resource_path if m.normal_texture else "none"," rough=",m.roughness)
		elif m is ShaderMaterial:
			print("SHADER ",label," ",node.name," map=",m.get_shader_parameter("has_normal_map")," bump=",m.get_shader_parameter("bump")," snow=",m.get_shader_parameter("snow")," tex=",m.get_shader_parameter("detail_normal"))
func take(out:String,label:String)->void:
	await shot(out,label+"_front",Vector3(-.63,.54,4.9),Vector3(-.63,.02,2.02))
	await shot(out,label+"_side",Vector3(4.2,.70,5.25),Vector3(.20,.80,1.1))
	await shot(out,label+"_rear",Vector3(-3.8,.80,-5.5),Vector3(0,.60,-.55))
	await shot(out,label+"_roof",Vector3(3.1,4.9,5.1),Vector3(0,2.5,.0))
func disable_normals()->void:
	for n:MeshInstance3D in display_model.find_children("*","MeshInstance3D",true,false):
		var m:=n.get_active_material(0)
		if m is StandardMaterial3D:
			var c:=m.duplicate() as StandardMaterial3D
			c.normal_enabled=false
			n.material_override=c
		elif m is ShaderMaterial:
			var c:=m.duplicate() as ShaderMaterial
			c.set_shader_parameter("has_normal_map",false)
			c.set_shader_parameter("bump",0.0)
			n.material_override=c
func run()->void:
	var out:String=OS.get_cmdline_user_args()[0]
	setup_world()
	position=Vector3(-162,-31.15,-40)
	rotation.y=PI*.5
	var original:=mount(ASSET+"station_pumps_rebuilt.gltf")
	expect(original!=null,"actual production split model imported")
	expect(ROOF.apply(display_model)==3,"actual regional roof finish")
	audit("CURRENT")
	expect(original.get_active_material(0).normal_enabled and original.get_active_material(0).normal_texture!=null,"actual original atlas normal enabled")
	var panel=display_model.find_child("OriginalPumpPanelA",true,false)
	expect(not panel.get_active_material(0).normal_enabled,"diagnosed actual painted panel normal missing")
	var brass=display_model.find_child("PumpWarmCastBrass",true,false)
	expect(not brass.get_active_material(0).normal_enabled,"diagnosed actual cast brass normal missing")
	await take(out,"current")
	disable_normals()
	await take(out,"off")
	original=mount(ASSET+"station_pumps_rebuilt.gltf")
	expect(ROOF.apply(display_model)==3,"actual regional roof finish restored")
	expect(DETAIL.apply(display_model)==11,"targeted relief applied to exactly 11 intended mesh nodes")
	audit("ENHANCED")
	panel=display_model.find_child("OriginalPumpPanelA",true,false)
	expect(panel.get_active_material(0).normal_enabled and panel.get_active_material(0).normal_texture!=null,"actual authentic painted panel relief enabled")
	brass=display_model.find_child("PumpWarmCastBrass",true,false)
	expect(brass.get_active_material(0).normal_enabled and brass.get_active_material(0).normal_texture!=null,"actual subtle cast brass relief enabled")
	for name_:String in ["PumpGlazedCylinder","PumpAmberHoney"]:
		var smooth=display_model.find_child(name_,true,false)
		expect(not smooth.get_active_material(0).normal_enabled,"intentional smooth surface unchanged "+name_)
	await take(out,"enhanced")
	print("NORMAL RELIEF CHECKS ",checks-fail,"/",checks)
	get_tree().quit(1 if fail else 0)
