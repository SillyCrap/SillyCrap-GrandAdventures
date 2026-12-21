extends SceneTree
## Run after importing the project. Uses the shipped mesh builders and materials.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var TOWN: Script = load("res://scripts/town_ext.gd")
	var POWDER: Script = load("res://scripts/snow_ground.gd")
	var MATERIALS: Script = load("res://scripts/mats.gd")
	for profile in ["Teahouse","Inn","Cookshop","Granary","Lodge"]:
		var house: Node3D = TOWN.market_house(6.0,profile,true)
		var skin := house.get_node("MarketArchitectureBatch") as MeshInstance3D
		var has_facade := false
		var has_roof := false
		var has_foundation := false
		for i in skin.mesh.get_surface_count():
			var mat := skin.mesh.surface_get_material(i) as ShaderMaterial
			if mat==null or mat.shader!=MATERIALS.stone().shader:
				continue
			has_foundation=has_foundation or mat==MATERIALS.town_footing()
			if mat.get_shader_parameter("market_finish") != null and mat.get_shader_parameter("market_finish") > 0:
				assert(mat.get_shader_parameter("market_grain")!=null)
				has_facade=has_facade or (mat in [MATERIALS.market_architecture("lime"),MATERIALS.market_architecture("weatherboard")])
				has_roof=has_roof or mat.get_shader_parameter("roof_surface")
		assert(has_facade and has_roof and has_foundation,profile)
		var fabric := house.get_node("HangingMarketTextiles") as MeshInstance3D
		assert(fabric.material_override.get_shader_parameter("fiber")!=null,profile)
		var colliders := house.find_children("*","CollisionShape3D",true,false)
		assert(colliders.size()==3,profile)
		house.free()
	var town: Node3D = TOWN.new()
	town._lane_paving()
	var lane := town.get_node("LowerTownContourLane")
	var mesh := lane.get_child(0) as MeshInstance3D
	assert(mesh.material_override.get_shader_parameter("market_finish")==3)
	assert(mesh.material_override.get_shader_parameter("snow_feather"))
	assert(lane.get_child(1).shape is ConcavePolygonShape3D)
	assert(MATERIALS.stone().get_shader_parameter("market_finish") in [null,0])
	assert(MATERIALS.roof("grey").get_shader_parameter("market_finish") in [null,0])
	town.free()
	var snow = POWDER.new()
	root.add_child(snow)
	assert(snow.material.get_shader_parameter("use_market_grit"))
	assert(snow.material.get_shader_parameter("market_grit")!=null)
	snow.free()
	print("LANTERN TEXTURE SWEEP PASS: five facades, roofs, footings, wool panels, opt-in path grit, existing collision")
	quit()
