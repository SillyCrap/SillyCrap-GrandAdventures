extends RefCounted
class_name Architecture
const WINDOWS := preload("res://scripts/visual/window_rooms.gd")
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")
const PANEL_RUNTIME := preload("res://scripts/visual/opaque_panel_runtime.gd")
const WINDOW_SPILL := preload("res://scripts/visual/dusk_spill.gd")
## Chinese mountain-village buildings, built in code: houses on stone plinths with red pillars, lime-plaster
## walls and paper-lattice windows; roofs that sweep down and curl up at the corners; a paifang gateway;
## a pagoda. Everything wears Mats, so snow settles on whatever faces up.


## A sweeping hip roof over a [w] x [d] building: eaves [overhang] out, [rise] high, the corners curling up by
## [lift]. Tiles on top, dark wood underneath. Its origin is the middle of the eaves.
static func roof(w: float, d: float, rise: float, overhang := 0.9, lift := 0.55, tiles: Material = null, resolution:=Vector2i(14,7)) -> Node3D:
	var root := Node3D.new()
	var W := w + overhang * 2.0
	var D := d + overhang * 2.0
	var R := maxf(W - D, W * 0.25)                                  # the ridge
	var faces := [
		[Vector3(-W / 2, 0, D / 2), Vector3(W / 2, 0, D / 2), Vector3(-R / 2, rise, 0), Vector3(R / 2, rise, 0)],
		[Vector3(W / 2, 0, -D / 2), Vector3(-W / 2, 0, -D / 2), Vector3(R / 2, rise, 0), Vector3(-R / 2, rise, 0)],
		[Vector3(-W / 2, 0, -D / 2), Vector3(-W / 2, 0, D / 2), Vector3(-R / 2, rise, 0), Vector3(-R / 2, rise, 0)],
		[Vector3(W / 2, 0, D / 2), Vector3(W / 2, 0, -D / 2), Vector3(R / 2, rise, 0), Vector3(R / 2, rise, 0)],
	]
	var top := SurfaceTool.new(); top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var under := SurfaceTool.new(); under.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NU:=clampi(resolution.x,3,14)
	var NV:=clampi(resolution.y,2,7)
	for f in faces:
		var grid := []
		for j in NV + 1:
			var v := float(j) / NV
			var row := []
			for i in NU + 1:
				var u := float(i) / NU
				var e: Vector3 = (f[0] as Vector3).lerp(f[1], u)
				var r: Vector3 = (f[2] as Vector3).lerp(f[3], u)
				var p := e.lerp(r, v)
				# the profile: steep near the ridge, nearly flat at the eaves (concave)
				p.y = rise * pow(v, 1.8)
				# the corners curl up, most at the very tips of the eaves
				var corner := pow(absf(u * 2.0 - 1.0), 5.0) * (1.0 - v) * (1.0 - v)
				p.y += lift * corner
				row.append(p)
			grid.append(row)
		for j in NV:
			for i in NU:
				var a: Vector3 = grid[j][i]; var b: Vector3 = grid[j][i + 1]
				var c: Vector3 = grid[j + 1][i + 1]; var dd: Vector3 = grid[j + 1][i]
				for t in [[a, c, b], [a, dd, c]]:
					for q in t:
						top.add_vertex(q)
				for t in [[a, b, c], [a, c, dd]]:                        # underneath: the other way round, a touch lower
					for q in t:
						under.add_vertex(q - Vector3(0, 0.06, 0))
	top.generate_normals()
	under.generate_normals()
	var mt := MeshInstance3D.new(); mt.mesh = top.commit()
	mt.material_override = tiles if tiles else Mats.roof()
	root.add_child(mt)
	var mu := MeshInstance3D.new(); mu.mesh = under.commit()
	mu.material_override = Mats.dark_wood()
	mu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mu)
	# the ridge, with a little curled ornament at each end
	var ridge := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(R + 0.3, 0.28, 0.32)
	rm.material = Mats.roof("grey")
	ridge.mesh = rm; ridge.position.y = rise + 0.1
	root.add_child(ridge)
	for side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new(); var hm := CylinderMesh.new()
		hm.rings = 0; hm.radial_segments = 12
		hm.top_radius = 0.02; hm.bottom_radius = 0.12; hm.height = 0.55; hm.material = Mats.dark_wood()
		horn.mesh = hm
		horn.position = Vector3(side * (R / 2 + 0.1), rise + 0.35, 0)
		horn.rotation.z = -side * 0.5
		root.add_child(horn)
	return root


static func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = size; m.material = mat
	mi.mesh = m; mi.position = at
	parent.add_child(mi)
	return mi


static func _pillar(parent: Node3D, at: Vector3, height: float, radius := 0.17, coat: Material = null, compact_rings := false) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = radius; cm.bottom_radius = radius * 1.08; cm.height = height; cm.material = coat if coat else Mats.lacquer()
	# A straight taper does not gain shape from intermediate height rings.
	# Normal smoothing keeps the round highlight on these thin silhouettes.
	cm.rings = 0
	cm.radial_segments = 20 if compact_rings else 28
	mi.mesh = cm; mi.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(mi)
	var base := MeshInstance3D.new(); var bm := CylinderMesh.new()                # a stone drum under it
	bm.top_radius = radius * 1.5; bm.bottom_radius = radius * 1.7; bm.height = 0.18; bm.material = Mats.stone()
	bm.rings = 0
	bm.radial_segments = cm.radial_segments
	base.mesh = bm; base.position = at + Vector3(0, 0.09, 0)
	parent.add_child(base)


## A paper-lattice window (glowing) set in a wall facing +Z.
static func _window(parent: Node3D, at: Vector3, w: float, h: float, paper_glow := 1.4,
		panes: SurfaceTool = null, tea := false, clear := false) -> void:
	if panes:
		WINDOWS.add_pane(panes,at+Vector3.BACK*.021,w,h,Basis.IDENTITY,tea,
			at.x*1.37+at.y*.57+w*.43)
	elif not clear:
		_box(parent, Vector3(w, h, 0.04), at, Mats.paper(paper_glow))
	# The eleven visual pieces used to be eleven separate draw submissions.
	# Keep the paper and timber materials, but bake the ten static strips.
	var key := Vector2(w, h)
	if not _lattice_meshes.has(key):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var piece := BoxMesh.new()
		for k in range(1, 4):
			piece.size = Vector3(0.04, h, 0.06)
			batch.append_from(piece, 0, Transform3D(Basis.IDENTITY, Vector3(-w / 2 + w * k / 4.0, 0, 0.01)))
			piece.size = Vector3(w, 0.04, 0.06)
			batch.append_from(piece, 0, Transform3D(Basis.IDENTITY, Vector3(0, -h / 2 + h * k / 4.0, 0.01)))
		for side in [-1.0, 1.0]:
			piece.size = Vector3(0.08, h + 0.1, 0.08)
			batch.append_from(piece, 0, Transform3D(Basis.IDENTITY, Vector3(side * w / 2, 0, 0.02)))
			piece.size = Vector3(w + 0.1, 0.08, 0.08)
			batch.append_from(piece, 0, Transform3D(Basis.IDENTITY, Vector3(0, side * h / 2, 0.02)))
		_lattice_meshes[key] = batch.commit()
	var frame := MeshInstance3D.new()
	frame.name = "BatchedWindowLattice"
	frame.mesh = _lattice_meshes[key]
	frame.material_override = Mats.dark_wood()
	frame.position = at
	parent.add_child(frame)


static var _lattice_meshes := {}


## A house: [w] wide (x), [d] deep (z), front facing +Z. [storeys] 1 or 2 (a second, smaller storey with its own roof).
static func house(w: float, d: float, storeys := 1, tiles := "grey", glow := true, hollow := false, compact_pillars := false, old_roof := 0, chimney_smoke := true) -> Node3D:
	var root := Node3D.new()
	var walls := Mats.plaster()
	var beams: Material = Mats.lacquer()
	var roof_tiles := Mats.roof(tiles)
	var paper_glow := 1.4
	if old_roof != 0:
		var finish := {"grey":Color("#727987"),"green":Color("#609580"),"red":Color("#aa6759")}[tiles] as Color
		var painted := Mats.painted("tiles")
		if painted:
			roof_tiles = Mats.snowy(painted, 0.7, 0.50 if old_roof == 1 else 0.29, finish, true, 0.70, 0.82)
	if hollow:
		# Medusa's one-off palette. Other houses keep their existing colors.
		walls = Mats.snowy(Mats.plaster_texture(), 0.57, 0.25, Color(0.76, 0.79, 0.70), false, 0.90, 0.47)
		beams = Mats.snowy(Mats.wood_texture(), 0.85, 0.33, Color(0.53, 0.49, 0.38), false, 0.88, 0.67)
		var painted_tiles := Mats.painted("tiles")
		if painted_tiles:
			roof_tiles = Mats.snowy(painted_tiles, 0.7, 0.64, Color(0.42, 0.68, 0.59), true, 0.72, 0.92)
		paper_glow = 1.06
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w + 0.4, 3.2 * storeys + 0.4, d + 0.4)
	cs.shape = bx; cs.position.y = bx.size.y * 0.5
	body.add_child(cs)
	root.add_child(body)
	_box(root, Vector3(w + 0.8, 0.4, d + 0.8), Vector3(0, 0.2, 0), Mats.town_footing())         # the fitted stone plinth
	var gallery = CLOSED_ROOM.new() if not hollow else null
	var y := 0.4
	for s in storeys:
		var sw := w * (1.0 - s * 0.22); var sd := d * (1.0 - s * 0.22)
		var wh := 2.7
		var mid:=Vector3(0.,y+wh*.5,0.)
		var size:=Vector3(sw-.2,wh,sd-.2)
		var at_y:=y+(1.5 if s==0 else 1.4)
		var at_z:=sd*.5-.05
		var win_size:=Vector2(1.10 if s==0 else 1.40,1.0)
		var ends:=[-sw/3.,sw/3.] if s==0 else [0.]
		if gallery:
			var slots:Array[Rect2]=[]
			for x in ends:
				slots.append(CLOSED_ROOM.aperture(Vector3(x,at_y,at_z),win_size.x,win_size.y))
				gallery.pane(Vector3(x,at_y,size.z*.5-.037),win_size.x,win_size.y)
			var bricks:=SurfaceTool.new()
			bricks.begin(Mesh.PRIMITIVE_TRIANGLES)
			var segment:=BoxMesh.new()
			var wall_parts:Array[AABB]=CLOSED_ROOM.shell(mid,size,slots)
			for part:AABB in wall_parts:
				segment.size=part.size
				bricks.append_from(segment,0,Transform3D(Basis.IDENTITY,part.get_center()))
			var wall_mesh:=MeshInstance3D.new()
			wall_mesh.name="HouseShellWithOpenings"
			wall_mesh.mesh=bricks.commit()
			wall_mesh.material_override=walls
			PANEL_RUNTIME.mark_shell(wall_mesh,wall_parts)
			root.add_child(wall_mesh)
			gallery.furnish(mid,size,1 if tiles=="green" else (0 if s else 2))
		else:
			_box(root,size,mid,walls)
		_box(root, Vector3(sw + 0.1, 0.3, sd + 0.1), Vector3(0, y + wh + 0.15, 0), beams)  # the beam under the eaves
		for px in [-sw / 2, sw / 2]:                                    # pillars at the corners and along the front
			for pz in [-sd / 2, sd / 2]:
				_pillar(root, Vector3(px, y, pz), wh, 0.17, beams, compact_pillars)
		_pillar(root, Vector3(-sw / 6, y, sd / 2), wh, 0.17, beams, compact_pillars)
		_pillar(root, Vector3(sw / 6, y, sd / 2), wh, 0.17, beams, compact_pillars)
		if s == 0:
			_box(root, Vector3(1.1, 2.0, 0.08), Vector3(0, y + 1.0, sd / 2 - 0.06), Mats.dark_wood())   # the door
		for x in ends:
			_window(root,Vector3(x,at_y,at_z),win_size.x,win_size.y,paper_glow,null,false,gallery!=null)
		y += wh + 0.3
		var roof_rise := 1.3 if s == storeys - 1 else 0.7
		if old_roof == 1:
			roof_rise *= 1.15
		elif old_roof == 2:
			roof_rise *= 1.34
		var r := roof(sw, sd, roof_rise, 0.96 if old_roof == 2 else 0.85, 0.70 if old_roof != 0 else 0.5, roof_tiles)
		r.position.y = y
		root.add_child(r)
		var drips: Array = []                                           # icicles along the front and back eaves
		var ex := -sw / 2 - 0.6
		while ex < sw / 2 + 0.6:
			for ez in [sd / 2 + 0.8, -sd / 2 - 0.8]:
				if fposmod(sin(ex * 31.7 + ez * 3.1) * 999.0, 1.0) < 0.6:
					drips.append(Vector3(ex, y + 0.02, ez))
			ex += 0.35
		var ic := Crag.icicles(drips, 0.4)                              # (little ones, off a roof)
		root.add_child(ic)
		y += 0.5
	if gallery:
		gallery.install(root)
	# a chimney at the back, smoking (the wind leans the smoke over)
	_box(root, Vector3(0.6, 1.6, 0.6), Vector3(w * 0.28, y - 0.2, -d * 0.2), Mats.stone())
	if chimney_smoke:
		root.add_child(Smoke.new().build(Vector3(w * 0.28, y + 0.7, -d * 0.2), "chimney"))
	if glow:
		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.70, 0.40) if hollow else Color(1.0, 0.6, 0.3)
		lt.light_energy = 0.70 if hollow else 0.8
		lt.omni_range = 3.3 if hollow else 4.0
		lt.position = Vector3(0, 1.6, d / 2 + 0.6)
		if not hollow:
			WINDOW_SPILL.tag(lt,.28,1.08,4.3)
		root.add_child(lt)
	return root


## A paifang: a ceremonial gateway, three openings, the middle one taller, little tiled roofs on top.
static func paifang(span := 10.0, height := 5.5, crest := true) -> Node3D:
	var root := Node3D.new()
	var trim := preload("res://scripts/visual/painted_mesh.gd").new()
	var xs := [-span / 2, -span / 6, span / 6, span / 2]
	for i in xs.size():
		var h: float = height if i == 1 or i == 2 else height * 0.8
		_pillar(root, Vector3(xs[i], 0, 0), h, 0.24, null, true)
		# Stone shoes and brass collars, kept clear of the passage.
		var foot := Vector3(xs[i],0,0)
		trim.box(foot+Vector3.UP*.32,Vector3(.63,.49,.63),Color("#675e60"))
		trim.box(foot+Vector3.UP*.59,Vector3(.69,.11,.69),Color("#aaa39b"))
		for y: float in [.71, h-.65]:
			trim.box(foot+Vector3.UP*y,Vector3(.53,.092,.53),Color("#eda642"))
		trim.box(foot+Vector3.UP*(h-.53),Vector3(.65,.14,.68),Color("#1e5955"))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.3; cyl.height = h
		cs.shape = cyl; cs.position = Vector3(xs[i], h * 0.5, 0)
		body.add_child(cs)
		root.add_child(body)
	# the middle bay: a big beam, a gold plaque, and the highest roof
	_box(root, Vector3(span / 3 + 0.8, 0.45, 0.5), Vector3(0, height - 0.3, 0), Mats.lacquer())
	_box(root, Vector3(span / 3 + 0.5, 0.3, 0.4), Vector3(0, height - 1.2, 0), Mats.lacquer())
	# Recessed faces give the destination labels room in front.
	var panel := Vector3.UP*(height-.785)
	trim.box(panel, Vector3(2.02,.75,.54),Color("#eaae4d"))
	trim.box(panel, Vector3(1.91,.63,.56),Color("#123e43"))
	for side: int in [-1,1]:
		var face := panel + Vector3.BACK*.296*side
		if crest:
			# The three peaks of the pass, picked out in gold on jade.
			for i in range(-1,2):
				var centre := face+Vector3.RIGHT*.46*i
				var peak := centre+Vector3.UP*(.195-.12*absi(i))
				for end: int in [-1,1]:
					trim.beam(centre+Vector3(.27*end,-.15,0),peak,.043,.061,Color("#ffce67"))
			trim.box(face+Vector3.DOWN*.166,Vector3(1.55,.035,.032),Color("#ffce67"))
		for end: int in [-1,1]:
			trim.box(face+Vector3.RIGHT*.845*end,Vector3(.106,.106,.04),Color("#e4a94c"),Basis(Vector3.BACK,PI*.25))
	_gate_frieze(trim,0.,span/3.+.8,height)
	var mid := roof(span / 3 + 0.6, 0.6, 0.6, 0.55, 0.35, Mats.roof("green"))
	mid.position.y = height
	root.add_child(mid)
	# the side bays: lower beams and roofs
	for s in [-1.0, 1.0]:
		var cx: float = s * span / 3
		_box(root, Vector3(span / 3 + 0.5, 0.4, 0.45), Vector3(cx, height * 0.8 - 0.25, 0), Mats.lacquer())
		var r := roof(span / 3 + 0.4, 0.5, 0.45, 0.45, 0.3, Mats.roof("green"))
		r.position = Vector3(cx, height * 0.8, 0)
		root.add_child(r)
		_gate_frieze(trim,cx,span/3.+.5,height*.8)
	_pack_gate(root)
	trim.install(root,"PaintedBracketSets")
	for side: int in [-1,1]:
		var anchor := Vector3(side*(span*.5-.68), height*.8-.46, 0)
		var lantern := HangingLantern.new().build(anchor,.29)
		lantern.scale = Vector3.ONE*.86
		root.add_child(lantern)
	return root


# Jade crossbeams, stepped brackets and gold pins beneath each tiled roof.
static func _gate_frieze(trim, x: float, width: float, height: float) -> void:
	const JADE := Color("#226c69")
	const GOLD := Color("#ffbc53")
	const RED := Color("#ae311c")
	var at := Vector3(x,height,0)
	trim.box(at-Vector3.UP*.245,Vector3(width,.22,.533),JADE)
	trim.box(at-Vector3.UP*.385,Vector3(width+.11,.058,.56),GOLD)
	for i in range(-2,3):
		var anchor := at+Vector3.RIGHT*width*.178*i
		trim.box(anchor-Vector3.UP*.238,Vector3(.17,.345,.588),RED)
		trim.box(anchor-Vector3.UP*.246,Vector3(.117,.116,.618),GOLD,Basis(Vector3.BACK,PI*.25))
		trim.box(anchor-Vector3.UP*.135,Vector3(.46,.096,.82),RED)
		trim.box(anchor-Vector3.UP*.064,Vector3(.68,.087,1.09),JADE)
	for sign_x: int in [-1,1]:
		var p := at+Vector3.RIGHT*sign_x*(width*.5-.36)
		trim.beam(p+Vector3.DOWN*.94, p+Vector3(-sign_x*.79,-.38,0),.26,.157,RED)


# Only the rigid parts are submitted together. Moving lamps, labels and all
# four column colliders stay independent. Keep the original snow materials.
static func _pack_gate(root: Node3D) -> void:
	var batches := {}
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var xf := part.transform
		if part.get_parent() != root:
			xf = part.get_parent().transform * xf
		var mat := part.get_active_material(0)
		var key := [mat,part.cast_shadow]
		if not batches.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			batches[key] = st
		batches[key].append_from(part.mesh,0,xf)
		part.free()
	for child in root.get_children():
		if child.get_child_count() == 0 and not child is StaticBody3D:
			child.free()
	for key in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[key].commit()
		mi.material_override = key[0]
		mi.cast_shadow = key[1]
		root.add_child(mi)


## A pagoda: a tall tower of [tiers] shrinking storeys, each with its own curling roof, a spire on top.
static func pagoda(base := 5.0, tiers := 5) -> Node3D:
	var root := Node3D.new()
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(base + 0.6, 3.0, base + 0.6)
	cs.shape = bx; cs.position.y = 1.5
	body.add_child(cs)
	root.add_child(body)
	_box(root, Vector3(base + 1.6, 0.6, base + 1.6), Vector3(0, 0.3, 0), Mats.stone())
	preload("res://scripts/visual/pagoda.gd").new().build(root,base,tiers)
	return root
