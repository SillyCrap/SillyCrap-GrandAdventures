extends RefCounted
## Authored Thief Cat wanted notice. Keep the uploaded JPEG byte-for-byte:
## crumpling comes from the paper surface, not repainting the child's drawing.
const SOURCE := "res://assets/scenery/two_spoons/thief_cat_wanted.jpg"
const GRID_X := 24
const GRID_Y := 32
static var _art_cache: Texture2D

static func _art_texture() -> Texture2D:
	if _art_cache != null:
		return _art_cache
	var source := load(SOURCE) as Texture2D
	if source == null:
		return null
	var img := source.get_image()
	if img == null:
		return null
	if img.is_compressed():
		if img.decompress() != OK:
			return null
	if not img.has_mipmaps():
		img.generate_mipmaps()
	_art_cache = ImageTexture.create_from_image(img)
	return _art_cache

static func mount(parent: Node3D, at: Vector3, yaw: float, width: float = 0.70, seed_: float = 0.0, add_board: bool = true) -> Node3D:
	var art := _art_texture()
	if art == null:
		return null
	var dims := Vector2(width, width * float(art.get_height()) / float(art.get_width()))
	var notice := Node3D.new()
	notice.name = "ThiefCatWantedNotice"
	notice.position = at
	notice.rotation.y = yaw
	notice.set_meta("source_art", SOURCE)
	parent.add_child(notice)
	if add_board:
		var back := BoxMesh.new()
		back.size = Vector3(dims.x + .075, dims.y + .075, .045)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color("#4d3525")
		wood.roughness = .96
		var backing := MeshInstance3D.new()
		backing.name = "WeatheredTimberBacking"
		backing.mesh = back
		backing.material_override = wood
		backing.position.z = -.024
		notice.add_child(backing)
	var paper := MeshInstance3D.new()
	paper.name = "OriginalHanddrawnArtCrumpledPaper"
	paper.mesh = _sheet(dims, seed_)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = art
	ink.roughness = .93
	ink.metallic_specular = .14
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.uv1_scale = Vector3.ONE
	paper.material_override = ink
	notice.add_child(paper)
	for u in [.12, .88]:
		var point := _point(Vector2(u, .06), dims, seed_)
		var tack := CylinderMesh.new()
		tack.top_radius = .012
		tack.bottom_radius = .012
		tack.height = .009
		tack.radial_segments = 10
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color("#63492f")
		brass.roughness = .76
		brass.metallic = .45
		var pin := MeshInstance3D.new()
		pin.name = "PaperTack"
		pin.mesh = tack
		pin.material_override = brass
		pin.rotation.x = PI * .5
		pin.position = point + Vector3(0, 0, .006)
		notice.add_child(pin, true)
	return notice

static func _ridge(d: float, spread: float) -> float:
	# Narrow raised fold, broader neighboring sag. No razor-thin tearing.
	return exp(-absf(d) / spread) - .30 * exp(-absf(d - spread * 1.9) / (spread * 2.6))

static func _point(uv: Vector2, dims: Vector2, seed_: float) -> Vector3:
	var u := uv.x
	var v := uv.y
	var phase := seed_ * .73
	var f1 := _ridge(v - (.24 + .25 * u + .035 * sin(7.0 * u + phase)), .021)
	var f2 := _ridge(u + .42 * v - (.70 + .025 * sin(8.0 * v + phase)), .028)
	var f3 := _ridge(v + .10 * sin(7.0 * u - phase) - .80, .025)
	var ripples := .004 * sin((u * 18.0 + v * 9.0) + phase) * sin(v * 13.0 - u * 3.0)
	var curl_left := pow(maxf((.19 - u) / .19, 0.0), 2.0) * pow(maxf((v - .57) / .43, 0.0), 2.0)
	var curl_right := pow(maxf((u - .83) / .17, 0.0), 2.0) * pow(maxf((v - .67) / .33, 0.0), 2.0)
	# Pinned upper edge remains tight to backing; lower corners lift visibly.
	var z := .006 + smoothstep(.015, .17, v) * maxf(.0, .006 + .019 * f1 + .018 * f2 + .013 * f3 + ripples + .056 * curl_left + .041 * curl_right)
	var x := (u - .5) * dims.x
	var y := (.5 - v) * dims.y
	x += dims.x * .007 * sin(v * 17.0 + phase) * pow(absf(u * 2.0 - 1.0), 5.0)
	y += dims.y * .004 * sin(u * 19.0 - phase) * pow(absf(v * 2.0 - 1.0), 5.0)
	return Vector3(x, y, z)

static func _sheet(dims: Vector2, seed_: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in GRID_Y:
		for i in GRID_X:
			var a := Vector2(float(i) / GRID_X, float(j) / GRID_Y)
			var b := a + Vector2(1.0 / GRID_X, 0)
			var c := a + Vector2(1.0 / GRID_X, 1.0 / GRID_Y)
			var d := a + Vector2(0, 1.0 / GRID_Y)
			for uv: Vector2 in [a, b, c, a, c, d]:
				st.set_uv(uv)
				st.add_vertex(_point(uv, dims, seed_))
	st.index()
	st.generate_normals()
	return st.commit()
