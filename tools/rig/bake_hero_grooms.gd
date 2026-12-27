extends SceneTree
## Offline only. Rebuild the ordinary cast's normal atlases from the
## uncompressed GLBs. The imported scenes, current PNGs and player graphics
## settings are deliberately never sampled, so a second bake cannot stack fur.
## godot --headless --path . -s tools/rig/bake_hero_grooms.gd -- --write

const SIZE := 512
const HEROES := ["stiffles", "larry", "carl"]
const BOVINE := ["hips", "chest", "neck", "tail", "carl_tail_mid", "carl_tail_tip",
	"frontupper.L", "frontupper.R", "frontlower.L", "frontlower.R",
	"backupper.L", "backupper.R", "backlower.L", "backlower.R",
	"frontcarpus.L", "frontcarpus.R", "backhock.L", "backhock.R"]
const FURRED := ["hips", "chest", "neck", "tail", "FL_upper", "FR_upper", "BL_upper", "BR_upper",
	"FL_lower", "FR_lower", "BL_lower", "BR_lower"]
var noise := FastNoiseLite.new()
var weave := ""


# Leave a fine light/dark rhythm along each lock. Signed brightness only.
# A separate offline step adds these ridges to the original JPEG coefficients
# without decoding and re-encoding the untouched parts of the character.
func fibers(key: String, state: GLTFState, field: PackedVector3Array, frame: Array[Basis],
	cover: PackedFloat32Array, directory: String) -> bool:
	var llama := key == "larry"
	var grain := PackedByteArray()
	grain.resize(2048 * 2048)
	grain.fill(0)  # Zero marks a protected pixel, 128 a neutral coat pixel.
	var fine := 129.0 if llama else 146.0
	for y in range(1, SIZE - 1):
		for x in range(1, SIZE - 1):
			var i := y * SIZE + x
			if cover[i] < .04:
				continue
			var center := field[i]
			var along := frame[i].z
			# Stay on the source triangle’s local tangent plane. Reject
			# slivers with ill-conditioned UV derivatives.
			var du := frame[i].x
			var dv := frame[i].y
			if du.length_squared() > .0004 or dv.length_squared() > .0004:
				continue
			var weight := cover[i] * (1.38 if llama else .88)
			for v in 4:
				for u in 4:
					var p := center + du * (.25 * u - .375) + dv * (.25 * v - .375)
					var grain_a := fiber_height(p * fine, along, 4 if llama else 7)
					var grain_b := fiber_height(p * (fine * 1.83), along, 5 if llama else 9)
					var value := (grain_a * 34.0 + grain_b * 23.0) * weight
					grain[(y * 4 + v) * 2048 + x * 4 + u] = 128 + clampi(roundi(value), -36, 36)
	var source := state.json.bufferViews[state.json.images[0].bufferView] as Dictionary
	var jpg := state.glb_data.slice(source.byteOffset, source.byteOffset + source.byteLength)
	var base := FileAccess.open(directory.path_join(key + ".jpg"), FileAccess.WRITE)
	var pattern := FileAccess.open(directory.path_join(key + ".grain"), FileAccess.WRITE)
	return base != null and pattern != null and base.store_buffer(jpg) and pattern.store_buffer(grain)


func fiber_height(p: Vector3, along: Vector3, steps: int) -> float:
	var total := 0.0
	for j in range(-steps, steps + 1):
		total += noise.get_noise_3dv(p + along * (.36 * j)) * (1.0 - .54 * absf(float(j) / steps))
	return total / sqrt(steps * 2.0 + 1.0)




func _initialize() -> void:
	noise.seed = 27671
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0
	var write := OS.get_cmdline_user_args().has("--write")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fiber-dir="):
			weave = arg.trim_prefix("--fiber-dir=")
	for key: String in HEROES:
		if OS.get_cmdline_user_args().has("--carl-only") and key != "carl":
			continue
		if not bake(key, write):
			quit(1)
			return
	quit()


# In glTF bind coordinates +Z is towards the nose and +Y is up. The curved
# comb bends down the shoulder and legs, back over the spine and up the tail.
# Vary it in bind space so that hairs meet on opposite sides of UV cuts.
func comb(p: Vector3, n: Vector3, llama: bool) -> Vector3:
	var back := smoothstep(-.47, .02, p.y)
	var neck := smoothstep(.08, .42, p.z)
	var direction := Vector3(p.x * .48, -1.0, -.13 - back * (1.0 - neck) * (0.36 if llama else 1.28))
	direction.z -= neck * (.18 if llama else .56)
	var tail := smoothstep(.72, .85, -p.z) * smoothstep(-.22, -.05, p.y)
	direction = direction.lerp(Vector3(.08, -.29 if llama else .69, -1.0), tail)
	# Larry's fleece grows in shorter, looser whorls than Stiffles' guard hair.
	var curl := noise.get_noise_3dv(p * (10.0 if llama else 6.0)) * (1.55 if llama else .56)
	var along := direction.slide(n).normalized()
	return along.rotated(n, curl)


# Average the transverse height derivative along a comb stroke. Each tap
# samples a 3D field, independent of UV orientation or the size of a UV island.
func stroke(p: Vector3, along: Vector3, across: Vector3, frequency: float, steps: int) -> float:
	var q := p * frequency
	var offset := across * .22
	var total := 0.0
	for k in range(-steps, steps + 1):
		var point := q + along * (.34 * k)
		var slope := noise.get_noise_3dv(point - offset) - noise.get_noise_3dv(point + offset)
		total += slope * (1.0 - .64 * absf(float(k) / steps))
	return total / sqrt(float(steps * 2 + 1))


func mask(p: Vector3, c: Color, llama: bool) -> float:
	# The atlas includes leather, hardware, hooves, face paint and headgear.
	# Feather boundaries in position and colour in addition to skin weights.
	var value := smoothstep(.09, .25, c.g) * (1.0 - smoothstep(.34, .53, c.s))
	if llama:
		value *= smoothstep(.40, .63, c.b) * smoothstep(-.87, -.70, p.y)
		value *= 1.0 - smoothstep(.45, .53, p.y)
		# The ivory pack clasp has the same colour as the fleece.
		if p.z > -.43 and p.z < -.06 and p.y > -.16 and absf(p.x) > .23:
			return 0.0
		if p.z < -.60 and p.y < -.085:
			return 0.0
	else:
		value *= smoothstep(-.76, -.61, p.y) * (1.0 - smoothstep(.31, .45, p.y))
		value *= 1.0 - smoothstep(.51, .60, p.z)
	return value


func overlay(color: Color, relief: Vector2) -> Color:
	var base := Vector3(color.r, color.g, color.b) * 2.0 - Vector3.ONE
	var normal := (base + Vector3(relief.x, relief.y, 0)).normalized() * .5 + Vector3.ONE * .5
	return Color(normal.x, normal.y, normal.z)


# Comb short hair toward the flanks, then down the legs. Below
# the tail joint the switch hangs toward the ground, even in bind pose.
func calf_flow(p: Vector3, n: Vector3) -> Vector3:
	var flank := smoothstep(.19, .47, p.y)
	var along := Vector3(.31 * p.x, -1., -.11 - 1.17 * flank)
	if p.z < -.52:
		along = Vector3(-.33, -1., -.23)
	var whorl := noise.get_noise_3dv(p * 8.) * .38
	return along.slide(n).normalized().rotated(n, whorl)


func calf_mask(p: Vector3, c: Color) -> float:
	# Preserve both colours of the piebald hide. Exclude pink skin,
	# hooves, halter, the entire face, horns, metalwork and flowers.
	var amount := smoothstep(.074, .125, p.y) * (1. - smoothstep(.58, .71, p.y))
	amount *= 1. - smoothstep(.177, .26, p.z) * smoothstep(.36, .46, p.y)
	amount *= 1. - smoothstep(.353, .417, p.z)
	amount *= 1. - smoothstep(.012, .074, c.b - c.g)
	if p.z < -.52:
		return smoothstep(.53, .60, -p.z)
	if p.z < -.174 and p.z > -.39 and absf(p.x + .064) < .104:
		amount *= smoothstep(.244, .34, p.y)
	return amount


func bake(key: String, write: bool) -> bool:
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	var cow := key == "carl"
	var path := "res://assets/models/" + ("folk/" if cow else "")
	if doc.append_from_file(path + key + ".glb", state) != OK:
		return false
	var mesh := state.get_meshes()[0].mesh
	var arrays := mesh.get_surface_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var mat := mesh.get_surface_material(0) as BaseMaterial3D
	var source := mat.normal_texture.get_image()
	var paint := mat.albedo_texture.get_image()
	if cow and source.get_size() == Vector2i(256, 256):
		source = source.duplicate()
		source.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	if source.get_size() != Vector2i(SIZE, SIZE) or bones.size() != pos.size() * 4:
		push_error("Hero UV or skin layout changed. Review the groom first.")
		return false
	var names := PackedStringArray()
	for id: int in state.json.skins[0].joints:
		names.append(state.json.nodes[id].name)
	var coat := PackedFloat32Array()
	coat.resize(pos.size())
	var furred := BOVINE if cow else FURRED
	for v in pos.size():
		for j in range(4 * v, 4 * v + 4):
			if names[bones[j]] in furred:
				coat[v] += weights[j]
	var llama := key == "larry"
	var standard := Image.create_from_data(SIZE, SIZE, false, source.get_format(), source.get_data())
	var ultra := Image.create_from_data(SIZE, SIZE, false, source.get_format(), source.get_data())
	var count := 0
	var field := PackedVector3Array()
	var frame: Array[Basis] = []
	var cover := PackedFloat32Array()
	if not cow and not weave.is_empty():
		field.resize(SIZE * SIZE)
		frame.resize(SIZE * SIZE)
		cover.resize(SIZE * SIZE)
	for tri in range(0, indices.size(), 3):
		var a := indices[tri]
		var b := indices[tri + 1]
		var c := indices[tri + 2]
		if maxf(coat[a], maxf(coat[b], coat[c])) < .15:
			continue
		var origin := uv[a] * SIZE
		var u := uv[b] * SIZE - origin
		var v := uv[c] * SIZE - origin
		var det := u.cross(v)
		if absf(det) < .00001:
			continue
		# Differentiate the triangle in texture coordinates. glTF uses image
		# rows downwards, but the tangent normal's green channel points up.
		var dx := ((pos[b] - pos[a]) * v.y - (pos[c] - pos[a]) * u.y) / det
		var dy := ((pos[c] - pos[a]) * u.x - (pos[b] - pos[a]) * v.x) / det
		var lo := Vector2i(origin.min(origin + u).min(origin + v).floor()).max(Vector2i.ZERO)
		var hi := Vector2i(origin.max(origin + u).max(origin + v).ceil()).min(Vector2i(SIZE, SIZE))
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				var at := Vector2(x + .5, y + .5)
				var wb := (at - origin).cross(v) / det
				var wc := u.cross(at - origin) / det
				var wa := 1.0 - wb - wc
				if minf(wa, minf(wb, wc)) < 0.0:
					continue
				var p := pos[a] * wa + pos[b] * wb + pos[c] * wc
				var skin := smoothstep(.15, .93, coat[a] * wa + coat[b] * wb + coat[c] * wc)
				var colour := paint.get_pixelv(Vector2i(at * Vector2(paint.get_size()) / SIZE))
				var strength := skin * (calf_mask(p, colour) if cow else mask(p, colour, llama))
				if strength < .015:
					continue
				var n := (normals[a] * wa + normals[b] * wb + normals[c] * wc).normalized()
				var tangent := dx.slide(n).normalized()
				var up := n.cross(tangent)
				if up.dot(dy) > 0:
					up = -up
				var along := calf_flow(p, n) if cow else comb(p, n, llama)
				if not cow and not weave.is_empty():
					field[y * SIZE + x] = p
					frame[y * SIZE + x] = Basis(dx, dy, along)
					cover[y * SIZE + x] = strength
				var across := n.cross(along)
				var axis := Vector2(across.dot(tangent), across.dot(up))
				var tuft := stroke(p, along, across, 61.0 if cow else (31.0 if llama else 43.0), 3 if llama or cow else 5)
				var hair := stroke(p, along, across, 124.0 if cow else (73.0 if llama else 89.0), 4 if llama or cow else 8)
				var original := source.get_pixel(x, y)
				standard.set_pixel(x, y, overlay(original, axis * strength * (tuft * 1.73 + hair * 1.04)))
				ultra.set_pixel(x, y, overlay(original, axis * strength * (tuft * 2.06 + hair * 1.94)))
				count += 1
	print("%s • %d groomed samples, %d source triangles" % [key, count, indices.size() / 3])
	if count < 22000 or count > 184000:
		push_error("Unexpected coat coverage")
		return false
	if not cow and not weave.is_empty() and not fibers(key, state, field, frame, cover, weave):
		return false
	if cow:
		# The stock budget is a 256-square map. Keep it and the original
		# painted atlas. Use the unfiltered fine strands only at Ultra.
		standard.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	return output(standard, path + "%s_%s_0_character_normal.png" % [key, key], write) and \
		output(ultra, "res://assets/textures/quality/%s_directional_coat_normal.png" % key, write)


func output(image: Image, path: String, write: bool) -> bool:
	if write:
		return image.save_png(path) == OK
	var stored := Image.new()
	if stored.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK or stored.get_data() != image.get_data():
		push_error("Groom differs from %s" % path)
		return false
	return true
