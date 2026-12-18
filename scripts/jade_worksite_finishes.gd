extends RefCounted
## Only the mine's mesh finishes. Never changes a collision or a route.
static var _steel_normal: Texture2D
static var _head_rub: Texture2D


static func wood(m: StandardMaterial3D, strength: float = 0.56) -> void:
	var painted := Mats.painted("planks_n")
	m.normal_texture = painted if painted else Mats.fiber_finish(false).normal_texture
	m.normal_enabled = m.normal_texture != null
	m.normal_scale = strength
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func rail(m: StandardMaterial3D) -> void:
	if _steel_normal == null:
		const SIZE := 128
		var height := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
		var rough := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
		var micro := FastNoiseLite.new()
		micro.seed = 311
		micro.frequency = 0.19
		for y in SIZE:
			for x in SIZE:
				var u := TAU*x/SIZE
				var v := TAU*y/SIZE
				var grain := sin(v*27.0+sin(u*3.0)*0.69)*0.013
				var pit := smoothstep(0.14,0.60,micro.get_noise_2d(x,y))
				var h := 0.54 + grain - pit*0.09
				height.set_pixel(x,y,Color(h,h,h))
				var r := 0.60 + pit*0.3 + grain
				rough.set_pixel(x,y,Color(r,r,r))
		height.bump_map_to_normal_map(2.4)
		height.generate_mipmaps(true)
		rough.generate_mipmaps()
		_steel_normal = ImageTexture.create_from_image(height)
		_head_rub = ImageTexture.create_from_image(rough)
	m.normal_enabled = true
	m.normal_texture = _steel_normal
	m.normal_scale = 0.37
	m.roughness_texture = _head_rub
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
