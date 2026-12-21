extends RefCounted
## A thin, irregular ice cap. The water and the trapped bubble layer are
## shaded inside it, not stacked alpha discs. Physics stays with the ground.
const ICE := preload("res://shaders/lantern_pond_ice.gdshader")
const SIDES := 72
const RADII := [0.32, 0.62, 0.80, 0.88, 0.935, 0.977, 1.012]

static func build(at: Vector3, radii: Vector2) -> Node3D:
	var pond := Node3D.new()
	pond.name = "Pond"
	pond.position = at
	var surface := MeshInstance3D.new()
	surface.name = "SealedIceOverDarkWater"
	surface.mesh = _skin(radii)
	var finish := ShaderMaterial.new()
	finish.shader = ICE
	finish.set_shader_parameter("half_extent", radii)
	surface.material_override = finish
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pond.add_child(surface)
	return pond

static func _skin(radii: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.0, 0.0, 0.0))
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(Vector3(0.0, 0.069, 0.0))
	for f: float in RADII:
		for i in SIDES:
			var a := TAU * float(i) / SIDES
			var edge := 1.0 + sin(a*3.0+0.75)*0.048 + cos(a*5.0-0.45)*0.027 + sin(a*9.0+0.61)*0.012
			var ridge := sin(a*7.0+0.70)*0.55 + cos(a*13.0-0.34)*0.45
			var profile := smoothstep(0.80, 0.94, f) * (1.0-smoothstep(0.955, 1.013, f))
			var h := 0.069 + profile*(0.042 + ridge*0.024) - smoothstep(0.958, 1.012, f)*0.115
			var p := Vector2(cos(a), sin(a)) * f * lerpf(1.0, edge, smoothstep(0.22,0.91,f))
			st.set_color(Color(f, ridge*0.5+0.5, 0.0))
			st.set_uv(p*0.43+Vector2(0.5,0.5))
			st.add_vertex(Vector3(p.x*radii.x,h,p.y*radii.y))
	for i in SIDES:
		var next := (i+1)%SIDES
		for k in [0,1+i,1+next]: st.add_index(k)
		for row in RADII.size()-1:
			var a := 1+row*SIDES+i
			var b := 1+row*SIDES+next
			for k in [a,a+SIDES,b,b,a+SIDES,b+SIDES]: st.add_index(k)
	st.generate_normals()
	return st.commit()
