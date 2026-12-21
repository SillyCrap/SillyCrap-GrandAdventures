extends RefCounted
const BOARD := preload("res://shaders/watch_terrace_planks.gdshader")
const GRAIN := preload("res://assets/textures/painted/timber.png")
const GRAIN_N := preload("res://assets/textures/painted/timber_n.png")
const STONE := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_N := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const SNOW := preload("res://assets/shared/world_detail/snow_02_color.webp")


static func planks(reused := false) -> ShaderMaterial:
	var finish:=ShaderMaterial.new()
	finish.shader=BOARD
	finish.set_shader_parameter("grain_color",GRAIN)
	finish.set_shader_parameter("grain_detail",GRAIN_N)
	finish.set_shader_parameter("stain",Color("#bfad96") if reused else Color("#e2d4c0"))
	finish.set_shader_parameter("relief",1.14 if reused else 1.20)
	return finish


static func seam_shadow() -> StandardMaterial3D:
	# The only visible part of the recessed continuous skin is the gap
	# between real boards. It must not print a second set of planks there.
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("#4f4036")
	finish.roughness=.96
	finish.metallic_specular=.15
	return finish


static func braced_timber() -> ShaderMaterial:
	var finish:=Mats.snowy(GRAIN,1.04,.23,Color("#968677"),false,.89,.91).duplicate() as ShaderMaterial
	finish.set_shader_parameter("detail_normal",GRAIN_N)
	finish.set_shader_parameter("has_normal_map",true)
	finish.set_shader_parameter("snow_tex",SNOW)
	finish.set_shader_parameter("parallax",0.)
	return finish


static func slate(footing := false) -> ShaderMaterial:
	var finish:=Mats.snowy(STONE,.69 if footing else 1.02,.48 if footing else .28,
		Color("#bac0c2") if footing else Color("#c3bbb3"),false,.91,1.24 if footing else 1.12).duplicate() as ShaderMaterial
	finish.set_shader_parameter("detail_normal",STONE_N)
	finish.set_shader_parameter("has_normal_map",true)
	finish.set_shader_parameter("snow_tex",SNOW)
	finish.set_shader_parameter("parallax",0.)
	return finish
