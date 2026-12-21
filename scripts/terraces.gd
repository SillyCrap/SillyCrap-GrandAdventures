extends Node3D
class_name Terraces
## The terraced hillside across the river (from the cliff-town concepts): five stone tiers stepping up the
## east bank towards Cloud Dock, each a real level you can walk on, their cliffs the same sculpted rock
## as everywhere else (with icicles). Stone stairs climb from tier to tier; waterfalls spill off each lip into
## a pool on the tier below, and the last one drops into the river. A house on the middle tier, a pagoda on top.

# [x0, z0, x1, z1, top]
const TIERS := [[41.0, 22.0, 49.0, 44.0, 3.0], [49.0, 23.0, 56.5, 43.0, 6.5], [56.5, 24.0, 64.0, 42.0, 10.0],
	[64.0, 25.0, 71.5, 41.0, 13.5], [71.5, 26.0, 79.0, 40.0, 17.0]]
# waterfalls: [x of the lip, z, from tier (index), width] (down the middle of each cliff; the stairs zigzag
# up either side)
const FALLS := [[71.5, 33.0, 4, 2.8], [64.0, 33.0, 3, 2.6], [56.5, 33.0, 2, 2.4], [49.0, 33.0, 1, 2.4], [41.0, 33.0, 0, 2.8]]
const BRIDGE_LANDING := Vector3(55.0, 16.2, 5.5)
const LEDGE_FINISH := preload("res://scripts/east_terrace_ledge_finish.gd")
const STAIR_Z := [27.0, 39.5, 27.5, 38.5, 28.5]   # river -> tier 1, then tier to tier (zigzagging)

var falls: Array = []               # (tests)
var stairs: Array = []
var bridge: RopeBridge


## The tiers are ground, laid before the land is shaped round them (the terrain sits under floors).
static func lay(level) -> void:
	for t in TIERS:
		var before: int=level.get_child_count()
		level.ground(Vector3(t[0], t[4], t[1]), Vector3(t[2], t[4], t[3]))
		# The first child from ground() is the solid rock carrier with
		# its own visual crags. The separate snow sheet stays untouched.
		var footing := level.get_child(before) as StaticBody3D
		if not footing:
			continue
		for piece in footing.get_children():
			var visible_rock := piece as MeshInstance3D
			if visible_rock and visible_rock.mesh:
				visible_rock.material_override=Mats.east_terrace_face(visible_rock.mesh is BoxMesh)
		LEDGE_FINISH.apply(level.get_child(level.get_child_count()-2) as StaticBody3D)


func build(level) -> Terraces:
	name = "Terraces"
	var terrain = level.terrain
	# up from the bridge's far end onto the first tier, then zigzagging up tier to tier
	var bx: float = 38.6
	var by: float = terrain.ground_y(bx - 2.0, STAIR_Z[0])
	_stairs(Vector3(bx - 3.0, by, STAIR_Z[0]), Vector3(TIERS[0][0] + 0.8, TIERS[0][4], STAIR_Z[0]), 2.6)
	for i in TIERS.size() - 1:
		var z: float = STAIR_Z[i + 1]
		# The upper shelves begin at vertical faces. End each inter-tier
		# ramp at full height at the ledge; no hidden step at the top.
		var crest_x: float = TIERS[i + 1][0]
		_stairs(Vector3(TIERS[i][2] - 5.2, TIERS[i][4], z), Vector3(crest_x, TIERS[i + 1][4], z), 2.4, true)
		preload("res://scripts/east_step_snow.gd").apply(stairs.back())
	# A spring feeds the upper terrace, each catchpool feeds the next
	# spillway, and the bottom spillway is carried into the glacier river.
	var spring := Vector3(77.2, TIERS[4][4] + 0.10, 34.4)
	Kit.place(self, "rocks_b", spring - Vector3.UP * 0.21, 1.84, 2.8)
	for i in FALLS.size():
		var f: Array = FALLS[i]
		var tier: Array = TIERS[f[2]]
		var lip := Vector3(f[0], tier[4], f[1])
		var source := spring if i == 0 else falls[-1].get_meta("water_receiver") as Vector3
		if f[2] > 0:
			var lower: float = TIERS[f[2] - 1][4]
			_spillway([source, source.lerp(lip, 0.54) + Vector3(0, 0.009, -0.42), lip + Vector3.UP * 0.05],
				[0.55, 0.65, float(f[3]) * 0.5])
			_fall(lip, lower, f[3], true)
		else:
			# The neighbouring river is HIGHER here than the terrace floor.
			# A gravity drain goes under the hillside to the lower bend.
			var intake := Vector3(lip.x + 0.92, lip.y + 0.049, lip.z)
			River.CULVERT.place(self, intake, Vector3.RIGHT, 0.92, "TerraceDrainIntake")
			_spillway([source, source.lerp(intake, 0.56) + Vector3(0,0.003,-0.28),
				intake + Vector3(-0.54, -0.004, 0)], [0.62, 0.78, 0.89])
			_river_drain(terrain)

	# from the top tier, a rope bridge over the gorge to the open ridge trail
	var top: Array = TIERS[4]
	bridge = RopeBridge.new().build(Vector3(73.0, top[4], top[1] + 0.4), BRIDGE_LANDING, 0.9, true)
	add_child(bridge)
	# who lives up here: houses on the middle tiers, a pagoda at the top
	for h in [[1, 40.5, "red"], [2, 26.5, "grey"], [3, 39.0, "grey"]]:
		var t: Array = TIERS[h[0]]
		var house := Architecture.house(4.6, 3.6, 1, h[2])
		house.position = Vector3((t[0] + t[2]) * 0.5 + 0.5, t[4], h[1]); house.rotation.y = -PI * 0.5
		add_child(house)
	var pag := Architecture.pagoda(3.6, 4)
	pag.position = Vector3(76.0, TIERS[4][4], 33.0)
	add_child(pag)
	for p in [Vector3(44.0, TIERS[0][4], 24.5), Vector3(46.5, TIERS[0][4], 42.0), Vector3(51.5, TIERS[1][4], 25.0),
			Vector3(59.0, TIERS[2][4], 40.0), Vector3(66.5, TIERS[3][4], 27.0), Vector3(74.0, TIERS[4][4], 38.0)]:
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.16, 2.8, 0.16)
		pm.material = Mats.dark_wood(); post.mesh = pm; post.position = p + Vector3(0, 1.4, 0)
		add_child(post)
		var arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.7, 0.1, 0.1)
		am.material = Mats.dark_wood(); arm.mesh = am; arm.position = p + Vector3(0.3, 2.75, 0)
		add_child(arm)
		add_child(HangingLantern.new().build(p + Vector3(0.6, 2.7, 0), 0.4, p.z < 26.0))
	Kit.place(self, "pine_clump", Vector3(45.0, TIERS[0][4], 35.0), 0.4, 3.2)
	Kit.place(self, "bush_snow", Vector3(53.0, TIERS[1][4], 30.5), 1.3, 1.6)
	Kit.place(self, "rocks_b", Vector3(61.0, TIERS[2][4], 35.5), 2.0, 2.6, "box")
	Kit.place(self, "pine_clump", Vector3(69.5, TIERS[3][4], 31.0), 1.1, 2.8)
	Kit.place(self, "fence", Vector3(44.5, TIERS[0][4], 43.4), 0.0, 3.0, "box")
	_kitchen_gardens(terrain)
	return self


## Snow still owns the physical terrace. Three small raised work beds occupy
## surveyed dry pockets, not the stairs, the spillways or the house approach.
## One static batch per material; no farm simulation, lights or colliders.
const SLOPE_BEDS := [
	[Vector3(44.0, 0.0, 46.16), 3.70, 0.98, 0.46],
	[Vector3(40.65, 0.0, 50.67), 2.13, 0.91, 0.38],
]
const KITCHEN_BEDS := [
	[Vector3(45.1, 3.0, 29.71), 2.54, 1.18, 0.23],
	[Vector3(53.04, 6.5, 36.45), 2.79, 0.94, -0.27],
	[Vector3(60.24, 10.0, 30.24), 2.40, 0.75, 0.19],
]

func _kitchen_gardens(terrain: Terrain) -> void:
	var gardens := Node3D.new()
	gardens.name = "TerraceKitchenGardens"
	var soil := SurfaceTool.new()
	var leaf := SurfaceTool.new()
	var edge := SurfaceTool.new()
	for batch: SurfaceTool in [soil, leaf, edge]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21561
	var surface := terrain.visual_surface_vertices()
	for bed: Array in KITCHEN_BEDS + SLOPE_BEDS:
		var incline: bool = bed[0].y == 0.0
		var at: Vector3 = bed[0]
		var half_run: float = bed[1]
		var span: float = bed[2]
		var bow: float = bed[3]
		# The bed feathers into snow along its irregular waist and rounded ends.
		for i in 14:
			var u0 := float(i)/7.0-1.0
			var u1 := float(i+1)/7.0-1.0
			for j in 8:
				var v0 := float(j)/4.0-1.0
				var v1 := float(j+1)/4.0-1.0
				var uv := [Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]
				var p := PackedVector3Array()
				var c := PackedColorArray()
				for q: Vector2 in uv:
					p.append(_bed_point(at,half_run,span,bow,q,terrain,surface if incline else PackedVector3Array()))
					var dry_lip := smoothstep(0.45,1.0,maxf(absf(q.y),absf(q.x)*0.96))
					var variation := 0.52 + cos(q.y*PI*5.2)*0.16 + sin(q.x*7.2 + q.y*3.0)*0.11
					c.append(Color("#4e3526").lerp(Color("#805d3a"),variation).lerp(Color("#8b8167"),dry_lip*(0.67 if incline else 0.40)))
				_garden_quad(soil,p,c)

		# Leaf rosettes vary in spread/blade length but follow hand-tended rows.
		# Keep snow out of the crop silhouette without making bright neon grass.
		var row_count := 4 if at.y == 3.0 or half_run > 3.0 else 3
		var row_span := 0.70 if row_count == 4 else 0.49
		for row in row_count:
			var row_v := lerpf(-row_span,row_span,float(row)/float(row_count-1))
			var count := 15 if row > 0 and row < row_count-1 else 13
			for i in count:
				var u := lerpf(-0.83,0.83,float(i)/float(count-1))
				u += rng.randf_range(-0.019,0.019)
				if rng.randf() < 0.08:
					continue
				var p := _bed_point(at,half_run,span,bow,Vector2(u,row_v+rng.randf_range(-0.065,0.065)),terrain,surface if incline else PackedVector3Array())
				var tone := Color("#57642e").lerp(Color("#879547"),rng.randf())
				_sprout(leaf,p,rng.randf_range(0.15,0.29),tone,rng.randf()*TAU)
				if (i+row*2)%5 == 0:
					_sprout(leaf,p+Vector3(0.07,0,-0.045),0.17,Color("#a3a155"),rng.randf()*TAU)

		# Low dry-stacked lip on the downhill end. Partly buried, broken corners
		# and warm gray capstones connect the dirt to the local bedrock.
		for i in (0 if incline else 6):
			var v := lerpf(-0.88,0.88,float(i)/5.0)
			var p := _bed_point(at,half_run,span,bow,Vector2(-0.81 - 0.14*cos(v*PI*0.5),v),terrain,PackedVector3Array())
			p.y = at.y + 0.23
			_garden_stone(edge,p,Vector3(rng.randf_range(0.24,0.35),rng.randf_range(0.13,0.22),
				rng.randf_range(0.25,0.31)),rng.randf_range(-0.15,0.15))
		for i in 8:
			if i == 4:
				continue
			var u := lerpf(-0.77,0.73,float(i)/7.0)
			var p := _bed_point(at,half_run,span,bow,Vector2(u,-0.93 if incline else 0.93),terrain,surface if incline else PackedVector3Array())
			p.y = terrain.visual_surface_y(p.x,p.z,surface) + 0.048 if incline else at.y + 0.22
			_garden_stone(edge,p,Vector3(rng.randf_range(0.33,0.49),rng.randf_range(0.12,0.20),
				rng.randf_range(0.18,0.27)),rng.randf_range(-0.20,0.20))
	for pair: Array in [[soil,"Loam"],[leaf,"EarlyGreens"],[edge,"DryStackEdges"]]:
		var batch: SurfaceTool = pair[0]
		batch.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.86
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if pair[1]=="Loam":
			mat.albedo_color=Color("#e6dacf")
			mat.albedo_texture=preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
			mat.normal_enabled=true
			mat.normal_texture=preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
			mat.normal_scale=.43
			mat.roughness_texture=preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp")
			mat.uv1_triplanar=true
			mat.uv1_world_triplanar=true
			mat.uv1_scale=Vector3.ONE*.94
		var mi := MeshInstance3D.new()
		mi.name=pair[1]
		mi.mesh=batch.commit()
		mi.material_override=mat
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gardens.add_child(mi)
	add_child(gardens)


func _bed_point(at: Vector3, half_run: float, span: float, bow: float, uv: Vector2,
		terrain: Terrain, surface: PackedVector3Array) -> Vector3:
	var u := uv.x
	var v := uv.y
	var incline := not surface.is_empty()
	var rounding := sqrt(maxf(0.048,1.0-0.952*u*u)) if incline else 1.0-0.32*pow(absf(u),4.0)
	var centre := bow*(1.0-u*u) + 0.038*sin(7.0*u+v*4.0)
	var bank := 1.0 + (0.045*sin(13.0*u+v*1.9)+0.032*cos(23.0*u))*smoothstep(0.55,1.0,absf(v))
	var shoulder := smoothstep(0.67,1.0,maxf(absf(u),absf(v)))
	var rise := lerpf(0.404,0.142,shoulder) + 0.016*cos(v*PI*5.2)*sin((u+1.0)*PI*0.5)
	var p := at + Vector3(u*half_run,rise,centre + v*span*rounding*bank)
	if incline:
		# The two outer seed lines follow the open shoulder's own contour
		# rather than flattening another walkway into the hillside.
		p.y = terrain.visual_surface_y(p.x,p.z,surface) + lerpf(0.111,-0.027,shoulder)
	return p


func _garden_quad(batch: SurfaceTool, p: PackedVector3Array, c: PackedColorArray) -> void:
	for i in [0,1,2,0,2,3]:
		batch.set_color(c[i])
		batch.add_vertex(p[i])


func _sprout(batch: SurfaceTool, p: Vector3, h: float, tone: Color, yaw: float) -> void:
	for i in 4:
		var a := yaw + float(i)*TAU/4.0
		var d := Vector3(cos(a),0,sin(a))
		var side := d.cross(Vector3.UP)
		var root := p-Vector3.UP*0.013
		var bend := p + d*h*0.35 + Vector3.UP*h*0.70
		var tip := p + d*h*0.92 + Vector3.UP*h*0.48
		var q := PackedVector3Array([root,bend-side*h*0.15,tip,bend+side*h*0.15])
		var c := PackedColorArray([tone.darkened(0.28),tone,tone.lightened(0.13),tone.lightened(0.06)])
		_garden_quad(batch,q,c)


func _garden_stone(batch: SurfaceTool, p: Vector3, size: Vector3, yaw: float) -> void:
	var points := PackedVector3Array()
	for band in 2:
		for i in 6:
			var a := TAU*float(i)/6.0 + PI*0.16
			var scale := 0.78 if band == 1 else 1.0
			var pos := Vector3(cos(a)*size.x*0.5*scale, (float(band)-0.40)*size.y +
				sin(a*2.0+yaw*5.0)*0.043, sin(a)*size.z*0.5*scale)
			points.append(p+pos.rotated(Vector3.UP,yaw))
	var top := p+Vector3.UP*size.y*0.62
	for i in 6:
		var j := (i+1)%6
		var tone := Color("#5d5c56").lerp(Color("#807461"),0.44 + 0.38*sin(i*2.18+yaw*4.0))
		var cap := tone.lightened(0.10)
		_garden_quad(batch,PackedVector3Array([points[i],points[j],points[j+6],points[i+6]]),PackedColorArray([tone,tone,cap,cap]))
		for point: Vector3 in [points[i+6],points[j+6],top]:
			batch.set_color(cap)
			batch.add_vertex(point)


func _river_drain(terrain: Terrain) -> void:
	var outlet := Vector3(31.15, terrain.ground_y(31.15, 63.0) + 0.34, 63.0)
	River.CULVERT.place(self, outlet, Vector3.LEFT, 0.66, "TerraceDrainOutlet")
	var landing_x := outlet.x - 2.2
	var water_y: float = River.nearest(landing_x, outlet.z)[1]
	# The visible curtain lands directly on the wetted bank of the river.
	# Its spray inherits the same receiver height, not the submerged bed.
	var receiver := _fall(outlet, water_y - 0.052, 1.13, false)
	set_meta("drain_receiver", receiver)


## Stone stairs from [a] up to [b] (a ramp underneath to walk up, steps on top to look at), [w] wide.
func _stairs(a: Vector3, b: Vector3, w: float, exact_contact := false) -> void:
	var run := Vector2(b.x - a.x, b.z - a.z)
	var length := run.length()
	var rise := b.y - a.y
	var yaw := atan2(run.x, run.y)
	var root := StaticBody3D.new(); root.name = "Stairs"
	root.position = a; root.rotation.y = yaw
	var slope := Vector3(0, rise, length)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	bs.size = Vector3(w, 0.3, slope.length())
	cs.shape = bs
	cs.position = slope * 0.5 + Vector3(0, -0.15, 0)
	cs.rotation.x = -atan2(rise, length)
	if exact_contact:
		# Center the box under its own normal, not world vertical: the
		# physical top now meets the authored toe and crest exactly.
		cs.position = slope * .5 - Basis(Vector3.RIGHT, cs.rotation.x) * Vector3.UP * .15
	root.set_meta("stair_target", b)
	root.add_child(cs)
	var n := maxi(3, int(rise / 0.32))
	var stone := Mats.east_terrace_tread()
	var cheek := Mats.east_terrace_tread(true)
	for k in n:                                                          # the steps
		var m := MeshInstance3D.new(); var bm := BoxMesh.new()
		var y0 := rise * k / n; var z0 := length * k / n
		bm.size = Vector3(w, y0 + rise / n + 0.4, length / n + 0.05)
		bm.material = stone
		m.mesh = bm
		m.position = Vector3(0, (y0 + rise / n - 0.4) * 0.5, z0 + length / n * 0.5)
		root.add_child(m)
	for side in [-1.0, 1.0]:                                             # low stone walls either side
		var wall := MeshInstance3D.new(); var wm := BoxMesh.new()
		wm.size = Vector3(0.3, 0.5, slope.length()); wm.material = cheek
		wall.mesh = wm
		wall.position = slope * 0.5 + Vector3(side * (w * 0.5 + 0.15), 0.3, 0)
		wall.rotation.x = -atan2(rise, length)
		root.add_child(wall)
	add_child(root)
	stairs.append(root)


## A waterfall off a lip at [lip] (x of the cliff edge, the top, z) down to [bottom], [w] wide, facing west
## (towards the river): a curtain of falling water, a pool and a cloud of mist where it lands.
func _fall(lip: Vector3, bottom: float, w: float, catchpool := true) -> Vector3:
	var root := Node3D.new(); root.name = "Waterfall"
	root.position = lip
	var h := lip.y - bottom
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 10
	for j in rows:                                                       # a curtain bowing out from the lip
		var t0 := float(j) / rows; var t1 := float(j + 1) / rows
		var x0 := -sin(t0 * PI * 0.5) * 2.2; var x1 := -sin(t1 * PI * 0.5) * 2.2
		var y0 := 0.05 - h * t0 * t0 * 0.15 - h * t0 * 0.85; var y1 := 0.05 - h * t1 * t1 * 0.15 - h * t1 * 0.85
		var quad := [[Vector3(x0, y0, -w * 0.5), Vector2(0, t0)], [Vector3(x0, y0, w * 0.5), Vector2(1, t0)], [Vector3(x1, y1, w * 0.5), Vector2(1, t1)],
			[Vector3(x0, y0, -w * 0.5), Vector2(0, t0)], [Vector3(x1, y1, w * 0.5), Vector2(1, t1)], [Vector3(x1, y1, -w * 0.5), Vector2(0, t1)]]
		for v in quad:
			st.set_uv(Vector2(v[1].x, v[1].y * h * 0.25)); st.set_normal(Vector3(-1, 0, 0)); st.add_vertex(v[0])
	var curtain := MeshInstance3D.new()
	curtain.mesh = st.commit()
	curtain.material_override = _fall_material()
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(curtain)
	var receiver := Vector3(-2.2, -h + 0.053, 0)
	if catchpool:
		var pool := SurfaceTool.new()
		pool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 24:
			for key in [-1, i, i+1]:
				var angle := TAU * float(key) / 24.0
				var rim := 1.0 + sin(angle * 3.0 + lip.x) * 0.19 + cos(angle * 5.0) * 0.10
				var r := Vector2(cos(angle) * 1.72, sin(angle) * (w * 0.68)) * rim
				if key == -1:
					r = Vector2.ZERO
				pool.set_uv(Vector2(0.5,0.5) + r * 0.23)
				pool.add_vertex(receiver + Vector3(r.x,0,r.y))
		_water_mesh(root, "CascadeCatchpool", pool, true)
	WaterFx.splash(root, receiver + Vector3.UP * 0.03, w, "water", Vector3.LEFT)
	add_child(root)
	falls.append(root)
	root.set_meta("water_receiver", lip + receiver)
	return lip + receiver


func _spillway(points: Array, widths: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var metres := 0.0
	for i in points.size():
		var at: Vector3 = points[i]
		var previous: Vector3 = points[maxi(0, i - 1)]
		var following: Vector3 = points[mini(i + 1, points.size() - 1)]
		var across := (following - previous).slide(Vector3.UP).normalized().cross(Vector3.UP)
		metres += at.distance_to(previous)
		rows.append([at + across * float(widths[i]), at - across * float(widths[i]), metres])
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for point in [[a,0],[a,1],[b,0],[b,0],[a,1],[b,1]]:
			var row: Array = point[0]
			st.set_uv(Vector2(point[1], float(row[2]) * 0.37))
			st.add_vertex(row[point[1]])
	_water_mesh(self, "TerraceSpillway", st)


func _water_mesh(parent: Node3D, label: String, st: SurfaceTool, still := false) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.material_override = _fall_material(still)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


static var _fall_mats := {}
func _fall_material(still := false) -> ShaderMaterial:
	if _fall_mats.has(still):
		return _fall_mats[still]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always, unshaded;
uniform bool still = false;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float speed = still ? 0.15 : 2.4;
	float streak = vn(vec2(uv.x * 18.0, uv.y * 2.0 - TIME * speed)) * 0.6 + vn(vec2(uv.x * 40.0, uv.y * 5.0 - TIME * speed * 1.4)) * 0.4;
	float edge = still ? 1.0 : smoothstep(0.0, 0.15, uv.x) * smoothstep(1.0, 0.85, uv.x);
	vec3 col = mix(vec3(0.42, 0.72, 0.88), vec3(0.97, 0.99, 1.0), smoothstep(0.35, 0.8, streak));
	float churn = still ? 0.0 : smoothstep(0.55, 1.0, vn(vec2(uv.x * 9.0, uv.y * 4.0 - TIME * 3.0)));
	col = mix(col, vec3(1.0), churn * 0.5);
	float pool_foam = still ? smoothstep(0.55, 0.9, vn(uv * 10.0 + TIME * 0.4)) * 0.6 : 0.0;
	ALBEDO = mix(col, vec3(1.0), pool_foam);
	ALPHA = (still ? 0.85 : (0.72 + streak * 0.28)) * edge;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter("still", still)
	_fall_mats[still] = m
	return m
