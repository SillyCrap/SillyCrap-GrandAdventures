extends RefCounted
## Visible outflow on the cave's east shoulder. No water volumes, collision or
## sticky coverage are created, and the approach and all existing basin rules stay dry.
const KNOTS := [
	Vector2(5.10, 0.30), Vector2(5.27, 1.18), Vector2(6.0, 2.62),
	Vector2(7.9, 4.60), Vector2(11.1, 5.90), Vector2(14.0, 8.20),
	Vector2(15.9, 11.95), Vector2(15.25, 14.50), Vector2(14.05, 15.72)
]
const SHOULDER := [-1.0, -0.81, -0.63, -0.32, 0.0, 0.32, 0.63, 0.81, 1.0]
# The last ring on the wall and the first on the bank are identical.
# Keep the curved bank lip on the visible triangles, including its edges.
const INLET_WIDTH := 0.36


static func inlet(terrain: Terrain, mouth: Vector3) -> PackedVector3Array:
	var side: Vector2 = (KNOTS[1]-KNOTS[0]).normalized().rotated(-PI*.5)
	var center: Vector2 = Vector2(mouth.x,mouth.z)+KNOTS[0]
	var ground := terrain.visual_surface_vertices()
	var ring := PackedVector3Array()
	for u: float in SHOULDER:
		var p := center + side * (INLET_WIDTH * u)
		var y := terrain.visual_surface_y(p.x,p.y,ground)+0.029+0.05*(1.0-u*u)
		ring.append(Vector3(p.x,y,p.y))
	return ring


const FINISH := """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;
#include "res://shaders/world_honey_optics.gdshaderinc"

uniform float channel_length = 21.0;
varying vec2 tack;
// A rounded leading belly and a stretched trailing strand, not evenly
// spaced surface ripples. Slugs slow down as the ribbon flares into the bog.
float gulp(float arrival_time,float t) {
	float cycle=(arrival_time-t)/5.95;
	float f=fract(cycle);
	float body=smoothstep(0.07,0.43,f)*(1.0-smoothstep(0.49,0.74,f));
	float weight=0.81 + 0.19*sin(floor(cycle)*2.31+1.40);
	return body*weight;
}
void vertex() {
	float d=UV.y;
	float u=abs(UV.x);
	float basin=smoothstep(channel_length-5.3,channel_length-1.1,d);
	float weight=gulp(UV2.x,TIME);
	// Centre creeps upward under a load while the dark wet bank stays pinned.
	float fill=1.0-smoothstep(0.09,0.74,u);
	float crest=weight*fill;
	float skirt=basin*(1.0-smoothstep(0.33,0.88,u));
	VERTEX.y += (0.091*crest + 0.038*skirt*(0.29+weight))*COLOR.a;
	tack=vec2(weight,basin);
}
void fragment() {
	float across = abs(UV.x);
	float weighted = tack.x;
	float basin = tack.y;
	float film = 1.0 - smoothstep(0.58+weighted*0.045, 0.81+weighted*0.03, across);
	float bank = 1.0 - smoothstep(0.79, 1.0, across);
	float fold = sin(UV.x * 10.5 + UV.y * 0.22 + 0.33 * sin(UV.y * 0.74));
	float drag = sin((UV2.x - TIME)*1.05 + UV.x * 3.6);
	float lip = smoothstep(0.54,0.66,across) * (1.0-smoothstep(0.68,0.83,across));
	float loaded = weighted*(1.0-smoothstep(0.22,0.66,across));
	// Stylized absorption through a thicker center. The thin warm meniscus
	// reads as transmitted gold, while grazing reflection is derived from
	// the normal and actual scene lights, not an orange emissive stripe.
	float optical_depth = 0.34 + (0.60 + loaded*0.97)*(1.0-smoothstep(0.12,0.81,across));
	vec3 transmitted = honey_body(optical_depth,lip*.74);
	vec3 wet_rock = mix(vec3(0.085,0.050,0.023),vec3(0.19,0.107,0.042),0.51+fold*0.19);
	float grazing = 1.0-max(dot(NORMAL,VIEW),0.0);
	float shine = grazing*grazing;
	ALBEDO = mix(wet_rock,transmitted+vec3(0.18,0.069,0.009)*lip*(0.50+0.50*shine),film);
	ROUGHNESS = mix(0.73,0.245+0.065*loaded+0.09*lip-0.031*basin,film);
	SPECULAR = mix(0.25,0.61+0.15*shine,film);
	float streak = pow(max(0.0,.47+fold*.53),6.0)*film;
	EMISSION = vec3(.90,.43,.078)*film*(.063+lip*.082+loaded*.04)
		+ honey_cream_light(streak*(.078+shine*.16));
	NORMAL_MAP=vec3(0.5+(fold*0.073+lip*sign(UV.x)*0.20)*film,
		0.5+(drag*0.034+weighted*0.125)*film,1.0);
	NORMAL_MAP_DEPTH=0.62;
	ALPHA=bank*COLOR.a*(1.0-honey_transmission(optical_depth,shine)*.68);
}
"""


# Depth-averaged thin-film mobility: q ∝ S*h³/mu, so mean speed q/h ∝
# S*h²/mu (S = downhill grade). These are art-scaled relative numbers, not
# measured cave temperatures or a mass solver. The minimum pressure head keeps
# a fed ribbon continuous over tiny adverse bumps in the authored bed.
static func _film_speed(grade: float, width: float, u: float, basin: float) -> float:
	var edge := smoothstep(0.07, 0.83, absf(u))
	var film_depth := pow(0.53 / maxf(width, 0.32), 0.38) * lerpf(1.0, 0.72, edge)
	var relative_viscosity := (1.0 + edge * 0.65) * (1.0 + basin * 0.47)
	var driving_grade := clampf(0.13 + grade, 0.068, 0.62)
	return clampf(2.45 * driving_grade * film_depth * film_depth / relative_viscosity, 0.07, 1.05)


static func add_to(parent: Node3D, terrain: Terrain, mouth: Vector3, basin_surface: float) -> void:
	var course := PackedVector2Array()
	var origin := Vector2(mouth.x, mouth.z)
	for knot: Vector2 in KNOTS:
		course.append(origin + knot)
	var run := PackedVector2Array()
	for i in course.size() - 1:
		var a := course[i]
		var b := course[i+1]
		var previous := course[maxi(0, i - 1)]
		var later := course[mini(i+2, course.size()-1)]
		var count := maxi(3, ceili(a.distance_to(b) / 0.26))
		for j in count:
			var t := float(j) / count
			run.append(a.cubic_interpolate(b, previous, later, t))
	run.append(course[-1])
	var marks := PackedFloat32Array([0.0])
	for i in range(1, run.size()):
		marks.append(marks[i-1] + run[i-1].distance_to(run[i]))
	var length := marks[-1]
	var ground := terrain.visual_surface_vertices()
	# Smoothed centre bed samples are from the *same* visible terrain receiver.
	var bed := PackedFloat32Array()
	for i in run.size():
		var p := run[i]
		bed.append(terrain.visual_surface_y(p.x, p.y, ground))
	var seam := inlet(terrain,mouth)
	var phase := PackedFloat32Array()
	phase.resize(SHOULDER.size())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in run.size():
		var center := run[i]
		var d := marks[i]
		var direction := (run[mini(run.size()-1, i+1)] - run[maxi(0, i-1)]).normalized()
		var side := Vector2(direction.y, -direction.x)
		var funnel := smoothstep(0.0, 2.1, d)
		var out := smoothstep(length - 4.0, length - 0.9, d)
		var width := lerpf(INLET_WIDTH, 0.68 + 0.105 * sin(d * 1.75) + 0.065 * sin(d * 3.12), funnel) + out * 0.23
		var taper := 1.0 - smoothstep(length - 1.55, length, d)
		var before := maxi(0, i-4)
		var after := mini(run.size()-1, i+4)
		var grade := (bed[before]-bed[after]) / maxf(0.25, marks[after]-marks[before])
		for column in SHOULDER.size():
			var u: float = SHOULDER[column]
			if i > 0:
				phase[column] += (marks[i]-marks[i-1]) / _film_speed(grade, width, u, out)
			var p := center + side * (width * u)
			var land := terrain.visual_surface_y(p.x, p.y, ground)
			var crust := 0.029 + 0.05 * (1.0 - u*u)
			# A short run off the opening and onto the real rock plane, not a flat decal
			# floating across the entire bank. Soften where it disappears under the pool.
			var py := land + crust
			if out > 0.0:
				py = lerpf(py, basin_surface + 0.016 - absf(u) * 0.018, out)
			mesh.set_uv(Vector2(u, d))
			mesh.set_uv2(Vector2(phase[column], 0.0))
			mesh.set_color(Color(1.0, 1.0, 1.0, taper * smoothstep(0.0,0.66,d)))
			mesh.add_vertex(seam[column] if i == 0 else Vector3(p.x, py, p.y))
	var strips := SHOULDER.size()
	for row in run.size() - 1:
		for col in strips - 1:
			var index := row * strips + col
			mesh.add_index(index)
			mesh.add_index(index+1)
			mesh.add_index(index+strips)
			mesh.add_index(index+1)
			mesh.add_index(index+strips+1)
			mesh.add_index(index+strips)
	mesh.generate_normals()
	mesh.generate_tangents()
	var shader := Shader.new()
	shader.code = FINISH
	var matter := ShaderMaterial.new()
	matter.shader = shader
	matter.set_shader_parameter("channel_length", length)
	mesh.set_material(matter)
	var instance := MeshInstance3D.new()
	instance.name = "HoneyRiverFromCave"
	instance.mesh = mesh.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 0.15 # Includes the shallow animated honey bulge.
	parent.add_child(instance)
