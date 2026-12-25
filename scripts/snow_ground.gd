extends Node
class_name SnowGround
## The snow lying on the mountain: a layer of powder about 14 cm deep on every snowy top. Walking, scooting and
## charging pack it down into paths, with the snow that's pushed aside heaped along the edges, and the paths
## stay. It's a map of the whole mountain seen from above (red: packed, green: heaped), stamped as the pets
## move and handed to the snow shader, which presses the surface down (and lights the edges) where it's packed.
## Blue marks the walkways the villagers keep clear: flagstones showing through, a dusting of snow, drifts
## creeping in from the edges.

const PX_PER_M := 8.0
const DEPTH := 0.18
# A page spans 12 by 16 metres. Include a one-texel gutter on each side
# for bilinear filtering, including the four corners at a page junction.
const PAGE := Vector2i(96, 128)
const PADDED := PAGE + Vector2i(2, 2)
## The part of the world it covers: x from, z from, width, depth (metres).
# Standard town atlas; isolated patches can allocate much smaller atlases.
const TOWN_BOUNDS := Rect2(-24.0, -198.0, 48.0, 266.0)
var bounds := TOWN_BOUNDS          # (to z 68: the lower street too)

var image: Image
var texture: ImageTexture
var _trail_pages: Texture2DArray
var _page_grid := Vector2i.ZERO
var _dirty_pages := {}
var material: ShaderMaterial
var dirty := false
var since_upload := 0.0
## Fresh snow: while it's falling ([fill] per second, set by the weather), trodden paths slowly fill back in
## and the heaped edges soften. Only the 16 px tiles anyone has walked on get looked at, a few each frame.
const TILE := 16
var fill := 0.0
var tiles := {}                     # Vector2i -> how much snow had fallen when it was last topped up
var snowed := 0.0                   # snow fallen so far (fill x time), all told
var _tile_keys: Array = []
var _tile_i := 0
var clock := 0.0

const SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D trail : filter_linear, repeat_disable;
uniform sampler2DArray trail_pages : filter_linear, repeat_disable;
uniform bool use_trail_pages = false;
uniform vec4 page_layout; // full atlas width/height followed by page width/height
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D market_grit : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_market_grit = false;
uniform sampler2D powder_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_powder_normal = false;
uniform bool smooth_compat_tracks = false;
uniform vec4 bounds;            // x from, z from, width, depth
uniform float depth = 0.14;
uniform vec3 fresh : source_color = vec3(0.84, 0.87, 0.95);
uniform vec3 packed_col : source_color = vec3(0.55, 0.62, 0.8);
global uniform vec3 wind;
global uniform bool snow_footprints_enabled;
varying vec3 world_pos;
varying vec2 track_slope;

vec2 uv_at(vec2 xz) { return (xz - bounds.xy) / bounds.zw; }
vec3 raw_trail_at(vec2 xz) {
	highp vec2 uv = uv_at(xz);
	// Remote terraces use the same snow finish. A hoof or broom on the
	// edge of town must never stretch a track across another hillside.
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return vec3(0.0);
	}
	if (!use_trail_pages) {
		return texture(trail, uv).rgb;
	}
	// Clamp to valid texel centers even in the short last page.
	highp vec2 pixel = clamp(uv * page_layout.xy, vec2(0.5), page_layout.xy - 0.5);
	highp vec2 page = floor(pixel / page_layout.zw);
	highp float layer = page.y * ceil(page_layout.x / page_layout.z) + page.x;
	highp vec2 local_uv = (pixel - page * page_layout.zw + 1.0) / (page_layout.zw + 2.0);
	return texture(trail_pages, vec3(local_uv, layer)).rgb;
}
vec3 trail_at(vec2 xz) {
	vec3 t = raw_trail_at(xz);
	return snow_footprints_enabled ? t : vec3(0.0, 0.0, t.b);
}
float hash(highp vec2 p) {
	highp vec3 f = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	f += dot(f, f.yzx + 19.19);
	return fract((f.x + f.y) * f.z);
}
float vnoise(highp vec2 p) {
	highp vec2 i = floor(p); highp vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// leftover snow on a walkway: lumpy patches where nobody's swept properly
float leftover(vec2 xz) {
	return smoothstep(0.42, 0.68, vnoise(xz * 0.9) * 0.7 + vnoise(xz * 3.1) * 0.3);
}
float height_at(vec2 xz, vec3 t) {
	float open_ = mix(1.0, 0.05 + 0.6 * leftover(xz), t.b);
	// Broad wind-laid shoulders with narrower pillows in the hollows.
	// Fixed world direction keeps the drifts from changing shape during gusts.
	vec2 drift_uv = vec2(dot(xz, vec2(0.86, 0.5)), dot(xz, vec2(-0.5, 0.86)));
	float broad = smoothstep(0.20, 0.84, vnoise(drift_uv * vec2(0.31, 0.90))) * 0.104;
	float pillows = smoothstep(0.28, 0.83, vnoise(drift_uv * vec2(1.2, 2.7))) * 0.042;
	float lumps = broad + pillows + vnoise(xz * 5.8) * 0.013;
	float fresh_lift = 1.0 - smoothstep(0.06, 0.98, t.r) * 0.73;
	return (depth * (1.0 - t.r) + t.g * 0.09 + lumps * fresh_lift) * open_ + 0.004;
}
float press_relief(vec2 xz) {
	vec3 trail_data = trail_at(xz);
	// Powder details remain separate. This is just the broad relief stamped
	// into the track, sampled over more than one atlas texel.
	return (-depth * trail_data.r + 0.09 * trail_data.g) * (1.0 - 0.62 * trail_data.b);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += height_at(world_pos.xz, trail_at(world_pos.xz));
	track_slope = vec2(0.0);
	if (smooth_compat_tracks && snow_footprints_enabled) {
		vec2 p = world_pos.xz;
		const float reach = 0.24;
		track_slope = vec2(
			press_relief(p + vec2(reach, 0.0)) - press_relief(p - vec2(reach, 0.0)),
			press_relief(p + vec2(0.0, reach)) - press_relief(p - vec2(0.0, reach))
		) / (2.0 * reach);
	}
}
void fragment() {
	highp vec2 xz = world_pos.xz;
	highp float meters_per_pixel = max(length(dFdx(xz)), length(dFdy(xz)));
	float fine_visible = 1.0 - smoothstep(0.11, 0.38, meters_per_pixel);
	vec3 t = trail_at(xz);
	// Differentiate one continuous height sample instead of resampling four
	// adjacent trail texels. Add fine powder only on loose, unswept snow.
	// On Compatibility, shade the stamped tracks from a smooth world-space
	// slope instead of differentiating the jagged texel and 2x2 fragment steps.
	float top_height = smooth_compat_tracks
		? height_at(xz, vec3(0.0, 0.0, t.b)) : height_at(xz, t);
	highp vec3 top = vec3(xz.x, top_height, xz.y);
	highp vec3 up = cross(dFdx(top), dFdy(top));
	vec3 macro_n = dot(up, up) > 1e-12 ? normalize(up) : vec3(0.0, 1.0, 0.0);
	if (macro_n.y < 0.0) { macro_n = -macro_n; }
	if (smooth_compat_tracks) {
		vec2 powder_slope = -macro_n.xz / max(macro_n.y, 0.40);
		float shoulder = smoothstep(0.04, 0.60, t.g) * (1.0 - smoothstep(0.50, 0.92, t.r));
		float track_light = mix(0.48, 0.85, shoulder);
		vec2 smoother = clamp(powder_slope * 0.78 + track_slope * track_light, vec2(-0.64), vec2(0.64));
		macro_n = normalize(vec3(-smoother.x, 1.0, -smoother.y));
	}
	float loose = (1.0 - smoothstep(0.10, 0.85, t.r)) * (1.0 - t.b * 0.70);
	vec3 n = macro_n;
	float soft_grain = 0.0;
	if (has_powder_normal) {
		vec2 powder_uv = xz * 1.15;
		if (smooth_compat_tracks) {
			// Rake the one existing powder sample along the prevailing drift,
			// stretching the tiny ridges without a second texture read.
			powder_uv = vec2(dot(xz, vec2(0.86, 0.5)), dot(xz, vec2(-0.5, 0.86))) * vec2(1.12, 1.79);
		}
		vec2 rg = texture(powder_normal, powder_uv).rg * 2.0 - 1.0;
		vec2 grain_xz = vec2(rg.x, -rg.y);
		if (smooth_compat_tracks) {
			grain_xz = vec2(0.86, 0.5) * rg.x + vec2(0.5, -0.86) * rg.y;
		}
		// Let the existing mipmapped normal carry fine grain, not new white
		// noise. The faint relief loses contrast smoothly as grains shrink.
		soft_grain = clamp(dot(grain_xz, vec2(0.52, -0.9)), -0.25, 0.25) * fine_visible;
		vec3 grain = vec3(grain_xz.x, 0.0, grain_xz.y);
		grain -= macro_n * dot(macro_n, grain);
		n = normalize(macro_n + grain * loose * fine_visible * (smooth_compat_tracks ? 0.68 : 0.60));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Only a few stable crystal clusters polish the direct-light lobe.
	// No white albedo dots: dark corners stay dark, and distant views hit
	// zero before a crystal shrinks to a couple of pixels.
	float grain_px = meters_per_pixel * 23.0;
	float crystal = smoothstep(0.987, 0.999, hash(floor(xz * 23.0)));
	float grazing = 1.0 - smoothstep(0.12, 0.56, abs(dot(NORMAL, VIEW)));
	float glint = crystal * grazing * (1.0 - smoothstep(0.24, 0.47, grain_px)) * loose;
	// Cool contact is concentrated in the core of a packed track. Broad
	// walls are quiet, leaving the shoulder granular and the middle satin.
	float lip = smoothstep(0.025, 0.55, t.g) * (1.0 - smoothstep(0.52, 0.93, t.r));
	float compressed = smoothstep(0.12, 0.89, t.r);
	float trough = smoothstep(0.61, 1.0, t.r) * (1.0 - lip);
	float wall = clamp((1.0 - macro_n.y) * 1.46, 0.0, 0.12);
	vec3 grime = mix(vec3(1.0), vec3(0.92, 0.91, 0.90), smoothstep(0.55, 0.9, vnoise(xz * 0.35)) * (0.37 + t.r * 0.55));
	vec3 pressed = mix(fresh, fresh * vec3(0.93, 0.950, 0.972), compressed);
	pressed = mix(pressed, mix(fresh, packed_col, 0.36), trough * 0.45);
	// Keep cool contact in a hoof impression even in direct sun.
	float contact = wall * mix(0.52, 0.70, compressed) * (1.0 - lip * 0.53);
	float settled = smoothstep(.06,.51,t.r) * (1.0-.62*t.b);
	pressed *= mix(vec3(1.0), vec3(.67,.76,.875), settled);
	pressed *= mix(vec3(.92,.954,.995),vec3(1.0),smoothstep(.18,.35,top_height));
	float grain_response = soft_grain * loose * 0.10;
	vec3 snow_col = (pressed * grime + vec3(grain_response)) * (1.0 - contact);
	snow_col += vec3(0.062, 0.061, 0.052) * lip;
	// A raised, shaded shoulder where the broom meets loose powder.
	float edge = 4.0*t.b*(1.0-t.b);
	snow_col *= mix(vec3(1.0),vec3(.79,.866,.96),edge);
	snow_col += vec3(.034,.036,.037) * smoothstep(.04,.26,t.b) * (1.0-smoothstep(.27,.47,t.b));
	// a cleared walkway: flagstones, with snow lying in the joints and drifting in at the edges
	vec3 flag = texture(stone, xz * 0.45).rgb * vec3(.82,.88,.965);
	// Only the populated town route: retain the flagstones and stamped
	// snow masks. Fine earth works into the grit between those stones.
	if (use_market_grit && t.b>.02 && fine_visible>.015) {
		float here = smoothstep(-19.0,-11.0,xz.y)*(1.0-smoothstep(60.0,67.0,xz.y));
		if (here>.01) {
			float spread = smoothstep(.25,.71,vnoise(xz*.46+vec2(4.8,9.2)));
			vec3 dirt = texture(market_grit,xz*1.08+vec2(.22,-.18)*spread).rgb;
			float grain = dot(dirt,vec3(.2126,.7152,.0722));
			flag = mix(flag, flag * (.78+grain*1.7) + vec3(.057,.034,.014),
				here*fine_visible*(.18+.36*spread));
		}
	}
	float dust = clamp((1.0 - t.b) * 1.6 + leftover(xz) * 1.2 + (vnoise(xz * 2.3) - 0.62) * 0.9 + (vnoise(xz * 9.0) - 0.5) * 0.35, 0.0, 1.0);
	dust = max(dust, 1.0 - smoothstep(0.20, 0.26, dot(flag, vec3(0.333))));   // snow packed into the dark joints
	// the wind streaming powder over the surface: soft streaks racing downwind, more in a gust
	float ws = length(wind.xz);
	vec2 dir = ws > 0.01 ? wind.xz / ws : vec2(1.0, 0.0);
	vec2 rel = vec2(dot(xz, dir), dot(xz, vec2(-dir.y, dir.x)));
	float streak = vnoise(vec2((rel.x - TIME * 2.6) * 0.3, rel.y * 1.8)) * vnoise(vec2((rel.x - TIME * 4.2) * 0.8, rel.y * 4.5));
	float blow = smoothstep(0.22, 0.55, streak) * clamp((ws - 1.0) / 6.0, 0.0, 1.0);
	snow_col += vec3(0.13, 0.13, 0.12) * blow;
	// bits in the snow: grit, pebbles and twigs, a few dirty patches (nothing in town is spotless)
	float peb = smoothstep(0.92, 0.99, vnoise(xz * 4.1 + 11.0)) * (1.0 - t.r) * (.18+.82*edge);
	snow_col = mix(snow_col, vec3(0.36, 0.35, 0.37), peb * fine_visible * 0.7);
	float twig = (1.0 - smoothstep(0.0, 0.03, abs(vnoise(vec2(xz.x * 7.0, xz.y * 0.9)) - 0.5))) * step(0.86, vnoise(xz * 0.6 + 5.0));
	snow_col = mix(snow_col, vec3(0.32, 0.24, 0.17), twig * fine_visible * 0.75);
	snow_col *= 1.0 - smoothstep(0.65, 0.9, vnoise(xz * 0.17 + 9.0)) * 0.1;
	dust = max(dust, blow * 0.75 * t.b);                            // and blowing over the swept paths
	ALBEDO = mix(flag, snow_col, dust);
	ROUGHNESS = mix(0.73, mix(0.70, 0.94, loose) - glint * 0.15, dust);
	SPECULAR = mix(0.32, mix(0.34, 0.23, loose) + glint * 0.055, dust);
	RIM = loose * dust * 0.14;
	RIM_TINT = 0.26;
}
"""


var _regional := false

func _init(region := TOWN_BOUNDS, regional := false) -> void:
	bounds = region
	_regional = regional
	var w := int(bounds.size.x * PX_PER_M)
	var h := int(bounds.size.y * PX_PER_M)
	image = Image.create(w, h, false, Image.FORMAT_RGB8)
	material = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	material.shader = sh
	# The town changes locally on every renderer. Keep small regional
	# atlases, headless tests and the unsupported-array fallback simple.
	if not regional and h > PAGE.y * 4 and DisplayServer.get_name() != "headless":
		_create_trail_pages(w, h)
	if _trail_pages == null:
		texture = ImageTexture.create_from_image(image)
		material.set_shader_parameter("trail", texture)
	material.set_shader_parameter("bounds", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
	material.set_shader_parameter("depth", DEPTH)
	material.set_shader_parameter("smooth_compat_tracks", RenderingServer.get_current_rendering_method() == "gl_compatibility")
	material.set_shader_parameter("stone", Mats.stone_texture())
	if not regional:
		material.set_shader_parameter("market_grit",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
		material.set_shader_parameter("use_market_grit",true)
	var grain := Mats.painted("snow_n")
	if grain:
		material.set_shader_parameter("powder_normal", grain)
		material.set_shader_parameter("has_powder_normal", true)


func _create_trail_pages(w: int, h: int) -> void:
	var grid := Vector2i(ceili(float(w) / PAGE.x), ceili(float(h) / PAGE.y))
	if grid.x * grid.y > 256:
		return
	var layers: Array[Image] = []
	var blank := Image.create(PADDED.x, PADDED.y, false, Image.FORMAT_RGB8)
	for i in grid.x * grid.y:
		layers.append(blank)
	var pages := Texture2DArray.new()
	if pages.create_from_images(layers) != OK:
		return
	_page_grid = grid
	_trail_pages = pages
	material.set_shader_parameter("trail_pages", pages)
	material.set_shader_parameter("page_layout", Vector4(w, h, PAGE.x, PAGE.y))
	material.set_shader_parameter("use_trail_pages", true)


func _dirty_rect(lo: Vector2i, hi: Vector2i) -> void:
	dirty = true
	if _trail_pages == null:
		return
	var first := (lo - Vector2i.ONE).max(Vector2i.ZERO) / PAGE
	var last := ((hi + Vector2i.ONE) / PAGE).min(_page_grid - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			_dirty_pages[Vector2i(x, y)] = true


func _page_image(page: Vector2i) -> Image:
	# The render thread may still be reading earlier uploads.
	var layer := Image.create(PADDED.x, PADDED.y, false, Image.FORMAT_RGB8)
	var start := page * PAGE - Vector2i.ONE
	var source := Rect2i(start, PADDED).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	layer.blit_rect(image, source, source.position - start)
	return layer


func _upload_trail() -> void:
	if _trail_pages == null:
		texture.update(image)
		return
	for page: Vector2i in _dirty_pages:
		_trail_pages.update_layer(_page_image(page), page.y * _page_grid.x + page.x)
	_dirty_pages.clear()


func _ready() -> void:
	if not _regional:
		add_to_group("snowground")


## A snowy top from corner [a] to [b] (at height a.y): a fine mesh the shader can press down.
func surface(a: Vector3, b: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	GameGraphics.mark_snow_shadow(mi)
	var pm := PlaneMesh.new()
	pm.size = Vector2(b.x - a.x, b.z - a.z)
	pm.subdivide_width = int(pm.size.x * 2.0)
	pm.subdivide_depth = int(pm.size.y * 2.0)
	pm.material = material
	mi.mesh = pm
	mi.position = Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	mi.extra_cull_margin = DEPTH + 0.2
	return mi


func _px(p: Vector3) -> Vector2:
	return Vector2((p.x - bounds.position.x) * PX_PER_M, (p.z - bounds.position.y) * PX_PER_M)


## Press the snow down in a circle [radius] m round [at] ([strength] 0..1 per press), heaping the snow it
## pushes out round the edge. Paths build up as the presses overlap.
func stamp(at: Vector3, radius: float, strength := 0.6, heap := 0.35) -> void:
	if not _regional and not bounds.grow(radius*1.7).has_point(Vector2(at.x,at.z)):
		if is_inside_tree():
			for patch in get_tree().get_nodes_in_group("regional_powder_patches"):
				patch.stamp_if_snow(at,radius,strength,heap)
		return
	var c := _px(at)
	var r := radius * PX_PER_M
	var r2 := r * 1.7
	var x0 := maxi(0, int(c.x - r2)); var x1 := mini(image.get_width() - 1, int(c.x + r2))
	var y0 := maxi(0, int(c.y - r2)); var y1 := mini(image.get_height() - 1, int(c.y + r2))
	if x0 > x1 or y0 > y1 or r <= 0.0:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d_sq := Vector2(x, y).distance_squared_to(c)
			if d_sq > r2 * r2:
				continue
			var d := sqrt(d_sq)
			var px := image.get_pixel(x, y)
			if d <= r:
				var k := 1.0 - smoothstep(r * 0.6, r, d)
				px.r = maxf(px.r, minf(1.0, px.r + strength * k))
				px.g = maxf(0.0, px.g - strength * k)             # what was heaped here is trodden flat too
			else:
				var k := 1.0 - absf((d - r) / (r2 - r) * 2.0 - 1.0)  # a ridge just outside
				px.g = minf(1.0, px.g + heap * k * (1.0 - px.r))
			image.set_pixel(x, y, px)
	_dirty_rect(Vector2i(x0, y0), Vector2i(x1, y1))
	for ty in range(y0 / TILE, y1 / TILE + 1):
		for tx in range(x0 / TILE, x1 / TILE + 1):
			var key := Vector2i(tx, ty)
			if not tiles.has(key):
				tiles[key] = snowed
				_tile_keys.append(key)


## Fresh snow settling on a tile: packed snow fills back up, heaps soften. Returns true once it's all fresh.
func _top_up(key: Vector2i, amount: float) -> bool:
	var x0 := key.x * TILE; var y0 := key.y * TILE
	var x1 := mini(image.get_width(), x0 + TILE); var y1 := mini(image.get_height(), y0 + TILE)
	var left := false
	var changed := false
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px := image.get_pixel(x, y)
			if px.r <= 0.0 and px.g <= 0.0:
				continue
			changed = true
			px.r = maxf(0.0, px.r - amount)
			px.g = maxf(0.0, px.g - amount * 0.7)
			image.set_pixel(x, y, px)
			left = left or px.r > 0.0 or px.g > 0.0
	if changed:
		_dirty_rect(Vector2i(x0, y0), Vector2i(x1 - 1, y1 - 1))
	return not left


## A walkway the villagers keep clear, through [points] (a line), [width] metres across, ragged at the edges.
func walkway(points: Array, width := 2.4) -> void:
	var noise := FastNoiseLite.new(); noise.frequency = 0.3
	for k in points.size() - 1:
		var a: Vector3 = points[k]; var b: Vector3 = points[k + 1]
		var steps := int(a.distance_to(b) / 0.5) + 1
		for j in steps + 1:
			var p := a.lerp(b, float(j) / steps)
			var r := width * 0.5 * (1.0 + 0.18 * noise.get_noise_2d(p.x * 3.0, p.z * 3.0))
			_clear(p, r)


func _clear(at: Vector3, radius: float) -> void:
	var c := _px(at)
	var r := radius * PX_PER_M
	var lo := Vector2i(c - Vector2.ONE * r).max(Vector2i.ZERO)
	var hi := Vector2i(c + Vector2.ONE * r).min(image.get_size() - Vector2i.ONE)
	var changed := false
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var d := Vector2(x, y).distance_to(c)
			if d > r:
				continue
			var px := image.get_pixel(x, y)
			var cleared := 1.0 - smoothstep(r * 0.55, r, d)
			if cleared > px.b:
				px.b = cleared
				image.set_pixel(x, y, px)
				changed = true
	if changed:
		_dirty_rect(lo, hi)


## A broom along a walkway: the snow's brushed off the flagstones (a little more swept each pass).
func sweep(at: Vector3, radius: float) -> void:
	_clear(at, radius)


func cleared_at(at: Vector3) -> float:
	var c := _px(at)
	if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
		return 0.0
	return image.get_pixel(int(c.x), int(c.y)).b


## How packed the snow is at [at], 0 fresh .. 1 trodden flat.
func packed_at(at: Vector3) -> float:
	var c := _px(at)
	if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
		return 0.0
	return image.get_pixel(int(c.x), int(c.y)).r


## One CPU atlas texel for short contact FX: compression and amount brushed off.
## Sampling does not dirty the atlas, read back from GPU, or change ground height.
func contact_state_at(at: Vector3) -> Vector2:
	var c := _px(at)
	if at.y < -0.25 or at.y > 0.55 or c.x < 0.0 or c.y < 0.0 or c.x >= image.get_width() or c.y >= image.get_height():
		return Vector2.ZERO
	var px := image.get_pixel(int(c.x), int(c.y))
	return Vector2(px.r, px.b)


func _process(dt: float) -> void:
	clock += dt
	snowed += fill * dt
	if fill > 0.0 and not _tile_keys.is_empty():
		for k in mini(8, _tile_keys.size()):                         # a few tiles a frame, round and round
			_tile_i = _tile_i % _tile_keys.size()
			var key: Vector2i = _tile_keys[_tile_i]
			var amount: float = snowed - tiles[key]
			if amount < 0.01:                                         # (the map's 8-bit: wait for a whole step)
				_tile_i += 1
				continue
			tiles[key] = snowed
			if _top_up(key, amount):
				tiles.erase(key)
				_tile_keys.remove_at(_tile_i)
				if _tile_keys.is_empty():
					break
			else:
				_tile_i += 1
	since_upload += dt
	if dirty and since_upload > 0.1:                                # up to ten times a second
		_upload_trail()
		dirty = false
		since_upload = 0.0
