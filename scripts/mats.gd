extends RefCounted
class_name Mats
## The materials, painted in code (no image files): wood planks, roof tiles, plaster, flagstones, red lacquer,
## glowing rice paper, clear ice and amber honey. Most go through a "snowy" shader that lays snow on whatever
## faces up (roofs, ledges, rocks), drawn from above with the wind's ripples in it.

static var _cache := {}
static var _cache_mutex := Mutex.new()


## A title theatre and single detached mountain may share these immutable
## resources. Lock dictionary access, never hold the lock while generating
## images or asking RenderingServer (a main-thread render can service a
## worker). A duplicate concurrent miss cannot replace the published object.
static func _cached(key: String, make: Callable):
	_cache_mutex.lock()
	if _cache.has(key):
		var existing = _cache[key]
		_cache_mutex.unlock()
		return existing
	_cache_mutex.unlock()
	var created = make.call()
	_cache_mutex.lock()
	if not _cache.has(key):_cache[key]=created
	var result = _cache[key]
	_cache_mutex.unlock()
	return result

static func _read_cache(key: String):
	_cache_mutex.lock()
	var result = _cache.get(key)
	_cache_mutex.unlock()
	return result

static func _cache_values() -> Array:
	_cache_mutex.lock()
	var result := _cache.values()
	_cache_mutex.unlock()
	return result


# ------------------------------------------------------------------ textures

static func _noise(freq: float, seed_: int, octaves := 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.frequency = freq; n.seed = seed_; n.fractal_octaves = octaves
	return n


static func _tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Planks with grain, the odd knot, and dark seams.
const PAINTED := "res://assets/textures/painted/"
const WEATHERED_ROCK := preload("res://scripts/visual/weathered_rock.gdshaderinc")
const SPOM_PAINT := preload("res://scripts/visual/spom_painted_materials.gd")

## A hand-painted texture (tools/paint_textures.py), if it's there.
static func painted(name: String) -> Texture2D:
	var p := PAINTED + name + ".png"
	# Only lookup/import each exact authored texture path once this session.
	# A missing painted asset retains the original procedural fallback.
	return _cached("painted_"+name,func():return load(p) if ResourceLoader.exists(p) else null)


static func wood_texture() -> Texture2D:
	var authored:=painted("planks")
	if authored:return authored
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


## Rows of curved roof tiles (barrel tiles), each catching the light down its middle.
static func tile_texture(base: Color) -> Texture2D:
	return _cached("t_tile_" + base.to_html(), func():
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var n := _noise(0.08, 5, 2)
		for y in 128:
			var row := y / 32
			var ty := float(y % 32) / 32.0
			for x in 128:
				var tx := float((x + (row % 2) * 16) % 32) / 32.0
				var barrel := sin(tx * PI)                              # rounded across each tile
				var c := base * (0.55 + 0.55 * barrel)
				c = c.lerp(base.darkened(0.6), smoothstep(0.82, 1.0, ty))   # the shadow under the next row
				c = c.darkened(maxf(0.0, n.get_noise_2d(x, y)) * 0.25)
				img.set_pixel(x, y, c)
		return _tex(img))


## Lime plaster: off-white, stained a little, grubbier near the ground.
static func plaster_texture() -> Texture2D:
	var authored:=painted("timber")
	if authored:return authored
	return _cached("t_plaster", func():
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var n := _noise(0.03, 11, 4)
		var speck := _noise(0.5, 2, 1)
		for y in 128:
			for x in 128:
				# warm timber boards (the poster's wooden houses): planks with dark seams, a grain running
				# up them, each board its own shade, a cross-beam along the top
				var board := x / 16
				var shade := fposmod(sin(board * 12.9898) * 43758.5453, 1.0)
				var grain := n.get_noise_2d(x * 4.0, y * 0.25) * 0.5 + 0.5
				var c := Color(0.62, 0.4, 0.24).lerp(Color(0.46, 0.28, 0.16), shade * 0.6 + grain * 0.4)
				if x % 16 == 0 or x % 16 == 15:
					c = c.darkened(0.45)                                             # (the seams)
				if y < 9:
					c = Color(0.36, 0.2, 0.12).lerp(Color(0.3, 0.16, 0.1), grain)        # (the beam)
				elif y == 9:
					c = c.darkened(0.5)
				c = c.darkened(maxf(0.0, speck.get_noise_2d(x, y) - 0.4) * 0.5)
				img.set_pixel(x, y, c)
		return _tex(img))


## Flagstones: irregular grey slabs with dark joints (each pixel checks only the slabs in the cells round it).
static func stone_texture() -> Texture2D:
	var authored:=painted("cobbles")
	if authored:return authored
	return _cached("t_stone", func():
		const N := 5
		const S := 160
		var cs := float(S) / N
		var rng := RandomNumberGenerator.new(); rng.seed = 21
		var pts := []
		var shades := []
		for gy in N:
			for gx in N:
				pts.append(Vector2((gx + rng.randf_range(0.2, 0.8)) * cs, (gy + rng.randf_range(0.2, 0.8)) * cs))
				shades.append(rng.randf_range(0.42, 0.6))
		var img := Image.create(S, S, false, Image.FORMAT_RGB8)
		var n := _noise(0.08, 4, 2)
		for y in S:
			for x in S:
				var cx := int(x / cs); var cy := int(y / cs)
				var best := 1e9; var second := 1e9; var who := 0
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var gx: int = cx + dx; var gy: int = cy + dy
						var off := Vector2(0, 0)
						if gx < 0: gx += N; off.x = -S
						elif gx >= N: gx -= N; off.x = S
						if gy < 0: gy += N; off.y = -S
						elif gy >= N: gy -= N; off.y = S
						var i: int = gy * N + gx
						var d := Vector2(x, y).distance_to(pts[i] + off)
						if d < best:
							second = best; best = d; who = i
						elif d < second:
							second = d
				var sh: float = shades[who]
				var c := Color(sh, sh * 0.98, sh * 1.02).darkened(n.get_noise_2d(x, y) * 0.15)
				if second - best < 2.2:
					c = Color(0.2, 0.19, 0.2)
				img.set_pixel(x, y, c)
		return _tex(img))


# ------------------------------------------------------------------ the snowy shader

const SNOWY := """
shader_type spatial;
render_mode diffuse_burley;
ROCK_WEATHERING_INCLUDE
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float scale = 0.5;              // texture repeats per metre
uniform float snow = 0.6;               // how much snow settles on what faces up (0 none)
uniform float roughness = 0.85;
uniform float metal = 0.0;
uniform bool along_slope = false;       // roof tiles: run the texture down the slope, not flat
uniform float bump = 0.6;               // how much relief the texture gives (planks, joints, tiles)
uniform float displace = 0.0;           // real displacement (metres): rock pushed in and out along its normal
uniform sampler2D hmap : filter_linear_mipmap, repeat_enable;     // a painted height map (else: brightness)
uniform bool has_hmap = false;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal_map = false;
uniform bool organic = false;
uniform bool masonry_surface = false;
uniform bool dressed_courses = false;
uniform bool worn_footing = false;
uniform int market_finish = 0;
uniform sampler2D market_grain : source_color, filter_linear_mipmap, repeat_enable;
uniform bool river_slate = false;
uniform bool wood_surface = false;
uniform bool roof_surface = false;
uniform bool snow_feather = false;                // rock and the like: the second lookup can turn as well
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool has_snow_tex = false;
// Handheld path keeps the same painted color and real normal textures
// without offsetting lookups or estimating height four times per pixel.
uniform bool handheld_materials = false;
uniform float parallax = 0.035;         // depth: the texture's dark parts sink as you look across it (metres)
varying highp vec3 wpos;
varying vec3 wnorm;
varying vec3 roof_x_axis;
varying vec3 roof_z_axis;
float vh(highp vec2 p) {
	highp vec3 f = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	f += dot(f, f.yzx + 19.19);
	return fract((f.x + f.y) * f.z);
}
float vn2(highp vec2 p) {
	highp vec2 i = floor(p); highp vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(vh(i), vh(i + vec2(1, 0)), f.x), mix(vh(i + vec2(0, 1)), vh(i + vec2(1, 1)), f.x), f.y);
}
float rockiness(vec3 p) {               // lumpy, blocky rock: a few octaves on the three planes
	float a = vn2(p.xz * 0.45) * 0.5 + vn2(p.xz * 1.3) * 0.3 + vn2(p.xz * 3.1) * 0.2;
	float b = vn2(p.zy * 0.45 + 7.0) * 0.5 + vn2(p.zy * 1.3) * 0.3 + vn2(p.zy * 3.1) * 0.2;
	float c = vn2(p.xy * 0.45 + 3.0) * 0.5 + vn2(p.xy * 1.3) * 0.3 + vn2(p.xy * 3.1) * 0.2;
	return (a + b + c) / 3.0;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	roof_x_axis=normalize(MODEL_MATRIX[0].xyz);
	roof_z_axis=normalize(MODEL_MATRIX[2].xyz);
	if (displace > 0.0) {
		float d = (rockiness(wpos) - 0.45) * displace * 2.0;
		VERTEX += NORMAL * d;
		wpos += wnorm * d;
	}
}
// No visible tiling: each lookup is blended with a second one, turned and at another scale, the mix
// wandering over the surface in slow noise; and the whole thing drifts in tone over metres.
float vn_s(highp vec2 p) { return vn2(p); }
highp vec2 masonry_uv(highp vec2 uv) {
	vec2 age = vec2(vn_s(uv*.37),vn_s(uv*.43+vec2(9.5,3.1)))-.5;
	if (worn_footing) {
		// Slowly change which part of the photograph each neighboring block
		// uses. One sample, synchronized for color and relief.
		vec2 drift=vec2(vn_s(uv*.19+vec2(7.,3.)),vn_s(uv*.27+vec2(19.,5.)))-.5;
		return uv+age*.38+drift*.94;
	}
	return uv+age*.24;
}
vec4 untiled(sampler2D t, highp vec2 uv) {
	if (masonry_surface) {
		// Keep mortar joints coherent. Blending two differently phased
		// cobbles doubles the outline and makes the stone look printed.
		return texture(t,masonry_uv(uv));
	}
	float k = smoothstep(0.3, 0.7, vn_s(uv * 0.23));
	highp vec2 uv2 = organic ? mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.71 + vec2(0.37, 0.71)
		: uv + vec2(0.5, 0.37);                                           // (planks and tiles: shifted, never turned)
	return mix(texture(t, uv), texture(t, uv2), k);
}
vec3 tri(highp vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 a = untiled(tex, p.zy * scale).rgb;
	vec3 b = untiled(tex, p.xz * scale).rgb;
	vec3 c = untiled(tex, p.xy * scale).rgb;
	return (a * w.x + b * w.y + c * w.z) * (0.88 + 0.24 * vn_s(p.xz * 0.09 + p.y * 0.05));
}
float vnoise(highp vec2 p) { return vn2(p); }
// Use a building's axes for tile courses. Projecting off each smoothed
// normal bends the whole tile image at a curved eave or a gable crest.
vec3 roof_down(vec3 n) {
	vec3 east = normalize(vec3(roof_x_axis.x+.00001,0,roof_x_axis.z));
	vec3 south = normalize(vec3(roof_z_axis.x,0,roof_z_axis.z+.00001));
	float e=dot(n,east), s=dot(n,south);
	return abs(e)>abs(s)+.16 ? east*sign(e) : south*(s<0.0 ? -1.0 : 1.0);
}
vec3 col_at(highp vec3 p, vec3 n) {
	if (along_slope) {
		vec3 down = roof_surface ? roof_down(n) : normalize(vec3(n.x,0.,n.z)+vec3(.0001));
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), down));
		return texture(tex, vec2(dot(p, across), dot(p, down) + p.y) * scale).rgb;
	}
	return tri(p, n);
}
float h_at(highp vec3 p, vec3 n) {
	if (!has_hmap) { return dot(col_at(p, n), vec3(0.333)); }
	if (along_slope) {
		vec3 down = roof_surface ? roof_down(n) : normalize(vec3(n.x,0.,n.z)+vec3(.0001));
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), down));
		return texture(hmap, vec2(dot(p, across), dot(p, down) + p.y) * scale).r;
	}
	vec3 w = pow(abs(n), vec3(4.0)); w /= (w.x + w.y + w.z);
	return untiled(hmap, p.zy * scale).r * w.x + untiled(hmap, p.xz * scale).r * w.y + untiled(hmap, p.xy * scale).r * w.z;
}
// Decode linear OpenGL +Y normals as gradients in increasing texture U/V.
vec2 normal_slope(sampler2D map, highp vec2 uv) {
	vec2 rg = texture(map, uv).rg * 2.0 - 1.0;
	return rg * vec2(1.0, -1.0) / sqrt(max(1.0 - dot(rg, rg), 0.09));
}
vec2 untilted_slope(highp vec2 uv) {
	if (masonry_surface) {
		return normal_slope(detail_normal,masonry_uv(uv));
	}
	float k = smoothstep(0.3, 0.7, vn_s(uv * 0.23));
	vec2 first = normal_slope(detail_normal, uv);
	if (organic) {
		mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec2 other = normal_slope(detail_normal, turn * uv * 0.71 + vec2(0.37, 0.71));
		return mix(first, transpose(turn) * other * 0.71, k);
	}
	return mix(first, normal_slope(detail_normal, uv + vec2(0.5, 0.37)), k);
}
vec3 projected_slope(highp vec3 p, vec3 n) {
	if (along_slope) {
		vec3 down = roof_surface ? roof_down(n) : normalize(vec3(n.x,0.,n.z)+vec3(.0001));
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), down));
		vec2 g = normal_slope(detail_normal, vec2(dot(p, across), dot(p, down) + p.y) * scale);
		return across * g.x + (down + vec3(0.0, 1.0, 0.0)) * g.y;
	}
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 a = handheld_materials && !masonry_surface ? normal_slope(detail_normal, p.zy * scale) : untilted_slope(p.zy * scale);
	vec2 b = handheld_materials && !masonry_surface ? normal_slope(detail_normal, p.xz * scale) : untilted_slope(p.xz * scale);
	vec2 c = handheld_materials && !masonry_surface ? normal_slope(detail_normal, p.xy * scale) : untilted_slope(p.xy * scale);
	return vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z;
}
void fragment() {
	vec3 nrm = normalize(wnorm);
	if (displace > 0.0) {                    // the real (displaced) surface's own normal: faceted, chunky rock
		highp vec3 cross_plane = cross(dFdy(wpos),dFdx(wpos));
		vec3 gn = dot(cross_plane,cross_plane)>1e-12 ? normalize(cross_plane) : nrm;
		if (dot(gn, nrm) < 0.0) { gn = -gn; }
		nrm = normalize(mix(nrm, gn, 0.85));
	}
	highp vec3 sp = organic ? wr_warp(wpos*.82)/.82 : wpos;
	if (!organic && !roof_surface && !handheld_materials && parallax > 0.0) {                    // parallax: sample where the line of sight meets the sunken surface
		vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
		float h0 = h_at(wpos, nrm);
		sp = wpos - v * (1.0 - h0) * parallax / max(dot(v, nrm), 0.3);
	}
	vec3 col = col_at(sp, nrm);
	vec3 slope = vec3(0.0);
	if (has_normal_map) {
		slope = projected_slope(sp,nrm) * (roof_surface ? .72 : (masonry_surface ? 1.08 : (wood_surface ? 1.4 : 1.8)));
		slope -= nrm * dot(nrm, slope);
	} else if (!handheld_materials) {
		// Preserve the existing height-based relief for procedural/fallback textures.
		vec3 t1 = normalize(cross(nrm, abs(nrm.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 t2 = cross(nrm, t1);
		float e = 0.012 / max(scale, 0.05);
		float d1 = h_at(sp + t1 * e, nrm) - h_at(sp - t1 * e, nrm);
		float d2 = h_at(sp + t2 * e, nrm) - h_at(sp - t2 * e, nrm);
		slope = -(t1 * d1 + t2 * d2) * 4.0;
	}
	highp float meters_per_pixel = max(length(dFdx(wpos)),length(dFdy(wpos)));
	float detail = 1.0 - smoothstep(0.32, 1.9, meters_per_pixel);
	vec3 bumped = normalize(nrm + slope * bump * detail);
	col *= tint;
	if (market_finish > 0 && meters_per_pixel < .27) {
		float across = abs(nrm.z)>abs(nrm.x) ? wpos.x : wpos.z;
		vec2 base_uv = nrm.y>.68 ? wpos.xz : vec2(across,wpos.y);
		vec2 grain_uv = base_uv * (market_finish==2 ? vec2(1.8,.45) : vec2(.93));
		vec3 weather = texture(market_grain,grain_uv+vec2(.19,.37)*vn_s(base_uv*.42)).rgb;
		float luma = dot(weather,vec3(.2126,.7152,.0722));
		float weight = 1.0-smoothstep(.08,.27,meters_per_pixel);
		if (market_finish==1) {
			// Infill retains the wood framing and unpainted joinery of
			// each house, but the walls themselves catch light like lime.
			float mineral = dot(col,vec3(.30,.56,.14));
			col = mix(col, tint * (.53+.55*mineral), .42*weight);
		}
		col *= mix(1.0,clamp(.78+luma*.75,.81,1.19),weight);
	}
	float water_wear = 0.0;
	if (dressed_courses) {
		// Load-bearing pieces are laid in horizontal courses, not wrapped in
		// the same polygonal paving as the road. Use one world scale on all walls.
		float along = abs(nrm.x)>abs(nrm.z) ? wpos.z : wpos.x;
		float face = 1.0-smoothstep(.58,.88,nrm.y);
		float readable = 1.0-smoothstep(.075,.28,meters_per_pixel);
		float wander = vn_s(vec2(along*.42,wpos.y*.83));
		float y = (wpos.y+.134)*3.48 + (vn_s(vec2(along*3.3,wpos.y*2.1))-.5)*.16;
		y += (wander-.5)*.35 + .16*sin(wpos.y*5.8+.3);
		float row = floor(y);
		float x = along*1.57+mod(row,2.0)*.54 + (vn_s(vec2(along*1.53,row*.97))-.5)*.87;
		if (worn_footing) {
			x = along*mix(1.21,1.74,vh(vec2(row,8.2)))+vh(vec2(row,22.1))
				+ (vn_s(vec2(along*.69,row*.81))-.5)*.91;
		}
		vec2 block = vec2(floor(x),row);
		float grain = vh(block+vec2(15.0,3.0));
		// Swap some long slabs for a pair of short blocks, leaving a few
		// broad uninterrupted faces. Cuts stop at face edges, not in a grid.
		vec2 cell = fract(vec2(x,y));
		float split = .3+.43*vh(block+vec2(8.3,21.0));
		float vertical = min(cell.x,1.0-cell.x);
		if (grain>.70) { vertical=min(vertical,abs(cell.x-split)*1.40); }
		float mortar = min(min(cell.y,1.0-cell.y)*1.24,vertical*.90);
		float seam = 1.0-smoothstep(.010,.061+meters_per_pixel*.22,mortar);
		float bevel = smoothstep(.029,.088,mortar)*(1.0-smoothstep(.088,.19,mortar));
		float ochre = vn_s(vec2(along*.57,wpos.y*.71));
		vec3 hue = mix(vec3(.86,.96,1.11),vec3(1.12,1.04,.87),ochre);
		float hair = abs(cell.y-.22-.49*cell.x-.11*vn_s(vec2(along*17.0,wpos.y*9.0)));
		float split_face = (1.0-smoothstep(.012,.041,hair))*smoothstep(.17,.32,mortar)
			*step(.78,grain)*(1.0-smoothstep(.05,.12,meters_per_pixel));
		col *= mix(vec3(1.0),hue*(.89+.24*grain),face*(.47+readable*.53));
		float mortar_weight = worn_footing ? mix(.23,.62,vn_s(vec2(along*.86,wpos.y*1.92))) : .76;
		col = mix(col,col*vec3(.65,.69,.73),seam*readable*face*mortar_weight);
		col *= 1.0+face*(bevel*.115*readable-split_face*.23);
	}
	if (river_slate) {
		// This is the same west-to-east grade used by the actual water mesh.
		float waterline = mix(-33.48,-32.89,clamp((wpos.x+140.0)/42.0,0.0,1.0));
		float deposits = vn_s(wpos.xz*vec2(.95,1.5));
		water_wear = 1.0-smoothstep(waterline-.09,waterline+.68,wpos.y+(deposits-.5)*.17);
		col = mix(col,col*vec3(.53,.71,.72),water_wear*.74);
	}
	if (masonry_surface) {
		// Mineral wash is broad and restrained. Keep texture color and
		// rock joints readable, without a heavy black outline on each slab.
		float age = vn_s(wpos.xz*.57+wpos.y*vec2(.24,-.20)+4.2);
		float seam_light = 1.0-smoothstep(.045,.23,dot(col,vec3(.31,.56,.13)));
		col += tint*seam_light*vec3(.073,.064,.061);
		col *= mix(.86,1.11,age);
	}
	if (roof_surface) {
		float moss = vn_s(wpos.xz*.39+wpos.y*.27);
		float glaze_y = dot(col,vec3(.31,.56,.13));
		float grooves=1.0-smoothstep(.035,.15,glaze_y);
		col = (col + tint*grooves*vec3(.028,.033,.037))*mix(.88,1.14,moss);
	}
	if (wood_surface) {
		// A little age runs across joined parts, but the underlying grain
		// keeps its original direction. Avoid coloring every edge black.
		float age = vn_s(wpos.xz*.34+wpos.y*vec2(.09,.18)+6.2);
		float wear = smoothstep(.25,.66,age) * smoothstep(-.17,.72,nrm.y+.28);
		vec3 washed = mix(col,vec3(dot(col,vec3(.27,.58,.15)))*vec3(1.09,1.01,.93),.19);
		col = mix(col*.91,washed*1.11,wear);
	}
	float up = nrm.y;
	float drift = vnoise(wpos.xz * 1.7) * 0.35 + vnoise(wpos.xz * 6.0) * 0.15;
	float cover = smoothstep(0.35, 0.65, up * snow + drift * snow - 0.15);
	if (snow_feather) {
		// Red vertex channel is distance to the actual path shoulder,
		// not a checker mask. Break the thaw line without extra draw calls.
		float edge = COLOR.r;
		float bank = vn_s(wpos.xz*.63+vec2(3.7,8.1));
		float crumbs = vn_s(wpos.xz*2.43+vec2(11.4,-3.7));
		float slush=smoothstep(.30,.86,edge+(bank-.5)*.36+(crumbs-.50)*.14);
		float seam=max(slush*.85,smoothstep(.76,.995,edge));
		col *= mix(1.0,.83,slush*(1.0-seam)*1.7);
		cover=max(cover,seam);
	}
	vec3 snow_col = has_snow_tex ? untiled(snow_tex, wpos.xz * 0.35).rgb * 0.93 : vec3(0.86, 0.89, 0.96);
	if (organic && !handheld_materials) {
		vec4 blocks = wr_relief(wpos*1.42,true);
		float medium = 1.0-smoothstep(.09,.50,meters_per_pixel);
		float close = 1.0-smoothstep(.027,.17,meters_per_pixel);
		col *= 1.0 + (blocks.y-1.0)*medium + blocks.w*close;
		if (medium>.02 && cover<.975) {
			float span = clamp(meters_per_pixel*.83,.065,.22)*1.42;
			vec3 cut = wr_gradient(wpos*1.42,nrm,blocks,span,medium*.60,close*.43);
			bumped = normalize(bumped-cut*(1.0-cover));
		}
	}
	cover *= 1.0-water_wear;
	ALBEDO = mix(col, snow_col, cover);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(bumped, nrm, cover * 0.8)), 0.0)).xyz);
	float relief = clamp(length(slope) * 0.625, 0.0, 1.0);
	float bare_roughness = clamp(roughness + (drift - 0.25) * 0.28 + relief * 0.14, 0.12, 0.98);
	float snow_roughness = clamp(0.91 + (drift - 0.25) * 0.18, 0.83, 0.97);
	ROUGHNESS = mix(mix(bare_roughness,.47,water_wear), snow_roughness, cover);
	METALLIC = metal * (1.0 - cover);
}
"""


static var _handheld_material_override := -1


static func handheld_materials_enabled() -> bool:
	return preload("res://scripts/visual/how_fine.gd").plain_materials()


static func set_handheld_materials(enabled: bool) -> void:
	if _handheld_material_override == int(enabled):
		return
	_handheld_material_override = int(enabled); preload("res://scripts/visual/how_fine.gd").handheld = int(enabled)
	var shared = _read_cache("sh_snowy")
	var relief = _read_cache("sh_snowy_spom")
	if shared == null:
		return
	for item in _cache_values():
		if item is ShaderMaterial and (item.shader == shared or (relief != null and item.shader == relief)):
			item.set_shader_parameter("handheld_materials", enabled)


static func snowy(tex: Texture2D, scale: float, snow_amount := 0.6, tint := Color.WHITE, along_slope := false, rough := 0.85, bump := 0.6, displace := 0.0) -> ShaderMaterial:
	var key := "m_%s_%s_%s_%s_%s_%s_%s_%s" % [tex.get_rid(), scale, snow_amount, tint.to_html(), along_slope, rough, bump, displace]
	return _cached(key, func():
		var m := ShaderMaterial.new()
		var sh: Shader = _cached("sh_snowy", func():
			var s := Shader.new(); s.code = SNOWY.replace("ROCK_WEATHERING_INCLUDE",WEATHERED_ROCK.code); return s)
		m.shader = sh
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("scale", scale)
		m.set_shader_parameter("snow", snow_amount)
		m.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b))
		m.set_shader_parameter("along_slope", along_slope)
		m.set_shader_parameter("roughness", rough)
		m.set_shader_parameter("bump", bump)
		m.set_shader_parameter("displace", displace)
		var file := tex.resource_path.get_file()
		var stonework := file == "cobbles.png"
		var woodwork := file == "planks.png" or file == "timber.png"
		m.set_shader_parameter("masonry_surface",stonework)
		m.set_shader_parameter("wood_surface",woodwork)
		m.set_shader_parameter("roof_surface",along_slope and file == "tiles.png")
		var recess := .011 if stonework else (.016 if woodwork else .035)
		m.set_shader_parameter("parallax",0.0 if displace>0.0 else recess)
		m.set_shader_parameter("handheld_materials", handheld_materials_enabled())
		var hp := String(tex.resource_path).replace(".png", "_h.png")
		m.set_shader_parameter("organic", String(tex.resource_path).ends_with("rock.png"))
		if tex.resource_path != "" and ResourceLoader.exists(hp):          # a painted one: its own height map
			m.set_shader_parameter("hmap", load(hp))
			m.set_shader_parameter("has_hmap", true)
		var np := String(tex.resource_path).get_basename() + "_n.png"
		if tex.resource_path == "res://assets/textures/cloud_dock_stone/headwall_albedo.webp":
			# The paired relief holds OpenGL normal XY in RG; B is roughness.
			# SNOWY.normal_slope reconstructs slope from RG, not normal Z.
			np = "res://assets/textures/cloud_dock_stone/headwall_relief.webp"
		elif tex.resource_path == "res://assets/textures/cloud_dock_stone/footing_albedo.webp":
			np = "res://assets/textures/cloud_dock_stone/footing_normal.webp"
		elif tex.resource_path.get_extension() != "png":
			np = ""
		if not np.is_empty() and ResourceLoader.exists(np):
			m.set_shader_parameter("detail_normal", load(np))
			m.set_shader_parameter("has_normal_map", true)
		if ResourceLoader.exists(PAINTED + "snow.png"):
			m.set_shader_parameter("snow_tex", load(PAINTED + "snow.png"))
			m.set_shader_parameter("has_snow_tex", true)
		# Only six exact authored height + normal map families use this shader.
		# Global quality applies to all copies, avoiding scene traversal/settings races.
		if SPOM_PAINT.capable_renderer() and not SPOM_PAINT.family(m).is_empty():
			var relief:Shader = _cached("sh_snowy_spom",func():return SPOM_PAINT.build_shader(sh,false,true))
			if relief != null:m = SPOM_PAINT.make_variant(m,2,false,relief,true)
		return m)


## Photo-sourced powder for older snow shells, wallsides, and decorative drifts.
## The playable terrain still runs its separate slope, trail and print masks.
static func world_powder_shell() -> StandardMaterial3D:
	return _cached("m_world_powder_photo",func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#eef1f7")
		m.albedo_texture = preload("res://assets/shared/world_detail/snow_02_color.webp")
		m.normal_enabled = true
		m.normal_texture = preload("res://assets/shared/world_detail/snow_02_normal.webp")
		m.normal_scale = .37
		m.roughness = .98
		m.roughness_texture = preload("res://assets/shared/world_detail/snow_02_roughness.webp")
		m.metallic_specular = .22
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * .63
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		return m)


## Fitted house foundations use the existing terrain kit's photographed
## stone atlas crop, not the worn plaza cobbles tiled up a vertical face.
static func town_footing() -> ShaderMaterial:
	return _cached("m_town_atlas_footing",func():
		var color := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
		var m := snowy(color,.91,.30,Color("#c1bbb1"),false,.93,.46).duplicate() as ShaderMaterial
		m.set_shader_parameter("masonry_surface",true)
		m.set_shader_parameter("dressed_courses",true)
		m.set_shader_parameter("worn_footing",true)
		m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/footing_normal.webp"))
		m.set_shader_parameter("has_normal_map",true)
		m.set_shader_parameter("parallax",.015)
		return m)

## Local variants for the walkable market, not global palette overrides.
static func market_architecture(kind: String) -> ShaderMaterial:
	return _cached("market_architecture_"+kind,func():
		var source: ShaderMaterial
		if kind=="lime":
			source=snowy(preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"),
				.71,.19,Color("#fff0d6"),false,.91,.43)
		elif kind=="weatherboard":
			source=snowy(plaster_texture(),.49,.32,Color("#dec9ad"),false,.89,.71)
		elif kind=="joinery":
			source=dark_wood()
		elif kind=="walkstone":
			source=stone()
		else:
			source=roof(kind)
		var m := source.duplicate() as ShaderMaterial
		var finish := 1 if kind=="lime" else 2 if kind in ["joinery","weatherboard"] else 3
		m.set_shader_parameter("market_finish",finish)
		m.set_shader_parameter("market_grain",
			preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp") if kind in ["lime","grey","green","red"] else
			preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
		if kind=="lime":
			m.set_shader_parameter("parallax",0.0)
			m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
			m.set_shader_parameter("has_normal_map",true)
		return m)


## Vertex tints are the original lacquer, stone and metal palette. A single
## photo-grain read gives the small mixed-material batch a worn surface.
static func town_painted_fixture() -> ShaderMaterial:
	return _cached("m_town_painted_fixture",func():
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 local_position;
varying vec3 local_normal;
void vertex(){
	local_position=VERTEX;
	local_normal=NORMAL;
}
void fragment(){
	vec3 n=abs(normalize(local_normal));
	vec2 face=n.y>.65 ? local_position.xz : (n.z>n.x ? local_position.xy : local_position.zy);
	float grain=dot(texture(patina,face*vec2(2.4,1.6)).rgb,vec3(.2126,.7152,.0722));
	float visible_grain=1.0-smoothstep(.043,.16,max(length(dFdx(local_position)),length(dFdy(local_position))));
	ALBEDO=COLOR.rgb*mix(1.0,.78+grain*.79,visible_grain);
	ROUGHNESS=clamp(.68+grain*.44,.74,.96);
}
"""
		var m := ShaderMaterial.new()
		m.shader=sh
		m.set_shader_parameter("patina",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		return m)


## Fitted rockwork in Jade Valley uses the project's cliff-kit atlas,
## with one readable mortar layout and the photo-derived grain/normal pair.
static func jade_slated_wall(small:bool = false) -> Material:
	return _cached("jade_dressed_small" if small else "jade_dressed_wall",func():
		var tex := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
		var m := snowy(tex,0.74 if small else 0.56,0.32 if small else 0.48,
			Color("#b8c6b9"),false,0.93,0.59).duplicate() as ShaderMaterial
		m.set_shader_parameter("masonry_surface",true)
		m.set_shader_parameter("dressed_courses",true)
		m.set_shader_parameter("worn_footing",true)
		m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/footing_normal.webp"))
		m.set_shader_parameter("has_normal_map",true)
		m.set_shader_parameter("parallax",.010)
		m.set_shader_parameter("snow_tex",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		m.set_shader_parameter("has_snow_tex",true)
		return m)


## Separate damp rock, dry scree and arch faces. Natural clasts and hand-cut
## arch blocks don't get a printed brick seam across their silhouettes.
static func jade_watergate_stone(kind: String) -> ShaderMaterial:
	return _cached("jade_watergate_"+kind,func():
		var tex := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
		var tint: Color = {"dry":Color("#dad4b8"),"wet":Color("#bfcac4"),
			"arch":Color("#c9c8b4"),"coping":Color("#d2d4c2")}[kind]
		var m := snowy(tex,.67 if kind=="arch" else .84,.30 if kind=="wet" else .60,
			tint,false,.71 if kind=="wet" else .91,.73).duplicate() as ShaderMaterial
		m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
		m.set_shader_parameter("has_normal_map",true)
		m.set_shader_parameter("river_slate",kind=="wet")
		m.set_shader_parameter("parallax",.0)
		m.set_shader_parameter("snow_tex",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		m.set_shader_parameter("has_snow_tex",true)
		return m)


static func jade_bridge_deck() -> ShaderMaterial:
	return _cached("jade_worn_bridge_treads",func():
		var m := snowy(stone_texture(),.78,.17,Color("#d5cbb0"),false,.92,.78).duplicate() as ShaderMaterial
		m.set_shader_parameter("market_finish",3)
		m.set_shader_parameter("market_grain",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
		return m)


## Rails, crystals and mine lighting stay independent of the worn mineral roadbed.
static func jade_mine_tread() -> StandardMaterial3D:
	return _cached("jade_mine_gravel",func():
		var m := StandardMaterial3D.new()
		m.albedo_color=Color("#d5c9ad")
		m.albedo_texture=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
		m.normal_enabled=true
		m.normal_texture=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
		m.normal_scale=.62
		m.roughness=.91
		m.roughness_texture=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
		m.metallic_specular=.22
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*.83
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		return m)


## Quarried step blocks for the East Terraces, without road-shaped
## cobbles printed across each tread. The reactive snow shader copies this
## same set of parameters rather than reverting to stock flagstones.
static func east_terrace_tread(cheek := false) -> ShaderMaterial:
	return _cached("east_terrace_cheek" if cheek else "east_terrace_tread",func():
		var tex := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
		var tint := Color("#c6c5b7") if cheek else Color("#e0d6c3")
		var m := snowy(tex,.87 if cheek else .72,.46 if cheek else .15,tint,false,.92,.63).duplicate() as ShaderMaterial
		m.set_shader_parameter("masonry_surface",true)
		m.set_shader_parameter("dressed_courses",cheek)
		m.set_shader_parameter("worn_footing",true)
		m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/footing_normal.webp"))
		m.set_shader_parameter("has_normal_map",true)
		m.set_shader_parameter("snow_tex",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		m.set_shader_parameter("parallax",.008)
		return m)


## Existing rendered tier faces: only the rock carrier gets its previous
## shader displacement. The overlaid crags preserve their sculpted shape.
static func east_terrace_face(carrier := false) -> ShaderMaterial:
	return _cached("east_terrace_rock_carrier" if carrier else "east_terrace_crags",func():
		var tex := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
		var m := snowy(tex,.43,.62,Color("#c6ccca"),false,.94,.76,.32 if carrier else .0).duplicate() as ShaderMaterial
		m.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
		m.set_shader_parameter("has_normal_map",true)
		m.set_shader_parameter("snow_tex",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		m.set_shader_parameter("parallax",.0)
		return m)


static func jade_river_slate() -> Material:
	return _cached("jade_river_slate",func():
		var tex := painted("rock")
		if tex == null: return stone()
		var m := snowy(tex,.46,.62,Color("#b8b5aa"),false,.89,.52).duplicate() as ShaderMaterial
		m.set_shader_parameter("river_slate",true)
		m.set_shader_parameter("organic",false)
		return m)

## Meshes opt in explicitly: COLOR.r = 0 for worn treads, 1 on the
## outside edge. Reuses the finish and still follows handheld quality.
static func snow_feathered(base: Material) -> Material:
	if not base is ShaderMaterial or not base.has_method("get_shader_parameter"):
		return base
	var original := base as ShaderMaterial
	var original_snowy = _read_cache("sh_snowy")
	var relief_snowy = _read_cache("sh_snowy_spom")
	# The exact cached no-discard relief shader retains original SNOWY
	# projection and snow-feather mask. Never accept an arbitrary variant.
	if original.shader == null or (original.shader != original_snowy and
			(relief_snowy == null or original.shader != relief_snowy or relief_snowy.get_meta("spom_silhouette",false))):
		return base
	return _cached("snow_feathered_"+str(original.get_instance_id()),func():
		var copy := original.duplicate() as ShaderMaterial
		copy.set_shader_parameter("snow_feather",true)
		copy.set_shader_parameter("handheld_materials",handheld_materials_enabled())
		return copy)


# ------------------------------------------------------------------ the set

static func wood() -> ShaderMaterial:
	return snowy(wood_texture(), 0.9, 0.5, Color.WHITE, false, 0.85, 0.8)


static func dark_wood() -> ShaderMaterial:
	return snowy(wood_texture(), 0.9, 0.4, Color(0.55, 0.45, 0.42), false, 0.85, 0.8)


static func plaster() -> ShaderMaterial:
	return snowy(plaster_texture(), 0.35, 0.3, Color.WHITE, false, 0.9, 0.45)


static func stone() -> ShaderMaterial:
	return snowy(stone_texture(), 0.45, 0.55, Color.WHITE, false, 0.9, 1.0)


## Roof tiles: dark grey for houses, glazed green or gold for the temple.
static func roof(kind := "grey") -> ShaderMaterial:
	var base: Color = {"grey": Color(0.34, 0.36, 0.42), "green": Color(0.2, 0.45, 0.35), "gold": Color(0.75, 0.55, 0.18), "red": Color(0.55, 0.14, 0.1)}[kind]
	if painted("tiles"):                                              # painted grey tiles, tinted per roof
		return snowy(painted("tiles"), 0.7, 0.85, Color(base.r / 0.55, base.g / 0.55, base.b / 0.55), true, 0.5, 1.1)
	return snowy(tile_texture(base), 1.4, 0.85, Color.WHITE, true, 0.5, 1.1)


## Red lacquer (pillars, beams, gates): glossy, a little worn.
static func lacquer() -> StandardMaterial3D:
	return _cached("m_lacquer", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.09, 0.07)
		m.roughness = 0.35
		m.clearcoat_enabled = true; m.clearcoat = 0.6
		m.albedo_texture = plaster_texture(); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.6
		return m)


static func gold() -> StandardMaterial3D:
	return _cached("m_gold", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.65, 0.22); m.metallic = 0.9; m.roughness = 0.3
		return m)


## The paper keeps its warm glow; broad pleats catch the light without a shiny skin.
static func _lantern_pleats() -> Texture2D:
	return _cached("t_lantern_pleats", func():
		const SIZE := 64
		var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y in SIZE:
			var v := TAU * float(y) / SIZE
			for x in SIZE:
				var u := TAU * float(x) / SIZE
				var pleat := pow(0.5 + 0.5 * cos(u * 12.0), 2.0)
				var grain := 0.5 + 0.5 * sin(u * 19.0 + v * 11.0)
				var value := 0.44 + pleat * 0.14 + grain * 0.012
				image.set_pixel(x, y, Color(value, value, value))
		image.bump_map_to_normal_map(2.7)
		return _tex(image))


## Rice paper with a lamp behind it: warm, glowing, and you can half see through it.
static func paper(glow := 1.4) -> StandardMaterial3D:
	return _cached("m_paper_%s" % glow, func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.86, 0.6, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true; m.emission = Color(1.0, 0.62, 0.28); m.emission_energy_multiplier = glow
		m.backlight_enabled = true; m.backlight = Color(1.0, 0.6, 0.3)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		m.normal_texture = _lantern_pleats()
		m.normal_enabled = true
		m.normal_scale = 0.18
		return m)


## Red lantern paper: the light shines through it.
static func lantern_paper() -> StandardMaterial3D:
	return _cached("m_lantern", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.16, 0.08, 0.78)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true; m.emission = Color(1.0, 0.27, 0.09); m.emission_energy_multiplier = 1.43
		m.rim_enabled = true; m.rim = 0.5; m.rim_tint = 0.8
		m.backlight_enabled = true; m.backlight = Color(1.0, 0.4, 0.2)
		m.normal_texture = _lantern_pleats()
		m.normal_enabled = true
		m.normal_scale = 0.25
		m.roughness = 0.88
		return m)


## Campfire bark and bridge rope use separate procedural finishes: long split
## grain on the bark, a diagonal twist on the rope, no shiny plastic highlights.
static func fiber_finish(is_rope: bool) -> StandardMaterial3D:
	return _cached("m_fiber_rope" if is_rope else "m_fiber_bark", func():
		const SIZE := 128
		var height := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var color := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
		var dark := Color(0.31, 0.23, 0.14) if is_rope else Color(0.21, 0.12, 0.071)
		var light := Color(0.58, 0.45, 0.28) if is_rope else Color(0.45, 0.28, 0.15)
		for y in SIZE:
			var v := TAU * float(y) / SIZE
			for x in SIZE:
				var u := TAU * float(x) / SIZE
				var broad: float
				var fine: float
				if is_rope:
					var twist := 5.0 * u + 6.0 * v
					broad = pow(0.5 + 0.5 * sin(twist), 1.45)
					fine = 0.5 + 0.5 * sin(twist * 4.0 + sin(v * 3.0) * 0.25)
				else:
					var grain := u + 0.022 * sin(v * 3.0) + 0.012 * sin(v * 7.0 + u * 3.0)
					broad = pow(0.5 + 0.5 * sin(grain * 9.0 + 0.35 * sin(u * 5.0)), 0.6)
					fine = 0.5 + 0.5 * sin(grain * 23.0 + sin(v * 3.0))
				var relief := broad * 0.83 + fine * 0.17
				height.set_pixel(x, y, Color(relief, relief, relief))
				color.set_pixel(x, y, dark.lerp(light, 0.18 + 0.68 * relief))
		height.bump_map_to_normal_map(4.0 if is_rope else 5.0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex(color)
		m.normal_texture = _tex(height)
		m.normal_enabled = true
		m.normal_scale = 0.52 if is_rope else 0.66
		m.roughness = 0.96 if is_rope else 0.88
		m.metallic_specular = 0.26
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		return m)


## Cool green jadeite with cloudy veins and soft highlights, kept opaque for
## overlapping clusters. The small internal glow is still a navigation cue.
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


## Honey reads as amber liquid, not gold metal: a warm body, reddish transmitted
## light, and a broad wet highlight. The pickup supplies its own visibility light.
static func honey() -> StandardMaterial3D:
	return _cached("m_honey", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.63, 0.35, 0.085, 0.87)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.23; m.metallic_specular = 0.38
		m.clearcoat_enabled = true; m.clearcoat = 0.37; m.clearcoat_roughness = 0.16
		m.backlight_enabled = true; m.backlight = Color(0.33, 0.15, 0.025)
		m.rim_enabled = true; m.rim = 0.5; m.rim_tint = 0.42
		m.emission_enabled = true; m.emission = Color(1.0, 0.46, 0.075); m.emission_energy_multiplier = 0.065
		m.refraction_scale = 0.009
		preload("res://scripts/surface_optics.gd").track_glass(m, int(SaveGame.get_setting("fluid_refraction")) == 1)
		return m)


## Clear ice: see-through, shiny, catching the light at its edges.
static func ice() -> StandardMaterial3D:
	return _cached("m_ice", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.9, 1.0, 0.42)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var detail := NoiseTexture2D.new()
		detail.width = 256
		detail.height = 256
		detail.seamless = true
		detail.as_normal_map = true
		detail.bump_strength = 7.0
		detail.noise = _noise(0.023, 83, 3)
		m.normal_enabled = true
		m.normal_texture = detail
		m.normal_scale = 0.30
		m.uv1_scale = Vector3(1.0, 2.2, 1.0)
		m.roughness = 0.12; m.metallic_specular = 0.72
		m.rim_enabled = true; m.rim = 0.72; m.rim_tint = 0.2
		m.clearcoat_enabled = true; m.clearcoat = 0.55; m.clearcoat_roughness = 0.18
		m.refraction_scale = 0.015
		preload("res://scripts/surface_optics.gd").track_glass(m, int(SaveGame.get_setting("fluid_refraction")) == 1)
		return m)


## Decorative icicles reuse the frost normals without sampling the screen.
static func icicle() -> StandardMaterial3D:
	return _cached("m_icicle", func():
		var m := ice().duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.70, 0.83, 0.97, 0.74)
		m.normal_scale = 0.17
		m.roughness = 0.21
		m.refraction_enabled = false
		return m)
