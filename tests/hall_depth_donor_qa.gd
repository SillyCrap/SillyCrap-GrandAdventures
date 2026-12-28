extends SceneTree
const Scene=preload("res://dungeons/hall_of_mirrors.tscn")
var checks:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:fails+=1;push_error(label)
func run()->void:
	var hall=Scene.instantiate();root.add_child(hall)
	await process_frame
	print("DONORS ",hall.depth_donor_stats)
	var env:Environment=hall.get_dungeon_camera_environment()
	ck(env!=null and env.ambient_light_source==Environment.AMBIENT_SOURCE_DISABLED and is_zero_approx(env.ambient_light_energy),"camera-only zero ambient dungeon environment")
	ck(env.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED and hall.find_children("*","WorldEnvironment",true,false).is_empty(),"no global WorldEnvironment or fake reflected light fill")
	ck(hall.depth_donor_stats.queen_cave_blocks==22,"real Queen hall and passage blocks all preserved")
	ck(hall.depth_donor_stats.queen_cave_triangles>100000,"actual detailed geological donor triangles")
	ck(hall._honey_surface.mesh==load("res://assets/models/hive/lake.res"),"real native Queen honey lake mesh")
	ck(hall._honey_surface.material_override.shader.code.contains("honey(VERTEX, v, VIEW, SCREEN_UV") and hall._honey_surface.material_override.shader.code.contains("mirror_dimension_breath"),"original native optical shader with dimensional vein derivative")
	ck(hall.pack_formation_count>=120 and hall._pack_rocks.size()==4,"native authored terrain pack crags replace generic cylinders and cliff silhouettes")
	ck(hall.pack_geometry_clearance_ok(),"all fitted source rock bounding volumes remain outside protected playable core")
	ck(hall.raw_master_modules==6 and hall.raw_master_triangles==557790,"six high-detail original authored master components preserve source topology")
	ck(hall._haze_material.get_shader_parameter("billow")==load("res://assets/textures/weather/smoke_billow.png"),"exact authentic smoke billow")
	ck(hall._haze_material.shader.code.contains("vec3(0.25, 0.07, 0.40)"),"purple smoke native variant uses source palette replacement")
	ck(hall._haze_material.get_shader_parameter("ways").get_width()==48 and hall._haze_material.get_shader_parameter("ways").get_height()==5,"five real curved atmosphere paths")
	hall.set_dungeon_breath(0.,0.);var y:float=hall._honey_surface.position.y
	hall.set_dungeon_breath(1.,0.)
	ck(is_equal_approx(hall._haze_material.get_shader_parameter("breath"),1.),"external inhale/hold drives actual cloud breath")
	ck(is_equal_approx(hall._honey_surface.position.y-y,.055),"subtle visual honey lift")
	hall.set_dungeon_breath(.2,1.)
	ck(is_equal_approx(hall._haze_material.get_shader_parameter("thick"),.912),"exhale increases cloud density")
	ck(is_equal_approx(hall._haze_material.get_shader_parameter("breath"),.2),"external exhale returns cloud breath")
	print("DEPTH DONOR ",checks-fails,"/",checks);quit(0 if fails==0 else 1)
