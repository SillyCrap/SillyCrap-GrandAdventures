extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var terrain: Script=load("res://scripts/terrain.gd")
	var mats: Script=load("res://scripts/mats.gd")
	var ground: ShaderMaterial=terrain.land_material()
	assert(ground.get_shader_parameter("jade_powder_strength")==1.0)
	assert(ground.get_shader_parameter("tarn_snow_color").resource_path.ends_with("snow_02_color.webp"))
	assert(ground.get_shader_parameter("tarn_snow_normal").resource_path.ends_with("snow_02_normal.webp"))
	assert(ground.get_shader_parameter("tarn_snow_roughness").resource_path.ends_with("snow_02_roughness.webp"))
	assert(terrain.material().get_shader_parameter("jade_powder_strength") in [null,0.0])
	var arch: ShaderMaterial=mats.jade_watergate_stone("arch")
	var wet: ShaderMaterial=mats.jade_watergate_stone("wet")
	assert(arch.get_shader_parameter("snow_tex").resource_path.ends_with("snow_02_color.webp"))
	assert(wet.get_shader_parameter("river_slate"))
	assert(mats.stone().get_shader_parameter("snow_tex").resource_path.ends_with("painted/snow.png"))
	print("JADE POWDER PASS: sampled snow triplet, opt-in terrain, Jade cap variants; shared stone unchanged")
	quit()
