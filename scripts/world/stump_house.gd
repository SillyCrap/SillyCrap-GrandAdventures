extends RefCounted
## Stiffles and Larry's home: a fat old split stump that sat down on a round cob house, or the other way about. Its roots come down over
## the roof and stand on the ground, two of them either side of the door. You can go in. The outhouse is a few steps off, and leans.
## (docs/refs/stiffles-and-larry-hidden-home.webp; where it all stands: stump_wood.gd)
##
##   level.add_child(StumpHouse.house())          the door's on +Z, the floor's just above 0
##   level.add_child(StumpHouse.privy())
##   level.add_child(StumpHouse.sign_())          who lives here, in crayon
##
## Drawn with the building maker's tools, so the door swings, the windows break, the snow comes off the roof and the bell rings.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const FIRE := preload("res://scripts/props/fire.gd")
const SMOKE := preload("res://scripts/props/smoke_plume.gd")

const WALL := 4.7              # from the middle to the middle of the wall
const THICK := 0.36
const EAVES := 6.25
const CROWN := 1.75            # where the roof stops and the stump starts
const FLOOR := 0.10
const DOOR := Vector2(1.5, 2.3)
const WINDOWS := [-0.80, 0.80, 1.95, -1.62, 2.95]                # which way they face (0: with the door)
const HEARTH := -2.32
const ROOTS := [[-0.40, 0.42, 8.3, -0.10], [0.44, 0.40, 8.0, 0.16], [1.28, 0.55, 9.3, 0.12], [2.42, 0.46, 8.6, -0.2], [3.40, 0.5, 8.7, 0.15], [-1.98, 0.36, 7.9, 0.12], [-1.14, 0.46, 8.7, -0.14]]      # which way, how thick, how far out, how much it wanders

const ORDER := {"style": "roundhouse", "tiles": "thatch", "snow": 0.85, "age": 0.6, "seed": 8, "mud": 0.5, "moss": 0.35, "trade": "honey", "finishes": {"wall": Color("b0916f"), "door": Color("6f4a2c"), "wood": Color("574030"), "bark": Color("6e5a48"), "paper": Color("ffc873"), "cap": Color("6b5836"), "roof": Color("8a7448"), "stone": Color("a39a8e"), "hay": Color("c79c48")}}
const ROUND := Vector2(-1.0, 0.55)


## How high the roof is, [r] from the middle, looking [a].
static func roof(a: float, r: float) -> float:
	var q := wrapf(a, -PI, PI); var low := 2.30 + 0.62 * exp(-pow(q / 0.42, 2.0)) + 0.10 * sin(a * 3.0 + 1.0)
	var t := clampf((EAVES - r) / (EAVES - CROWN), 0.0, 1.0); return lerpf(low, 5.2, t + ROUND.y * t * (1.0 - t))


static func dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))


static func house() -> Node3D:
	var root := MAKER.own("stump house", ORDER, _draw_house, 130.0); root.name = "StumpHouse"; var at: Dictionary = root.get_meta("sockets")
	_install_wall_occluder(root)
	var fire := FIRE.make(0.95, 0.72, 7.0); fire.position = at.fire; fire.rotation.y = HEARTH + PI; root.add_child(fire); root.add_child(SMOKE.new().build(at.chimney, "chimney"))
	var lamp := OmniLight3D.new(); lamp.name = "Lamp"; lamp.light_color = Color(1.0, 0.77, 0.53); lamp.light_energy = 1.9; lamp.omni_range = 7.5; lamp.omni_attenuation = 1.2; lamp.position = at.lamp; lamp.distance_fade_enabled = true; lamp.distance_fade_begin = 26.0; lamp.distance_fade_length = 8.0; root.add_child(lamp)
	for l: OmniLight3D in [lamp, fire.light]:                                      # these throw proper shadows, where there's the power for it
		l.shadow_enabled = not FINE.lite; l.distance_fade_shadow = 13.0; l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if RenderingServer.get_current_rendering_method() == "gl_compatibility" else OmniLight3D.SHADOW_DUAL_PARABOLOID; l.shadow_bias = 0.05; l.shadow_blur = 1.6
	for q in PICTURES: var m := _crayon(q[1], q[2]); m.transform = _picture_at(q) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.012)); root.add_child(m)
	return root


## The house is opaque even from inside. Only the fixed cob wall and
## window masonry contribute to occlusion, never the breakable glazing
## or swinging door. Inset thin boxes remain between both actual wall
## skins (the maximum documented lump is .16m). Nothing collidable or
## visible is added, and a view through every original opening remains.
static func _wall_occluder_boxes() -> Array:
	var boxes: Array = []
	var half := asin(1.75 * 0.5 / WALL)
	var door_half := asin((DOOR.x + 0.3) * 0.5 / WALL)
	var gaps := [[-door_half, door_half]]
	for a: float in WINDOWS:
		gaps.append([a - half, a + half])
	gaps.sort_custom(func(a,b): return a[0] < b[0])
	for i in gaps.size():
		var lo: float = gaps[i][1]
		var hi: float = gaps[(i+1)%gaps.size()][0] + (TAU if i == gaps.size()-1 else 0.0)
		var n := maxi(1, ceili((hi-lo)/0.09))
		for j in n:
			var a := lerpf(lo,hi,float(j)/n)
			var b := lerpf(lo,hi,float(j+1)/n)
			var mid := (a+b)*0.5
			var top := minf(roof(a,WALL),minf(roof(mid,WALL),roof(b,WALL)))-0.34
			# Stay between the inner smooth skin and the outer low-LOD
			# chord too, whose .4-radian segment is slightly inset.
			var radius := WALL-0.095
			var width := 2.0*radius*tan((b-a)*0.5)-0.025
			if width>0.02 and top>0.11:
				boxes.append([Transform3D(Basis(Vector3.UP,mid),dir(mid)*radius+Vector3(0,(top+0.06)*0.5,0)),Vector3(width,top-0.06,0.02)])
	# Exact static boxes from _window(), inset on every edge. Leave the
	# entire pane opening clear, including the removable wooden bars.
	for a:float in WINDOWS:
		var mid := dir(a)*WALL*cos(half)
		var high := roof(a,WALL)-0.2
		var basis := Basis(Vector3.UP,a)
		var wide := 1.75+0.06
		var side := (wide-1.24)*0.5
		var parts := [[Vector3(0,0.475,0),Vector3(wide,0.95,THICK)],
			[Vector3(0,(high+2.02)*0.5,0),Vector3(wide,high-2.02,THICK)],
			[Vector3(-(wide-side)*0.5,(0.95+2.02)*0.5,0),Vector3(side,2.02-0.95,THICK)],
			[Vector3((wide-side)*0.5,(0.95+2.02)*0.5,0),Vector3(side,2.02-0.95,THICK)]]
		for part in parts:
			var size:Vector3=part[1]-Vector3.ONE*0.06
			if minf(size.x,minf(size.y,size.z))>0.02:
				boxes.append([Transform3D(basis,mid+basis*part[0]),size])
	return boxes


static func _install_wall_occluder(root:Node3D) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var box := BoxOccluder3D.new()
	for row in _wall_occluder_boxes():
		box.size=row[1]
		var base:=vertices.size()
		for v:Vector3 in box.get_vertices():vertices.append(row[0]*v)
		for i:int in box.get_indices():indices.append(base+i)
	var hull:=ArrayOccluder3D.new()
	hull.set_arrays(vertices,indices)
	var instance:=OccluderInstance3D.new()
	instance.name="FixedCobWallOcclusion"
	instance.occluder=hull
	root.add_child(instance)


const PICTURES := [[-0.43, Rect2(0.03, 0.36, 0.36, 0.58), 0.62, 0.06], [0.43, Rect2(0.66, 0.02, 0.34, 0.66), 0.50, -0.07]]      # each other, drawn by each other: where, which bit of the sign, how wide, how straight
static func _picture_at(q: Array) -> Transform3D: return Transform3D(Basis(Vector3.UP, q[0] + PI) * Basis(Vector3.BACK, q[3]), dir(q[0]) * (WALL - THICK * 0.5 - 0.07) + Vector3(0, 1.72, 0))


## A bit of what's drawn on the sign, so wide, facing +Z.
static func _crayon(part: Rect2, wide: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(wide, wide * part.size.y * 1088.0 / (part.size.x * 1536.0)); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 60.0
	var c := StandardMaterial3D.new(); c.albedo_texture = load("res://assets/textures/world/crayon_sign.png"); c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; c.roughness = 0.9; c.uv1_scale = Vector3(part.size.x, part.size.y, 1); c.uv1_offset = Vector3(part.position.x, part.position.y, 0); m.material_override = c
	return m


## Who lives here. +Z is the side you read. It doesn't like being hit (scripts/props/touchy_sign.gd).
static func sign_() -> Node3D:
	var order := ORDER.merged({"finishes": {"door": Color("cba878"), "wood": Color("8a6444"), "bark": Color("7c5c40")}}, true)
	var post := MAKER.own("stump sign post", order, func(s, _r, _look, _p):
		var line := PackedVector3Array([Vector3(0.10, -0.3, -0.10), Vector3(0.05, 0.5, -0.12), Vector3(-0.02, 1.4, -0.11), Vector3(0.0, 2.4, -0.10), Vector3(0.0, 3.05, -0.10)]); _root(s, line, PackedFloat32Array([0.24, 0.17, 0.15, 0.15, 0.14]), 1.0); _root(s, PackedVector3Array([Vector3(0.05, 0.55, -0.12), Vector3(0.22, 0.85, -0.08), Vector3(0.30, 1.12, -0.06)]), PackedFloat32Array([0.11, 0.08, 0.07]), 2.0), 90.0)
	var board := MAKER.own("stump sign board", order, func(s, _r, _look, _p):
		for k in 5: var y := 1.22 + 0.335 * k; s.box(Vector3(2.36 + [0.10, -0.06, 0.03, -0.05, 0.08][k], 0.325, 0.09), Vector3([0.03, -0.02, 0.02, 0.03, -0.03][k], y, 0.03), "door", Basis(Vector3.BACK, [0.008, -0.006, 0.010, -0.004, 0.006][k]))
		for x in [-0.72, 0.72]: s.box(Vector3(0.14, 1.62, 0.05), Vector3(x, 1.89, -0.04), "wood")
		for y in [1.12, 2.62]: s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.045, 0.02), Vector2(0.0, 0.035)]), Vector3(0.0, y, 0.09), "bronze", 8), 90.0)
	var white := MAKER.own("stump sign snow", order, func(s, _r, _look, _p):
		s.cushion(Vector2(2.5, 0.24), Vector3(0, 2.74, 0.03), 0.20); s.cushion(Vector2(0.4, 0.4), Vector3(0, 3.02, -0.10), 0.22); s.cushion(Vector2(0.24, 0.24), Vector3(0.30, 1.10, -0.06), 0.12), 90.0)
	var straw := MAKER.own("stump sign straw", order, func(s, r, _look, _p):
		if s.low: s.box(Vector3.ONE * 0.05, Vector3(0, -0.2, -0.1), "straw"); return
		for k in 9: var a: float = r.randf() * TAU; var q := Vector3(sin(a) * 0.35, 0.0, cos(a) * 0.35 - 0.1); s.leaf(q, q + Vector3(sin(a) * 0.2, 0.35 + 0.2 * r.randf(), cos(a) * 0.2), 0.03, "straw"), 90.0)
	var art := _crayon(Rect2(0, 0, 1, 1), 2.28); art.position = Vector3(0, 1.89, 0.082); board.add_child(art)
	var root: Node3D = load("res://scripts/props/touchy_sign.gd").new().build(post, board, white); root.name = "HomeSign"; root.add_child(straw); return root


## The outhouse. Its door's on +Z, with a moon in it.
const HUT := Vector3(1.95, 2.45, 2.0)
static func privy() -> Node3D:
	var root := MAKER.own("stump outhouse", ORDER.merged({"tiles": "slate", "lanterns": 1.0, "finishes": {"door": Color("80583a"), "wood": Color("604630"), "roof": Color("6b5644"), "cap": Color("5a4636")}}, true), _draw_privy, 80.0); root.name = "Outhouse"
	var l := Label3D.new(); l.text = "OUTHOUSE"; l.font_size = 52; l.pixel_size = 0.0026; l.outline_size = 0; l.modulate = Color("2c1a10"); l.shaded = true; l.double_sided = false; l.position = Vector3(1.14, 1.62, 1.283); l.rotation.z = 0.04; l.visibility_range_end = 26.0; root.add_child(l)
	return root


static func _draw_privy(s, r: RandomNumberGenerator, look: Dictionary, _p: Dictionary) -> void:
	s.roofing = "slate"; s.storey = 2.6; look.walk_in = true; var w := HUT.x * 0.5; var d := HUT.z * 0.5; var up := 0.12; var way := 1.04; var head := 2.12; s.floor_y = 0.0
	s.stand(Vector3(HUT.x + 0.2, up, HUT.z + 0.2), Vector3.ZERO, "under"); s.solid(Vector3(HUT.x + 0.2, up, HUT.z + 0.2), Vector3(0, up * 0.5, 0)); s.box(Vector3(1.2, 0.07, 0.5), Vector3(0, 0.035, d + 0.45), "wood"); s.ramp(Vector3(0, 0, d + 0.8), Vector3(0, up, d + 0.1), 1.2)
	var boards := func(from: Vector3, to: Vector3, high: float, foot := 0.0, peak := 0.0) -> void:                                        # upright, any width that was lying about
		var long := from.distance_to(to); var along := (to - from) / long; var x := 0.0; var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		while x < long - 0.02:
			var wide: float = minf(r.randf_range(0.15, 0.26), long - x) if not s.low else long; var mid := from + along * (x + wide * 0.5); var tall: float = high + (peak * (1.0 - absf((x + wide * 0.5) / long * 2.0 - 1.0)) if not s.low else peak * 0.4)
			s.box(Vector3(wide - 0.014, tall - foot, 0.05), mid + Vector3(0, foot + (tall - foot) * 0.5 + up, 0) + turn.z * r.randf_range(-0.008, 0.008), "door", turn * Basis(Vector3.BACK, r.randf_range(-0.008, 0.008))); x += wide
	boards.call(Vector3(-w, 0, -d), Vector3(w, 0, -d), HUT.y - 0.12, 0.0, 0.72); boards.call(Vector3(-w, 0, d), Vector3(-w, 0, -d), HUT.y - 0.12); boards.call(Vector3(w, 0, -d), Vector3(w, 0, d), HUT.y - 0.12)
	boards.call(Vector3(-w, 0, d), Vector3(-way * 0.5, 0, d), HUT.y - 0.12); boards.call(Vector3(way * 0.5, 0, d), Vector3(w, 0, d), HUT.y - 0.12); boards.call(Vector3(-w, 0, d), Vector3(w, 0, d), HUT.y - 0.12, head, 0.72)
	for x in [-w, w]:
		for z in [-d, d]: s.stand(Vector3(0.13, HUT.y + 0.1, 0.13), Vector3(x, 0, z), "wood")
		s.solid(Vector3(0.12, HUT.y, HUT.z), Vector3(x, HUT.y * 0.5, 0)); s.solid(Vector3(w - way * 0.5, HUT.y, 0.12), Vector3(signf(x) * (w + way * 0.5) * 0.5, HUT.y * 0.5, d)); s.stand(Vector3(0.10, head, 0.14), Vector3(signf(x) * (way * 0.5 + 0.03), up, d), "wood")
	s.solid(Vector3(HUT.x, HUT.y, 0.12), Vector3(0, HUT.y * 0.5, -d)); s.solid(Vector3(way, HUT.y - head, 0.12), Vector3(0, (HUT.y + head) * 0.5 + 0.06, d)); s.box(Vector3(way + 0.3, 0.13, 0.16), Vector3(0, head + up, d), "wood"); s.box(Vector3(HUT.x + 0.1, 0.12, 0.14), Vector3(0, HUT.y, d + 0.02), "wood")
	var top := Vector3(0, HUT.y + 0.92, 0); var out := 0.36                                                                                  # the roof, and a scrap of one over the door
	for k in [-1.0, 1.0]:
		var e := Vector3(k * (w + out), HUT.y - 0.10, 0); var z := d + 0.34
		MAKER._slope(s, e + Vector3(0, 0, -k * z), e + Vector3(0, 0, k * z), top + Vector3(0, 0, k * z), top + Vector3(0, 0, -k * z), 0.0, Vector2(-1, 0), 4)
	s.beam(top + Vector3(0, 0.02, -d - 0.36), top + Vector3(0, 0.02, d + 0.36), 0.16, 0.10, "wood")
	var deep: float = s.snow; s.snow *= 0.30
	MAKER._slope(s, Vector3(-0.85, head + 0.16, d + 0.62), Vector3(0.85, head + 0.16, d + 0.62), Vector3(0.80, head + 0.42, d + 0.02), Vector3(-0.80, head + 0.42, d + 0.02), 0.0, Vector2(-1, 0), 3); s.snow = deep
	if s.low: return
	for x in [-0.72, 0.72]: s.beam(Vector3(x, head - 0.28, d + 0.04), Vector3(x, head + 0.12, d + 0.50), 0.06, 0.06, "wood")
	s.at = Transform3D(Basis.IDENTITY, Vector3(-way * 0.5 + 0.06, up + 0.02, d)); var drawn: Dictionary = s.begin(); s.open = false; var dw := way - 0.12; var dh := head - 0.12                         # the door, and the moon
	for k in 5: s.box(Vector3(dw / 5.0 - 0.012, dh, 0.05), Vector3(dw * (k + 0.5) / 5.0, dh * 0.5, 0), "door")
	for y in [0.16, 0.82]: s.box(Vector3(dw * 0.96, 0.12, 0.10), Vector3(dw * 0.5, dh * y, 0), "wood")
	for side in [1.0, -1.0]:
		for k in 10:                                                      # (a crescent: what's left of one round when you take another off it)
			var a := lerpf(-1.35, 1.35, k / 10.0); var b := lerpf(-1.35, 1.35, (k + 1) / 10.0); var c := Vector3(dw * 0.5 + 0.03, dh * 0.63, 0.030 * side); var q := func(t: float, inner: bool) -> Vector3: return c + (Vector3(-cos(t) * 0.20, sin(t) * 0.20, 0) if not inner else Vector3(-cos(t) * 0.075, sin(t) * 0.20, 0))
			if side > 0.0: s.quad(q.call(a, false), q.call(a, true), q.call(b, true), q.call(b, false), "dark")
			else: s.quad(q.call(a, true), q.call(a, false), q.call(b, false), q.call(b, true), "paper")
		s.box(Vector3(0.05, 0.22, 0.04), Vector3(dw - 0.12, dh * 0.47, 0.05 * side), "bronze")
	s.door(drawn, dw, dh, 0.0); s.at = Transform3D.IDENTITY
	s.stand(Vector3(HUT.x - 0.1, 0.52, 0.72), Vector3(0, up, -d + 0.40), "floor"); s.solid(Vector3(HUT.x - 0.1, 0.52, 0.72), Vector3(0, up + 0.26, -d + 0.40))                                                 # the seat
	s.turned(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.25, 0.0), Vector2(0.27, 0.03), Vector2(0.23, 0.055), Vector2(0.17, 0.04)]), Vector3(0, up + 0.52, -d + 0.42), "wood", 18); s.turned(PackedVector2Array([Vector2(0.18, 0.012), Vector2(0.0, 0.012)]), Vector3(0, up + 0.52, -d + 0.42), "dark", 14)
	s.at = Transform3D(Basis.IDENTITY, Vector3(0.68, up + 0.52, -d + 0.42))
	for k in 7: s.box(Vector3(0.24, 0.018, 0.31), Vector3(0.0, 0.01 + 0.02 * k, 0), ["cream", "cloth_blue", "red_paint", "cream", "pink_paint", "cloth_green", "straw"][k], Basis(Vector3.UP, r.randf_range(-0.4, 0.4)))        # something to read
	s.at = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.62, up + 0.98, -d + 0.14)); s.turned(PackedVector2Array([Vector2(0.03, 0), Vector2(0.09, 0), Vector2(0.09, 0.17), Vector2(0.03, 0.17)]), Vector3.ZERO, "cream", 14); s.at = Transform3D.IDENTITY; s.curtain(0.15, 0.26, Vector3(-0.535, up + 0.98, -d + 0.235), "cream")
	s.open = true
	s.stand(Vector3(0.16, 1.0, 0.16), Vector3(0.55, HUT.y + 0.30, -0.35), "bronze"); s.turned(PackedVector2Array([Vector2(0.20, 0), Vector2(0.17, 0.05), Vector2(0.0, 0.14)]), Vector3(0.55, HUT.y + 1.30, -0.35), "bronze", 10); s.cushion(Vector2(0.42, 0.42), Vector3(0.55, HUT.y + 1.40, -0.35), 0.16); s.socket("vent", Vector3(0.55, HUT.y + 1.2, -0.35))
	s.stand(Vector3(0.09, 2.0, 0.09), Vector3(0.72, 0.0, d + 0.18), "wood"); s.box(Vector3(0.88, 0.32, 0.05), Vector3(1.14, 1.62, d + 0.25), "floor", Basis(Vector3.BACK, 0.04)); s.beam(Vector3(0.62, 1.90, d + 0.25), Vector3(1.56, 1.93, d + 0.25), 0.06, 0.06, "wood")
	for x in [0.82, 1.42]: s.tube(PackedVector3Array([Vector3(x, 1.90, d + 0.25), Vector3(x, 1.76, d + 0.25)]), 0.010, "rope", 4)
	s.at = Transform3D(Basis.IDENTITY, Vector3(-1.75, 0, d + 0.55)); _lamp_post(s); s.at = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w + 0.5, 0, -0.1)); PIECES.draw(PIECES.pick("yard", "", r, "firewood"), s, Vector3(1.5, 0.8, 0.6), r, look); s.at = Transform3D.IDENTITY


## A lantern on whatever branch would do for a post.
static func _lamp_post(s) -> void:
	_root(s, PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0.05, 0.6, 0.02), Vector3(-0.04, 1.3, 0), Vector3(0.02, 1.85, 0.02), Vector3(0.10, 2.05, 0.02)]), PackedFloat32Array([0.16, 0.11, 0.09, 0.09, 0.06]), 0.5); _root(s, PackedVector3Array([Vector3(0.0, 1.66, 0), Vector3(-0.20, 1.82, 0.02), Vector3(-0.46, 1.86, 0.03)]), PackedFloat32Array([0.07, 0.05, 0.035]), 2.0); s.solid(Vector3(0.22, 2.0, 0.22), Vector3(0, 1.0, 0))
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(-0.42, 1.84, 0.03)); _lantern(s); s.lamps.append(s._now * Vector3(0, -0.25, 0.3)); s.at = was; s.cushion(Vector2(0.3, 0.3), Vector3(0.08, 2.05, 0.02), 0.13)


static func _lantern(s) -> void:
	s.hang(0.0, 0.0, 0.3); s.box(Vector3(0.02, 0.14, 0.02), Vector3(0, -0.06, 0), "dark"); s.box(Vector3(0.24, 0.04, 0.24), Vector3(0, -0.14, 0), "dark"); s.box(Vector3(0.17, 0.26, 0.17), Vector3(0, -0.29, 0), "lantern"); s.box(Vector3(0.24, 0.04, 0.24), Vector3(0, -0.44, 0), "dark")
	for x in [-0.1, 0.1]:
		for z in [-0.1, 0.1]: s.box(Vector3(0.02, 0.28, 0.02), Vector3(x, -0.29, z), "dark")
	s.unhang()


static func _draw_house(s, r: RandomNumberGenerator, look: Dictionary, p: Dictionary) -> void:
	s.roofing = "thatch"; s.floor_y = 0.0; s.storey = 3.0; look.walk_in = true; look.fits = DOOR.y; look.round = true; look.lit = 1.0; look.green = 0.0
	s.mark(); _walls(s, r, look); s.indoors_round(WALL - 0.05); _roof(s); _stump(s); _roots(s, r)
	if not s.low: _inside(s, r, look)
	_chimney(s); _porch(s, r, look)


## Cob: hand-made, so it's nowhere quite round, and thickest at the foot.
static func _wall(s, a0: float, a1: float) -> void:
	var n := maxi(1, int((a1 - a0) / (0.40 if s.low else 0.09))); var out := []; var in_ := []
	for j in (2 if s.low else 7):
		var t := float(j) / (1 if s.low else 6); var line := PackedVector3Array(); var back := PackedVector3Array()
		for i in n + 1:
			var a := lerpf(a0, a1, float(i) / n); var edge := smoothstep(0.0, 0.12, minf(a - a0, a1 - a)); var y := t * (roof(a, WALL) - 0.22)
			var lump: float = (s.lumps.get_noise_3d(sin(a) * 9.0, y * 2.0, cos(a) * 9.0) * 0.16 + 0.10 * pow(1.0 - t, 3.0)) * edge
			line.append(dir(a) * (WALL + THICK * 0.5 + lump) + Vector3(0, y, 0)); back.append(dir(a) * (WALL - THICK * 0.5 + lump * 0.4) + Vector3(0, y, 0))
		out.append(line); in_.append(back)
	s.sheet(out, "wall"); s.open = false; s.sheet(in_, "wall", true); s.open = true
	var bits := maxi(1, int((a1 - a0) / 0.34))
	for i in bits:
		var lo := lerpf(a0, a1, float(i) / bits)
		var hi := lerpf(a0, a1, float(i + 1) / bits)
		var a := (lo + hi) * 0.5
		# Seal the cob wall up to its visible eaves. The former fixed
		# 2.9m box stopped short of the sloped upper wall.
		var top := maxf(roof(lo, WALL), maxf(roof(a, WALL), roof(hi, WALL))) - 0.18
		s.at = Transform3D(Basis(Vector3.UP, a), dir(a) * WALL)
		s.solid(Vector3((a1 - a0) / bits * WALL + 0.12, top, THICK), Vector3(0, top * 0.5, 0))
	s.at = Transform3D.IDENTITY


static func _walls(s, r, look) -> void:
	var wide := 1.75; var half := asin(wide * 0.5 / WALL); var stops := [[-asin((DOOR.x + 0.3) * 0.5 / WALL), asin((DOOR.x + 0.3) * 0.5 / WALL)]]
	for a: float in WINDOWS: stops.append([a - half, a + half])
	stops.sort_custom(func(x, y): return x[0] < y[0])
	for i in stops.size(): _wall(s, stops[i][1], stops[(i + 1) % stops.size()][0] + (TAU if i == stops.size() - 1 else 0.0))
	for a: float in WINDOWS:
		s.at = Transform3D(Basis(Vector3.UP, a), dir(a) * WALL * cos(half)); var high := roof(a, WALL) - 0.2; look.sill = {}
		_window(s, Vector3(wide + 0.06, high, THICK), r, look)
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, FLOOR, WALL)); _door(s, Vector3(DOOR.x + 0.34, roof(0.0, WALL) - 0.2 - FLOOR, THICK + 0.04)); s.at = Transform3D.IDENTITY
	s.box(Vector3(1.9, FLOOR, 1.5), Vector3(0, FLOOR * 0.5, WALL + 0.45), "stone"); s.box(Vector3(1.5, FLOOR * 0.55, 0.8), Vector3(0.1, FLOOR * 0.27, WALL + 1.45), "stone")
	s.ramp(Vector3(0, 0.0, WALL + 2.3), Vector3(0, FLOOR, WALL + 1.1), 1.8)


## Four small panes, a fat frame and a stone sill with snow on it.
static func _window(s, size: Vector3, r, look) -> void:
	var sill := 0.95; var head := 2.02; var wide := 1.24; var side := (size.x - wide) * 0.5
	s.stand(Vector3(size.x, sill, size.z), Vector3.ZERO, "wall"); s.stand(Vector3(size.x, size.y - head, size.z), Vector3(0, head, 0), "wall")
	for k in [-1.0, 1.0]:
		s.stand(Vector3(side, head - sill, size.z), Vector3(k * (size.x - side) * 0.5, sill, 0), "wall"); s.box(Vector3(0.13, head - sill + 0.2, size.z + 0.10), Vector3(k * wide * 0.5, (sill + head) * 0.5, 0), "wood", Basis(Vector3.BACK, k * 0.02))
	s.box(Vector3(wide + 0.36, 0.15, size.z + 0.13), Vector3(0, head + 0.02, 0), "wood", Basis(Vector3.BACK, 0.015)); s.box(Vector3(wide + 0.44, 0.13, size.z * 0.5 + 0.17), Vector3(0, sill - 0.05, size.z * 0.25 + 0.085), "stone"); s.open = false; s.box(Vector3(wide + 0.36, 0.08, 0.40), Vector3(0, sill - 0.03, -0.20), "wood"); s.open = true
	if s.snow > 0.1 and not s.low: s.cushion(Vector2(wide + 0.3, 0.2), Vector3(0, sill + 0.02, size.z * 0.5 + 0.08), 0.10)
	var glass: int = s.pane(Vector2(wide, head - sill), Vector3(0, (sill + head) * 0.5, 0.02), "glass")
	PIECES._window_solid(s, size, look, Rect2(-wide * 0.5, sill, wide, head - sill), s.loose.size() + 1 if glass > 0 else 0)
	if s.low: return
	s.loosen("bars", {"pane": glass}); s.box(Vector3(0.07, head - sill, 0.07), Vector3(0, (sill + head) * 0.5, 0.05), "wood"); s.box(Vector3(wide, 0.07, 0.07), Vector3(0, (sill + head) * 0.5 + 0.03, 0.05), "wood"); s.fixed()


## Six fat boards on iron straps, rounded off at the top corners, on one set of hinges.
static func _door(s, size: Vector3) -> void:
	PIECES._doorway(s, size, DOOR.x, DOOR.y)
	# Doorway builds the visual lintel but leaves its center uncollided.
	# A flying penguin must hit the lintel, without blocking the actual door.
	var lintel := size.y - DOOR.y
	if lintel > 0.0:
		s.solid(Vector3(size.x, lintel, size.z), Vector3(0, DOOR.y + lintel * 0.5, 0))
	var here: Transform3D = s.at; var out: bool = s.open; s.open = false
	for k in [-1.0, 1.0]: s.tri(Vector3(k * DOOR.x * 0.5, DOOR.y, size.z * 0.5 + 0.03) if k < 0 else Vector3(DOOR.x * 0.5 - 0.3, DOOR.y, size.z * 0.5 + 0.03), Vector3(-DOOR.x * 0.5, DOOR.y - 0.3, size.z * 0.5 + 0.03) if k < 0 else Vector3(DOOR.x * 0.5, DOOR.y - 0.3, size.z * 0.5 + 0.03), Vector3(-DOOR.x * 0.5 + 0.3, DOOR.y, size.z * 0.5 + 0.03) if k < 0 else Vector3(DOOR.x * 0.5, DOOR.y, size.z * 0.5 + 0.03), "wood")
	s.at = here * Transform3D(Basis.IDENTITY, Vector3(-DOOR.x * 0.5 + 0.06, 0.03, 0.0)); var drawn: Dictionary = s.begin(); var w := DOOR.x - 0.13; var h := DOOR.y - 0.12
	for k in 6: s.box(Vector3(w / 6.0 - 0.012, h, 0.08), Vector3(w * (k + 0.5) / 6.0, h * 0.5, 0), "door")
	if not s.low:
		for y in [0.17, 0.80]:
			s.box(Vector3(w * 0.96, 0.15, 0.13), Vector3(w * 0.5, h * y, 0), "wood"); s.box(Vector3(w * 0.72, 0.05, 0.145), Vector3(w * 0.36, h * y, 0), "dark")
			for k in 5: s.box(Vector3(0.035, 0.035, 0.16), Vector3(w * (0.1 + 0.14 * k), h * y, 0), "bronze")
		for z in [0.06, -0.06]: s.box(Vector3(0.07, 0.30, 0.03), Vector3(w - 0.17, h * 0.47, z), "dark"); s.tube(PackedVector3Array([Vector3(w - 0.17, h * 0.53, z), Vector3(w - 0.17, h * 0.52, z * 2.0), Vector3(w - 0.17, h * 0.42, z * 2.0), Vector3(w - 0.17, h * 0.41, z)]), 0.018, "bronze", 5)
		s.door(drawn, w, h, 0.0)
	s.at = here; s.open = out


## Thatch, in slices like a cake, under a good deal of snow, with pine tucked in under the edge of it.
static func _roof(s) -> void:
	var n := 14; s.joined = true
	for i in n:
		var a := TAU * (i - 0.5) / n; var b := TAU * (i + 0.5) / n
		MAKER._slope(s, dir(a) * EAVES + Vector3(0, roof(a, EAVES), 0), dir(b) * EAVES + Vector3(0, roof(b, EAVES), 0), dir(b) * CROWN + Vector3(0, 5.2, 0), dir(a) * CROWN + Vector3(0, 5.2, 0), 0.0, ROUND, 6)
	s.joined = false
	if s.low: return
	for k in 104:
		var a: float = TAU * (k + s.spare.randf()) / 104.0; var from: Vector3 = dir(a) * (EAVES - s.spare.randf_range(0.05, 0.28)) + Vector3(0, roof(a, EAVES) - 0.13, 0)
		_sprig(s, from, (dir(a) * s.spare.randf_range(0.2, 0.7) + dir(a + PI * 0.5) * s.spare.randf_range(-0.8, 0.8) - Vector3(0, s.spare.randf_range(0.5, 1.0), 0)).normalized(), s.spare.randf_range(0.28, 0.55))


## The end of a pine bough.
static func _sprig(s, from: Vector3, go: Vector3, long: float) -> void:
	var side := go.cross(Vector3.UP).normalized(); var up := side.cross(go); var paint := "leaf_dark" if s.spare.randf() < 0.75 else "leaf"
	for i in 9:
		var t := i / 8.0; var at := from + go * long * t; var out := long * 0.42 * (1.0 - t * 0.72)
		for k in ([-1.0, 1.0] if i < 8 else [0.0]): s.leaf(at, at + go * long * 0.24 + side * k * out + up * s.spare.randf_range(-0.10, 0.10) * long, 0.028, paint)


## The stump: ribbed like an old tree is, split from the top, hollow, with snow in it.
static func _trunk(a: float, y: float) -> float:
	var ribs := 0.0
	for q: Array in ROOTS: ribs = maxf(ribs, exp(-pow(wrapf(a - q[0], -PI, PI) / 0.24, 2.0)))
	var up := clampf((y - 4.5) / 5.0, 0.0, 1.0); var flare := pow(1.0 - up, 3.0)
	var twist := a + (y - 4.5) * 0.05; var folds := 1.0 - absf(sin(twist * 4.5 + 0.4 * sin(y * 0.7))); var small := 1.0 - absf(sin(twist * 10.5 + 0.5 * sin(y * 0.9 + a)))
	return lerpf(1.62, 1.16, sqrt(up)) + flare * (0.35 + 0.85 * ribs) + 0.16 * ribs - 0.30 * folds * folds - 0.12 * small * small


static func _top(a: float) -> float:
	var split := exp(-pow(wrapf(a - 0.62, -PI, PI) / 0.16, 2.0)) * 2.6 + exp(-pow(wrapf(a + 2.35, -PI, PI) / 0.22, 2.0)) * 2.1
	return 9.4 + 0.55 * sin(a + 2.6) + 0.35 * sin(a * 3.0 + 0.7) + 0.22 * sin(a * 8.0) + 0.16 * sin(a * 19.0 + 2.0) - split


static func _stump(s) -> void:
	var n := 14 if s.low else 96; var up := 3 if s.low else 14; var out := []; var in_ := []; var lay := []; var rim := PackedVector3Array(); var fat := PackedFloat32Array()
	for j in up + 1:
		var line := PackedVector3Array(); var on := PackedVector2Array(); var back := PackedVector3Array()
		for i in n + 1:
			var a := TAU * i / n; var y := lerpf(4.35, _top(a), float(j) / up); line.append(dir(a) * _trunk(a, y) + Vector3(0, y, 0)); on.append(Vector2(y, a * 1.5)); back.append(dir(a) * (_trunk(a, y) - 0.30) + Vector3(0, y, 0))
		out.append(line); in_.append(back); lay.append(on)
	s.sheet(out, "bark", false, lay); s.open = false; s.sheet(in_, "bark", true, lay); s.open = true
	s.sheet([out[-1], in_[-1]], "wood")
	s.prism(12, 1.02, 7.2, 7.3, "dark")
	if s.low: return
	s.cushion(Vector2(1.7, 1.7), Vector3(0, 7.25, 0), 0.6)
	for i in n + 1:
		var a := TAU * i / n; rim.append(dir(a) * (_trunk(a, _top(a)) - 0.15) + Vector3(0, _top(a) + 0.02, 0)); fat.append(clampf(0.17 + 0.12 * sin(a * 5.0 + 1.0) - 0.16 * absf(_top(a + 0.05) - _top(a - 0.05)) / 0.14, 0.0, 0.3))
	s.tube(rim, fat, "snow", 7)
	s.hull(PackedVector3Array(range(12).map(func(i): return dir(TAU * i / 12.0) * 1.75 + Vector3(0, 4.6, 0)) + range(12).map(func(i): return dir(TAU * i / 12.0) * 1.3 + Vector3(0, 7.5, 0))))


## Down over the roof, over the edge, and into the ground a way out from the wall. Not round: they've got sinews.
static func _root(s, line: PackedVector3Array, fat: PackedFloat32Array, twist: float) -> void:
	var sides := 5 if s.low else 14; var rows := []; var lay := []; var gone := 0.0
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); var side := along.cross(Vector3.UP); side = Vector3.RIGHT if side.length() < 0.05 else side.normalized()
		var up := side.cross(along); var ring := PackedVector3Array(); var on := PackedVector2Array(); gone += line[i].distance_to(line[maxi(i - 1, 0)])
		for k in sides + 1:
			var a := TAU * k / sides; var sinew := absf(sin(a * 1.5 + twist + gone * 0.35)); var rad: float = fat[i] * (1.12 - 0.34 * pow(1.0 - sinew, 2.0) + 0.07 * sin(a * 4.0 + gone * 2.3 + twist))
			ring.append(line[i] + (side * cos(a) * 1.1 + up * sin(a) * 0.92) * rad); on.append(Vector2(gone, TAU * fat[i] * k / sides))
		rows.append(ring); lay.append(on)
	s.sheet(rows, "bark", true, lay)


static func _roots(s, r) -> void:
	for q: Array in ROOTS:
		var line := PackedVector3Array(); var fat := PackedFloat32Array(); var a: float = q[0]; var far: float = q[2]; var wild: float = q[3]; var bend := EAVES + 0.05; var n := 8 if s.low else 30
		for i in n:
			var t := float(i) / (n - 1); var out := lerpf(1.25, far, t); var way: float = a + wild * sin(t * 6.0) * t + 0.045 * sin(t * 15.0 + a * 4.0); var thick: float = q[1] * lerpf(1.25, 0.72, smoothstep(0.0, 0.8, t))
			var on := roof(way, minf(out, EAVES)) + thick * 0.62 + 0.10 * sin(t * 13.0 + a); var over := clampf((out - bend + 0.55) / (far - bend + 0.55), 0.0, 1.0)
			line.append(dir(way) * out + Vector3(0, lerpf(on + 0.30 * sin(over * PI), -0.75, smoothstep(0.0, 1.0, over)), 0)); fat.append(thick * (1.0 + 0.13 * sin(t * 21.0 + a * 5.0)) * (1.0 + 0.40 * smoothstep(0.78, 0.92, t)))
		_root(s, line, fat, a)
		if s.low: continue
		for i in range(0, n - 2, 2):                                                   # (you can bump into it, and stand on it)
			var m := (line[i] + line[i + 2]) * 0.5; var along := (line[i + 2] - line[i]).normalized(); var side := along.cross(Vector3.UP).normalized(); s.solids.append([Transform3D(Basis(side, side.cross(along), -along), m), Vector3(fat[i + 1] * 1.8, fat[i + 1] * 1.7, line[i].distance_to(line[i + 2]) + 0.1)])
		for k in 4:                                                                 # and it divides, on the way down
			var from := line[n - 8 + k]; var turn: float = [-1.0, 0.75, -0.35, 0.3][k] + r.randf_range(-0.2, 0.2); var go := dir(a + wild * sin(5.0)).rotated(Vector3.UP, turn); var toe := PackedVector3Array(); var thin := PackedFloat32Array(); var long: float = r.randf_range(1.5, 2.5)
			for i in 9: var t := i / 8.0; toe.append(from + go * t * long + go.cross(Vector3.UP) * 0.20 * sin(t * 5.0 + k * 2.0) * t); toe[-1].y = lerpf(from.y, -0.02, smoothstep(0.0, 0.62, t)) + 0.09 * sin(t * 8.0 + k) * (1.0 - t) - 0.12 * smoothstep(0.75, 1.0, t); thin.append(q[1] * lerpf(0.62, 0.10, pow(t, 0.7)))
			_root(s, toe, thin, a + k)
		if absf(wrapf(a, -PI, PI)) > 0.6:                                             # a thin one that's crept off over the roof by itself
			var vine := PackedVector3Array(); var thin := PackedFloat32Array(); var side_ := 1.0 if r.randf() < 0.5 else -1.0
			for i in 14: var t := i / 13.0; var way := a + side_ * (0.10 + 0.30 * t + 0.05 * sin(t * 11.0)); var out := lerpf(1.6, EAVES + 0.2, t); vine.append(dir(way) * out + Vector3(0, roof(way, minf(out, EAVES)) + 0.12 - 0.9 * smoothstep(0.9, 1.0, t), 0)); thin.append(lerpf(0.20, 0.05, t))
			_root(s, vine, thin, a * 3.0)
		var lie := PackedVector3Array(); var deep := PackedFloat32Array()                # what snow's stayed on top
		for i in range(2, 19): lie.append(line[i] + Vector3(0, fat[i] * 0.66, 0)); deep.append(fat[i] * clampf(0.55 + 0.45 * sin(i * 1.1 + a * 3.0), 0.0, 0.85) * (0.0 if i in [2, 18] else 1.0))
		s.tube(lie, deep, "snow", 8)


static func _chimney(s) -> void:
	s.at = Transform3D(Basis(Vector3.UP, HEARTH), dir(HEARTH) * (WALL - 0.75)); var top := 7.0
	for i in (3 if s.low else 17):
		var y := 2.4 + (top - 2.4) * i / (3.0 if s.low else 17.0); var k: float = 0.92 - 0.014 * i; s.stand(Vector3(k + 0.05 * sin(i * 2.7), (top - 2.4) / (3.0 if s.low else 17.0) - 0.015, k + 0.05 * sin(i * 1.9 + 1.0)), Vector3(0.02 * sin(i * 1.3), y, 0), "stone")
	s.stand(Vector3(0.88, 0.16, 0.88), Vector3(0, top, 0), "stone"); s.stand(Vector3(0.44, 0.03, 0.44), Vector3(0, top + 0.15, 0), "dark"); s.solid(Vector3(0.85, 4.4, 0.85), Vector3(0, 4.9, 0))
	s.socket("chimney", Vector3(0, top + 0.2, 0)); s.at = Transform3D.IDENTITY


## What's by the door: a lantern, the bell to pull, a chest, the bits and pieces.
static func _porch(s, r, look) -> void:
	s.at = Transform3D(Basis.IDENTITY, Vector3(1.08, 2.32, WALL + 0.42)); s.beam(Vector3(0, 0.12, -0.3), Vector3(0, 0.16, 0.06), 0.05, 0.05, "wood")
	s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0)); _lantern(s); s.lamps.append(Vector3(1.08, 2.0, WALL + 0.75))
	if s.low: s.at = Transform3D.IDENTITY; return
	s.at = Transform3D(Basis.IDENTITY, Vector3(-1.22, 2.35, WALL + 0.62)); s.beam(Vector3(0, 0.02, -0.5), Vector3(0, 0.0, 0.05), 0.05, 0.05, "wood"); PIECES.draw(PIECES.pick("hanging", "", r, "bell"), s, Vector3.ONE, r, look)
	s.hang(0.0, 0.0, 0.7); s.tube(PackedVector3Array([Vector3(0, -0.42, 0), Vector3(0.01, -0.8, 0)]), 0.012, "rope", 4); s.turned(PackedVector2Array([Vector2(0.015, 0), Vector2(0.05, 0.02), Vector2(0.035, 0.20), Vector2(0.03, 0.26), Vector2(0, 0.28)]), Vector3(0.01, -1.06, 0), "cloth", 8); s.unhang()
	s.at = Transform3D(Basis(Vector3.UP, -0.62), dir(-0.70) * (WALL + 1.05)); s.stand(Vector3(1.05, 0.42, 0.55), Vector3.ZERO, "door")           # the chest
	for x in [-0.4, 0.4]: s.box(Vector3(0.06, 0.46, 0.59), Vector3(x, 0.22, 0), "bronze")
	s.stand(Vector3(1.11, 0.10, 0.60), Vector3(0, 0.42, 0), "wood"); s.box(Vector3(0.13, 0.14, 0.04), Vector3(0, 0.36, 0.29), "gold"); s.cushion(Vector2(1.1, 0.6), Vector3(0, 0.51, 0), 0.14); s.solid(Vector3(1.1, 0.55, 0.6), Vector3(0, 0.27, 0))
	for q in [[-1.05, 0.9, 0.19], [0.62, 0.62, 0.17], [0.70, 0.80, 0.13]]:                                                                # crocks
		s.at = Transform3D(Basis.IDENTITY, dir(q[0]) * (WALL + q[1])); s.turned(PackedVector2Array([Vector2(q[2] * 0.6, 0), Vector2(q[2], q[2] * 0.8), Vector2(q[2] * 0.9, q[2] * 1.7), Vector2(q[2] * 0.55, q[2] * 2.1), Vector2(q[2] * 0.7, q[2] * 2.3), Vector2(0, q[2] * 2.2)]), Vector3.ZERO, "jar", 12)
	s.at = Transform3D(Basis(Vector3.UP, 1.45), dir(1.02) * (WALL + 0.72)); PIECES.draw(PIECES.pick("yard", "", r, "firewood"), s, Vector3(1.5, 0.9, 0.6), r, look)
	s.at = Transform3D.IDENTITY


# ---- indoors ----
## How far it is to the wall from in here, looking [a]. (It's flat where the windows and the door are.)
static func _inner(a: float) -> float:
	var half := asin(0.875 / WALL); a = wrapf(a, -PI, PI)
	if absf(a) < 0.20: return (WALL - THICK * 0.5 - 0.02) / cos(a)
	for w: float in WINDOWS:
		var off := wrapf(a - w, -PI, PI)
		if absf(off) < half: return (WALL * cos(half) - THICK * 0.5) / cos(off)
	return WALL - THICK * 0.5 - 0.02


static func _inside(s, r, look) -> void:
	s.open = false; s.mark()
	var ring := PackedVector2Array(); for i in 28: ring.append(Vector2(sin(TAU * i / 28.0), cos(TAU * i / 28.0)) * (WALL - 0.1))
	s.slab(ring, 0.0, FLOOR - 0.02, "dark", PackedVector2Array(), true); var x := -WALL + 0.2; var row := 0
	while x < WALL - 0.2:                                                          # floorboards, whatever lengths there were
		var wide: float = r.randf_range(0.19, 0.29); var long := sqrt(maxf(0.05, pow(WALL - 0.12, 2.0) - pow(maxf(absf(x), absf(x + wide)) , 2.0))); var z := -long; row += 1
		while z < long - 0.05:
			var bit: float = minf(r.randf_range(1.4, 3.4), long - z); s.box(Vector3(wide - 0.012, 0.03, bit - 0.010), Vector3(x + wide * 0.5, FLOOR - 0.015 + r.randf_range(-0.002, 0.002), z + bit * 0.5), "floor"); z += bit
		x += wide
	for q in [[0.0, FLOOR + 0.007, 0.85, FLOOR + 0.007], [0.012, FLOOR, 0.012, FLOOR + 0.55]]:                                                 # it's darker along the foot of the wall
		var from := PackedVector3Array(); var to := PackedVector3Array()
		for i in 97: var a := -TAU * i / 96.0; from.append(dir(a) * (_inner(a) - q[0]) + Vector3(0, q[1], 0)); to.append(dir(a) * (_inner(a) - q[2]) + Vector3(0, q[3], 0))
		s.shade_along(from, to)
	var edge := PackedVector3Array(); var off := PackedVector3Array()
	for i in 49: var a := -TAU * i / 48.0; edge.append(Vector3(0.2, FLOOR + 0.006, 0.6) + dir(a) * 1.92); off.append(Vector3(0.2, FLOOR + 0.006, 0.6) + dir(a) * 2.14)
	s.shade_along(edge, off); _rug(s, Vector3(0.2, FLOOR, 0.6), 1.95)
	for k in 14:                                                                  # what holds the roof up
		var a := TAU * (k + 0.5) / 14.0; var last := Vector3.ZERO
		for r_: float in [WALL - 0.12, 3.9, 3.1, 2.3, CROWN - 0.12]:
			var q := dir(a) * r_ + Vector3(0, roof(a, r_) - 0.43, 0)
			if last != Vector3.ZERO: s.beam(last, q, 0.12, 0.15, "wood")
			last = q
	s.tube(PackedVector3Array(range(21).map(func(i): return dir(TAU * i / 20.0) * (CROWN - 0.10) + Vector3(0, 4.74, 0))), 0.13, "wood", 7)
	s.at = Transform3D(Basis(Vector3.UP, HEARTH + PI), dir(HEARTH) * (WALL - 0.62) + Vector3(0, FLOOR, 0)); _hearth(s)
	s.at = Transform3D(Basis(Vector3.UP, 2.42 + PI), dir(2.42) * 3.05 + Vector3(0, FLOOR, 0)); _bed(s, r)                                       # Larry's: long, for the legs
	s.at = Transform3D(Basis(Vector3.UP, 0.4), dir(3.35) * 3.15 + Vector3(0, FLOOR, 0)); PIECES._room_nest(s, Vector3.ONE, r, {"bare": true})     # Stiffles's
	s.soft(0.0, 0.34); s.dropped(Vector2(1.25, 1.05), Vector3(0.18, 0.02, 0.12), func(x: float, z: float) -> float: return PIECES._nest_high(s, x + 0.18, z + 0.12), "quilt", 0.5); s.dropped(Vector2(0.75, 0.6), Vector3(-0.34, 0.07, -0.10), func(x: float, z: float) -> float: return PIECES._nest_high(s, x - 0.34, z - 0.10), "knit_blue", -0.4); s.cushion_of(Vector2(0.60, 0.42), Vector3(-0.30, 0.22, -0.38), 0.17, "knit_cream", Basis(Vector3.UP, 0.7)); s.firm()
	for a: float in WINDOWS:
		s.at = Transform3D(Basis(Vector3.UP, a + PI), dir(a) * (WALL * cos(asin(0.875 / WALL)) - THICK * 0.5 - 0.13)); s.beam(Vector3(-0.92, 2.22, 0), Vector3(0.92, 2.22, 0), 0.035, 0.035, "wood")
		for k in [-1.0, 1.0]: s.curtain(0.40, 1.38, Vector3(k * 0.70, 2.21, 0), "cloth" if a in [0.80, -0.80] else "cloth_green")
	s.at = Transform3D(Basis(Vector3.UP, 1.36 + PI), dir(1.36) * (WALL - 0.24) + Vector3(0, FLOOR, 0)); s.shade(Vector2(1.5, 0.35), Vector3(0, 0, 0.17), 0.25); GOODS.shelves(s, "honey", Vector2(1.5, 2.1), r); s.solid(Vector3(1.5, 2.1, 0.4), Vector3(0, 1.05, 0.2))
	s.at = Transform3D(Basis(Vector3.UP, -1.15 + PI), dir(-1.15) * (WALL - 0.55) + Vector3(0, FLOOR, 0)); PIECES._room_trunks(s, Vector3.ONE, r, look)
	for q in PICTURES:
		s.at = _picture_at(q); var high: float = q[2] * q[1].size.y * 1088.0 / (q[1].size.x * 1536.0); s.box(Vector3(q[2] + 0.10, high + 0.10, 0.008), Vector3.ZERO, "cream")
		for c in [-1.0, 1.0]: s.box(Vector3(0.05, 0.05, 0.02), Vector3(c * q[2] * 0.48, high * 0.5 + 0.02, 0.005), "red_paint")
	s.at = Transform3D(Basis.IDENTITY, Vector3(0.2, 4.6, 0.0)); s.hang(0.0, 0.0, 0.05); s.tube(PackedVector3Array([Vector3(0, 2.4, 0), Vector3(0, -1.05, 0)]), 0.014, "rope", 4)       # a lantern, let down through the hollow of the stump
	s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.22, 0.10), Vector2(0.25, 0.24), Vector2(0.20, 0.38), Vector2(0.09, 0.46), Vector2(0, 0.46)]), Vector3(0, -1.5, 0), "lantern", 14); s.unhang(); s.socket("lamp", Vector3(0, -1.72, 0.05))
	s.at = Transform3D.IDENTITY; s.open = true
	s.socket("bed", dir(3.35) * 3.15 + Vector3(0, FLOOR + 0.2, 0)); s.socket("bed_2", dir(2.42) * 3.05 + Vector3(0, FLOOR + 0.5, 0)); s.socket("up", Vector3(0.1, FLOOR, 0.7))


## Old scarves, plaited and wound round and round. It doesn't lie quite flat.
static func _rug(s, mid: Vector3, wide: float) -> void:
	var old := ["knit", "knit_cream", "knit_blue", "knit_brown", "knit_gold", "knit", "knit_green", "knit_cream", "knit_blue", "knit_brown", "knit"]; var each := wide / old.size()
	for k in old.size():
		var rows := []; var lay := []
		for j in 5:
			var line := PackedVector3Array(); var on := PackedVector2Array(); var t := j / 4.0; var n := 56
			for i in n + 1:
				var a := TAU * i / n; var out := (wide - each * k - each * t) * (1.0 + 0.018 * sin(a * 3.0 + 1.0) + 0.010 * sin(a * 7.0)); var lift := 0.012 + 0.030 * sqrt(maxf(0.0, 1.0 - pow(t * 2.0 - 1.0, 2.0))) * (0.85 + 0.15 * sin(a * 40.0 * (1.0 - k / 13.0))) + 0.022 * maxf(0.0, sin(a * 2.0 + 0.8)) * pow(out / wide, 6.0)
				line.append(mid + dir(a) * out + Vector3(0, lift, 0)); on.append(Vector2(out * a, t * each))
			rows.append(line); lay.append(on)
		s.sheet(rows, old[k], false, lay)


static func _hearth(s) -> void:
	s.shade(Vector2(2.1, 1.35), Vector3(0, 0, 0.28), 0.28)
	for x in [-0.72, 0.72]: s.stand(Vector3(0.36, 1.15, 0.8), Vector3(x, 0, 0), "stone")
	s.stand(Vector3(2.0, 0.30, 0.95), Vector3(0, 1.15, 0.02), "stone"); s.stand(Vector3(1.6, 0.9, 0.7), Vector3(0, 1.45, -0.05), "stone"); s.stand(Vector3(1.1, 1.5, 0.55), Vector3(0, 2.35, -0.12), "stone"); s.stand(Vector3(1.1, 1.15, 0.08), Vector3(0, 0, -0.36), "dark"); s.stand(Vector3(2.1, 0.09, 1.35), Vector3(0, 0, 0.28), "stone")
	s.box(Vector3(2.1, 0.10, 0.36), Vector3(0, 1.50, 0.42), "wood"); s.solid(Vector3(1.9, 3.0, 0.9), Vector3(0, 1.5, 0))
	for q in [[-0.16, 0.0, 0.5], [0.16, 0.05, -0.4], [0.0, 0.16, 0.15]]: s.tube(PackedVector3Array([Vector3(q[0] - 0.36, 0.17 + q[1], 0.10 + q[2] * 0.2), Vector3(q[0] + 0.32, 0.19 + q[1], 0.10 - q[2] * 0.3)]), 0.075, "bark", 7)
	s.turned(PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.42, 0.045), Vector2(0.22, 0.075), Vector2(0, 0.085)]), Vector3(0, 0.085, 0.08), "dark", 14)                              # ash, and what's still hot in it
	if not s.low: for i in 46: var a := i * 2.39996; var out := 0.40 * sqrt((i + 0.5) / 46.0); var k: float = 0.020 + 0.022 * absf(sin(i * 5.7)); s.turned(PackedVector2Array([Vector2(k * 0.7, -k), Vector2(k, -k * 0.2), Vector2(k * 0.75, k * 0.6), Vector2(0, k * 0.8)]), Vector3(cos(a) * out * 1.05, 0.165 - out * 0.12, 0.08 + sin(a) * out * 0.62), "red_lantern" if sin(i * 3.1) > -0.15 else "bark", 5)
	s.socket("fire", Vector3(0, 0.16, 0.12))
	s.tube(PackedVector3Array([Vector3(0, 1.15, 0.1), Vector3(0, 0.86, 0.1)]), 0.012, "dark", 4); s.turned(PackedVector2Array([Vector2(0.08, 0), Vector2(0.19, 0.06), Vector2(0.21, 0.18), Vector2(0.17, 0.26), Vector2(0.19, 0.28), Vector2(0.12, 0.26), Vector2(0, 0.24)]), Vector3(0, 0.60, 0.1), "dark", 12)
	if s.low: return
	var shelf: Transform3D = s.at; s.loosen("clay"); s.at = shelf * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(0, 1.55, 0.44)); var r: RandomNumberGenerator = s.spare      # what's ended up on the mantelpiece
	GOODS._honey_jar(s, Vector3(-0.64, 0, 0.01), r); GOODS._bottle(s, Vector3(-0.44, 0, 0.03), r); GOODS._lucky_cat(s, Vector3(0.0, 0, 0.0), r); GOODS._bottle(s, Vector3(0.40, 0, -0.01), r); GOODS._weed_jar(s, Vector3(0.60, 0, 0.02), r); s.fixed(); s.at = shelf


static func _bed(s, _r) -> void:
	s.shade(Vector2(1.2, 2.6), Vector3.ZERO, 0.34)
	s.stand(Vector3(1.15, 0.30, 2.5), Vector3(0, 0.08, 0), "wood"); s.stand(Vector3(1.30, 1.35, 0.12), Vector3(0, 0, -1.28), "door"); s.stand(Vector3(1.25, 0.62, 0.10), Vector3(0, 0, 1.26), "door"); s.solid(Vector3(1.2, 0.5, 2.5), Vector3(0, 0.25, 0))
	s.soft(0.30, 0.58); s.springy(Vector3(1.3, 0.9, 2.6), Vector3(0, 0.62, 0), 0.86, "feather", Color("f4efe2"))
	s.cushion_of(Vector2(1.12, 2.42), Vector3(0, 0.36, 0), 0.20, "cream"); s.blanket(Vector2(1.16, 1.70), Vector3(0, 0.57, 0.36), 0.34, "quilt"); s.cushion_of(Vector2(1.26, 0.42), Vector3(0, 0.55, -0.46), 0.09, "knit_cream")
	s.cushion_of(Vector2(0.90, 0.50), Vector3(0.02, 0.52, -0.95), 0.24, "cream", Basis(Vector3.UP, 0.10)); s.cushion_of(Vector2(0.52, 0.40), Vector3(-0.16, 0.68, -0.84), 0.17, "knit", Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, 0.35))
	s.dropped(Vector2(0.62, 1.25), Vector3(0.30, 0.64, 0.72), func(x: float, _z: float) -> float: return -0.10 * smoothstep(0.22, 0.34, x) - 0.35 * smoothstep(0.30, 0.42, x), "knit_gold", 0.25); s.firm()       # (somebody's jumper)
	for x in [-0.55, 0.55]: s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.09, 0.05), Vector2(0, 0.13)]), Vector3(x, 1.35, -1.28), "wood", 8)
