extends SceneTree
## What sculpt_tiger_mask.py worked out, as Godot likes it: assets/models/wonderland/tiger_{left,right,brow,jaw,gold}.res (and _light for phones), with what you bump into as its meta "solid".
##   godot --headless --path . --script res://tools/land/sculpt_tiger_mask.gd -- DIR

func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0] + "/tiger.bin", FileAccess.READ); var into := "res://assets/models/wonderland/tiger_"
	for name in ["left", "right", "brow", "jaw", "gold"]:
		var made := []; var faces := PackedVector3Array()
		for tier in 3:
			var many := f.get_32(); var tris := f.get_32(); var v := f.get_buffer(many * 12).to_vector3_array(); var n := f.get_buffer(many * 12).to_vector3_array(); var c := f.get_buffer(many * 16).to_color_array(); var u := f.get_buffer(many * 16).to_vector2_array(); var i := f.get_buffer(tris * 12).to_int32_array()
			for k in range(0, i.size(), 3): var x := i[k + 1]; i[k + 1] = i[k + 2]; i[k + 2] = x                        # (Godot goes round the other way)
			if tier == 2: for k in i: faces.append(v[k])
			else:
				var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = v; q[Mesh.ARRAY_NORMAL] = n; q[Mesh.ARRAY_COLOR] = c; var u1 := PackedVector2Array(); var u2 := PackedVector2Array(); for k in many: u1.append(u[k * 2]); u2.append(u[k * 2 + 1])
				q[Mesh.ARRAY_TEX_UV] = u1; q[Mesh.ARRAY_TEX_UV2] = u2; q[Mesh.ARRAY_INDEX] = i; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, q); im.generate_lods(50.0, 25.0, []); made.append(im.get_mesh())
		made[0].set_meta("solid", faces); ResourceSaver.save(made[0], into + name + ".res", ResourceSaver.FLAG_COMPRESS); ResourceSaver.save(made[1], into + name + "_light.res", ResourceSaver.FLAG_COMPRESS)
	print("KEPT"); quit()
