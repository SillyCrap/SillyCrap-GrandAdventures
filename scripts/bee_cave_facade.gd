extends RefCounted
class_name BeeCaveFacade
## Fractured mountain bedding and an inset cave mouth.
## All trim is local art; BeeCavePassage owns the floor clearance.

static func add_to(parent: Node3D, terrain: Terrain, mouth: Vector3) -> void:
	var root := Node3D.new()
	root.name = "HoneySeamHeadwall"
	parent.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const COLS := 73
	var levels := PackedFloat32Array([-0.82, -0.05, 0.66, 1.22, 1.94, 2.49, 3.08, 3.63,
		4.13, 4.58, 5.05, 5.64, 6.31, 7.09, 7.88, 9.12, 10.6, 12.55, 15.62, 19.4, 24.1, 29.7])
	var face_grid := PackedVector3Array()
	face_grid.resize(COLS * levels.size())
	for row in levels.size():
		for col in COLS:
			var x := lerpf(-17.2, 18.1, float(col) / (COLS - 1))
			var h := levels[row] + sin(x * 0.52 + row * 1.31) * (0.11 + float(row) * 0.006)
			h += sin(x * 1.14 + row * 0.83) * (0.10 + 0.20 * smoothstep(4.2, 8.0, absf(x)))
			var y: float = mouth.y + h
			var z := _face_depth(terrain, mouth, x, h)
			face_grid[row * COLS + col] = Vector3(mouth.x + x, y, z)
	# Local rock ridges are authored in _face_depth; calm the outer terrain
	# join wherever the first intersection jumps between independent cliff ledges.
	for pass_index in 3:
		var settled := face_grid.duplicate()
		for row in range(1, levels.size() - 1):
			for col in range(1, COLS - 1):
				var i := row * COLS + col
				var at := face_grid[i]
				var sides := (face_grid[i - 1].z + face_grid[i + 1].z) * 0.5
				var below := face_grid[i - COLS]
				var above := face_grid[i + COLS]
				var mid := lerpf(below.z, above.z, inverse_lerp(below.y, above.y, at.y))
				var weight := smoothstep(3.9, 11.8, absf(at.x - mouth.x) + maxf(0.0, at.y - mouth.y - 5.3))
				at.z = lerpf(at.z, lerpf(sides, mid, 0.38), weight * (0.45 - pass_index * 0.045))
				settled[i] = at
		face_grid = settled

	for row in levels.size() - 1:
		for col in COLS - 1:
			var i := row * COLS + col
			_face_triangle(st, mouth, face_grid[i], face_grid[i + 1], face_grid[i + COLS])
			_face_triangle(st, mouth, face_grid[i + 1], face_grid[i + COLS + 1], face_grid[i + COLS])
	_join_tunnel(st, terrain, mouth)
	st.generate_normals()
	st.index()
	var headwall := MeshInstance3D.new()
	headwall.name = "FracturedApron"
	headwall.mesh = st.commit()
	var exterior := preload("res://scripts/visual/hive_granite.gd").finish(mouth)
	headwall.material_override = exterior
	headwall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(headwall)
	# Partly buried shaly toes continue the horizontal ledges into the path shoulders.
	for wing: float in [-1.0, 1.0]:
		for j in 5:
			var along := wing * (4.74 + float(j) * 1.74)
			var x := mouth.x + along
			var z := _face_depth(terrain, mouth, along, 0.30) + 0.22 + sin(j * 1.82 + wing) * 0.44
			var y := terrain.ground_y(x, z) - 0.54
			Kit.place(root, "rocks_b" if j % 2 == 0 else "rocks_c", Vector3(x, y, z),
				0.57 + j * 1.23, 2.12 + 0.39 * j, "", 0.51 + float(j % 2) * 0.19, exterior)

	# The stone carries most of the amber stain. Only a few of the thickest
	# trails stand proud of the rock, with tapered ends rather than straight tubes.
	var honey := StandardMaterial3D.new()
	honey.albedo_color = Color(0.89, 0.54, 0.115)
	honey.vertex_color_use_as_albedo = true
	honey.roughness = 0.26
	honey.emission_enabled = true
	honey.emission = Color(0.97, 0.47, 0.062)
	honey.emission_energy_multiplier = 0.155
	honey.clearcoat_enabled = true
	honey.clearcoat = 0.46
	honey.clearcoat_roughness = 0.29
	honey.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trail := SurfaceTool.new()
	trail.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lip: Vector3 in [
		Vector3(-3.78, 4.74, 2.01), Vector3(-4.42, 3.42, 2.39),
		Vector3(-5.46, 2.15, 1.31), Vector3(-7.06, 0.74, 0.94),
		Vector3(3.95, 4.48, 1.64), Vector3(4.87, 3.65, 2.34),
		Vector3(6.23, 1.75, 1.43), Vector3(8.02, 0.93, 0.95),
		Vector3(-1.12, 6.03, 0.64), Vector3(1.86, 5.78, 0.60)]:
		_add_honey_trail(trail, terrain, mouth, lip)
	# Uneven amber "teeth" on the natural arch, and a heavy tongue above the
	# existing side-channel inlet. Keep them away from the player capsule.
	for drip: Vector4 in [
		Vector4(-3.52, 4.90, 0.65, 0.15), Vector4(4.88, 3.83, 1.26, 0.25)]:
		_add_hanging_drop(trail,terrain,mouth,drip)
	# Porous comb collects on the sheltered low wall; the opposite face
	# takes mostly a vertical trickle rather than a mirror-image comb.
	_add_wax_pockets(trail,terrain,mouth,Vector2(-4.37,1.60),Vector2(1.65,1.36),19)
	_add_wax_pockets(trail,terrain,mouth,Vector2(4.38,3.30),Vector2(0.66,1.02),14)
	_add_bog_source(trail, terrain, mouth)
	_rim_seepage(trail)
	trail.generate_normals()
	trail.index()
	var runoff := MeshInstance3D.new()
	runoff.name = "Honey in the Fractures"
	runoff.mesh = trail.commit()
	runoff.material_override = honey
	runoff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(runoff)

	# Small bounced pools of amber on the stone toes only. The aperture keeps
	# its dark center and the existing interior light remains independent.
	for wing: float in [-1.0, 1.0]:
		var bounced_light := OmniLight3D.new()
		bounced_light.omni_range = 5.9
		bounced_light.omni_attenuation = 1.75
		bounced_light.light_color = Color(1.0, 0.52, 0.18)
		bounced_light.light_energy = 0.39 if wing < 0.0 else 0.62
		bounced_light.position = mouth + Vector3(wing * 4.2, 1.05, 2.18)
		root.add_child(bounced_light)


## Join the wet rock to the first ring of the existing bog feeder.
## No collision or gameplay water volume comes from this visual film.
static func _add_bog_source(st: SurfaceTool, terrain: Terrain, mouth: Vector3) -> void:
	var feed_path := preload("res://scripts/cave_honey_outflow.gd")
	var seam := feed_path.inlet(terrain,mouth)
	var first: Vector2 = feed_path.KNOTS[0]
	var final_y := seam[seam.size() >> 1].y
	const ROWS := 23
	var cols := seam.size()
	var rows := PackedVector3Array()
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var blend := smoothstep(0.72, 1.0, t)
		var x := lerpf(4.79, first.x, t) + sin(t * 7.0) * 0.13 * (1.0 - blend)
		var y := lerpf(mouth.y + 3.55, final_y, t)
		var face := _face_depth(terrain, mouth, x, y - mouth.y)
		var width := 0.095 + sin(t * PI) * 0.12 + t * 0.135
		for col in cols:
			var u: float = feed_path.SHOULDER[col]
			var film := Vector3(mouth.x+x+u*width,y,face+.054+(1.0-u*u)*.052)
			# Only blend the horizontal reach at the toe. Each strand
			# descends continuously to its own receiver on the bank.
			film.x = lerpf(film.x,seam[col].x,blend)
			film.z = lerpf(film.z,seam[col].z,blend)
			film.y = lerpf(mouth.y+3.55,seam[col].y,t)
			rows.append(seam[col] if row == ROWS-1 else film)
	st.set_smooth_group(0)
	for row in ROWS - 1:
		for col in cols - 1:
			var index := row * cols + col
			for j in [index,index+1,index+cols,index+cols,index+1,index+cols+1]:
				var bank := absf(feed_path.SHOULDER[j % cols])
				st.set_color(Color(1.0,0.88,0.64).lerp(Color(0.50,0.28,0.12), bank*0.65))
				st.set_uv(Vector2(float(j % cols) / (cols - 1), float(j / cols) / (ROWS - 1)))
				st.add_vertex(rows[j])


static func _add_honey_trail(st: SurfaceTool, terrain: Terrain, mouth: Vector3, lip: Vector3) -> void:
	const RINGS := 15
	const SIDES := 6
	var rows := PackedVector3Array()
	for row in RINGS:
		var t := float(row) / (RINGS - 1)
		var width := (0.12 + 0.08 * sin(lip.x * 2.91)) * (0.13 + 0.87 * sin(pow(t, 0.42) * PI))
		var x := lip.x + signf(lip.x) * t * 0.23 + sin(t * 5.0 + lip.x) * 0.10
		var h := lip.y - lip.z * t
		# Reach back to the rock, but never carve into/reduce the envelope of the portal.
		if _portal_edge(Vector3(x, h, 0.0)) < width + 0.11:
			return
		var z := _face_depth(terrain, mouth, x, h) + 0.06
		for col in SIDES:
			var az := TAU * float(col) / SIDES
			rows.append(mouth + Vector3(x + width * cos(az), h, z - mouth.z + width * 0.52 * sin(az)))
	for row in RINGS - 1:
		for col in SIDES:
			var a := row * SIDES + col
			var b := row * SIDES + (col + 1) % SIDES
			for i: int in [a, b, a+SIDES, b, b+SIDES, a+SIDES]:
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(float(i % SIDES) / SIDES, float(i / SIDES) / (RINGS - 1)))
				st.add_vertex(rows[i])


static func _add_hanging_drop(st: SurfaceTool, terrain: Terrain, mouth: Vector3, drip: Vector4) -> void:
	var anchor := _face_depth(terrain,mouth,drip.x,drip.y)
	const PROFILE := [1.00, 0.79, 0.53, 0.34, 0.29, 0.39, 0.49, 0.40, 0.06]
	const SIDES := 10
	var points := PackedVector3Array()
	for row in PROFILE.size():
		var u := float(row) / (PROFILE.size() - 1)
		var r: float = PROFILE[row] * drip.w
		var h := drip.y - u * drip.z
		var shoulder_z := _face_depth(terrain,mouth,drip.x,h)
		var face := lerpf(maxf(anchor - 0.04, shoulder_z + 0.10), anchor + 0.77, smoothstep(0.0,0.55,u))
		for side in SIDES:
			var a := TAU * float(side) / SIDES
			points.append(Vector3(mouth.x+drip.x+sin(u*2.65+drip.x)*u*0.10 + cos(a)*r,mouth.y+h,face+sin(a)*r*0.92))
	st.set_smooth_group(0)
	for row in PROFILE.size()-1:
		for side in SIDES:
			var a := row*SIDES+side
			var b := row*SIDES+(side+1)%SIDES
			for i in [a,b,a+SIDES,b,b+SIDES,a+SIDES]:
				st.set_color(Color(1.0,0.91,0.73).lerp(Color(0.84,0.59,0.30), float(i / SIDES) / (PROFILE.size()-1)))
				st.add_vertex(points[i])


static func _add_wax_pockets(st: SurfaceTool, terrain: Terrain, mouth: Vector3, center: Vector2, span: Vector2, seed: int) -> void:
	# Three scalloped rings per cell and individually varied rims. The comb
	# appears only where sticky wax has accumulated, never a wallpaper sheet.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	const HEX := 6
	const RATIOS := [1.0, 0.77, 0.56, 0.13]
	const LIP := [-0.032, 0.15, 0.098, -0.045]
	const WAX := [Color(0.56,0.46,0.29), Color(1.0,0.85,0.55), Color(0.67,0.43,0.23), Color(0.23,0.095,0.054)]
	for row in range(-3,4):
		for col in range(-3,4):
			var scatter := Vector2(rng.randf_range(-0.08,0.08),rng.randf_range(-0.07,0.07))
			var off := Vector2((float(col) + float(posmod(row,2))*0.5)*0.42,float(row)*0.36) + scatter
			if (off / span).length_squared() > rng.randf_range(0.73,1.09):
				continue
			var pt := center + off
			var radius := rng.randf_range(0.17,0.29)
			var squash := rng.randf_range(0.79, 1.23)
			var rim_yaw := rng.randf_range(-0.10, 0.10)
			if _portal_edge(Vector3(pt.x,pt.y,0.0)) < radius + 0.26:
				continue
			var embed := _face_depth(terrain,mouth,pt.x,pt.y)
			# Pocket walls follow local slope; avoid hovering in a concave seam.
			var approx_zx := (_face_depth(terrain,mouth,pt.x+radius,pt.y)-_face_depth(terrain,mouth,pt.x-radius,pt.y))*0.5
			var approx_zy := (_face_depth(terrain,mouth,pt.x,pt.y+radius)-_face_depth(terrain,mouth,pt.x,pt.y-radius))*0.5
			if absf(approx_zx) + absf(approx_zy) > 0.34:
				continue
			var points := PackedVector3Array()
			for layer in RATIOS.size():
				for corner in HEX:
					var a := TAU*float(corner)/HEX + 0.52 + rim_yaw
					var waviness := 1.0 + 0.08 * sin(corner * 2.22 + pt.x)
					var cx: float = cos(a) * RATIOS[layer] * waviness
					var cy: float = sin(a) * RATIOS[layer] * squash * waviness
					points.append(Vector3(mouth.x+pt.x+cx*radius,mouth.y+pt.y+cy*radius,embed+cx*approx_zx+cy*approx_zy+LIP[layer]))
			st.set_smooth_group(-1)
			for layer in RATIOS.size()-1:
				for side in HEX:
					var a := layer*HEX+side
					var b := layer*HEX+(side+1)%HEX
					for i in [a,a+HEX,b,b,a+HEX,b+HEX]:
						st.set_color(WAX[i / HEX])
						st.add_vertex(points[i])


static func _face_triangle(st: SurfaceTool, mouth: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Clip exactly where the clear tunnel opening crosses a stone facet, instead
	# of throwing away a full triangle and leaving sawteeth round the opening.
	var triangle: Array[Vector3] = [a, c, b]
	var edge: Array[Vector3] = []
	for i in 3:
		var v := triangle[i]
		var next := triangle[(i + 1) % 3]
		var dv := _portal_edge(v - mouth)
		var dn := _portal_edge(next - mouth)
		if dv >= 0.0:
			edge.append(v)
		if (dv < 0.0) != (dn < 0.0):
			edge.append(v.lerp(next, clampf(dv / (dv - dn), 0.0, 1.0)))
	# The previous full-height patch hid against a single tall wall. With
	# the new foothills exposed, taper this local outcrop instead of leaving
	# a flat-topped, vertical backdrop floating in front of the rock behind it.
	var crown_edge: Array[Vector3] = []
	for i in edge.size():
		var v := edge[i]
		var following := edge[(i+1) % edge.size()]
		var dv := _outcrop_edge(v-mouth)
		var dn := _outcrop_edge(following-mouth)
		if dv >= 0.0:
			crown_edge.append(v)
		if (dv < 0.0) != (dn < 0.0):
			crown_edge.append(v.lerp(following,clampf(dv/(dv-dn),0.0,1.0)))
	for i in range(1, crown_edge.size() - 1):
		for v: Vector3 in [crown_edge[0], crown_edge[i], crown_edge[i + 1]]:
			st.set_uv(Vector2(v.x + v.y * 0.28, v.z + v.y * 0.35) * 0.29)
			st.add_vertex(v)


## Roll the cut stone back to the exact edge of the walkable shell.
## Keep this in the headwall surface. The passage owns all collision.
static func _join_tunnel(st: SurfaceTool, terrain: Terrain, mouth: Vector3) -> void:
	var rim := BeeCavePassage.entrance_rim()
	var last := PackedVector3Array()
	for i in rim.size():
		var q := rim[i] - mouth
		var outward := Vector3(q.x, maxf(0.0,q.y - 2.40) * 1.30, 0).normalized()
		var ridge := rim[i] + outward * (0.38 + 0.20*sin(i*1.74))
		ridge.z += 0.24 + 0.53*cos(i*2.21)
		var end := q + outward * (1.30 + 0.34*cos(i*3.57))
		var embed := _face_depth(terrain,mouth,end.x,end.y) - 0.26
		var edge := Vector3(mouth.x+end.x,mouth.y+end.y,embed)
		if i == 0 or i == rim.size()-1:
			edge.y -= 0.60
			ridge.y -= 0.38
		var row := PackedVector3Array([rim[i],ridge,edge])
		if i > 0:
			for j in 2:
				st.set_smooth_group(-1)
				for v: Vector3 in [last[j],last[j+1],row[j],row[j],last[j+1],row[j+1]]:
					st.set_uv(Vector2(v.x+v.y*0.28,v.z+v.y*0.35)*0.29)
					st.add_vertex(v)
			# An offset joint passes through each exposed cheek into the
			# existing cut. Vary the projection along the strike, leaving
			# the original join underneath to seal all the narrow splits.
			if i >= 2 and i <= 13:
				_slab(st, mouth, last, row, i)
		last = row


static func _slab(st: SurfaceTool, mouth: Vector3, left: PackedVector3Array,
		right: PackedVector3Array, index: int) -> void:
	var depth := 0.33 + 0.18 * sin(index * 2.04) + (0.38 if index in [6,7,9,10] else 0.0)
	var previous := PackedVector3Array()
	for j in 5:
		var t: float = [0.0,0.095,0.39,0.89,1.0][j]
		var lift: float = [-0.14,0.74,1.0,0.86,-0.14][j]
		var inner := left[0].lerp(right[0], t)
		var crest := left[1].lerp(right[1], t)
		var outer := left[2].lerp(right[2], t)
		var push := Vector3.BACK * depth * lift
		var line := PackedVector3Array([
			inner + Vector3.FORWARD * 0.06,
			inner.lerp(crest, 0.44) + push * 0.81,
			crest + push,
			crest.lerp(outer, 0.78) + push * 0.57,
			outer + Vector3.FORWARD * 0.14,
		])
		if j > 0:
			for k in 4:
				for v: Vector3 in [previous[k],previous[k+1],line[k],line[k],previous[k+1],line[k+1]]:
					st.set_uv(Vector2(v.x-mouth.x,v.y-mouth.y))
					st.add_vertex(v)
		previous = line


## Weld a broad root into each selected roof edge, then narrow it to a
## reflective droplet. The lowest tips stay well above the travel lane.
static func _rim_seepage(st: SurfaceTool) -> void:
	var rim := BeeCavePassage.entrance_rim()
	const SIDES := 6
	const WIDTHS := [1.0,0.84,0.32,0.18,0.38,0.09]
	const DOWN := [-0.16,0.05,0.33,0.78,0.93,1.0]
	for cut: Vector3 in [Vector3(3.71,.52,.13),Vector3(4.31,.38,.08),Vector3(4.81,.73,.14),
			Vector3(5.24,1.04,.14),Vector3(5.50,.57,.08),Vector3(5.82,.38,.09),
			Vector3(6.42,.65,.11),Vector3(7.91,.41,.08),Vector3(8.33,.64,.16),
			Vector3(9.64,.79,.11),Vector3(10.24,1.07,.13),Vector3(10.62,.52,.10),
			Vector3(11.1,.28,.092)]:
		var i := int(cut.x)
		var source := rim[i].lerp(rim[i+1],cut.x-i)
		var prev := PackedVector3Array()
		st.set_smooth_group(0)
		for row in WIDTHS.size():
			var ring := PackedVector3Array()
			for k in SIDES:
				var a := k * TAU / SIDES
				var offset: Vector3 = Vector3(cos(a)*1.27,0.0,sin(a)) * (cut.z * WIDTHS[row])
				ring.append(source + offset + Vector3.DOWN*(cut.y*DOWN[row]))
			if row > 0:
				for k in SIDES:
					var next := (k+1)%SIDES
					for point: Vector3 in [prev[k],ring[k],prev[next],prev[next],ring[k],ring[next]]:
						st.set_color(Color(1.,.84,.49) if row < 4 else Color(1.,1.,.88))
						st.set_uv(Vector2(point.x,point.y))
						st.add_vertex(point)
			prev = ring


static func _outcrop_edge(p: Vector3) -> float:
	var wing := absf(p.x + 0.65)
	var shoulder := 1.0 - smoothstep(4.0,18.0,wing)
	var cap := 2.25 + 13.6 * shoulder + sin(p.x * 0.42 - 0.80) * 2.51 \
		+ sin(p.x * 1.19) * 0.61 + sin(p.x * 2.49 - 0.8) * 0.54 * shoulder
	return cap - p.y


static func _portal_edge(m: Vector3) -> float:
	# Signed distance to the same irregular cross-section that the wall uses.
	# Extend the bottom of the cut below the floor so no lip crosses the ramp.
	if absf(m.x) > 5.0 or m.y > 7.0:
		return maxf(absf(m.x) - 4.0, m.y - 6.0)
	var q := Vector2(m.x, m.y + mouth_floor_offset())
	var distance_sq := INF
	var inside := false
	var profile := BeeCavePassage.MOUTH_SECTION
	for i in profile.size():
		var a := Vector2(profile[i].x, profile[i].y)
		var j := (i + 1) % profile.size()
		var b := Vector2(profile[j].x, profile[j].y)
		if i == 0 or i == profile.size() - 1:
			a.y = -2.0
		if j == 0 or j == profile.size() - 1:
			b.y = -2.0
		var side := b - a
		var near := a + side * clampf((q - a).dot(side) / side.length_squared(), 0.0, 1.0)
		distance_sq = minf(distance_sq, q.distance_squared_to(near))
		if (a.y > q.y) != (b.y > q.y) and q.x < a.x + (q.y - a.y) * side.x / side.y:
			inside = not inside
	return sqrt(distance_sq) * (-1.0 if inside else 1.0) - 0.18


static func mouth_floor_offset() -> float:
	return BeeCavePassage.MOUTH.y - BeeCavePassage.ROUTE[0].y


static func _face_depth(terrain: Terrain, mouth: Vector3, x: float, h: float) -> float:
	var world_x := mouth.x + x
	var world_y := mouth.y + h
	var near := mouth.z + 1.2
	var behind := near - 27.6
	for j in 25:
		var z := near - (float(j) + 1.0) * 1.15
		if terrain.ground_y(world_x, z) > world_y:
			var lo := z
			var hi := z + 1.15
			for k in 5:
				var at := (lo + hi) * 0.5
				if terrain.ground_y(world_x, at) > world_y:
					lo = at
				else:
					hi = at
			behind = (lo + hi) * 0.5
			break
	var seam_shift := cos(x * 0.52 + h * 0.78) * 0.53 + sin(x * 1.38 - h * 0.91) * 0.23
	var bands := sin(h * 1.77 + x * 0.24) * 0.40 + sin(h * 0.68 + 0.55) * 0.36
	var asymmetric := 1.0 - smoothstep(4.35, 14.4, absf(x + h * 0.12))
	var fade := 1.0 - smoothstep(5.25, 13.4, h)
	# Thick uneven fins draw the shoulders into the same inclined strata as the
	# mountain. Keep the deepest recesses in between, not along a straight rim.
	var west := exp(-pow((x + 4.9 + h * 0.30) / 2.1, 2.0)) * exp(-pow((h - 2.3) / 4.7, 2.0))
	var east := exp(-pow((x - 4.8 - h * 0.26) / 2.3, 2.0)) * exp(-pow((h - 2.6) / 4.4, 2.0))
	var toe := exp(-pow((x + 8.6 + h * 0.3) / 3.2, 2.0)) * exp(-pow(h / 2.1, 2.0))
	var crack := pow(absf(sin(x * 0.86 + h * 0.31)), 4.0)
	var relief := (west * 2.12 + east * 1.65 + toe * 1.38) * (0.71 + crack * 0.48)
	var crown := exp(-pow((h - 6.6 - x * 0.16) / 1.15, 2.0)) * exp(-pow(x / 6.2, 2.0))
	var teeth := (0.46 + 0.54 * absf(sin(x * 1.31 + 0.34))) * crown * 1.02
	# Short dipping shelves interrupt the flat shoulders without touching the rim.
	var shoulder_mask := smoothstep(3.25, 4.8, absf(x)) * (1.0 - smoothstep(8.0, 12.8, absf(x)))
	var bedding := h + x * 0.23 + sin(x * 0.59) * 0.21
	var ledges := exp(-pow((bedding - 2.6) / 0.35, 2.0)) * 0.57 \
		+ exp(-pow((bedding - 5.6) / 0.52, 2.0)) * 0.84 \
		- exp(-pow((bedding - 4.22) / 0.43, 2.0)) * 0.44
	# From the concept: three long broken cliff columns hang across the
	# shoulder, all from the same bedding. Keep the tall faces above the
	# airway while the side joints run down to the bank.
	var splits := 0.0
	for joint: Vector4 in [
			Vector4(-12.2, -0.11, 0.44, 1.14), Vector4(-8.1, 0.17, 0.38, 1.68),
			Vector4(-4.10, -0.08, 0.40, 1.47), Vector4(-0.9, 0.20, 0.44, 1.61),
			Vector4(2.7, -0.13, 0.43, 1.84), Vector4(6.7, 0.14, 0.40, 1.82),
			Vector4(10.9, 0.08, 0.57, 1.30)]:
		var jaw := joint.x + joint.y*h + sin(h*0.58+joint.x)*0.33
		var cross_section := x - jaw
		var width := joint.z * (0.87 + sin(h*0.91+joint.x)*0.22)
		var trough := exp(-pow(cross_section / width, 2.0)) * joint.w
		var bevel := exp(-pow((cross_section - width*1.85) / (width*1.28), 2.0)) * joint.w * 0.34
		var below_crown := smoothstep(3.78, 6.4, h) if absf(joint.x) < 3.0 else 1.0
		splits += (bevel-trough)*below_crown
	var split := 0.63 * sin(x * 0.73 - h * 0.55) * sin(h * 1.85 + x * 0.68)
	var strata := tanh(sin(bedding * 2.05 + x * 0.11) * 3.2) * 0.27
	var stone_front := BeeCavePassage.ROCK_LIP_Z - 0.25 - maxf(h, 0.0) * 0.20 \
		+ seam_shift * 0.76 + bands * 0.61 + relief * 0.66 + teeth * 0.75 \
		+ (ledges + split + strata) * shoulder_mask
	var crown_weight := 1.0 - smoothstep(7.0, 12.5, h)
	var cliff_join := behind - 0.94
	# Sink the high surfaces into the actual heightfield so the rock crown
	# is a continuation of the mountainside, not a second silhouette.
	var seam_mask := (1.0 - smoothstep(10.0, 16.5, absf(x))) * (1.0 - smoothstep(11.0, 16.0, h))
	return lerpf(cliff_join, stone_front, asymmetric * minf(fade, crown_weight)) + splits * seam_mask



# The indoor shelves and Queen's court share one dry stone instance.
static var _inner_stone: ShaderMaterial


static func stone_material() -> ShaderMaterial:
	if _inner_stone:
		return _inner_stone
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 stone_at;
void vertex() { stone_at = VERTEX; }
float grain3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 taps = vec4(dot(i, vec3(127.1, 311.7, 73.6)));
	taps += vec4(0.0, 127.1, 311.7, 438.8);
	vec4 lo = fract(sin(taps) * 43758.5453);
	vec4 hi = fract(sin(taps + 73.6) * 43758.5453);
	vec4 v = mix(lo, hi, f.z);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}
void fragment() {
	vec3 p = stone_at;
	float rockgrain = grain3(p * 2.8) * 0.22 + grain3(p * 7.2) * 0.13 + grain3(p * 0.46) * 0.33;
	float height_bands = p.y * 0.72 + p.x * 0.16 + (grain3(p * 0.30) - 0.5) * 1.24;
	float seamline = pow(1.0 - abs(sin(height_bands * 3.14)), 3.4) * 0.28;
	float grain = clamp(0.32 + rockgrain - seamline, 0.0, 1.0);
	vec3 slate = vec3(0.185, 0.165, 0.149);
	vec3 warm_shelf = vec3(0.56, 0.49, 0.39);
	vec3 shale = mix(slate, warm_shelf, grain);
	float lichen = smoothstep(0.65, 0.83, grain3(p * 0.54)) * 0.32;
	ALBEDO = mix(shale, vec3(0.32, 0.28, 0.21), lichen);
	ROUGHNESS = mix(0.97, 0.76, grain);
}
"""
	_inner_stone = ShaderMaterial.new()
	_inner_stone.shader = sh
	return _inner_stone
