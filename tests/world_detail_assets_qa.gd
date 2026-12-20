extends SceneTree

const BASE := "res://assets/shared/world_detail/"

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var count := 0
	for key in ["snow_01", "snow_02", "snow_04", "stony_dirt_path", "wool_016"]:
		for layer in ["color", "normal", "roughness"]:
			var t := load(BASE + key + "_" + layer + ".webp") as Texture2D
			if t == null or t.get_size() != Vector2(512, 512):
				printerr("Missing or wrong-size texture: ", key, " ", layer)
				quit(1)
				return
			count += 1
	for key in ["wooden_bucket_02", "wooden_crate_02"]:
		var scene := load(BASE + key + ".glb") as PackedScene
		if scene == null:
			quit(1)
			return
		var item := scene.instantiate()
		var triangles := 0
		for visual: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			for i in visual.mesh.get_surface_count():
				triangles += int(visual.mesh.surface_get_array_index_len(i) / 3.0)
		item.free()
		if triangles <= 0 or triangles > 2000:
			printerr("Unexpected mesh budget: ", key, " ", triangles)
			quit(1)
			return
		print(key, " ", triangles, " triangles")
	var take := load(BASE + "anvil_take.ogg") as AudioStream
	if take == null or take.get_length() < 14.0:
		printerr("Missing anvil recording")
		quit(1)
		return
	print("WORLD DETAIL PASS: ", count, " 512px maps, two props and anvil audio.")
	quit(0)
