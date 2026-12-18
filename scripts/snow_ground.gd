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
const STRIP_ROWS := 128 # Plus one shared texel at each edge for bilinear filtering.
## The part of the world it covers: x from, z from, width, depth (metres).
# Standard town atlas; isolated patches can allocate much smaller atlases.
const TOWN_BOUNDS := Rect2(-24.0, -198.0, 48.0, 266.0)
# Local deep-powder pilot on the west cross-road's unswept south shoulder.
# Keep it off the swept flagstones, doors, and the walkable collision.
const DEEP_SNOW_TRIAL := Rect2(-10.25, 6.3, 7.0, 5.0)
const DEEP_SNOW_DEPTH := 0.105
var bounds := TOWN_BOUNDS          # (to z 68: the lower street too)

var image: Image
var texture: ImageTexture
var _trail_strips: Texture2DArray
var _strip_count := 0
var _dirty_strips := {}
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
uniform sampler2DArray trail_strips : filter_linear, repeat_disable;
uniform bool use_trail_strips = false;
uniform vec3 strip_layout; // full atlas rows, rows per layer (without gutters), layer count
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D powder_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_powder_normal = false;
uniform bool smooth_compat_tracks = false;
uniform vec4 bounds;            // x from, z from, width, depth
uniform float depth = 0.14;
uniform vec4 deep_snow_rect; // xmin, zmin, xmax, zmax
uniform float deep_snow_depth = 0.0;
uniform vec3 fresh : source_color = vec3(0.84, 0.87, 0.95);
uniform vec3 packed_col : source_color = vec3(0.55, 0.62, 0.8);
global uniform vec3 wind;
varying vec3 world_pos;
varying vec2 track_slope;

vec2 uv_at(vec2 xz) { return (xz - bounds.xy) / bounds.zw; }
vec3 trail_at(vec2 xz) {
	highp vec2 uv = uv_at(xz);
	if (!use_trail_strips) {
		return texture(trail, uv).rgb;
	}
	// Gutters preserve the full atlas's bilinear sample across strip boundaries.
	highp float y = clamp(uv.y * strip_layout.x, 0.5, strip_layout.x - 0.5);
	highp float layer = min(floor(y / strip_layout.y), strip_layout.z - 1.0);
	highp float local_y = (y - layer * strip_layout.y + 1.0) / (strip_layout.y + 2.0);
	return texture(trail_strips, vec3(uv.x, local_y, layer)).rgb;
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
float extra_powder(vec2 xz) {
	vec2 inset = min(xz - deep_snow_rect.xy, deep_snow_rect.zw - xz);
	return deep_snow_depth * smoothstep(0.0, 0.85, min(inset.x, inset.y));
}
float height_at(vec2 xz, vec3 t) {
	float open_ = mix(1.0, 0.05 + 0.6 * leftover(xz), t.b);
	// Broad wind-laid shoulders with narrower pillows in the hollows.
	// Fixed world direction keeps the drifts from changing shape during gusts.
	vec2 drift_uv = vec2(dot(xz, vec2(0.86, 0.5)), dot(xz, vec2(-0.5, 0.86)));
	float broad = smoothstep(0.20, 0.84, vnoise(drift_uv * vec2(0.31, 0.90))) * 0.15;
	float pillows = smoothstep(0.28, 0.83, vnoise(drift_uv * vec2(1.2, 2.7))) * 0.064;
	float lumps = broad + pillows + vnoise(xz * 5.8) * 0.013;
	float fresh_lift = 1.0 - smoothstep(0.06, 0.98, t.r) * 0.73;
	float bank = extra_powder(xz);
	if (bank > 0.0) {
		fresh_lift += bank * 2.25 * (1.0 - smoothstep(0.10, 0.88, t.r));
	}
	float deep_relief = bank * (1.0 - smoothstep(0.08, 0.93, t.r) + t.g * (1.0 - t.r) * 0.23);
	return (depth * (1.0 - t.r) + t.g * 0.09 + lumps * fresh_lift + deep_relief) * open_ + 0.004;
}
float press_relief(vec2 xz) {
	vec3 trail_data = trail_at(xz);
	// Powder details remain separate. This is just the broad relief stamped
	// into the track, sampled over more than one atlas texel.
	float extra_shift = extra_powder(xz) * (-smoothstep(0.08, 0.93, trail_data.r)
		+ trail_data.g * (1.0 - trail_data.r) * 0.23);
	return (-depth * trail_data.r + 0.09 * trail_data.g + extra_shift) * (1.0 - 0.62 * trail_data.b);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += height_at(world_pos.xz, trail_at(world_pos.xz));
	track_slope = vec2(0.0);
	if (smooth_compat_tracks) {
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
			soft_grain = clamp(dot(grain_xz, vec2(0.52, -0.9)), -0.25, 0.25) * fine_visible;
		}
		vec3 grain = vec3(grain_xz.x, 0.0, grain_xz.y);
		grain -= macro_n * dot(macro_n, grain);
		n = normalize(macro_n + grain * loose * fine_visible * (smooth_compat_tracks ? 0.57 : 0.49));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Fade tiny crystals once they're subpixel instead of turning them into sparkly noise.
	float grain_px = max(fwidth(xz.x), fwidth(xz.y)) * 30.0;
	float crystal = smoothstep(0.989, 0.998, hash(floor(xz * 30.0)));
	float glint = crystal * (1.0 - smoothstep(0.28, 0.78, grain_px)) * loose;
	float wall = smooth_compat_tracks
		? clamp((1.0 - macro_n.y) * 1.75, 0.0, 0.15)
		: clamp((1.0 - macro_n.y) * 3.8, 0.0, 0.34);
	vec3 grime = mix(vec3(1.0), vec3(0.9, 0.88, 0.86), smoothstep(0.55, 0.9, vnoise(xz * 0.35)) * (0.4 + t.r * 0.6));   // not perfectly white
	vec3 snow_col = (mix(fresh, packed_col, t.r * 0.9) * grime + vec3(glint * 0.15)) * (1.0 - wall)
		+ vec3(0.06) * t.g;                                         // heaped snow catches the light
	if (smooth_compat_tracks) {
		// Most trodden snow is still white. The cold blue is a soft occlusion
		// color in the deep channel, not a tint across the whole track.
		float lip = smoothstep(0.035, 0.60, t.g) * (1.0 - smoothstep(0.52, 0.92, t.r));
		float compressed = smoothstep(0.12, 0.89, t.r);
		float trough = smoothstep(0.62, 1.0, t.r) * (1.0 - lip);
		vec3 pressed = mix(fresh, fresh * vec3(0.90, 0.928, 0.955), compressed);
		pressed = mix(pressed, mix(fresh, packed_col, 0.47), trough * 0.60);
		float soft_wall = wall * mix(0.43, 0.80, compressed) * (1.0 - lip * 0.50);
		snow_col = (pressed * grime + vec3(glint * 0.10 + soft_grain * loose * 0.059)) * (1.0 - soft_wall);
		snow_col += vec3(0.067, 0.072, 0.077) * lip;
	}
	// a cleared walkway: flagstones, with snow lying in the joints and drifting in at the edges
	vec3 flag = texture(stone, xz * 0.45).rgb * 1.05;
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
	float peb = smoothstep(0.9, 0.95, vnoise(xz * 4.1 + 11.0)) * (1.0 - t.r);
	snow_col = mix(snow_col, vec3(0.36, 0.35, 0.37), peb * fine_visible * 0.7);
	float twig = (1.0 - smoothstep(0.0, 0.03, abs(vnoise(vec2(xz.x * 7.0, xz.y * 0.9)) - 0.5))) * step(0.86, vnoise(xz * 0.6 + 5.0));
	snow_col = mix(snow_col, vec3(0.32, 0.24, 0.17), twig * fine_visible * 0.75);
	snow_col *= 1.0 - smoothstep(0.65, 0.9, vnoise(xz * 0.17 + 9.0)) * 0.1;
	dust = max(dust, blow * 0.75 * t.b);                            // and blowing over the swept paths
	ALBEDO = mix(flag, snow_col, dust);
	ROUGHNESS = mix(0.73, mix(0.65, 0.975, loose), dust);
	if (smooth_compat_tracks) {
		// Less glossy than the heavily compressed trail, more satin than glitter.
		ROUGHNESS = mix(0.73, mix(0.73, 0.95, loose), dust);
	}
	SPECULAR = mix(0.32, mix(0.37, 0.20, loose), dust);
	RIM = loose * dust * 0.16;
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
	# Local snow changes should not resend all 266 metres of town atlas on
	# Android. Small regional patches and desktop keep the existing texture.
	if OS.has_feature("android") and RenderingServer.get_current_rendering_method() == "gl_compatibility" and not regional and h > STRIP_ROWS * 4:
		_create_trail_strips(w, h)
	if _trail_strips == null:
		texture = ImageTexture.create_from_image(image)
		material.set_shader_parameter("trail", texture)
	material.set_shader_parameter("bounds", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
	material.set_shader_parameter("depth", DEPTH)
	if not regional and bounds == TOWN_BOUNDS:
		material.set_shader_parameter("deep_snow_rect", Vector4(DEEP_SNOW_TRIAL.position.x,
			DEEP_SNOW_TRIAL.position.y, DEEP_SNOW_TRIAL.end.x, DEEP_SNOW_TRIAL.end.y))
		material.set_shader_parameter("deep_snow_depth", DEEP_SNOW_DEPTH)
	material.set_shader_parameter("smooth_compat_tracks", RenderingServer.get_current_rendering_method() == "gl_compatibility")
	material.set_shader_parameter("stone", Mats.stone_texture())
	var grain := Mats.painted("snow_n")
	if grain:
		material.set_shader_parameter("powder_normal", grain)
		material.set_shader_parameter("has_powder_normal", true)


func _create_trail_strips(w: int, h: int) -> void:
	_strip_count = ceili(float(h) / STRIP_ROWS)
	var layers: Array[Image] = []
	for i in _strip_count:
		layers.append(Image.create(w, STRIP_ROWS + 2, false, Image.FORMAT_RGB8))
	var strips := Texture2DArray.new()
	if strips.create_from_images(layers) != OK:
		_strip_count = 0
		return
	_trail_strips = strips
	material.set_shader_parameter("trail_strips", _trail_strips)
	material.set_shader_parameter("strip_layout", Vector3(h, STRIP_ROWS, _strip_count))
	material.set_shader_parameter("use_trail_strips", true)


func _dirty_rows(lo: int, hi: int) -> void:
	dirty = true
	if _trail_strips == null:
		return
	# Touch neighbors too when a row is part of their filtering gutter.
	var first := maxi(0, (lo - 1) / STRIP_ROWS)
	var last := mini(_strip_count - 1, (hi + 1) / STRIP_ROWS)
	for i in range(first, last + 1):
		_dirty_strips[i] = true


func _upload_trail() -> void:
	if _trail_strips == null:
		texture.update(image)
		return
	var w := image.get_width()
	var h := image.get_height()
	for i: int in _dirty_strips:
		# Keep each layer image immutable if the render thread queues this upload.
		var layer := Image.create(w, STRIP_ROWS + 2, false, Image.FORMAT_RGB8)
		var start := i * STRIP_ROWS - 1
		var lo := maxi(0, start)
		var hi := mini(h, start + STRIP_ROWS + 2)
		layer.blit_rect(image, Rect2i(0, lo, w, hi - lo), Vector2i(0, lo - start))
		if start < 0:
			layer.blit_rect(image, Rect2i(0, 0, w, 1), Vector2i.ZERO)
		_trail_strips.update_layer(layer, i)
	_dirty_strips.clear()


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
	mi.position = Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	var surface_bounds := Rect2(Vector2(a.x, a.z), pm.size)
	var pilot := not _regional and bounds == TOWN_BOUNDS and absf(a.y) < 0.01 and surface_bounds.encloses(DEEP_SNOW_TRIAL)
	mi.mesh = _refine_trial(pm, Vector2(mi.position.x, mi.position.z)) if pilot else pm
	mi.extra_cull_margin = DEPTH + 0.2 + (DEEP_SNOW_DEPTH * 1.3 if pilot else 0.0)
	return mi


## Split only the original plaza triangles inside the test patch. The next
## ring receives the same shared midpoint indices, so there are no T-junctions.
## The rest of the original surface keeps its exact triangles and attributes.
static func _refine_trial(plane: PlaneMesh, origin: Vector2) -> ArrayMesh:
	var arrays := plane.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var old_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	var edge_points := {}
	var refine_bounds := DEEP_SNOW_TRIAL.grow(0.22)
	for i in range(0, old_indices.size(), 3):
		var a := old_indices[i]
		var b := old_indices[i + 1]
		var c := old_indices[i + 2]
		var center := (vertices[a] + vertices[b] + vertices[c]) / 3.0
		if not refine_bounds.has_point(Vector2(center.x, center.z) + origin):
			continue
		for edge in [Vector2i(a, b), Vector2i(b, c), Vector2i(c, a)]:
			var key := _trial_edge(edge.x, edge.y)
			if edge_points.has(key):
				continue
			edge_points[key] = vertices.size()
			vertices.append((vertices[edge.x] + vertices[edge.y]) * 0.5)
			normals.append(Vector3.UP)
			uv.append((uv[edge.x] + uv[edge.y]) * 0.5)
			for axis in 4:
				tangents.append(tangents[edge.x * 4 + axis])
	for i in range(0, old_indices.size(), 3):
		var a := old_indices[i]
		var b := old_indices[i + 1]
		var c := old_indices[i + 2]
		var ab: int = edge_points.get(_trial_edge(a, b), -1)
		var bc: int = edge_points.get(_trial_edge(b, c), -1)
		var ca: int = edge_points.get(_trial_edge(c, a), -1)
		if ab >= 0 and bc >= 0 and ca >= 0:
			out.append_array(PackedInt32Array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca]))
		elif ab < 0 and bc < 0 and ca < 0:
			out.append_array(PackedInt32Array([a, b, c]))
		else:
			# For the thin transition ring, fan the stitched perimeter around
			# an interior point, retaining the base triangle winding.
			var perimeter := PackedInt32Array([a])
			if ab >= 0: perimeter.append(ab)
			perimeter.append(b)
			if bc >= 0: perimeter.append(bc)
			perimeter.append(c)
			if ca >= 0: perimeter.append(ca)
			var center := vertices.size()
			vertices.append((vertices[a] + vertices[b] + vertices[c]) / 3.0)
			normals.append(Vector3.UP)
			uv.append((uv[a] + uv[b] + uv[c]) / 3.0)
			for axis in 4:
				tangents.append(tangents[a * 4 + axis])
			for k in perimeter.size():
				out.append_array(PackedInt32Array([center, perimeter[k], perimeter[(k + 1) % perimeter.size()]]))
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_INDEX] = out
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, plane.material)
	return result


static func _trial_edge(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


func hoofprint(at: Vector3, facing: Vector3) -> void:
	var p := Vector2(at.x, at.z)
	if _regional or bounds != TOWN_BOUNDS or absf(at.y) > 0.35 or not DEEP_SNOW_TRIAL.has_point(p):
		stamp(at, 0.13, 0.5, 0.2)
		return
	var edge := minf(minf(p.x - DEEP_SNOW_TRIAL.position.x, DEEP_SNOW_TRIAL.end.x - p.x),
		minf(p.y - DEEP_SNOW_TRIAL.position.y, DEEP_SNOW_TRIAL.end.y - p.y))
	var influence := smoothstep(0.0, 0.85, edge)
	var along := Vector2(facing.x, facing.z).normalized()
	stamp(at, lerpf(0.13, 0.147, influence), lerpf(0.5, 0.72, influence),
		lerpf(0.2, 0.37, influence), along, influence)


func _px(p: Vector3) -> Vector2:
	return Vector2((p.x - bounds.position.x) * PX_PER_M, (p.z - bounds.position.y) * PX_PER_M)


## Press the snow down in a circle [radius] m round [at] ([strength] 0..1 per press), heaping the snow it
## pushes out round the edge. Paths build up as the presses overlap.
func stamp(at: Vector3, radius: float, strength := 0.6, heap := 0.35, along := Vector2.ZERO, contact := 0.0) -> void:
	if not _regional and not bounds.grow(radius*1.7).has_point(Vector2(at.x,at.z)):
		if is_inside_tree():
			for patch in get_tree().get_nodes_in_group("regional_powder_patches"):
				patch.stamp_if_snow(at,radius,strength,heap)
		return
	var c := _px(at)
	var r := radius * PX_PER_M
	var r2 := r * 1.7
	var footprint := r2 * (1.0 + 0.40 * contact)
	var side := Vector2(along.y, -along.x)
	var x0 := maxi(0, int(c.x - footprint)); var x1 := mini(image.get_width() - 1, int(c.x + footprint))
	var y0 := maxi(0, int(c.y - footprint)); var y1 := mini(image.get_height() - 1, int(c.y + footprint))
	if x0 > x1 or y0 > y1:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var offset := Vector2(x, y) - c
			var d := offset.length()
			if contact > 0.0 and along != Vector2.ZERO:
				d = Vector2(offset.dot(along) / (1.0 + contact * 0.40),
					offset.dot(side) / (1.0 - contact * 0.15)).length()
			if d > r2:
				continue
			var px := image.get_pixel(x, y)
			if d <= r:
				var k := 1.0 - smoothstep(r * 0.6, r, d)
				px.r = maxf(px.r, minf(1.0, px.r + strength * k))
				px.g = maxf(0.0, px.g - strength * k)             # what was heaped here is trodden flat too
			else:
				var k := 1.0 - absf((d - r) / (r2 - r) * 2.0 - 1.0)  # a ridge just outside
				px.g = minf(1.0, px.g + heap * k * (1.0 - px.r))
			image.set_pixel(x, y, px)
	_dirty_rows(y0, y1)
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
	for y in range(y0, y1):
		for x in range(x0, x1):
			var px := image.get_pixel(x, y)
			if px.r <= 0.0 and px.g <= 0.0:
				continue
			px.r = maxf(0.0, px.r - amount)
			px.g = maxf(0.0, px.g - amount * 0.7)
			image.set_pixel(x, y, px)
			left = left or px.r > 0.0 or px.g > 0.0
	_dirty_rows(y0, y1 - 1)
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
	for y in range(maxi(0, int(c.y - r)), mini(image.get_height() - 1, int(c.y + r)) + 1):
		for x in range(maxi(0, int(c.x - r)), mini(image.get_width() - 1, int(c.x + r)) + 1):
			var d := Vector2(x, y).distance_to(c)
			if d > r:
				continue
			var px := image.get_pixel(x, y)
			px.b = maxf(px.b, 1.0 - smoothstep(r * 0.55, r, d))
			image.set_pixel(x, y, px)
	var first_y := maxi(0, int(c.y - r))
	var last_y := mini(image.get_height() - 1, int(c.y + r))
	if first_y <= last_y:
		_dirty_rows(first_y, last_y)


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
