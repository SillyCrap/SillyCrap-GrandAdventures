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
# Keep the walkable apron, but start the stone sleeve at the recessed
# third cut in the ramp. The front part is open to the mountainside.
const ROCK_LIP_STATION := 3
const ROCK_LIP_Z := -136.5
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
	Vector3(-3.28, 0.00, 0.00), Vector3(-3.42, 1.86, 0.29),
	Vector3(-3.64, 2.64, 0.15), Vector3(-3.20, 3.08, 0.53),
	Vector3(-2.78, 3.26, -0.19), Vector3(-2.28, 3.92, -0.51),
	Vector3(-1.42, 4.02, -0.08), Vector3(-0.58, 4.71, 0.32),
	Vector3(0.36, 5.61, 0.38), Vector3(1.28, 5.19, -0.19),
	Vector3(2.06, 4.50, -0.52), Vector3(2.72, 4.40, 0.14),
	Vector3(3.26, 3.03, 0.02), Vector3(3.52, 1.82, 0.45),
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
	var cavern_rock := preload("res://scripts/bee_chamber_forms.gd").material()
	var floor_faces: Array[Vector3] = []
	var near_floor_faces: Array[Vector3] = []
	var wall_faces: Array[Vector3] = []
	var near_wall_faces: Array[Vector3] = []
	var visible_recess: Array[Vector3] = []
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
		# The dark seam in the exterior view sat where the indoor-only
		# mesh cut in. Leave a few metres of real interior rock visible
		# from the outside camera, without revealing the Queen's chamber.
		var wall_buf: Array[Vector3]
		if outside:
			wall_buf = near_wall_faces
		elif center.z > -153.3:
			wall_buf = visible_recess
		else:
			wall_buf = wall_faces
		_quad(floor_buf, a[-1], a[0], b[-1], b[0])
		if i < ROCK_LIP_STATION:
			continue
		for k in a.size() - 1:
			var m := (a[k] + a[k + 1] + b[k] + b[k + 1]) * 0.25
			if k >= 2 and k <= 9 and Vector2(m.x, m.z).distance_squared_to(SHAFT) < SHAFT_R * SHAFT_R:
				continue
			_quad(wall_buf, a[k], a[k + 1], b[k], b[k + 1])
	_surface("MouthFloor", near_floor_faces, floor_mat, 1 | light_layers, false)
	# A warm inner face follows the real bend of the ramp. The first
	# roof and floor retain their original shared layer and colliders.
	near_wall_faces.append_array(visible_recess)
	var throat := preload("res://scripts/cave_rock_finish.gd").profile("amber_mouth")
	_surface("MouthRock", near_wall_faces, throat, 1 | light_layers)
	_entrance_cuts(stations,rims,throat,1 | light_layers)
	_surface("TunnelFloor", floor_faces, floor_mat, light_layers, false)
	# The last tunnel protrudes into the chamber so the outdoor cliff
	# surface can be seen from behind. Give it the cave’s own triplanar
	# stone and fit fractured visual footing along both outer cheeks.
	_surface("TunnelRock", wall_faces, cavern_rock, light_layers)
	preload("res://scripts/visual/mineral_cuts.gd").passage(self, stations, rims, light_layers)
	_terminal_bedding(stations,rims,cavern_rock,light_layers)
	_chamber_underpinning(stations,cavern_rock,light_layers)
	var walkable: Array[Vector3] = near_floor_faces.duplicate()
	walkable.append_array(floor_faces)
	_add_collision(self, "ContinuousRampFloor", walkable, false)
	var shaft_base := floor_at_z(SHAFT.y)
	skylight_ceiling = Vector3(SHAFT.x, shaft_base + ROOF_H - 0.13, SHAFT.y)
	skylight_surface = Vector3(SHAFT.x, maxf(skylight_ceiling.y + 0.85, terrain.ground_y(SHAFT.x, SHAFT.y) + 0.16), SHAFT.y)
	skylight_patch = Vector3(SHAFT.x + 0.8, floor_at_z(SHAFT.y - 1.05) + 0.05, SHAFT.y - 1.05)
	_skylight_roof_joint(stations, rims, throat, light_layers)
	# Warm light bounces into the uneven roof above the inlet; it cannot
	# reach the boardwalk. The far end stays dark and cool with shaft light.
	var ledge_glow := OmniLight3D.new()
	ledge_glow.position = Vector3(-178.84, -27.63, -138.80)
	ledge_glow.light_color = Color(1.0, 0.61, 0.29)
	ledge_glow.light_energy = 0.84
	ledge_glow.omni_range = 5.7
	ledge_glow.omni_attenuation = 1.56
	ledge_glow.light_cull_mask = 1 | light_layers
	add_child(ledge_glow)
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


## Follow the actual first stations with short, staggered broken ledges.
## Their edges sink back into the parent faces. Stop before the skylight
## and leave the floor and collision envelope entirely with the passage.
func _entrance_cuts(stations: Array[Vector3], rims: Array[PackedVector3Array],
		finish: Material, mask: int) -> void:
	var faces: Array[Vector3] = []
	# Each tuple gives the near station, first/last rim indices and relief.
	for site: Vector4 in [Vector4(4,1,6,.35),Vector4(5,8,12,.39),Vector4(7,3,9,.36),
			Vector4(8,10,13,.42),Vector4(9,1,4,.33),Vector4(10,6,11,.28),Vector4(11,2,5,.39)]:
		var i := int(site.x)
		var last := PackedVector3Array()
		for k in range(int(site.y),int(site.z)+1):
			var edge := PackedVector3Array()
			var dist := minf(k-site.y,site.z-k)
			var gain := smoothstep(0.0,1.35,dist)
			var n := 3.7*i + k*2.13
			var start := rims[i][k]
			var end := rims[i+2][k]
			for t: float in [.0,.21,.41,.82,1.0]:
				var j := clampf(t+sin(n)*t*(1.0-t)*.57,0.,1.)
				var p := start.lerp(end,j)
				var center := stations[i].lerp(stations[i+2],j) + Vector3.UP*2.05
				var toward := (center-p).normalized()
				var raised := 0.0 if t == 0.0 or t == 1.0 else (1. if t == .41 else .66)
				p += toward * (raised*gain*(site.w+.13+.07*cos(n))-.13)
				edge.append(p)
			if not last.is_empty():
				for step in 4:
					_quad(faces,last[step],last[step+1],edge[step],edge[step+1])
			last = edge
	_surface("ThresholdLedges",faces,finish,mask,false)


static func _stations() -> Array[Vector3]:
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


static func _grade_at_station(idx: int) -> float:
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
	return _ring(_stations()[ROCK_LIP_STATION], Vector3.RIGHT, ROCK_LIP_STATION)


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
	# Hold the uneven ceiling farther back than the sidewall fracture so
	# the view into the mountain does not end on a second round arch.
	var side_weight := smoothstep(-140.0, ROCK_LIP_Z, center.z)
	var roof_weight := smoothstep(-145.6, ROCK_LIP_Z, center.z)
	if roof_weight > 0.0:
		for k in range(1, pts.size() - 1):
			var original := pts[k]
			var fractured: Vector3 = center + MOUTH_SECTION[k]
			var blend := roof_weight if k >= 3 and k <= 11 else side_weight
			pts[k] = original.lerp(fractured, blend)
			pts[k].x = lerpf(original.x, fractured.x, side_weight)
			pts[k].z = lerpf(original.z, fractured.z, side_weight)
	# Cut shallow faults across the first run. Keep the first rim exact,
	# nudge only overhead faces and return to the old shaft envelope.
	var bedding := (1.0 - smoothstep(-139.4, ROCK_LIP_Z, center.z)) * smoothstep(-146.2, -142.0, center.z)
	if bedding > 0.0:
		var shoulder_cut := 0.21 * sin(center.z * 1.57) + 0.29 * sin(center.z * 0.53 + .41)
		var ceiling_cut := 0.27 * sin(center.z * 1.17 + 0.45)
		for k in range(3, 12):
			var p := pts[k]
			p.y += bedding * (ceiling_cut * (0.55 + 0.45 * sin(k*1.49))
				+ shoulder_cut * (0.82 if k < 7 else -0.53))
			pts[k] = p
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
	st.index()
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
