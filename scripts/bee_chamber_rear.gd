extends RefCounted
## An optional high route to the old bee-keepers' shelves. Keeps the Queen's
## walking ribbon and turtle completely separate.

const GEO := preload("res://scripts/bee_chamber_terraces.gd")
const SALVAGE := preload("res://scripts/queen_bridge_skin.gd")
const FRACTURE := preload("res://scripts/bee_chamber_rock.gd")
const FIRST := Vector3(1.0, 7.92, -15.66)
const BACK := Vector3(-8.95, 8.34, -20.67)
const FIRST_STEP := Vector3(1.85, 7.92, -14.61)
const FAR_START := Vector3(-1.04, 7.92, -16.42)
const FAR_STEP := Vector3(-7.50, 8.34, -19.96)
const WIDTH := 1.96
const SHAPE := [
	Vector2(0.98,0.05), Vector2(0.85,0.55), Vector2(0.44,0.92), Vector2(-0.13,1.02),
	Vector2(-0.68,0.77),Vector2(-1.02,0.34),Vector2(-1.05,-0.22),Vector2(-0.63,-0.77),
	Vector2(-0.12,-0.98),Vector2(0.44,-0.85),Vector2(0.89,-0.53),
]
const BASALT := Color(0.40, 0.37, 0.32)
const GRAIN := Color(0.44, 0.29, 0.16)
const HEMP := Color(0.54, 0.40, 0.24)


static func dress(parent: Node3D, center: Vector3, junction: Vector3) -> void:
	var root := StaticBody3D.new()
	root.name = "RearBeeKeeperWalk"
	root.position = center
	parent.add_child(root)
	var rock := GEO._surface()
	var timber := GEO._surface()
	var boards := SALVAGE._surface()
	var ties := SALVAGE._surface()
	var floor := PackedVector3Array()
	_shelf(rock, floor, FIRST, Vector2(3.17, 2.72), 2)
	_shelf(rock, floor, BACK, Vector2(4.10, 2.95), 9)
	var start := junction - Vector3.UP * 0.031
	_span(root, timber, floor, start, FIRST_STEP, 0.18, 4, boards, ties)
	_span(root, timber, floor, FAR_START, FAR_STEP, 0.26, 15, boards, ties)
	# Behind the lookout, irregular buttresses make it feel cut out of a ledge instead
	# of floating as a room on a bridge. Keep the fronts open to the lake and turtle.
	_outcrop(rock, BACK + Vector3(-2.76, -0.23, -1.23), Vector3(0.91, 4.45, 0.74), 5)
	_outcrop(rock, BACK + Vector3(-3.64, -0.42, -1.85), Vector3(0.76, 4.12, 0.65), 22)
	_outcrop(rock, BACK + Vector3(2.04, -0.48, -1.94), Vector3(0.92, 4.60, 0.81), 31)
	_outcrop(rock, FIRST + Vector3(0.51, -0.55, -1.30), Vector3(1.24, 2.56, 0.90), 17)
	for p in [FIRST + Vector3(-0.4, 0.02, 1.4), FIRST + Vector3(1.91,0.02,-0.72),
			BACK + Vector3(-2.23,0.02,0.93), BACK + Vector3(-2.51,0.02,-0.78),
			BACK + Vector3(1.66,0.02,0.85), BACK + Vector3(1.43,0.02,-1.43)]:
		_fungi(rock, p, int(absf(p.x * 25.0)))
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = false
	shape.set_faces(floor)
	var walk := CollisionShape3D.new()
	walk.name = "ContinuousRearWalk"
	walk.shape = shape
	root.add_child(walk)
	GEO._finish(root, rock, "MossShelvesAndCaveRecess", true)
	GEO._finish(root, timber, "HempBridges", false)
	SALVAGE._finish(root, boards, SALVAGE._timber_finish(), "ReclaimedRearTreads")
	var hemp := Mats.fiber_finish(true).duplicate() as StandardMaterial3D
	hemp.vertex_color_use_as_albedo = true
	hemp.normal_scale = 0.78
	SALVAGE._finish(root, ties, hemp, "RetiedRearHandlines")
	_worn_shelves(root)
	_station(root, junction + Vector3(1.17, 0.0, -0.75), "OLD HIVE", 0.19, false)
	_station(root, FIRST + Vector3(1.92, 0.01, -0.59), "", 0.5, true)
	_station(root, BACK + Vector3(-2.34, 0.04, -0.68), "OLD HIVE", -0.34, true)


static func _shelf(geo: SurfaceTool, floor: PackedVector3Array, at: Vector3, radius: Vector2, key: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for layer in 5:
		var ring := PackedVector3Array()
		var width: float = [0.63, 0.73, 0.84, 0.96, 1.0][layer]
		var dy: float = [-at.y + 0.12, -at.y * 0.71, -at.y * 0.32, -0.47, 0.0][layer]
		for j in SHAPE.size():
			var rim: Vector2 = SHAPE[j]
			# Cut back the landing faces toward each uphill bridge. The
			# next shelf must not stick up through the lower plank run.
			if key == 2 and rim.y > 0.0:
				rim.y *= 0.62
			if key == 9 and rim.x > 0.0:
				rim.x *= 0.55
				if rim.y > 0.0:
					rim.y *= 0.82
			var wobble := sin(float(key + j * 5 + layer * 3) * 1.63)
			var uneven := 0.0 if layer == 4 else 0.22 + wobble * 0.29
			ring.append(at + Vector3(rim.x * radius.x * width + wobble * 0.16, dy - uneven * 0.52,
				rim.y * radius.y * width - wobble * 0.13))
		rings.append(ring)
	for layer in 4:
		for i in SHAPE.size():
			var j := (i+1) % SHAPE.size()
			var stone := BASALT.darkened(0.36 - float(layer) * 0.067)
			var tint := stone.lerp(Color(0.53,0.44,0.32), 0.18 + 0.15 * sin(float(i) * 5.3 + key))
			FRACTURE.panel(geo, rings[layer][j], rings[layer][i], rings[layer+1][j], rings[layer+1][i],
				at, tint, key * 107 + layer * 17 + i, 0.63 if layer < 3 else 0.17)
	for i in SHAPE.size():
		var j := (i + 1) % SHAPE.size()
		var a: Vector3 = rings[4][i]
		var b: Vector3 = rings[4][j]
		GEO._tri(geo, at, a, b, BASALT.lerp(Color(0.32,0.39,0.18),0.30 + 0.16 * sin(i*2.1)))
		_floor_tri(floor, at, a, b)
		var edge := at.lerp((a+b)*0.5,0.81)
		edge.y = at.y + 0.008
		if i % 2 == 0:
			GEO._moss(geo, edge, 0.31 + 0.22 * absf(sin(float(i + key))), Color(0.29,0.36,0.17), key + i)


static func _outcrop(geo: SurfaceTool, at: Vector3, size: Vector3, key: int) -> void:
	var beds: Array[PackedVector3Array] = []
	for layer in 4:
		var ring := PackedVector3Array()
		for i in 6:
			var angle := float(i) * TAU / 6.0
			var rake := 0.17 * sin(key * 0.81 + i * 2.11)
			var width: float = [1.0, 0.93, 0.78, 0.63][layer]
			var h: float = [0.0, 0.26, 0.56, 0.77][layer]
			var point := Vector3(cos(angle)*size.x,sin(i*3.3+key)*0.14,sin(angle)*size.z)
			point.x = point.x * (width+rake) + sin(key+0.2)*h*0.43
			point.y += size.y * h * (0.94 + sin(i*2.25+key)*0.16)
			point.z = point.z * (width+rake) + cos(key+0.2)*h*0.41
			ring.append(at+point)
		beds.append(ring)
	for layer in 3:
		for i in 6:
			var j := (i+1)%6
			var shade := BASALT.darkened(0.11 + 0.22 * absf(sin(i * 2.82 + key + layer * 0.38)))
			FRACTURE.panel(geo,beds[layer][i],beds[layer][j],beds[layer+1][i],beds[layer+1][j],
				at,shade,key*31+layer*9+i,0.28)
	for i in 6:
		var j := (i+1)%6
		GEO._tri(geo,at+Vector3.UP*(size.y*0.94),beds[3][i],beds[3][j],BASALT.darkened(0.07*i/6.0))


static func _floor_tri(floor: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (c-a).cross(b-a).y >= 0.0:
		floor.append_array(PackedVector3Array([a,b,c]))
	else:
		floor.append_array(PackedVector3Array([a,c,b]))


static func _span(body: StaticBody3D, timber: SurfaceTool, floor: PackedVector3Array, a: Vector3, b: Vector3, sag: float, seed_: int, boards: SurfaceTool, ties: SurfaceTool) -> void:
	var run := Vector3(b.x-a.x,0,b.z-a.z).normalized()
	var wing := run.cross(Vector3.UP)
	var steps := maxi(11,ceili(a.distance_to(b)/0.34))
	var centers := PackedVector3Array()
	for k in steps + 1:
		var t := float(k) / steps
		var dip := sin(PI * t)
		var at := a.lerp(b,t) - Vector3.UP * (sag * dip * dip)
		# The last boards and stone shelf share a flat elevation through
		# their overlap, so neither direction has an invisible step.
		at.y = lerpf(at.y,b.y,smoothstep(0.64,0.86,t))
		if seed_ != 4:
			at.y = lerpf(a.y,at.y,smoothstep(0.18,0.38,t))
		centers.append(at)
	for k in steps:
		var near := centers[k]
		var far := centers[k+1]
		var along := (far-near).normalized()
		var frame := Basis(wing, wing.cross(along), -along)
		var pt := (near+far)*0.5
		var wig := sin(float(k * 7 + seed_) * 1.48)
		var half_plank := WIDTH * 0.50 - 0.025 + wig * 0.034
		SALVAGE._plank(boards, pt - Vector3.UP * 0.013 + wing * (wig * 0.042), frame,
			half_plank, near.distance_to(far), seed_ * 103 + k * 19)
		if k % 8 == 3:
			var repair := pt + wing * (half_plank - 0.12) * (1.0 if k % 2 == 0 else -1.0)
			SALVAGE._bar(boards, repair - run * 0.23, repair + run * 0.29, 0.12, 0.035,
				Color(0.91,0.72,0.49))
		var lo := wing * WIDTH * 0.50
		_floor_tri(floor,near-lo,far-lo,near+lo)
		_floor_tri(floor,near+lo,far-lo,far+lo)
		for s in [-1.0,1.0]:
			var offset := lo * float(s)
			GEO._tube(timber,near+offset-Vector3.UP*0.13,far+offset-Vector3.UP*0.13,0.036,HEMP.darkened(0.16),5)
			var top := 0.77 + 0.06 * sin(float(k) * 0.34)
			var next_top := 0.77 + 0.06 * sin(float(k+1) * 0.34)
			var upper := near+offset+Vector3.UP*top
			var next_upper := far+offset+Vector3.UP*next_top
			SALVAGE._stick(ties,upper,next_upper,0.033,6,HEMP.lightened(0.26) if k % 8 in [2,3] else HEMP)
			if k % 8 == 2 or k == steps-2:
				SALVAGE._knot(ties, upper, 0.051, k+seed_)
			if k % 3 == 1:
				GEO._tube(timber,near+offset-Vector3.UP*0.13,near+offset+Vector3.UP*top,0.018,HEMP.darkened(0.13),5)
			# Solid player guards only on the actual rope edges, never across the branch.
			if k == 0 or k == steps - 1 or k % 3 == 2:
				GEO._tube(timber,near+offset-Vector3.UP*0.27,near+offset+Vector3.UP*(top+0.16),0.081 if k == 0 or k==steps-1 else 0.052,GRAIN,6)
			if seed_ != 4 or k >= 5: # Keep the junction clear of even the side guards.
				_edge_guard(body, near+offset, far+offset)

# Dirt tracked between worn landings. These thin decals sit on the already flat
# caps and never enter the geometry or collision math of either shelf.
static func _worn_shelves(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tracks := [[FIRST_STEP, Vector3(0.85,FIRST.y,-15.42), FAR_START],
		[FAR_STEP, Vector3(-8.25,BACK.y,-20.38), BACK, Vector3(-10.32,BACK.y,-20.40)]]
	var row := 0
	for track: Array in tracks:
		var start := row
		for j in track.size()-1:
			var a: Vector3 = track[j]
			var b: Vector3 = track[j+1]
			var axis := (b-a).normalized()
			var shoulder := axis.cross(Vector3.UP)
			var count := maxi(3,ceili(a.distance_to(b)*9.0))
			for i in count+1:
				var t := float(i)/count
				var point := a.lerp(b,t) + Vector3.UP*0.015
				var width := 0.48 + 0.10 * sin(float(row)*0.84) + 0.06*cos(float(row)*0.35)
				var trail_end := smoothstep(0.0,0.22,t) if j == 0 else 1.0
				if j == track.size()-2:
					trail_end *= 1.0-smoothstep(0.76,1.0,t)
				for lane in [-1.0,-0.63,0.0,0.63,1.0]:
					st.set_uv(Vector2(lane, float(row)*0.11))
					st.set_color(Color(1,1,1,trail_end))
					st.add_vertex(point + shoulder*float(lane)*width + axis*sin(float(row)*0.72)*float(lane)*0.037)
				row += 1
		for r in range(start,row-1):
			for lane in 4:
				var i := r*5+lane
				for corner in [i,i+1,i+5,i+1,i+6,i+5]:
					st.add_index(corner)
	st.generate_normals()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;
void fragment() {
	vec2 p=UV*vec2(31.0,21.0);
	float fleck=fract(sin(dot(floor(p),vec2(23.140,11.79)))*17361.41);
	float worn=0.60+0.22*sin(p.y*0.58+p.x*0.14)+0.18*sin(p.y*0.23-p.x*0.62);
	float edge=1.0-smoothstep(0.41,1.0,abs(UV.x)+0.11*(fleck-0.5));
	ALBEDO=mix(vec3(0.12,0.074,0.039),vec3(0.29,0.191,0.091),worn*0.68+fleck*0.21);
	ROUGHNESS=0.97;
	SPECULAR=0.18;
	ALPHA=edge*COLOR.a*0.72;
}
"""
	var finish := ShaderMaterial.new()
	finish.shader = shader
	var trail := MeshInstance3D.new()
	trail.name = "BootWornStoneTransitions"
	trail.mesh = st.commit()
	trail.material_override = finish
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(trail)


static func _edge_guard(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var shape := BoxShape3D.new()
	var d := b-a
	shape.size = Vector3(0.115,0.78,d.length()+0.018)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.basis = Basis.looking_at(d,Vector3.UP)
	col.position = (a+b)*0.5 + Vector3.UP*0.40
	body.add_child(col)


static func _fungi(geo: SurfaceTool, at: Vector3, id: int) -> void:
	GEO._moss(geo, at, 0.61, Color(0.33,0.40,0.17), id)
	for i in 4:
		var a := float(i)*2.4
		var p := at + Vector3(cos(a)*0.30,0.06,sin(a)*0.32)
		GEO._mushroom(geo, p, 0.17 + float((id+i)%3)*0.087)


static func _station(root: Node3D, at: Vector3, text: String, yaw: float, lit: bool) -> void:
	var stand := Node3D.new()
	stand.position = at
	stand.rotation.y = yaw
	root.add_child(stand)
	Architecture._box(stand,Vector3(0.17,1.92,0.18),Vector3.UP*0.96,Mats.dark_wood())
	if lit:
		Architecture._box(stand,Vector3(0.62,0.13,0.14),Vector3(0.26,1.84,0),Mats.dark_wood())
		stand.add_child(HangingLantern.new().build(Vector3(0.53,1.79,0),0.24,false))
		var light := OmniLight3D.new()
		light.position = Vector3(0.55, 1.58, 0.17)
		light.light_color = Color(1.0,0.63,0.32)
		light.light_energy = 1.12
		light.omni_range = 6.3
		light.shadow_enabled = false
		stand.add_child(light)
	if not text.is_empty():
		Architecture._box(stand,Vector3(1.02,0.27,0.105),Vector3(0,1.48,0.09),Mats.dark_wood())
		var sign := Label3D.new()
		sign.text = text
		sign.font_size = 38
		sign.pixel_size = 0.0028
		sign.outline_size = 6
		sign.modulate = Color(1.0,0.88,0.59)
		sign.position = Vector3(0,1.48,0.15)
		sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		stand.add_child(sign)
