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
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color("#a6bad2");settings.ambient_light_energy=.56
	env.environment=settings;add_child(env)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,-35,0);sun.light_color=Color("#fff2da");sun.light_energy=1.20;sun.shadow_enabled=true;add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-32,150,0);fill.light_color=Color("#cee2f2");fill.light_energy=.35;add_child(fill)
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
const LIFE=preload("res://scripts/two_spoons_station_life.gd")
func take(out:String,label:String)->void:
	await shot(out,label+"_front",Vector3(0,1.8,7.7),Vector3(0,1.25,0))
	await shot(out,label+"_counter",Vector3(-.30,.85,4.85),Vector3(-.23,.40,.67))
	await shot(out,label+"_angle",Vector3(3.7,1.15,5.7),Vector3(0,.85,0))
	await shot(out,label+"_rear",Vector3(-3.9,1.65,-6.6),Vector3(0,.90,-.7))
func run()->void:
	var out:String=OS.get_cmdline_user_args()[0]
	setup_world()
	position=Vector3(-162,-31.15,-40)
	rotation.y=PI*.5
	var old:=mount(ASSET+"station_pumps_rebuilt.gltf")
	expect(old!=null,"previous actual production model imported")
	expect(ROOF.apply(display_model)==3,"actual prior regional roof")
	expect(DETAIL.apply(display_model)==11,"actual prior production normals")
	await take(out,"before")
	var rebuilt:=mount(ASSET+"station_shell_rebuilt.gltf")
	expect(rebuilt!=null,"actual rebuilt shell imported")
	expect(ROOF.apply(display_model)==3,"retained regional roof")
	expect(DETAIL.apply(display_model)==11,"retained actual production normal overrides")
	var life:=LIFE.install(display_model)
	expect(life!=null,"actual red/blue visual life installed")
	life.set_process(false) # discrete deterministic QA uses exact production tick below
	life._tick(.18,true,true,false)
	expect(life._jar_visuals.get_child_count()==3,"actual existing decorative honey jar source mounted")
	expect(display_model.find_child("RebuiltLowerTimberFrame",true,false)!=null,"clean lower structural shell imported")
	expect(display_model.find_child("RebuiltWindowLattice",true,false)!=null,"real window lattice")
	expect(display_model.find_child("RebuiltLimePlasterBays",true,false)!=null,"real plaster bays")
	expect(display_model.find_child("RebuiltCounterWoodwork",true,false)!=null,"clean actual open counter")
	expect(display_model.find_child("RebuiltRoofSoffit",true,false)!=null,"closed timber underside")
	for mesh_name:String in ["RebuiltLowerTimberFrame","RebuiltWoodWainscot","RebuiltLimePlasterBays","RebuiltStoneFooting"]:
		var node=display_model.find_child(mesh_name,true,false)
		var mat=node.get_active_material(0)
		expect(mat is StandardMaterial3D and mat.normal_enabled and mat.normal_texture!=null and mat.normal_scale>0.3 and mat.normal_scale<0.55,"calibrated active normal "+mesh_name)
		print("MATERIAL ",mesh_name," ",mat.resource_name," strength=",mat.normal_scale)
	var glass=display_model.find_child("PumpGlazedCylinder",true,false)
	var honey=display_model.find_child("PumpAmberHoney",true,false)
	expect(honey.get_active_material(0) is ShaderMaterial and glass.get_active_material(0).render_priority==1,"viscous actual honey shader and outer glass order")
	var lights=display_model.find_children("*","Light3D",true,false)
	expect(lights.size()==1 and not lights[0].shadow_enabled and lights[0].visible,"one local warm fill, no dynamic shadows")
	expect(display_model.find_children("*","CollisionObject3D",true,false).size()==0,"render-only shell no physical replacement")
	life._phase=.90;life._tick(0,true,true,false)
	var r:float=life._red.emission_energy_multiplier
	var b:float=life._blue.emission_energy_multiplier
	expect(r>b+.60,"slow red peak phase")
	await take(out,"after")
	await shot(out,"red_beacon",Vector3(0,1.8,7.7),Vector3(0,1.25,0))
	life._phase=2.70;life._tick(0,true,true,false)
	expect(life._blue.emission_energy_multiplier>life._red.emission_energy_multiplier+.60,"slow blue alternate peak")
	await shot(out,"blue_beacon",Vector3(0,1.8,7.7),Vector3(0,1.25,0))
	var prev:float=life._phase
	life._tick(1.0,true,false,false)
	expect(life._phase==prev and is_equal_approx(life._red.emission_energy_multiplier,.15) and not life._warm.visible,"off-screen visual time rests and fill disabled")
	life._tick(1.0,false,false,false)
	expect(life._jar_visuals.get_child_count()==0 and life._phase==prev,"distant actual decor released and phase rests")
	life._tick(.32,true,true,true)
	expect(life._honey.get_shader_parameter("motion_strength")<.5 and not life._warm.visible and life._jar_visuals.get_child_count()==1,"lightweight reduces honey dynamics, jars and disables fill")
	print("SHELL REBUILD CHECKS ",checks-fail,"/",checks)
	get_tree().quit(1 if fail else 0)
