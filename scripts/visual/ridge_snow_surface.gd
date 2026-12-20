extends MeshInstance3D
## Local-only snow dressing. No collision or change to the high mountain material.
const ROOT := "res://assets/shared/world_detail/"
const SHADER := preload("res://scripts/visual/ridge_snow_surface.gdshader")

static func install(post: Node3D, terrain: Node3D) -> void:
	var patch := new()
	patch.name = "RidgeSnowSurface"
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 66.0
	patch.visibility_range_end_margin = 8.0
	patch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 22:
		for col in 30:
			var x := -10.75 + float(col) * 0.26
			var z := 1.94 + float(row) * 0.26
			for v in [Vector2(x,z), Vector2(x+.26,z), Vector2(x,z+.26),
					Vector2(x+.26,z), Vector2(x+.26,z+.26), Vector2(x,z+.26)]:
				var world := post.transform * Vector3(v.x,0,v.y)
				var height: float = terrain.land_face_y(world.x,world.z)
				surface.set_uv(Vector2(world.x,world.z)*0.53)
				surface.add_vertex(Vector3(v.x,height-post.position.y+0.075,v.y))
	surface.index()
	surface.generate_normals()
	surface.generate_tangents()
	patch.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for p in [[&"fresh", "snow_02"], [&"packed", "snow_01"], [&"churned", "snow_04"]]:
		mat.set_shader_parameter(p[0],load(ROOT + p[1] + "_color.webp"))
		mat.set_shader_parameter(StringName(String(p[0]) + "_normal"),load(ROOT + p[1] + "_normal.webp"))
	patch.material_override = mat
	post.add_child(patch)
