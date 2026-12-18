extends Node3D
class_name AlfFarm
## A sheltered plot beyond the Spires, before Frostbite Monastery and the story gate.
## Knocks get weathered timber, never random collision or a hidden progression flag.

const FIELD := Rect2(195.0, -642.0, 11.0, 17.0)
const CENTRE := Vector2(196.0, -630.0)
const RIDGE := Vector2(162.0, -633.0)
const ROUTE := [
	Vector3(134.0, 110.0, -631.0), Vector3(143.0, 110.68, -628.0),
	Vector3(151.0, 111.43, -620.5), Vector3(162.0, 112.47, -616.9),
	Vector3(173.0, 113.56, -618.2), Vector3(182.0, 114.45, -623.0),
	Vector3(189.0, 114.96, -628.5), Vector3(197.0, 115.53, -633.5),
]
const FIRST_DECK := 2
const LAST_DECK := 4
const DECK_W := 2.74
const WORKS := preload("res://scripts/alf_farm_works.gd")

var weed: WeedField
var route_decks: Array[StaticBody3D] = []


static func _nearest(xz: Vector2) -> Vector3:
	var nearest := Vector3(INF, 0, -1)
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i + 1]
		var from := Vector2(a.x, a.z)
		var ray := Vector2(b.x, b.z) - from
		var t := clampf((xz - from).dot(ray) / ray.length_squared(), 0.0, 1.0)
		var d := xz.distance_to(from + ray * t)
		if d < nearest.x:
			nearest = Vector3(d, lerpf(a.y, b.y, t), i)
	return nearest


static func shape(x: float, z: float, h: float) -> float:
	if x < 122.0 or x > 230.0 or z < -662.0 or z > -600.0:
		return h
	var p := Vector2(x, z)
	# The main path stays on the far side of this shoulder. The spur curls around its north face.
	var hill := ((p - RIDGE) / Vector2(12.0, 12.8)).length()
	var broken := sin(x * 0.55 + z * 0.41) * 0.061 + cos(z * 0.63) * 0.042
	var ridge := 1.0 - smoothstep(0.13, 1.06, hill + broken)
	h = lerpf(h, maxf(h, 115.5 + 16.0 * ridge), ridge * 0.93)
	var plateau := ((p - CENTRE) / Vector2(19.2, 17.9)).length()
	var blend := 1.0 - smoothstep(0.66, 1.27, plateau)
	var furrow_step := 0.45 * smoothstep(194.0, 198.3, x) + 0.45 * smoothstep(201.4, 205.0, x)
	h = lerpf(h, 115.22 + furrow_step, blend)
	var path := _nearest(p)
	if path.x < 9.0:
		var s := int(path.z)
		var deck := s >= FIRST_DECK and s <= LAST_DECK
		# Terrain under the rickety boards is lower, but each end grades naturally to the land.
		var under := 0.33 if deck else 0.02
		var weight := 1.0 - smoothstep(3.2, 9.0, path.x)
		# Do not affect the old public trail west of the signed junction.
		weight *= smoothstep(123.0, 132.0, x)
		h = lerpf(h, path.y - under, weight)
	return h


static func clear(x: float, z: float) -> bool:
	if x < 120.0 or x > 223.0 or z < -663.0 or z > -598.0:
		return false
	return _nearest(Vector2(x, z)).x < 4.3 or FIELD.grow(4.2).has_point(Vector2(x, z))


func build(ground) -> AlfFarm:
	name = "AlfsPlateauFarm"
	_farm_ground(ground)
	_furrow_beds(ground)
	for i in range(FIRST_DECK, LAST_DECK + 1):
		_deck(ROUTE[i], ROUTE[i + 1], ground, i)
	for i in range(FIRST_DECK, LAST_DECK + 2):
		var p: Vector3 = ROUTE[i]
		Architecture._box(self, Vector3(3.0, 0.23, 3.0), p - Vector3.UP * 0.285, Mats.wood())
	_route_collision(ground)
	weed = WeedField.new().build(ground, FIELD)
	add_child(weed)
	_landings(ground)
	_landmark(ground)
	WORKS.dress(self, ground)
	return self


func _solid(parent: Node3D, title: String, at: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	body.position = at
	var shape_ := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape_.shape = box
	body.add_child(shape_)
	if material:
		Architecture._box(body, size, Vector3.ZERO, material)
	parent.add_child(body)
	return body


func _deck(a: Vector3, b: Vector3, ground, index: int) -> void:
	var diff := b - a
	var span := diff.length()
	var along := diff / span
	var z := along.cross(Vector3.UP).normalized()
	var up := z.cross(along).normalized()
	var deck := _solid(self, "FarmBoardwalk", (a + b) * 0.5 - up * 0.13, Vector3(span + 0.07, 0.26, DECK_W), null)
	deck.basis = Basis(along, up, z)
	deck.get_child(0).disabled = true # Decorative spans; only the shared strip supports feet.
	route_decks.append(deck)
	var wood := Mats.snowy(Mats.wood_texture(), 1.05, 0.21, Color(0.84, 0.59, 0.34), false, 0.87, 0.76)
	var oak := Mats.dark_wood()
	var rows := ceili(span / 0.36)
	var step := span / rows
	for i in rows:
		var x := -span * 0.5 + step * (i + 0.5)
		var offset := sin(i * 3.4 + index) * 0.081
		var board := Architecture._box(deck, Vector3(step - 0.027, 0.09, DECK_W + 0.12 + cos(i * 2.01) * 0.13),
			Vector3(x, 0.091, offset), wood if i % 5 != 3 else oak)
		board.rotation.y = cos(i * 2.73 + index) * 0.031
	# Rails stop before each landing on the north/drop side. A straight safety collider
	# sits inside visibly bent and frayed wood; the opposite uphill side stays open.
	var rail_len := maxf(0.1, span - 2.65)
	_solid(deck, "FarmRail", Vector3(0.0, 0.91, -1.27), Vector3(rail_len, 0.84, 0.15), null)
	var rail := Architecture._box(deck, Vector3(rail_len, 0.14, 0.15), Vector3(0.0, 0.99, -1.27), oak)
	rail.rotation.z = 0.012 if index % 2 == 0 else -0.011
	for u: float in [0.23, 0.53, 0.76]:
		var x := (u - 0.5) * span
		Architecture._box(deck, Vector3(0.17, 1.43, 0.18), Vector3(x, 0.63, -1.29), oak)
		var world := a.lerp(b, u)
		for side: float in [-1.0, 1.0]:
			var leg := world + z * side * 1.02
			var floor_y: float = ground.ground_y(leg.x, leg.z)
			var full := maxf(0.78, leg.y - floor_y + 0.58)
			Architecture._box(self, Vector3(0.27, full, 0.29), leg - Vector3.UP * (full * 0.5), oak)
		var brace := Architecture._box(deck, Vector3(0.19, 1.63, 0.19), Vector3(x, -0.84, -0.59), oak)
		brace.rotation.x = -0.48
		Architecture._box(deck, Vector3(0.30, 0.22, DECK_W + 0.49), Vector3(x, -0.23, 0.0), oak)


# One shared upward-facing strip leaves no square risers at bends. The waiting
# board art and trestles use their bespoke angles but do not add fighting floors.
func _route_collision(ground) -> void:
	var line: Array[Vector3] = []
	for i in range(FIRST_DECK, LAST_DECK + 2):
		line.append(ROUTE[i])
	for i: int in [FIRST_DECK, LAST_DECK + 1]:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i - 1 if i == FIRST_DECK else i + 1]
		var ray := Vector2(b.x - a.x, b.z - a.z).normalized() * 4.6
		var xz := Vector2(a.x, a.z) + ray
		var yp: float = ground.ground_y(xz.x, xz.y)
		# Ends enter the terrain below its top, not above it. Walkers
		# glide onto the apron from either side with no end-cap to catch.
		var end := Vector3(xz.x, yp - 0.075, xz.y)
		if i == FIRST_DECK:
			line.push_front(end)
		else:
			line.push_back(end)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in line.size():
		var prior := line[maxi(i - 1, 0)]
		var point := line[i]
		var next := line[mini(i + 1, line.size() - 1)]
		var along := Vector3(next.x - prior.x, 0.0, next.z - prior.z).normalized()
		var side := along.cross(Vector3.UP) * (DECK_W * 0.5 + 0.05)
		left.append(point - side)
		right.append(point + side)
	var faces := PackedVector3Array()
	for i in line.size() - 1:
		faces.append_array(PackedVector3Array([left[i], left[i + 1], right[i], right[i], left[i + 1], right[i + 1]]))
	var body := StaticBody3D.new()
	body.name = "FarmContinuousBoardwalk"
	var collider := CollisionShape3D.new()
	var geometry := ConcavePolygonShape3D.new()
	geometry.backface_collision = true
	geometry.set_faces(faces)
	collider.shape = geometry
	body.add_child(collider)
	add_child(body)


func _landings(ground) -> void:
	for i in [FIRST_DECK, LAST_DECK + 1]:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i - 1 if i == FIRST_DECK else i + 1]
		var ray := Vector2(b.x - a.x, b.z - a.z).normalized() * 3.7
		var xz := Vector2(a.x, a.z) + ray
		var gy: float = ground.ground_y(xz.x, xz.y)
		var land := Vector3(xz.x, gy + 0.026, xz.y)
		var along := (land - a).normalized()
		var z := along.cross(Vector3.UP).normalized()
		var up := z.cross(along).normalized()
		var ramp := _solid(self, "FarmStoneTransition", (land + a) * 0.5 - up * 0.12,
			Vector3(a.distance_to(land) + 0.66, 0.24, 2.81), Mats.stone())
		ramp.basis = Basis(along, up, z)
		ramp.get_child(0).disabled = true


func _farm_ground(ground) -> void:
	# Local visually green soil obeys the runtime sampled plateau height. No global snow changes.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W := 23
	const H := 21
	for j in H:
		for i in W:
			var x := 182.0 + i * 1.38
			var z := -646.5 + j * 1.60
			var p := Vector2(x, z)
			var r := ((p - CENTRE) / Vector2(17.1, 16.2)).length()
			var edge := 1.0 - smoothstep(0.64, 1.00, r)
			var row := 0.5 + 0.5 * sin((x - 194.8) * 3.04)
			var in_plot := 1.0 if FIELD.has_point(p) else 0.0
			st.set_color(Color(edge, row, in_plot))
			st.add_vertex(Vector3(x, ground.ground_y(x, z) + 0.099, z))
	for j in H - 1:
		for i in W - 1:
			var a := j * W + i
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + W)
			st.add_index(a + 1)
			st.add_index(a + W + 1)
			st.add_index(a + W)
	st.generate_normals()
	var soil := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, blend_mix;
varying vec2 ground_xy;
void vertex() { ground_xy = VERTEX.xz; }
void fragment() {
	float veins = sin(ground_xy.x * 0.82 + sin(ground_xy.y * 0.62)) * 0.15 + sin(ground_xy.y * 1.71 + ground_xy.x * 0.36) * 0.12;
	float paths = COLOR.b;
	vec2 p=ground_xy;
	float alias_guard = 1. - smoothstep(.032,.115,max(length(dFdx(p)),length(dFdy(p))));
	float grains=.5+sin(p.x*18.+sin(p.y*27.))*sin(p.y*19.7+p.x*7.2)*.5*alias_guard;
	float gravel=smoothstep(.73,.99,grains)*(0.5+0.5*sin(p.y*4.61+p.x*5.2));
	float furrow = COLOR.g;
	float passage = 1.0 - smoothstep(1.05, 2.2, abs(p.x - (190.8 + (p.y + 629.6) * -0.24)));
	vec3 grass = vec3(0.28, 0.38, 0.115) * (1.0 + veins);
	vec3 exposed = vec3(0.31, 0.22, 0.094) * (1.0 + veins);
	ALBEDO = mix(grass, exposed, max(paths * (0.31 + furrow * 0.31), passage * 0.86));
	ALBEDO *= 0.84 + 0.25 * grains + 0.31 * gravel;
	ROUGHNESS = 0.97 - gravel * 0.09;
	ALPHA = COLOR.r * 0.95;
}
"""
	soil.shader = shader
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = soil
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _furrow_beds(ground) -> void:
	# Exactly the crop centerlines, all following the two farm terraces.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := FIELD.position.x + 1.0
	var row := 0
	const SLICES := 35
	const SIDES := 5
	while base < FIELD.end.x - 0.8:
		for j in SLICES + 1:
			var z := lerpf(FIELD.position.y + 0.37, FIELD.end.y - 0.28, float(j) / SLICES)
			var cx := WeedField.row_x(base, z, FIELD)
			for k in SIDES:
				var e := (float(k) - 2.0) / 2.0
				var x := cx + e * 0.59
				var hump := maxf(0.0, 1.0 - absf(e)) * 0.17
				var dark := Color(0.24, 0.118, 0.035)
				var olive := Color(0.27, 0.22, 0.073)
				st.set_color(dark.lerp(olive, absf(e) * 0.62))
				st.add_vertex(Vector3(x, ground.ground_y(x, z) + 0.075 + hump, z))
		for j in SLICES:
			for k in SIDES - 1:
				var a := row * SIDES * (SLICES + 1) + j * SIDES + k
				st.add_index(a)
				st.add_index(a + 1)
				st.add_index(a + SIDES)
				st.add_index(a + 1)
				st.add_index(a + 1 + SIDES)
				st.add_index(a + SIDES)
		row += 1
		base += 1.60
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.81, 0.69)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var mesh := MeshInstance3D.new()
	mesh.name = "CurvedHoneyweedBeds"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _landmark(ground) -> void:
	var post := Vector3(136.9, ground.ground_y(136.9, -632.7), -632.7)
	Architecture._box(self, Vector3(0.18, 1.95, 0.20), post + Vector3.UP * 0.87, Mats.dark_wood())
	var label := Label3D.new()
	label.text = "ALF’S FARM\nWIND AROUND THE PEAK →"
	label.font_size = 48
	label.outline_size = 9
	label.pixel_size = 0.0064
	label.modulate = Color(0.88, 0.91, 0.63)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = post + Vector3.UP * 1.82
	add_child(label)
	for c in [Vector2(189, -620.7), Vector2(194, -646), Vector2(207, -644), Vector2(207, -620.5)]:
		Kit.place(self, "bush_snow", Vector3(c.x, ground.ground_y(c.x, c.y), c.y), c.y * 0.11, 2.4)
	var shed := Architecture.house(4.3, 3.45, 1, "green")
	shed.position = Vector3(188.3, ground.ground_y(188.3, -621.0), -621.0)
	shed.rotation.y = -0.71
	add_child(shed)
