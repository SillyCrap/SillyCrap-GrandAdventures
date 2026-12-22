extends RefCounted
class_name BogAtmosphere
## Shared visual-only honey and low mist. No effect on sticky depth, crossings or weather.

const SWELL := """
float swell(vec2 p, float time) {
	float a = sin(p.x * 1.12 + p.y * 0.87 + sin(p.y * 0.57 - time * 0.11) * 0.67 - time * 0.17);
	float b = cos(p.x * 0.53 - p.y * 1.16 + sin(p.x * 0.58 + time * 0.15) * 0.53 + time * 0.13);
	return a * 0.51 + b * 0.38 + a * b * 0.11;
}
"""

const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled;
instance uniform vec3 pool_origin;
""" + SWELL + """
void vertex() {
	vec2 local = MODEL_MATRIX[3].xz - pool_origin.xz;
	VERTEX.y += 0.048 * swell(local + vec2(pool_origin.y * 0.23), TIME);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * (0.045 + 0.16 * smoothstep(0.74, 0.94, COLOR.r));
	ROUGHNESS = 0.54;
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back, depth_draw_always;
#include "res://shaders/world_honey_optics.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
#include "res://shaders/liquid_rings.gdshaderinc"
instance uniform float seed = 0.0;
varying highp vec2 where;
varying vec2 ground_xy;
varying float bank;
varying float basin;
varying float shallows;
""" + SWELL + """
void vertex() {
	ground_xy = VERTEX.xz;
	bank = COLOR.g;
	basin = COLOR.r;
	shallows = COLOR.b;
	float h = swell(ground_xy + vec2(seed * 0.23), TIME);
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += (h * 0.048 + dents(where).x) * (1.0 - smoothstep(0.73, 1.0, bank));
}
void fragment() {
	vec2 p = ground_xy + vec2(seed * 0.23);
	float t = TIME;
	// Local derivatives of the two waves replace two more full swell samples.
	float a = p.x*1.12 + p.y*0.87 + sin(p.y*0.57-t*0.11)*0.67 - t*0.17;
	float b = p.x*0.53 - p.y*1.16 + sin(p.x*0.58+t*0.15)*0.53 + t*0.13;
	float h = sin(a)*0.51 + cos(b)*0.38 + sin(a)*cos(b)*0.11;
	vec2 da = vec2(1.12,0.87+0.3819*cos(p.y*0.57-t*0.11));
	vec2 db = vec2(0.53+0.3074*cos(p.x*0.58+t*0.15),-1.16);
	vec2 slope = (cos(a)*(0.51+0.11*cos(b))*da - sin(b)*(0.38+0.11*sin(a))*db)*0.071;
	// Whoever's been through it: scripts/liquid/liquid.gd.
	vec3 dent = dents(where);
	slope += dent.yz;
	h += dent.x * 1.6;
	float calm_edge = 1.0 - smoothstep(0.72, 0.99, bank);
	vec3 perturb = (VIEW_MATRIX * vec4(-slope.x * calm_edge, 0.0, -slope.y * calm_edge, 0.0)).xyz;
	NORMAL = normalize(NORMAL + perturb);
	float thick = smoothstep(0.16, 0.88, basin + h * 0.16);
	float warm_fresnel = pow(1.0 - clamp(dot(VIEW, NORMAL),0.0,1.0), 3.8);
	// Copper and amber through the body, thin and warmer where it meets the moss.
	float optical = mix(.32,1.27,thick)*(1.0-.65*smoothstep(.58,.94,bank));
	vec3 surface = honey_body(optical,.16+.43*warm_fresnel);
	surface *= 0.94 + h * 0.1;
	float silt = 0.5 + 0.5*sin(p.x*2.97 + sin(p.y*3.84)*1.7)*cos(p.y*2.18+p.x*0.71);
	vec3 ooze = mix(vec3(0.29,0.16,0.045),vec3(0.54,0.32,0.092),silt);
	surface = mix(surface, ooze, shallows*0.83);
	float highlight = pow(max(h - 0.05, 0.0), 3.8) * 0.24 * calm_edge;
	// Broad reflection of the warm sky through fog, softened by viscosity.
	// No screen texture or extra light on the opaque bulk of the pool.
	float roll = smoothstep(0.19, 0.83, h*0.33+0.50);
	float sky_glaze = warm_fresnel * mix(0.29,0.63,roll) * calm_edge;
	vec3 reflected = reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW), normalize(mat3(INV_VIEW_MATRIX)*NORMAL));
	float tilt = (reflected.y - 0.40 - h * 0.085)*3.85;
	float sky_band = exp(-tilt*tilt);
	float streak = sin(p.x*1.15 + sin(p.y*0.58 + t*0.16)*0.8 + h*.86);
	float long_gloss = (0.25 + sky_band * 0.75) * mix(0.25,0.84,smoothstep(-0.43,0.91,streak))
		* calm_edge * (1.0-shallows*.52);
	float ribbon_phase = p.x * 1.74 + sin(p.y*.47 - t*.115)*1.18 + h*.47 - t*.095;
	float seam_gloss = pow(max(0.0,cos(ribbon_phase)),17.0)
		* smoothstep(-0.41,0.61,sin(p.y*.74 + h*1.32 + t*.08))
		* calm_edge * (0.24+0.60*sky_band);
	// Thin broken glints and a darker amber meniscus at the actual fitted edge.
	float edge = smoothstep(0.70,0.95,bank + 0.023*h);
	float ripple = cos(46.0*bank + 1.4*h - t*0.53 + 0.55*streak);
	float rim = smoothstep(0.91,1.0,ripple)*smoothstep(0.45,0.84,bank)*(1.0-shallows);
	surface *= 1.0 - edge*0.27;
	float clear = honey_transmission(optical,warm_fresnel)*smoothstep(.26,.76,bank)
		*(.69-.26*shallows);
	ALBEDO = mix(surface,vec3(.90,.56,.21),sky_glaze*.36+long_gloss*.27+seam_gloss*.36+rim*.31)*(1.0-clear);
	vec3 bed = textureLod(honey_scene,SCREEN_UV,0.0).rgb;
	EMISSION = vec3(.117,.043,.004)*(1.0-.79*edge)*(.82+.22*h)
		+ vec3(0.81, 0.52, 0.18) * (highlight * 0.61 + sky_glaze*0.050 + long_gloss*0.052)
		+ honey_cream_light(seam_gloss*.26+rim*.20) + bed*honey_filter(optical)*clear;
	ROUGHNESS = mix(0.36, 0.215, thick) + (1.0 - warm_fresnel) * 0.05 + shallows*0.21;
	SPECULAR = .25 + sky_glaze*.15;
	CLEARCOAT = mix(0.16, 0.37, thick) * (1.0 - shallows*0.72);
	CLEARCOAT_ROUGHNESS = 0.26;
}
"""

const BANK_MIST_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float seed = 0.0;
instance uniform float density = 0.1;
float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float billow(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}
void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0,1.0,0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),
		vec4(cross(right,up),0.0),MODEL_MATRIX[3]);
	VERTEX.x += 0.48 * sin(TIME*0.065 + seed);
	VERTEX.y += 0.065 * sin(TIME*0.093 + seed*1.7);
}
void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	vec2 p = (uv - vec2(0.5,0.43))*vec2(2.0,2.05);
	// A fully feathered footprint so the card never appears as a rectangle.
	float edge = (1.0-smoothstep(0.29,0.994,length(p))) * smoothstep(0.0,0.16,y)
		* (1.0-smoothstep(0.34,0.98,y));
	float t=TIME*0.054;
	vec2 n=uv*vec2(5.7,3.25)+vec2(seed-t,t*0.31);
	float n1=billow(n);
	float n2=billow(n*1.91+vec2(9.2,5.7)-vec2(0.03,0.014)*TIME);
	float ribbons=smoothstep(0.28,0.82,n1*0.69+n2*0.31);
	float fine=billow(uv*vec2(9.2,4.1)+vec2(21.0+seed-t*0.42,-8.7+t*0.25));
	float dist=-VERTEX.z;
	float fade=smoothstep(1.5,5.6,dist)*(1.0-smoothstep(74.0,135.0,dist));
	// Pale honey above the darker liquid, transparent between ribbons. Triple
	// depth along a pool shore reads as vapor, never as a flat orange wall.
	ALBEDO=mix(vec3(0.77,0.56,0.31),vec3(0.98,0.87,0.65),ribbons * 0.69 + fine * 0.21);
	ALPHA=edge*fade*density*(0.30+ribbons*0.68)*(0.76+fine*0.24);
}
"""


# A small horizontal ground veil over the actual pouched honey surface. This
# is distinct from reflections and cards: from high up it still reads as
# drifting vapor; on foot it catches light in shallow oblique bands.
const HONEY_FILM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float seed = 0.0;
varying vec2 world_p;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	VERTEX.y+=0.058*sin(world_p.x*0.66+world_p.y*0.33+TIME*0.26+seed);
}
void fragment() {
	vec2 uv=(UV-vec2(0.5))*2.0;
	float angle=atan(uv.y,uv.x);
	float edge=length(uv)*(1.0+sin(angle*3.0+seed)*0.065+cos(angle*5.0+seed)*0.036);
	float feather=1.0-smoothstep(0.43,0.96,edge);
	vec2 p=mat2(vec2(0.902,0.431),vec2(-0.431,0.902))*world_p;
	float drift=TIME*0.110;
	float field=noise(p*vec2(0.30,0.65)+vec2(seed,0.0)+vec2(-drift,drift*0.21));
	float threads=noise(p*vec2(0.47,1.85)+vec2(seed*2.1,seed*0.5)+vec2(-drift*0.82,0.17*drift));
	float cloud=smoothstep(0.23,0.78,field*0.69+threads*0.31);
	float clear_slots=smoothstep(0.43,0.68,field*0.59+threads*0.41);
	float dist=-VERTEX.z;
	float distance_fade=smoothstep(1.3,3.6,dist)*(1.0-smoothstep(66.0,120.0,dist));
	float seat=clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
	float look=mix(1.03,0.81,seat);
	ALBEDO=mix(vec3(0.89,0.57,0.22),vec3(1.00,0.84,0.50),clear_slots);
	ALPHA=feather*distance_fade*look*(0.09+0.34*cloud+0.13*clear_slots);
}
"""

# Steam rises separately from the ground fog and drifts as it cools.
# A single mesh per vent avoids particle and transparency spikes on mobile.
const STEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float seed = 0.0;
instance uniform float density = 0.45;
float h(vec2 p) { return fract(sin(dot(p, vec2(37.9, 179.3))) * 42379.55); }
float n(vec2 p) {
	vec2 a = floor(p);
	vec2 b = fract(p);
	b = b * b * (3.0 - 2.0 * b);
	return mix(mix(h(a), h(a + vec2(1,0)), b.x),
		mix(h(a + vec2(0,1)), h(a + vec2(1,1)), b.x), b.y);
}
void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0,1.0,0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),
		vec4(cross(right,up),0.0),MODEL_MATRIX[3]);
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 0.40;
	float curl = sin(y * 9.6 - t * 1.45 + seed) * (0.028 + y * 0.07);
	float spine = 0.44 + y*y*0.14 + curl;
	float width = mix(0.095, 0.35, smoothstep(0.03,0.85,y));
	float shape = 1.0 - smoothstep(width*0.21,width,abs(UV.x - spine));
	float margin = smoothstep(0.015,0.12,UV.x) * (1.0-smoothstep(0.88,0.985,UV.x));
	float rise = smoothstep(0.015,0.23,y) * (1.0-smoothstep(0.53,0.99,y));
	vec2 p = vec2(UV.x*6.0 + seed + sin(y*8.4-t)*0.26, y*6.4-t);
	float billow = smoothstep(0.23,0.83,n(p)*0.72 + n(p*1.96 + vec2(1.8,4.0))*0.28);
	float distance = -VERTEX.z;
	ALBEDO = mix(vec3(0.92,0.67,0.36), vec3(0.99,0.92,0.75), smoothstep(0.05,0.49,y));
	ALPHA = density * shape * margin * rise * (0.15+0.85*billow)
		* smoothstep(1.45,4.8,distance) * (1.0-smoothstep(78.0,133.0,distance));
}
"""

# Local, occluded light scatter around wayfinding lanterns even on Compatibility.
# The actual omni light still lights nearby planks/stone. This is the glow in the mist.
const BEACON_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
instance uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length((UV-vec2(0.5))*vec2(2.0,2.0));
	float dist = length(VERTEX);
	float near_halo = exp(-r*r*10.0) * (1.0-smoothstep(0.68,1.0,r));
	float glow = near_halo * (0.94 + sin(TIME*2.4+seed)*0.06);
	float range_visibility = 1.0 - smoothstep(13.0,24.0,dist);
	ALBEDO = mix(vec3(1.0,0.33,0.051),vec3(1.0,0.82,0.39),pow(max(1.0-r,0.0),3.0));
	ALPHA = glow * range_visibility * 0.52;
}
"""

# Low 3D silhouettes that stay legible from the valley's dry overlook.
# Front faces only: the flattened shell estimates a single soft depth slice
# without screen copies, a camera filter, or a Forward+ fog volume.
const MARSH_BANK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float seed = 0.0;
instance uniform float density = 0.30;
instance uniform float inlet = 0.0;
varying vec3 dome;
varying vec3 ground_p;
varying vec3 camera_local;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float billow(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex() {
	dome = VERTEX;
	// Uneven banks of vapor, not symmetric oblong "bubbles". This is small
	// enough that the true terrain depth can still clip below-ground lobes.
	float drift = TIME * 0.034 + seed;
	VERTEX.xz *= 1.0 + 0.11*sin(dome.x*7.9+dome.z*4.3+seed)
		+ 0.07*cos(dome.z*8.7-dome.x*2.6-seed);
	VERTEX.y += 0.11*sin(dome.x*6.8+drift)*cos(dome.z*4.8+seed)
		+ 0.05*cos(dome.z*8.4-drift);
	ground_p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	camera_local = (inverse(MODEL_MATRIX)*vec4(INV_VIEW_MATRIX[3].xyz,1.0)).xyz;
}
float dist_segment(vec2 p, vec2 a, vec2 b) {
	vec2 leg = b-a;
	return length(p-a-leg*clamp(dot(p-a,leg)/dot(leg,leg),0.0,1.0));
}
void fragment() {
	// Feather the projected chord of the lobe in ellipsoid space. A shape
	// with high or low viewing elevation keeps the same soft silhouette.
	vec3 ray = normalize(camera_local - dome);
	float chord = max(0.0,dot(normalize(dome),ray));
	float edge = smoothstep(0.17,0.77,chord);
	float dy = dome.y;
	float t = TIME*0.037;
	vec2 wind = vec2(0.85,-0.37);
	vec2 world = ground_p.xz - wind*t;
	vec2 p = vec2(dot(world,wind), dot(world,vec2(0.37,0.85)));
	float broad = billow(p * vec2(0.19,0.31) + vec2(seed,dy*0.78));
	float curl = billow(p * vec2(0.39,0.79) + vec2(seed*0.71,dy*1.08) - wind*t*0.37);
	float plume = smoothstep(0.18,0.80,broad*0.66+curl*0.34);
	float distance = length(VERTEX);
	// Keep the foreground walk readable. Standard depth testing still
	// lets shoulders, roofs and trees stand in front of the bank where
	// they actually occlude it.
	float approach = smoothstep(5.0,23.0,distance);
	float far_fade = 1.0-smoothstep(196.0,332.0,distance);
	// Leave a feathered sightline through to the cave runoff. The stylized
	// honey ribbon bends into this basin along the eastern edge.
	float flow_clear = 1.0;
	if (inlet > 0.5) {
		vec2 w = ground_p.xz;
		float spill = min(dist_segment(w,vec2(-175.9,-135.1),vec2(-169.9,-129.5)),
			min(dist_segment(w,vec2(-169.9,-129.5),vec2(-165.1,-123.45)),
				dist_segment(w,vec2(-165.1,-123.45),vec2(-166.95,-119.68))));
		flow_clear = mix(0.22,1.0,smoothstep(1.4,5.1,spill));
	}
	float sky = smoothstep(-0.32,0.95,dy*0.80+plume*0.27);
	// Keep the cool suspended layer legible against the amber pools
	// from the Jade ridge. Close views still fade before the boardwalk.
	float ridge = smoothstep(23.0,55.0,distance);
	ALBEDO = mix(vec3(0.46,0.51,0.47),vec3(0.91,0.90,0.79),sky);
	ALPHA = density * edge * approach * far_fade * flow_clear * (0.23+0.77*plume+0.22*ridge)
		* (0.68+0.32*smoothstep(-0.94,0.46,dy));
}
"""

static var _marsh_bank_finish: ShaderMaterial
static var _marsh_bank_mesh: SphereMesh
static var _beacon_finish: ShaderMaterial
static var _steam_finish: ShaderMaterial
static var _film_finish: ShaderMaterial
static var _pool_finish: ShaderMaterial
static var _mist_finish: ShaderMaterial


static func pool_material() -> ShaderMaterial:
	if _pool_finish == null:
		_pool_finish = _material(POOL_SHADER)
		Liquid.tell(_pool_finish)
	return _pool_finish


static func add_bank_mist(parent: Node3D, origin: Vector2, radius: float, y: float, key: int) -> void:
	if _mist_finish == null:
		_mist_finish = _material(BANK_MIST_SHADER)
	_add_pool_film(parent, origin, radius, y, key)
	# Leave breaks above the boardwalk while layering dense fog across the pools.
	for i in 4:
		var angle := key * 1.37 + float(i) * 1.57
		var at := origin + Vector2(cos(angle), sin(angle)) * radius * (0.34 + i * 0.097)
		_vapor_sheet(parent, "LowBogMist_%d_%d" % [key, i], _mist_finish,
			Vector3(at.x, y + 0.61 + i * 0.18, at.y),
			Vector2(radius * (1.42 + i * 0.10), 1.95 + i * 0.11),
			float(key) * 1.92 + i * 2.8, 0.47 + 0.032 * i)
	for i in (5 if key == 5 else 3):
		var angle := key * 1.22 + i * 2.34
		var at := origin + Vector2(cos(angle), sin(angle)) * radius * (0.31 + i * 0.083)
		var tall := (3.65 + 0.65 * ((key + i) % 4)) * (1.13 if key == 5 else 1.0)
		add_steam(parent, Vector3(at.x, y + 0.04, at.y), tall, float(key * 3 + i) * 2.49, 0.70)


# Build persistent airspace over the actual depressions, rather than
# changing the camera on entry. The taller interior tier stays off the
# cave landing and the lowest tier reaches only the wet side of the lane.
static func add_valley_fog(parent: Node3D, floor_y: float, pools: Array) -> void:
	if _marsh_bank_finish == null:
		_marsh_bank_finish = _material(MARSH_BANK_SHADER)
		_marsh_bank_mesh = SphereMesh.new()
		_marsh_bank_mesh.radius = 1.0
		_marsh_bank_mesh.height = 2.0
		_marsh_bank_mesh.radial_segments = 24
		_marsh_bank_mesh.rings = 10
	var bank := Node3D.new()
	bank.name = "ExteriorBogMist"
	parent.add_child(bank)
	# Pools are in route order from the cliff inlet down to the entrance,
	# then the larger western crescent. Keep a visible break at dry banks.
	var shifts := [Vector2(-3.2,-1.3),Vector2(-4.65,0.4),Vector2(-4.2,-1.9),
		Vector2(-0.2,3.6),Vector2(2.65,-4.6),Vector2(-0.1,-0.7)]
	var heights := [2.05,2.36,1.74,2.15,1.15,2.86]
	var yaws := [-0.58,0.26,-0.47,0.66,-0.54,0.09]
	var opacity := [0.45,0.41,0.43,0.39,0.33,0.51]
	for i in mini(pools.size(),shifts.size()):
		var pool: Vector3 = pools[i]
		var shift: Vector2 = shifts[i]
		var h: float = heights[i]
		_marsh_bank_lobe(bank, "BasinBank%d" % i,
			Vector3(pool.x+shift.x, floor_y-0.46+h*0.53, pool.y+shift.y),
			Vector3(pool.z*1.39,h,pool.z*0.84), yaws[i], 8.0+i*5.8, opacity[i], i == 0)
	# Two low connecting tongues in the damp center; none on the Jade
	# approach spur or at the Bee Cave mouth.
	_marsh_bank_lobe(bank,"WesternDriftLink",Vector3(-193.6,floor_y+0.43,-102.8),
		Vector3(10.1,1.39,5.9),-0.64,79.1,0.39)
	_marsh_bank_lobe(bank,"CentralDriftLink",Vector3(-173.2,floor_y+0.23,-79.8),
		Vector3(10.35,1.13,6.15),0.52,94.6,0.34)


static func _marsh_bank_lobe(parent: Node3D, title: String, at: Vector3, size: Vector3,
		yaw: float, seed: float, density: float, inlet := false) -> void:
	var m := MeshInstance3D.new()
	m.name = title
	m.mesh = _marsh_bank_mesh
	m.material_override = _marsh_bank_finish
	m.position = at
	m.rotation.y = yaw
	m.scale = size
	m.extra_cull_margin = 3.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.set_instance_shader_parameter("seed",seed)
	m.set_instance_shader_parameter("density",density)
	m.set_instance_shader_parameter("inlet", 1.0 if inlet else 0.0)


static func add_beacon(parent: Node3D, at: Vector3, size: float, seed: float) -> void:
	if _beacon_finish == null:
		_beacon_finish = _material(BEACON_SHADER)
	var halo := MeshInstance3D.new()
	halo.name = "LanternMistHalo"
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * size
	halo.mesh = sheet
	halo.material_override = _beacon_finish
	halo.position = at
	halo.extra_cull_margin = size
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.set_instance_shader_parameter("seed", seed)
	parent.add_child(halo)


static func add_steam(parent: Node3D, foot: Vector3, height: float, seed: float, density: float) -> void:
	if _steam_finish == null:
		_steam_finish = _material(STEAM_SHADER)
	_vapor_sheet(parent, "RisingHoneySteam", _steam_finish, foot + Vector3.UP * height * 0.5,
		Vector2(height * 0.83, height), seed, density)


static func _vapor_sheet(parent: Node3D, node_name: String, mat: ShaderMaterial, at: Vector3,
		dim: Vector2, seed: float, density: float) -> void:
	var plume := MeshInstance3D.new()
	plume.name = node_name
	var sheet := QuadMesh.new()
	sheet.size = dim
	plume.mesh = sheet
	plume.material_override = mat
	plume.position = at
	plume.extra_cull_margin = dim.x * 0.5 + 1.1
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.set_instance_shader_parameter("seed", seed)
	plume.set_instance_shader_parameter("density", density)
	parent.add_child(plume, true)


static func _add_pool_film(parent: Node3D, origin: Vector2, radius: float, water: float, key: int) -> void:
	if _film_finish == null:
		_film_finish = _material(HONEY_FILM_SHADER)
	var haze := MeshInstance3D.new()
	haze.name = "HoneyVaporFilm_%d" % key
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 1.89, radius * 1.75)
	plane.subdivide_width = 6
	plane.subdivide_depth = 6
	haze.mesh = plane
	haze.material_override = _film_finish
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.position = Vector3(origin.x, water + 0.23 + float(key % 3) * 0.041, origin.y)
	haze.rotation.y = float(key) * 1.48
	haze.set_instance_shader_parameter("seed", float(key) * 3.67)
	parent.add_child(haze)


static func _material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

const APPROACH_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
varying vec2 terrain_xz;
void vertex() {
	terrain_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 p = terrain_xz;
	float flecks = sin(p.x * 21.0 + p.y * 16.7) * cos(p.y * 23.9 - p.x * 14.1);
	float broad = sin(p.x * 0.91 + sin(p.y * 0.66) * 2.43) * sin(p.y * 0.44 + p.x * 0.86);
	vec3 loam = mix(vec3(0.195, 0.125, 0.077), vec3(0.293, 0.219, 0.095), COLOR.r);
	vec3 moss = vec3(0.20, 0.245, 0.094);
	ALBEDO = mix(loam, moss, smoothstep(-0.03, 0.87, broad) * 0.48)
		* (0.93 + flecks * 0.075 + broad * 0.12);
	ROUGHNESS = 0.94;
	SPECULAR = 0.19;
	ALPHA = COLOR.a * (0.68 + broad * 0.20 + flecks * 0.07);
}
"""


# The navigable road and towpaths need a stronger, less uniform read than
# the planted approach decoration. This static finish needs no screen copy.
const ROAD_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
varying vec2 terrain_xz;
void vertex() {
	terrain_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
float hash_tile(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	vec2 p = terrain_xz;
	float patch = sin(p.x * 0.79 + sin(p.y * 0.84) * 2.1) * sin(p.y * 0.68 + p.x * 0.59);
	float grit = sin(p.x * 33.1 + p.y * 27.6) * sin(p.y * 41.0 - p.x * 19.3);
	float broad = sin(p.x * 0.23 + p.y * 0.19);
	vec2 cell = vec2(p.x + p.y * 0.34, p.y - p.x * 0.26) * vec2(2.9, 4.2);
	cell.x += fract(floor(cell.y) * 0.618) * 1.9;
	float wear = hash_tile(floor(cell));
	vec2 q = abs(fract(cell) - 0.5);
	float chip = 1.0 - smoothstep(0.30, 0.46, max(q.x, q.y));
	chip *= smoothstep(0.42, 0.78, wear) * smoothstep(-0.40, 0.55, patch + broad * 0.27);
	vec3 loam = mix(vec3(0.22, 0.168, 0.119), vec3(0.26, 0.184, 0.102), COLOR.g);
	vec3 stone = mix(vec3(0.29, 0.275, 0.237), vec3(0.40, 0.345, 0.242), COLOR.g);
	ALBEDO = mix(loam, stone * (0.85 + wear * 0.22), chip) * (1.0 + patch * 0.12 + grit * 0.04);
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	float edge_break = (patch * 0.17 + grit * 0.08) * (1.0 - COLOR.a);
	ALPHA = clamp(COLOR.a * (0.95 + edge_break), 0.0, 1.0);
}
"""
static var _road_finish: ShaderMaterial


## Only mesh dressing: caller supplies the current dry centerlines and actual terrain.
## Nothing about the entrance staging relies on a rectangular bounds or changes a trigger.
static func dress_dry_approach(parent: Node3D, terrain, line: Array, widths: Array, cave: bool, water_y := -32.0) -> void:
	if line.size() < 2 or widths.size() != line.size():
		return
	var staging := Node3D.new()
	staging.name = "BeeCaveDryApproachArt" if cave else "JadeBogApproachArt"
	parent.add_child(staging)
	_ground_ribbon(staging, terrain, line, widths, cave)
	var random := RandomNumberGenerator.new()
	random.seed = 539627 if cave else 83647
	for i in line.size() - 1:
		var from: Vector3 = line[i]
		var to: Vector3 = line[i + 1]
		var delta := Vector2(to.x - from.x, to.z - from.z)
		var across := Vector2(-delta.y, delta.x).normalized()
		for side: float in [-1.0, 1.0]:
			# Stagger banks and leave broad sightline windows; no mirror-lined avenue.
			if (i * 3 + (1 if side > 0.0 else 0)) % 5 == (3 if cave else 1):
				continue
			var t := random.randf_range(0.28, 0.87)
			var phase := (float(i) + t) / float(line.size() - 1)
			var ctr := Vector2(from.x, from.z).lerp(Vector2(to.x, to.z), t)
			var outer := float(widths[i]) + random.randf_range(1.86, 3.6)
			var at := ctr + across * outer * side
			# The return camera swings out to the east of the cave spine.
			# Open a window above the landing and keep bamboo on both banks.
			if cave and i == 0 and side > 0.0:
				at += Vector2(2.1, -0.55)
			elif cave and i == 0:
				at += Vector2(-3.45,0.3)
			if cave and at.distance_to(Vector2(-174.4,-130.0)) < 2.7:
				at.x += 3.7
			var height: float = terrain.ground_y(at.x, at.y)
			if height < water_y - 0.05:
				continue
			var lush := 1.0 - phase * 0.52 if cave else lerpf(0.22, 1.0, phase)
			# The last cave spur is drier: scale down reeds and expose natural stone.
			if not cave or phase < 0.70:
				Kit.place(staging, "bamboo", Vector3(at.x, height - 0.13, at.y), side * 0.72 + i,
					1.18 + lush * random.randf_range(1.50, 2.20), "", 0.77 + lush * 0.26)
				if lush > 0.62 and i % 2 == 1:
					var shift := at + across * side * 2.0 + delta.normalized() * 1.95
					var second: float = terrain.ground_y(shift.x, shift.y)
					Kit.place(staging, "bamboo", Vector3(shift.x, second - 0.15, shift.y), i * 1.78, 1.85, "", 0.84)
			var stone := ctr + across * side * (float(widths[i]) + 0.88)
			var ground_y: float = terrain.ground_y(stone.x, stone.y)
			Kit.place(staging, "rocks_b" if (i % 2 == 0) == cave else "rocks_c",
				Vector3(stone.x, ground_y - 0.15, stone.y), i * 0.77 * side, 0.78 + (phase if cave else 0.42), "", 0.48)
			# The cave's amber glow recedes into the passage. Keep the doorstep
			# genuinely dry and reserve mist for the wetward flanks.
			if (not cave and phase > 0.61) or (cave and phase < 0.46 and i % 2 == 0):
				_threshold_mist(staging, Vector3(at.x, height + 0.47, at.y), i * 3.7 + side, lush)


static func _threshold_mist(parent: Node3D, at: Vector3, seed: float, strength: float) -> void:
	if _mist_finish == null:
		_mist_finish = _material(BANK_MIST_SHADER)
	var wisp := MeshInstance3D.new()
	wisp.name = "ThresholdWisp"
	var quad := QuadMesh.new()
	quad.size = Vector2(7.5 + strength * 2.4, 0.87)
	wisp.mesh = quad
	wisp.material_override = _mist_finish
	wisp.position = at
	wisp.extra_cull_margin = 4.0
	wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisp.set_instance_shader_parameter("seed", seed)
	wisp.set_instance_shader_parameter("density", 0.045 + strength * 0.035)
	parent.add_child(wisp)


## Place only the worn path material, without planting or weather emitters.
static func guide_trail(parent: Node3D, terrain, line: Array, widths: Array, warmth := 0.0) -> void:
	_ground_ribbon(parent, terrain, line, widths, false, true, warmth)


static func _ground_ribbon(parent: Node3D, terrain, line: Array, widths: Array, cave: bool, road := false, warmth := 0.0) -> void:
	if line.size() < 2 or widths.size() != line.size():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 13
	var rows := 0
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var before: Vector3 = line[maxi(0, i - 1)]
		var after: Vector3 = line[mini(line.size() - 1, i + 2)]
		var axis_a := Vector2(b.x - before.x, b.z - before.z).normalized()
		var axis_b := Vector2(after.x - a.x, after.z - a.z).normalized()
		var slices := maxi(3, ceili(Vector2(a.x - b.x, a.z - b.z).length() / 0.62))
		for row in range(slices + (1 if i == line.size() - 2 else 0)):
			var t := float(row) / float(slices)
			var phase := (float(i) + t) / float(line.size() - 1)
			var axis := axis_a.lerp(axis_b, t).normalized()
			var across := Vector2(-axis.y, axis.x)
			var center := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), t)
			var span := lerpf(float(widths[i]), float(widths[i + 1]), t) * (0.93 + 0.12 * sin(phase * 18.5))
			var entry := smoothstep(0.0, 0.26, phase) * (1.0 - smoothstep(0.69, 1.0, phase))
			if road:
				# Don't fade away right before a decision or a bridge apron.
				entry = smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.92, 1.0, phase))
			for col in COLS:
				var u := 2.0 * float(col) / float(COLS - 1) - 1.0
				var p := center + across * u * span
				var coverage := entry * (1.0 - smoothstep(0.38, 1.0, absf(u + 0.11 * sin(phase * 19.5))))
				var grade: float = terrain.ground_y(p.x, p.y)
				if road:
					var fray := 0.08 * sin(p.x * 1.31 + p.y * 0.72) + 0.038 * cos(p.y * 3.1)
					coverage = entry * (1.0 - smoothstep(0.48, 0.98, absf(u) + fray))
				st.set_color(Color((1.0 - phase if cave else phase), warmth, 0.0, coverage * (0.91 if road else 0.77)))
				st.add_vertex(Vector3(p.x, grade + 0.051, p.y))
			rows += 1
	for row in rows - 1:
		for col in COLS - 1:
			var n := row * COLS + col
			for ix: int in [n, n + COLS, n + 1, n + 1, n + COLS, n + COLS + 1]:
				st.add_index(ix)
	st.generate_normals()
	var ribbon := MeshInstance3D.new()
	ribbon.name = "FeatheredDryLoam"
	ribbon.mesh = st.commit()
	if road:
		if _road_finish == null:
			_road_finish = _material(ROAD_SHADER)
		ribbon.material_override = _road_finish
	else:
		ribbon.material_override = _material(APPROACH_SHADER)
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ribbon)
