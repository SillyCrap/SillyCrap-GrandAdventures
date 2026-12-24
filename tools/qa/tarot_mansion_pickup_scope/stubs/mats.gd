extends RefCounted
class_name Mats
# Exact material dependencies extracted from production Mats; unrelated methods excluded.
static var _cache := {}
const PAINTED := "res://assets/textures/painted/"
static func _cached(key: String, make: Callable):
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


static func _tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _noise(freq: float, seed_: int, octaves := 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.frequency = freq; n.seed = seed_; n.fractal_octaves = octaves
	return n


static func jadeite() -> StandardMaterial3D:
	return _cached("m_jadeite", func():
		const SIZE := 128
		var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var tint := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
		var rough := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
		for y in SIZE:
			var v := TAU * float(y) / SIZE
			for x in SIZE:
				var u := TAU * float(x) / SIZE
				var wave := sin(u * 4.0 + v * 2.0 + 1.2 * sin(v * 3.0 + u) + 0.55 * sin(u * 7.0 - v * 3.0))
				var vein := 1.0 - smoothstep(0.03, 0.31, absf(wave))
				var haze := 0.5 + 0.5 * sin(u * 2.0 - v + sin(v * 2.0))
				var relief := 0.57 + haze * 0.08 - vein * 0.16
				image.set_pixel(x, y, Color(relief, relief, relief))
				tint.set_pixel(x, y, Color(0.16, 0.59, 0.36).lerp(Color(0.45, 0.82, 0.61), haze * 0.5 + vein * 0.32))
				var r := 0.55 + vein * 0.29 + haze * 0.12
				rough.set_pixel(x, y, Color(r, r, r))
		image.bump_map_to_normal_map(3.0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex(tint)
		m.roughness_texture = _tex(rough)
		m.normal_texture = _tex(image)
		m.normal_enabled = true; m.normal_scale = 0.27
		m.roughness = 0.43; m.metallic_specular = 0.58
		m.clearcoat_enabled = true; m.clearcoat = 0.37; m.clearcoat_roughness = 0.18
		m.emission_enabled = true; m.emission = Color(0.11, 0.64, 0.34); m.emission_energy_multiplier = 0.76
		m.rim_enabled = true; m.rim = 0.42; m.rim_tint = 0.30
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m)


static func painted(name: String) -> Texture2D:
	var p := PAINTED + name + ".png"
	return load(p) if ResourceLoader.exists(p) else null


static func wood_texture() -> Texture2D:
	if painted("planks"):
		return painted("planks")
	return _cached("t_wood", func():
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var grain := _noise(0.02, 3, 2)
		var fine := _noise(0.3, 9, 1)
		for y in 128:
			var plank := y / 32
			var shade := 0.85 + 0.15 * sin(plank * 2.7)
			for x in 128:
				var g := grain.get_noise_2d(x * 0.15, y * 3.0 + plank * 50.0) * 0.5 + 0.5
				var f := fine.get_noise_2d(x, y) * 0.5 + 0.5
				var c := Color(0.42, 0.27, 0.16).lerp(Color(0.56, 0.38, 0.23), g) * shade
				c = c.darkened(f * 0.12)
				var seam_y := (y % 32) < 2
				var seam_x := ((x + plank * 53) % 64) < 2
				if seam_y or seam_x:
					c = c.darkened(0.55)
				img.set_pixel(x, y, c)
		return _tex(img))


