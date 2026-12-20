extends SceneTree
## Native graphics QA: this needs a display/renderer, not --headless.

func _initialize() -> void:
	run.call_deferred()

func frame() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func differences(a: Image, b: Image, threshold: float) -> int:
	var total := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			if absf(p.get_luminance()-q.get_luminance()) > threshold:
				total += 1
	return total

func ground(mark: Color, mat: ShaderMaterial) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-8,0,-8),Vector3(8,0,-8),Vector3(-8,0,8),
			Vector3(8,0,-8),Vector3(8,0,8),Vector3(-8,0,8)]:
		st.set_color(mark)
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	var plane := MeshInstance3D.new()
	plane.mesh=st.commit()
	plane.material_override=mat
	plane.position=Vector3(22,148,-758)
	root.add_child(plane)
	return plane

func run() -> void:
	root.size=Vector2i(640,360)
	var env := WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#7088a1")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy=.52
	root.add_child(env)
	var shader = load("res://scripts/terrain.gd").land_material()
	var snow := ground(Color(0,0,0,0),shader)
	var track := ground(Color(1,0,0,0),shader)
	var thaw := ground(Color(0,0,0,1),shader)
	var ash := ground(Color(0,1,0,0),shader)
	var cam := Camera3D.new()
	cam.current=true
	cam.fov=51
	root.add_child(cam)
	var at := snow.position
	cam.look_at_from_position(at+Vector3(-.4,1.85,3.4),at+Vector3(1,0,-1.75))
	track.hide()
	thaw.hide()
	ash.hide()
	for handheld in [false,true]:
		shader.set_shader_parameter("handheld_materials",handheld)
		shader.set_shader_parameter("snow_glint_gain",0.0)
		var base:=await frame()
		shader.set_shader_parameter("snow_glint_gain",1.0)
		var added:=await frame()
		var n:=differences(base,added,.07)
		assert(n>=9 and n<3000,"Fresh bank must show a few clear glints, got %d"%n)
		print("Visible terrain glint pixels (handheld=%s): %d"%[handheld,n])
		snow.hide()
		for dry in [track,thaw,ash]:
			dry.show()
			shader.set_shader_parameter("snow_glint_gain",0.0)
			base=await frame()
			shader.set_shader_parameter("snow_glint_gain",1.0)
			added=await frame()
			assert(differences(base,added,.027)==0,"Glints leaked onto bare, warm or scorched ground")
			dry.hide()
		snow.show()
	shader.set_shader_parameter("snow_glint_gain",0.0)
	cam.look_at_from_position(at+Vector3(0,7,24),at)
	var distant:=await frame()
	shader.set_shader_parameter("snow_glint_gain",1.0)
	assert(differences(distant,await frame(),.027)==0,"Distant flecks should fade before pixel crawl")
	print("SNOW FACET QA PASS")
	quit()
