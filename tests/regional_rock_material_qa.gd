extends "res://tests/terrain_placement_rollout_qa.gd"
## Runs the original two-seat Bog/Alpine gameplay smoke after checking
## both shared world materials and the biome weights used by the rock shader.

func run()->void:
	var terrain=load("res://scripts/terrain.gd")
	var layer:ShaderMaterial=terrain.land_material()
	var fallback:ShaderMaterial=terrain.material()
	if layer.get_shader_parameter("regional_rock_strength") != 1.0:
		quit(7)
		return
	var inherited= fallback.get_shader_parameter("regional_rock_strength")
	if inherited != null and inherited != 0.0:
		push_error("Prop/non-terrain material inherited the rollout")
		quit(8)
		return
	for slot in ["regional_rock_color","regional_rock_relief"]:
		var tex:Texture2D=layer.get_shader_parameter(slot)
		if tex==null or tex.get_size()!=Vector2(512,512) or not tex.get_image().has_mipmaps():
			push_error("Expected existing mipmapped rock texture: "+slot)
			quit(9)
			return
	var map=load("res://scripts/visual/terrain_placement_map.gd")
	for row in [["Alpine",Vector2(-130,-550),0],["Honey Bog",Vector2(-175,-112),1],
			["Mount Gloom",Vector2(-205,-905),2],["Lantern Town",Vector2(1,10),3]]:
		var p:Color=map.sample_world(row[1])
		var weights:=[p.r,p.g,p.b,1.0-p.r-p.g-p.b]
		if weights[row[2]]<.72:
			push_error("Incorrect rock palette for "+row[0])
			quit(10)
			return
		print("ROCK PALETTE ",row[0]," dominant=",weights[row[2]]," pilot alpha=",p.a)
	print("REGIONAL ROCK PASS: four palettes, two existing maps, terrain-only")
	await super.run()
