extends Node3D
class_name BeeCavePassage
## The entrance it set into the mountain heightfield, with its own walkable roof and floor.
## Centerline is hard coordinates shared by the fall guard, terrain cut and local weather.

const MOUTH := Vector3(-181.0, -30.02, -135.4)
const CHAMBER := Vector3(-181.0, -58.5, -204.0)
const CHAMBER_R := 30.0
const SHAFT := Vector2(-180.45, -148.4)
const SHAFT_R := 2.1
const HALF_W := 3.28
const ROOF_H := 5.0
const ROUTE := [
	Vector3(-181.0, -30.10, -134.25), Vector3(-181.0, -30.09, -138.0),
	Vector3(-181.0, -31.61, -142.15), Vector3(-181.0, -34.80, -147.20),
	Vector3(-180.15, -40.35, -156.4), Vector3(-178.25, -45.65, -164.5),
	Vector3(-179.45, -52.15, -175.1), Vector3(-181.0, -58.50, -185.7),
	Vector3(-181.0, -58.50, -192.5),
]

# Front silhouette: a slanting seam below a fractured, off-centre roof.
# The first and last vertices are the existing, unchanged ramp edges.
const MOUTH_SECTION := [
	Vector3(-3.28, 0.00, 0.00), Vector3(-3.43, 2.00, 0.16),
	Vector3(-3.78, 2.96, 0.25), Vector3(-3.25, 3.63, 0.04),
	Vector3(-2.80, 3.82, -0.15), Vector3(-2.24, 4.21, -0.36),
	Vector3(-1.40, 4.48, -0.24), Vector3(-0.49, 5.00, 0.04),
	Vector3(0.43, 5.82, 0.26), Vector3(1.36, 5.68, 0.07),
	Vector3(2.21, 5.00, -0.30), Vector3(2.88, 4.45, -0.23),
	Vector3(3.31, 3.09, -0.03), Vector3(3.56, 2.07, 0.19),
	Vector3(3.28, 0.00, 0.00),
]

var skylight_ceiling := Vector3.ZERO
var skylight_surface := Vector3.ZERO
var skylight_patch := Vector3.ZERO


static func centerline() -> PackedVector3Array:
	return PackedVector3Array(ROUTE)


static func terrain_opening(x: float, z: float) -> bool:
	if x < -187.0 or x > -175.0 or z < -151.4 or z > -138.1:
		return false
	# Remove only the short threshold section of ground that crosses the player's route.
	# The tunnel's solid arch replaces it. The terrain farther into the ridge stays intact.
	return (absf(x - MOUTH.x) <= 3.55 and z <= -140.0 and z >= -148.7) \
		or Vector2(x, z).distance_squared_to(SHAFT) < 5.76


static func floor_at_z(z: float) -> float:
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i + 1]
		if z > b.z:
			return lerpf(a.y, b.y, clampf((z - a.z) / (b.z - a.z), 0.0, 1.0))
	return CHAMBER.y


static func protects_fall(pos: Vector3) -> bool:
	if pos.x < -216.0 or pos.x > -145.0 or pos.z > -137.0 or pos.z < -239.0:
		return false
	if pos.y > -27.0 or pos.y < CHAMBER.y - 21.0:
		return false
	if Vector2(pos.x - CHAMBER.x, pos.z - CHAMBER.z).length_squared() <= 33.0 * 33.0 and pos.y < CHAMBER.y + 28.0:
		return true
	var q := Vector2(pos.x, pos.z)
	for i in ROUTE.size() - 1:
		var front: Vector3 = ROUTE[i]
		var back: Vector3 = ROUTE[i + 1]
		var a := Vector2(front.x, front.z)
		var d := Vector2(back.x, back.z) - a
		var t := clampf((q - a).dot(d) / d.length_squared(), 0.0, 1.0)
		if q.distance_squared_to(a + d * t) < 7.3 * 7.3 and pos.y < lerpf(front.y, back.y, t) + 12.0:
			return true
	return false


func build(terrain: Terrain, light_layers: int) -> BeeCavePassage:
	name = "ContinuousBeeCaveTunnel"
	var floor_mat := Mats.snowy(Mats.stone_texture(), 0.28, 0.0, Color(0.46, 0.34, 0.22), false, 0.98, 0.80)
	var rock := Terrain.material()
	var cavern_rock := preload("res://scripts/bee_chamber_forms.gd").material()
	var floor_faces: Array[Vector3] = []
	var near_floor_faces: Array[Vector3] = []
	var wall_faces: Array[Vector3] = []
	var near_wall_faces: Array[Vector3] = []
	var stations := _stations()
	var rims: Array[PackedVector3Array] = []
	for i in stations.size():
		# Parallel cross-sections keep each floor quad planar at the gentle turns.
		rims.append(_ring(stations[i], Vector3.RIGHT, i))
	for i in rims.size() - 1:
		var a := rims[i]
		var b := rims[i + 1]
		var center := (stations[i] + stations[i + 1]) * 0.5
		var outside := center.z > -141.4
		var floor_buf: Array[Vector3] = near_floor_faces if outside else floor_faces
		var wall_buf: Array[Vector3] = near_wall_faces if outside else wall_faces
		_quad(floor_buf, a[-1], a[0], b[-1], b[0])
		for k in a.size() - 1:
			var m := (a[k] + a[k + 1] + b[k] + b[k + 1]) * 0.25
			if k >= 2 and k <= 9 and Vector2(m.x, m.z).distance_squared_to(SHAFT) < SHAFT_R * SHAFT_R:
				continue
			_quad(wall_buf, a[k], a[k + 1], b[k], b[k + 1])
	_surface("MouthFloor", near_floor_faces, floor_mat, 1 | light_layers, false)
	_surface("MouthRock", near_wall_faces, rock, 1 | light_layers)
	_surface("TunnelFloor", floor_faces, floor_mat, light_layers, false)
	# The last tunnel protrudes into the chamber so the outdoor cliff
	# surface can be seen from behind. Give it the cave’s own triplanar
	# stone and fit fractured visual footing along both outer cheeks.
	_surface("TunnelRock", wall_faces, cavern_rock, light_layers)
	_terminal_bedding(stations,rims,cavern_rock,light_layers)
	_chamber_underpinning(stations,cavern_rock,light_layers)
	var walkable: Array[Vector3] = near_floor_faces.duplicate()
	walkable.append_array(floor_faces)
	_add_collision(self, "ContinuousRampFloor", walkable, false)
	var shaft_base := floor_at_z(SHAFT.y)
	skylight_ceiling = Vector3(SHAFT.x, shaft_base + ROOF_H - 0.13, SHAFT.y)
	skylight_surface = Vector3(SHAFT.x, maxf(skylight_ceiling.y + 0.85, terrain.ground_y(SHAFT.x, SHAFT.y) + 0.16), SHAFT.y)
	skylight_patch = Vector3(SHAFT.x + 0.8, floor_at_z(SHAFT.y - 1.05) + 0.05, SHAFT.y - 1.05)
	_skylight_roof_joint(stations, rims, cavern_rock, light_layers)
	# Small localized practical lights keep the ramp readable without lighting the Bog globally.
	for index in [2, 4, 6]:
		var p: Vector3 = ROUTE[index]
		var lantern := HangingLantern.new().build(p + Vector3(2.6, 3.0, 0), 0.43, false)
		add_child(lantern)
		for vi in lantern.find_children("*", "VisualInstance3D", true, false):
			vi.layers = light_layers
		var glow := OmniLight3D.new()
		glow.position = p + Vector3(2.1, 2.1, 0)
		glow.light_cull_mask = light_layers
		glow.light_color = Color(1.0, 0.60, 0.27)
		glow.light_energy = 1.05
		glow.omni_range = 9.3
		add_child(glow)
	return self


## The whole-quad tunnel cut is wider than the fitted fissure sleeve.
## Close its jagged sky gaps with a short matching stone ring, not a cap
## across the daylight opening or a new collider over the walking lane.
func _skylight_roof_joint(stations: Array[Vector3], rims: Array[PackedVector3Array], rock: Material, mask: int) -> void:
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	for facet in BeeCaveDaylight.FACETS:
		var a := TAU * float(facet) / float(BeeCaveDaylight.FACETS)
		var edge := BeeCaveDaylight._rim_point(skylight_ceiling, skylight_surface, SHAFT_R * 0.89, 0, facet, 0.58)
		inner.append(edge)
		var x := SHAFT.x + cos(a) * 3.01
		var z := SHAFT.y + sin(a) * 3.15
		outer.append(Vector3(x, _joint_ceiling_y(stations, rims, x, z) - 0.095, z))
	var joint: Array[Vector3] = []
	for facet in inner.size():
		var next := (facet + 1) % inner.size()
		# Same underside winding as the arched shell when viewed from the ramp.
		_quad(joint, inner[facet], inner[next], outer[facet], outer[next])
	_surface("SkylightStoneJoint", joint, rock, mask, false)


func _joint_ceiling_y(stations: Array[Vector3], rims: Array[PackedVector3Array], x: float, z: float) -> float:
	for i in stations.size() - 1:
		if z <= stations[i].z and z >= stations[i + 1].z:
			var t := inverse_lerp(stations[i].z, stations[i + 1].z, z)
			var left := rims[i][2].lerp(rims[i + 1][2], t)
			for k in range(3, 13):
				var right := rims[i][k].lerp(rims[i + 1][k], t)
				if x <= right.x:
					return lerpf(left.y, right.y, clampf(inverse_lerp(left.x, right.x, x), 0.0, 1.0))
				left = right
			return left.y
	return floor_at_z(z) + ROOF_H


## The chamber's cylinder ends under the elevated tunnel, leaving the
## space below the rocky climb open where the high exit cuts its wall.
## A bedrock face joins the walkable tunnel base to the chamber's bank.
func _chamber_underpinning(stations: Array[Vector3], rock: Material, mask: int) -> void:
	var bank := CHAMBER.z + CHAMBER_R - 0.72
	var crest := Vector3.ZERO
	for i in stations.size() - 1:
		var a := stations[i]
		var b := stations[i + 1]
		if a.z >= bank and b.z <= bank:
			crest = a.lerp(b, (bank - a.z) / (b.z - a.z))
			break
	var faces: Array[Vector3] = []
	for i in 16:
		var x0 := lerpf(-8.0, 8.0, float(i)/16)
		var x1 := x0 + 1.0
		var a := _chamber_foot(crest, x0)
		var b := _chamber_foot(crest, x1)
		_quad(faces, a[0], a[1], b[0], b[1])
		_quad(faces, a[1], a[2], b[1], b[2])
	_surface("ChamberExitBedrock", faces, rock, mask)


static func _chamber_foot(crest: Vector3, x: float) -> PackedVector3Array:
	var side := 1.0 - smoothstep(5.0, 8.0, absf(x))
	var uneven := (0.23 * sin(x*1.68) + 0.14 * cos(x*3.55)) * side
	# The cap never intersects the ramp top or narrows the portal.
	return PackedVector3Array([
		Vector3(crest.x + x, CHAMBER.y - 1.15, crest.z - 1.15 + uneven),
		Vector3(crest.x + x, lerpf(CHAMBER.y + 1.0, crest.y - 2.20, side) + uneven, crest.z - 0.31 + uneven),
		Vector3(crest.x + x, lerpf(CHAMBER.y + 3.35, crest.y - 0.17, side), crest.z)
	])


func _terminal_bedding(stations: Array[Vector3], rims: Array[PackedVector3Array], rock: Material, mask: int) -> void:
	var bedding: Array[Vector3] = []
	for sign_side in [-1.0,1.0]:
		var right: bool = float(sign_side) > 0.0
		var lane: Array[PackedVector3Array] = []
		for i in stations.size():
			var at := stations[i]
			if at.z > -183.95:
				continue
			var rim := rims[i]
			var floor_point := rim[-1] if right else rim[0]
			var shoulder := rim[-2] if right else rim[1]
			var upper := rim[-3] if right else rim[2]
			var rise := smoothstep(0.0,2.2,-183.9-at.z)
			var end := smoothstep(0.05,1.7,at.z-ROUTE[-1].z)
			var weight := rise*lerpf(0.20,1.0,end)
			var j := float(i) + (13.0 if right else 0.0)
			var split := 0.74+0.26*sin(j*0.78)+0.17*cos(j*1.88)
			var out := Vector3(float(sign_side),0,0)
			var bottom := floor_point + out * (0.045+(1.15+split*0.78)*weight) - Vector3.UP*0.22
			var foot := floor_point + Vector3.UP*(0.10+0.12*weight) + out*(0.062+(0.91+split*0.56)*weight)
			var step := floor_point.lerp(shoulder,0.59+0.18*sin(j*0.52)) + out*(0.071+(0.61+split*0.40)*weight)
			var shelf := shoulder.lerp(upper,0.19+0.34*maxf(0.0,cos(j*0.80))) + out*(0.046+(0.23+split*0.32)*weight)
			var top := upper + out*(0.014+0.042*weight) + Vector3.UP*(0.14+0.10*sin(j*0.96))*weight
			lane.append(PackedVector3Array([bottom,foot,step,shelf,top]))
		for i in lane.size()-1:
			var a := lane[i]
			var b := lane[i+1]
			for k in a.size()-1:
				if right:
					_quad(bedding,a[k+1],b[k+1],a[k],b[k])
				else:
					_quad(bedding,a[k],b[k],a[k+1],b[k+1])
		if not lane.is_empty():
			var back := lane[-1]
			var origin := rims[-1]
			for k in back.size()-1:
				var y0 := back[k].y-stations[-1].y
				var y1 := back[k+1].y-stations[-1].y
				var seam0 := Vector3(origin[-1 if right else 0].x,stations[-1].y+y0,stations[-1].z)
				var seam1 := Vector3(seam0.x,stations[-1].y+y1,seam0.z)
				_quad(bedding,seam0,back[k],seam1,back[k+1])
	_surface("CavernTunnelRockBedding",bedding,rock,mask,false)


func _stations() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[i + 1]
		var count := maxi(1, ceili((a - b).length() / 0.78))
		for j in count:
			var t := float(j) / count
			var p := a.lerp(b, t)
			var run := a.z - b.z
			var m0 := _grade_at_station(i) * run
			var m1 := _grade_at_station(i + 1) * run
			var t2 := t * t
			var t3 := t2 * t
			p.y = (2.0 * t3 - 3.0 * t2 + 1.0) * a.y + (t3 - 2.0 * t2 + t) * m0 				+ (-2.0 * t3 + 3.0 * t2) * b.y + (t3 - t2) * m1
			points.append(p)
	points.append(ROUTE[-1])
	return points


func _grade_at_station(idx: int) -> float:
	if idx == 0 or idx == ROUTE.size() - 1:
		return 0.0
	var a: Vector3 = ROUTE[idx - 1]
	var b: Vector3 = ROUTE[idx]
	var c: Vector3 = ROUTE[idx + 1]
	var prev := (b.y - a.y) / absf(a.z - b.z)
	var next := (c.y - b.y) / absf(b.z - c.z)
	if signf(prev) != signf(next) or absf(prev * next) < 0.00001:
		return 0.0
	return (2.0 * prev * next) / (prev + next)


static func entrance_rim() -> PackedVector3Array:
	return _ring(ROUTE[0], Vector3.RIGHT, 0)


static func _ring(center: Vector3, right: Vector3, n: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var s := 1.0 + sin(float(n) * 0.43) * 0.035
	pts.append(center - right * HALF_W * s)
	pts.append(center - right * (HALF_W + 0.08) * s + Vector3.UP * 2.13)
	for i in 11:
		var a := PI - PI * float(i) / 10.0
		var uneven := sin(float(i) * 2.19 + float(n) * 0.48) * 0.11
		pts.append(center + right * (cos(a) * HALF_W * s + uneven) + Vector3.UP * (2.95 + sin(a) * (ROOF_H - 2.95) + uneven))
	pts.append(center + right * (HALF_W + 0.08) * s + Vector3.UP * 2.13)
	pts.append(center + right * HALF_W * s)
	# Decay the fracture before the existing terrain cut and daylight shaft.
	# Only the first few metres change; floor vertices and route do not move.
	var mouth_weight := smoothstep(-140.0, ROUTE[0].z, center.z)
	if mouth_weight > 0.0:
		for k in range(1, pts.size() - 1):
			pts[k] = pts[k].lerp(center + MOUTH_SECTION[k], mouth_weight)
	return pts


func _quad(arr: Array[Vector3], a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	arr.append_array([a, b, c, b, d, c])


func _surface(title: String, faces: Array[Vector3], material: Material, mask: int, collide := true) -> void:
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = title
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in faces:
		st.set_uv(Vector2(p.x + p.y * 0.42, p.z + p.y * 0.72) * 0.31)
		st.add_vertex(p)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = material
	m.layers = mask
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	body.add_child(m)
	if collide:
		_add_collision(body, title + "Shell", faces, true)
	add_child(body)


func _add_collision(parent: Node3D, title: String, faces: Array[Vector3], double_sided: bool) -> void:
	var owner := parent as StaticBody3D
	if owner == null:
		owner = StaticBody3D.new()
		owner.name = title
		parent.add_child(owner)
	var tris := ConcavePolygonShape3D.new()
	tris.backface_collision = double_sided
	tris.set_faces(PackedVector3Array(faces))
	var hit := CollisionShape3D.new()
	hit.shape = tris
	owner.add_child(hit)
