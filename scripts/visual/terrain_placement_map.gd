extends RefCounted
## Procedural world-space splat map: red alpine, green wetland, blue ash,
## alpha rollout. Unassigned RGB is temperate. Locations belong here.
## Map is linear data (not color) and generated once for all terrain chunks.
const ORIGIN := Vector2(-310.0,-1050.0)
const EXTENT := Vector2(540.0,1200.0)
const SIZE := Vector2i(160,352)
const BOG_CORE := Vector2(-176,-106)
const ASH_CORE := Vector2(-205,-905)
const ALPINE_PILOT := Vector2(-105,-550)
const DOCK_SNOW_SHELF := Vector2(104,-65)
static var _source:Image
static var _material:ImageTexture


static func _bake() -> void:
	if _source:
		return
	var n:=FastNoiseLite.new()
	n.seed=4813
	n.frequency=.034
	n.fractal_octaves=3
	_source=Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for j in SIZE.y:
		for i in SIZE.x:
			var uv:=Vector2((float(i)+.5)/SIZE.x,(float(j)+.5)/SIZE.y)
			var p:=ORIGIN+EXTENT*uv
			_source.set_pixel(i,j,_zones(p,n))
	_source.generate_mipmaps()


static func _zones(p:Vector2,n:FastNoiseLite) -> Color:
	var wander:=Vector2(n.get_noise_2d(p.x,p.y),n.get_noise_2d(p.x+243.4,p.y-134.8))
	# Broad hand-directed footprints. Noise perturbs boundaries, not colors
	# or object placement. All neighboring tiles read the same pixels.
	var wet_at:Vector2=(p-BOG_CORE+wander*10.0)/Vector2(54.0,82.0)
	var wet:=1.0-smoothstep(.48,1.14,wet_at.length())
	var ash_at:Vector2=(p-ASH_CORE+wander*6.0)/Vector2(56.0,59.0)
	var ash:=1.0-smoothstep(.54,1.14,ash_at.length())
	var alpine:=1.0-smoothstep(-173.0,-46.0,p.y+wander.y*19.0)
	# Cloud Dock is a high snowy terrace south of the main climate break.
	var dock_at:Vector2=(p-DOCK_SNOW_SHELF+wander*7.5)/Vector2(78.0,51.0)
	var dock:=1.0-smoothstep(.48,1.00,dock_at.length())
	alpine=maxf(alpine,dock*.93)
	# Ash takes precedence; the wetland masks the mountain material rather
	# than double-painting it. Unclaimed cells become temperate.
	var g:=wet*(1.0-ash)
	var r:=alpine*(1.0-ash-g)
	# The otherwise redundant temperate channel is useful for a feathered
	# regional rollout. It uses the same lookup, not a second texture.
	var high_d := ((p-ALPINE_PILOT)/Vector2(88.0,102.0)).length()
	var bog_d := ((p-BOG_CORE)/Vector2(57.0,82.0)).length()
	var high_rollout := 1.0-smoothstep(.47,1.08,high_d)
	var bog_rollout := 1.0-smoothstep(.46,1.16,bog_d)
	# The snowy bench only; keep the lower green tarn and town unchanged.
	var dock_d := ((p-DOCK_SNOW_SHELF+wander*4.0)/Vector2(57.0,40.0)).length()
	var dock_rollout := 1.0-smoothstep(.23,1.17,dock_d)
	var rollout := maxf(maxf(high_rollout*.89,bog_rollout*.79),dock_rollout*.74)
	return Color(r,g,ash,rollout)


static func source_image() -> Image:
	_bake()
	return _source


static func lookup_texture() -> Texture2D:
	if _material == null:
		_material=ImageTexture.create_from_image(source_image())
	return _material


static func sample_world(at:Vector2) -> Color:
	var uv:Vector2=(at-ORIGIN)/EXTENT
	var pixel:=Vector2i(uv*Vector2(SIZE)).clamp(Vector2i.ZERO,SIZE-Vector2i.ONE)
	return source_image().get_pixelv(pixel)
