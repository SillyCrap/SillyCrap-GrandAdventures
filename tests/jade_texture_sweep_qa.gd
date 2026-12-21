extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var mats: Script=load("res://scripts/mats.gd")
	var market: Node3D=load("res://scripts/jade_river_market.gd").new()
	root.add_child(market)
	market.stone=mats.jade_slated_wall()
	market.trim=mats.jade_bridge_deck()
	market._bridge()
	var deck := market.get_node("StoneWaterGateBridge") as MeshInstance3D
	var collider := market.get_node("WaterGateBridgeDeck").get_child(0) as CollisionShape3D
	assert(deck.material_override==mats.jade_bridge_deck())
	var shape := collider.shape as ConcavePolygonShape3D
	assert(shape.get_faces().size()==144)
	assert(is_equal_approx(deck.mesh.get_aabb().position.z,-39.1))
	assert(is_equal_approx(deck.mesh.get_aabb().end.z,-27.5))
	var rails := 0
	for node in market.find_children("*","StaticBody3D",true,false):
		if node is StaticBody3D and node.name!="WaterGateBridgeDeck":
			rails+=1
	assert(rails==24)
	for side in ["East","West"]:
		var arch := market.get_node("HandCutArchStones"+side) as MeshInstance3D
		assert(arch.material_override==mats.jade_watergate_stone("arch"))
	var dry: ShaderMaterial=mats.jade_watergate_stone("dry")
	var wet: ShaderMaterial=mats.jade_watergate_stone("wet")
	assert(dry!=wet and dry.get_shader_parameter("detail_normal")!=null)
	assert(wet.get_shader_parameter("river_slate"))
	var floor_finish: StandardMaterial3D=mats.jade_mine_tread()
	assert(floor_finish.uv1_world_triplanar and floor_finish.normal_enabled and floor_finish.roughness_texture!=null)
	var mine: Node3D=load("res://scripts/jade_mine.gd").new()
	root.add_child(mine)
	mine._dirt=floor_finish
	mine._floor(Vector3(-40,-205,-78),Vector2(9,44))
	var ore_floor:=mine.get_child(0)
	assert(ore_floor.get_child(0).get_active_material(0)==floor_finish)
	assert(ore_floor.get_child(1).shape.size==Vector3(9,1,44))
	print("JADE TEXTURES PASS: deck and 24 solid rails, two arch faces, distinct wet/dry bank treatments, gravel floor maps")
	market.free()
	mine.free()
	quit()
