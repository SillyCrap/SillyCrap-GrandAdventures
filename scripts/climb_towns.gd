extends Node3D
class_name ClimbTowns
## The towns up the grand climb, each its own look:
##  - Lantern Pass: a market village on a high pass, strung with red lanterns over the street: houses with
##    red, green and gold roofs, an inn, stalls, gates at either end. Warm, busy, smoky.
##  - Frostbite Monastery: a cliff monastery in blizzard country: a gold-roofed hall and a pagoda round a
##    stone courtyard, a row of prayer wheels that spin as you pass, and the great bell (B rings it: BONG).
## Buildings keep clear of the trail (it's the street).

var houses: Array = []                  # (tests)
var stalls: Array = []
var wheels: Array = []
var bell: Node3D
var sky: SkyLanterns
var rising: SkyLanterns
var bell_rings := 0
var _bell_swing := 0.0
var _rung_by := {}                      # pet -> its last interact time we answered

const MARKET_ROUTE := [
	Vector2(-69.0, -410.2), Vector2(-72.6, -405.2), Vector2(-78.5, -403.5),
	Vector2(-86.2, -403.1), Vector2(-94.0, -407.2), Vector2(-98.9, -414.1),
	Vector2(-94.6, -421.13),
]
const MARKET_INN := Vector2(-84.1, -397.8)
const MARKET_STALLS := [Vector2(-76.2, -400.3), Vector2(-92.9, -402.7), Vector2(-91.0, -412.1)]

const STREET := 1.2                     # extra clear room either side of the trail


func build(level) -> ClimbTowns:
	name = "ClimbTowns"
	_lantern_pass(_pad("lantern_pass"))
	_monastery(_pad("monastery"))
	_spires()
	return self


## The Spires: on the middle spire a lookout (a little pavilion, a telescope trained on the Bear's Peak, benches),
## prayer flags strung spire to spire, and its sign.
var telescope: Node3D
func _spires() -> void:
	var a: Array = _pad("spire_a"); var b: Array = _pad("spire_b"); var c: Array = _pad("spire_c")
	var mid: Vector3 = b[0]
	var peak: Vector3 = HighMountain.PEAK
	var to := Vector3(peak.x - mid.x, 0, peak.z - mid.z).normalized()
	var side := Vector3(-to.z, 0, to.x)
	var spot := mid + side * 3.2                                         # (off the trail across the spire)
	if not off_street(spot, 1.6):
		spot = mid - side * 3.2
	for x in [-1.4, 1.4]:                                                # the pavilion
		for z in [-1.4, 1.4]:
			var p := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.18, 2.8, 0.18); pm.material = Mats.lacquer()
			p.mesh = pm; p.position = spot + side * x + to * z + Vector3(0, 1.4, 0)
			add_child(p)
	var roof := Architecture.roof(3.6, 3.6, 1.0, 0.6, 0.5, Mats.roof("green"))
	roof.position = spot + Vector3(0, 2.8, 0); roof.rotation.y = atan2(to.x, to.z)
	add_child(roof)
	telescope = Node3D.new(); telescope.name = "Telescope"; telescope.position = spot + to * 1.0
	add_child(telescope)
	var leg := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 0.04; lm.bottom_radius = 0.08; lm.height = 1.1
	lm.material = Mats.dark_wood(); leg.mesh = lm; leg.position.y = 0.55; telescope.add_child(leg)
	var tube := MeshInstance3D.new(); var tm := CylinderMesh.new(); tm.top_radius = 0.07; tm.bottom_radius = 0.1; tm.height = 0.9
	tm.material = Mats.gold(); tube.mesh = tm; tube.position.y = 1.15
	tube.basis = Basis(Vector3.RIGHT, PI * 0.5 - 0.25)
	telescope.add_child(tube)
	telescope.rotation.y = atan2(to.x, to.z)
	for k in [-1.0, 1.0]:                                                # benches
		var bench := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.4, 0.1, 0.4); bm.material = Mats.wood()
		bench.mesh = bm; bench.position = spot + side * k * 1.0 - to * 0.9 + Vector3(0, 0.45, 0)
		bench.rotation.y = atan2(to.x, to.z)
		add_child(bench)
	for pair in [[a[0], b[0]], [b[0], c[0]]]:                            # flags spire to spire, over the gorges
		Decor.flags(self, (pair[0] as Vector3) + Vector3(0, 6.0, 0), (pair[1] as Vector3) + Vector3(0, 6.0, 0))
	_sign(spot + Vector3(0, 4.4, 0), "THE SPIRES  -  LOOKOUT", Color(0.85, 0.95, 1.0), atan2(-to.x, -to.z))


func _pad(key: String) -> Array:
	var pd: Array = HighMountain.PADS[key]
	return [Vector3(pd[0], pd[2], pd[1]), pd[3]]


## Clear of the trail (the street) for something [half] across at [at]?
static func off_street(at: Vector3, half: float) -> bool:
	for o in [Vector2.ZERO, Vector2(half, half), Vector2(-half, half), Vector2(half, -half), Vector2(-half, -half),
			Vector2(half + STREET, 0), Vector2(-half - STREET, 0), Vector2(0, half + STREET), Vector2(0, -half - STREET)]:
		if Paths.weight(at.x + o.x, at.z + o.y) > 0.02:
			return false
	return true


## The trail through a place: points every [step] m inside [r] of [c], each with the way along.
static func street(c: Vector3, r: float, step := 6.0) -> Array:
	var out := []
	var t: Array = HighMountain.TRAIL
	for i in t.size() - 1:
		var a := Vector3(t[i].x, c.y, t[i].y); var b := Vector3(t[i + 1].x, c.y, t[i + 1].y)
		var n := maxi(1, int(a.distance_to(b) / step))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			if Vector2(p.x - c.x, p.z - c.z).length() < r:
				out.append([p, (b - a).normalized()])
	return out


# ------------------------------------------------------------------ Lantern Pass

## Leave the new path and its moved buildings clear of spawned trees and rocks.
static func market_clear(x: float, z: float) -> bool:
	if x < -108.0 or x > -63.0 or z < -430.0 or z > -391.0:
		return false
	var p := Vector2(x, z)
	if p.distance_to(MARKET_INN) < 5.3:
		return true
	for stall in MARKET_STALLS:
		if p.distance_to(stall) < 2.3:
			return true
	for i in MARKET_ROUTE.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, MARKET_ROUTE[i], MARKET_ROUTE[i+1])) < 2.5:
			return true
	return false


func _market_overlap(at: Vector3, r: float) -> bool:
	var p := Vector2(at.x, at.z)
	if p.distance_to(MARKET_INN) < r + 5.6:
		return true
	for stall in MARKET_STALLS:
		if p.distance_to(stall) < r + 2.4:
			return true
	for i in MARKET_ROUTE.size() - 1:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, MARKET_ROUTE[i], MARKET_ROUTE[i+1])) < r + 2.4:
			return true
	return false


## The new lane begins and ends on the old climb, so the market never blocks it.
## Its whole length sits on the same leveled, collidable town shelf.
func _market_lane(y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in MARKET_ROUTE.size():
		var prev: Vector2 = MARKET_ROUTE[maxi(0, i-1)]
		var next: Vector2 = MARKET_ROUTE[mini(i+1, MARKET_ROUTE.size()-1)]
		var at: Vector2 = MARKET_ROUTE[i]
		var stride: Vector2 = (next - prev).normalized()
		var across := Vector2(-stride.y, stride.x)
		var half := 1.55 if i == 0 or i == MARKET_ROUTE.size()-1 else 1.90
		for k in [-1.0, 1.0]:
			var p: Vector2 = at + across * half * k
			st.add_vertex(Vector3(p.x, y + 0.035, p.y))
	for i in MARKET_ROUTE.size()-1:
		var j := i*2
		st.add_index(j); st.add_index(j+2); st.add_index(j+1)
		st.add_index(j+1); st.add_index(j+2); st.add_index(j+3)
	st.generate_normals()
	var paving := MeshInstance3D.new()
	paving.name = "LanternMarketFlagstones"
	paving.mesh = st.commit()
	paving.material_override = Mats.stone()
	paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paving)

	var inn := Architecture.house(7.0, 4.2, 2, "gold")
	inn.name = "WarmMugInn"
	inn.position = Vector3(MARKET_INN.x, y, MARKET_INN.y)
	inn.rotation.y = PI
	add_child(inn)
	houses.append(inn)
	_market_sign(inn.position + Vector3(0, 2.87, -2.18), "THE WARM MUG", inn.rotation.y, false)
	for i in MARKET_STALLS.size():
		var at: Vector2 = MARKET_STALLS[i]
		var angle: float = [PI, -2.54, 0.68][i]
		var stall := Kit.place(self, ["stall_red", "stall_veg", "market_goods"][i],
			Vector3(at.x, y, at.y), angle, 2.6, "box")
		if stall:
			stalls.append(stall)
	for i in [1, 5]:
		var p: Vector2 = MARKET_ROUTE[i]
		var target: Vector2 = MARKET_ROUTE[3]
		var along := (target-p).normalized()
		var offset := Vector2(-along.y, along.x) * 2.20
		var yaw := atan2(-along.x, -along.y)
		_market_sign(Vector3(p.x + offset.x, y, p.y + offset.y), "MARKET LANE", yaw, true)
	for at in [Vector3(-74.8, y, -403.6), Vector3(-79.2, y, -406.0),
			Vector3(-89.0, y, -406.7), Vector3(-96.7, y, -407.4)]:
		_stone_lantern(at)


func _market_sign(at: Vector3, wording: String, yaw: float, posted: bool) -> void:
	var frame := Node3D.new()
	frame.name = "CedarMarketPlacard"
	frame.position = at
	frame.rotation.y = yaw
	add_child(frame)
	var y := 1.34 if posted else 0.0
	var panel := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(2.05, 0.43, 0.12)
	slab.material = Mats.dark_wood()
	panel.mesh = slab
	panel.position.y = y
	frame.add_child(panel)
	if posted:
		var post := MeshInstance3D.new()
		var stake := BoxMesh.new()
		stake.size = Vector3(0.16, 1.59, 0.16)
		stake.material = Mats.wood()
		post.mesh = stake
		post.position = Vector3(0, 0.795, -0.12)
		frame.add_child(post)
	var lettering := Label3D.new()
	lettering.text = wording
	lettering.font_size = 46
	lettering.pixel_size = 0.0039
	lettering.outline_size = 4
	lettering.outline_modulate = Color("#43291c")
	lettering.modulate = Color("#f2ce8c")
	lettering.position = Vector3(0, y, 0.064)
	frame.add_child(lettering)


func _lantern_pass(pad: Array) -> void:
	var c: Vector3 = pad[0]; var r: float = pad[1]
	_market_lane(c.y)
	var tiles := ["red", "green", "grey", "gold"]
	var k := 0
	for ring in [[r * 0.5, 14], [r * 0.78, 20]]:
		var rr: float = ring[0]; var cnt: int = ring[1]
		for i in cnt:
			var a := TAU * i / cnt + rr * 0.1
			var at := c + Vector3(cos(a), 0, sin(a)) * rr
			var wd := 4.6 + (k % 3) * 0.6
			if not off_street(at, wd * 0.6 + 0.6) or _crowded(at, wd * 0.6 + 3.2) or _market_overlap(at, wd*0.62 + 0.8):
				continue
			var h := Architecture.house(wd, 4.2, 2 if k % 4 == 1 else 1, tiles[k % tiles.size()])
			h.position = at
			var to: Vector3 = c - at
			h.rotation.y = atan2(to.x, to.z)
			add_child(h)
			houses.append(h)
			k += 1
	var st := street(c, r - 2.0, 6.0)
	for j in st.size():                                                  # lanterns strung across the street
		var p: Vector3 = st[j][0]; var dir: Vector3 = st[j][1]
		var side := Vector3(-dir.z, 0, dir.x) * (HighMountain.TRAIL_W + 0.8)
		_post(p + side, 3.6); _post(p - side, 3.6)
		_wire(p + side + Vector3(0, 3.5, 0), p - side + Vector3(0, 3.5, 0))
		for f in [0.3, 0.7]:
			add_child(HangingLantern.new().build((p + side).lerp(p - side, f) + Vector3(0, 3.3, 0), 0.4, j % 3 == 0 and f < 0.5))
	sky = SkyLanterns.new().build(c, 70, r * 0.95, true)                 # lanterns everywhere, floating over the pass
	add_child(sky)
	rising = SkyLanterns.new().build(c, 24, r * 0.6, false)              # and more going up all the time, off on the wind
	add_child(rising)
	for j in range(0, st.size() - 1, 2):                                 # prayer flags zigzag over the street
		var p0: Vector3 = st[j][0]; var p1: Vector3 = st[j + 1][0]
		var sd := Vector3(-st[j][1].z, 0, st[j][1].x) * (HighMountain.TRAIL_W + 0.8)
		Decor.flags(self, p0 + sd + Vector3(0, 5.2, 0), p1 - sd + Vector3(0, 5.2, 0))
	if st.size() >= 2:                                                   # a gate at each end
		for e in [st[0], st[-1]]:
			var g := Architecture.paifang(12.0, 5.5)
			g.position = e[0]
			g.rotation.y = atan2(e[1].x, e[1].z)
			add_child(g)
		_sign(st[0][0] + Vector3(0, 6.6, 0), "LANTERN PASS", Color(1.0, 0.7, 0.4), atan2(st[0][1].x, st[0][1].z) + PI)


func _crowded(at: Vector3, room: float) -> bool:
	for h in houses:
		if Vector2(h.position.x - at.x, h.position.z - at.z).length() < room:
			return true
	return false


func _post(at: Vector3, h: float) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.16, h, 0.16); bm.material = Mats.dark_wood()
	m.mesh = bm; m.position = at + Vector3(0, h * 0.5, 0)
	add_child(m)


func _wire(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.015; cm.bottom_radius = 0.015
	cm.height = a.distance_to(b); cm.radial_segments = 4; m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.2, 0.15, 0.12); cm.material = mat
	m.position = (a + b) * 0.5
	var d := (b - a).normalized()
	var axis := Vector3.UP.cross(d)
	if axis.length() > 0.001:
		m.basis = Basis(axis.normalized(), Vector3.UP.angle_to(d))
	add_child(m)


func _sign(at: Vector3, text: String, col: Color, yaw: float) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = 0.01
	l.modulate = col; l.outline_size = 12; l.outline_modulate = Color(0.15, 0.08, 0.05)
	l.position = at; l.rotation.y = yaw
	add_child(l)


# ------------------------------------------------------------------ Frostbite Monastery

func _monastery(pad: Array) -> void:
	var c: Vector3 = pad[0]; var r: float = pad[1]
	var yard := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r * 0.62; cm.bottom_radius = r * 0.62
	cm.height = 0.06; cm.radial_segments = 32; cm.material = Mats.stone()
	yard.mesh = cm; yard.position = c + Vector3(0, 0.03, 0)              # the flagstone courtyard
	add_child(yard)
	var spots := []                                                      # round the yard, off the trail
	for i in 16:
		var a := TAU * i / 16.0
		var at := c + Vector3(cos(a), 0, sin(a)) * r * 0.74
		if off_street(at, 4.0):
			spots.append(at)
	var made := 0
	for at in spots:
		if _crowded(at, 9.5):
			continue
		var to: Vector3 = c - at
		var node: Node3D
		match made:
			0: node = Architecture.house(9.0, 6.0, 2, "gold")              # the great hall
			1: node = Architecture.pagoda(5.0, 4)
			_: node = Architecture.house(5.0, 4.0, 1, "red")                # monks' cells
		node.position = at
		node.rotation.y = atan2(to.x, to.z)
		add_child(node)
		houses.append(node)
		made += 1
		if made >= 5:
			break
	if not houses.is_empty():
		_sign(houses[houses.size() - made].position + Vector3(0, 10.0, 0), "FROSTBITE MONASTERY", Color(0.85, 0.92, 1.0), 0.0)
	# the bell, in its own little pavilion, off the yard
	var bat := c
	for i in 12:
		var a := TAU * i / 12.0 + 0.2
		var p := c + Vector3(cos(a), 0, sin(a)) * r * 0.42
		if off_street(p, 2.4) and not _crowded(p, 6.0):
			bat = p
			break
	_bell(bat)
	# prayer wheels in a row by the yard
	var row := c + (bat - c) * -1.0
	if not off_street(row, 3.5):
		row = c + Vector3(r * 0.3, 0, 0)
	var along := (bat - c).normalized().cross(Vector3.UP)
	for i in 6:
		var at := row + along * (i - 2.5) * 1.1
		if off_street(at, 0.4):
			wheels.append(_wheel(at))
	for w in wheels.slice(0, 1):                                          # incense by the wheels
		add_child(Smoke.new().build(w.position + Vector3(0.0, 0.2, 0.9), "incense"))
	add_child(Smoke.new().build(bat + Vector3(1.8, 0.2, 0), "incense"))
	for i in 3:                                                          # prayer flags from the hall's roof out over the yard
		var a := TAU * i / 3.0
		Decor.flags(self, c + Vector3(0, 9.0, 0), c + Vector3(cos(a), 0, sin(a)) * r * 0.7 + Vector3(0, 4.0, 0))
	add_child(_spindrift(c, r))
	for i in 6:                                                          # stone lanterns round the yard
		var a := TAU * i / 6.0 + 0.5
		var at := c + Vector3(cos(a), 0, sin(a)) * r * 0.6
		if off_street(at, 0.6):
			_stone_lantern(at)


func _bell(at: Vector3) -> void:
	bell = Node3D.new(); bell.name = "TempleBell"; bell.position = at
	add_child(bell)
	for x in [-1.3, 1.3]:
		for z in [-1.3, 1.3]:
			var p := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.22, 3.6, 0.22); pm.material = Mats.lacquer()
			p.mesh = pm; p.position = Vector3(x, 1.8, z)
			bell.add_child(p)
	var roof := Architecture.roof(3.4, 3.4, 0.9, 0.6, 0.45, Mats.roof("gold"))
	roof.position.y = 3.6
	bell.add_child(roof)
	var hang := Node3D.new(); hang.name = "Hang"; hang.position.y = 3.4
	bell.add_child(hang)
	var b := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.55; bm.bottom_radius = 0.85; bm.height = 1.5
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = Color(0.55, 0.4, 0.2); bronze.metallic = 0.85; bronze.roughness = 0.35
	bm.material = bronze; b.mesh = bm; b.position.y = -1.0
	hang.add_child(b)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.8; cyl.height = 1.5
	cs.shape = cyl; cs.position.y = 2.4
	body.add_child(cs)
	bell.add_child(body)
	_sign(at + Vector3(0, 5.0, 0), "( B )  ring", Color(1.0, 0.9, 0.6), 0.0)


## Ring the bell: BONG, and it swings.
func ring() -> void:
	bell_rings += 1
	_bell_swing = 1.0
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("bell", bell.global_position + Vector3(0, 2.4, 0), 6.0, randf_range(0.42, 0.5), 0.0)
	var m = get_tree().root.get_node_or_null("Main")
	if m and m.has_method("folk_note"):
		m.folk_note("BONGGG...", bell.global_position)


func _wheel(at: Vector3) -> Node3D:
	var root := Node3D.new(); root.position = at
	var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.05; pm.bottom_radius = 0.05; pm.height = 1.9
	pm.material = Mats.dark_wood(); post.mesh = pm; post.position.y = 0.95
	root.add_child(post)
	var drum := MeshInstance3D.new(); drum.name = "Drum"; var dm := CylinderMesh.new(); dm.top_radius = 0.32; dm.bottom_radius = 0.32; dm.height = 0.7
	var gold := Mats.gold(); dm.material = gold; drum.mesh = dm; drum.position.y = 1.2
	var band := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.335; bm.bottom_radius = 0.335; bm.height = 0.14
	bm.material = Mats.lacquer(); band.mesh = bm
	drum.add_child(band)
	root.add_child(drum)
	root.set_meta("spin", 0.0)
	add_child(root)
	return root


func _stone_lantern(at: Vector3) -> void:
	var stone := Mats.stone()
	for p in [[Vector3(0.5, 0.2, 0.5), 0.1], [Vector3(0.22, 0.6, 0.22), 0.5], [Vector3(0.45, 0.35, 0.45), 0.98], [Vector3(0.6, 0.12, 0.6), 1.21]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = p[0]; bm.material = stone
		m.mesh = bm; m.position = at + Vector3(0, p[1], 0)
		add_child(m)
	var glow := MeshInstance3D.new(); var gm := BoxMesh.new(); gm.size = Vector3(0.3, 0.2, 0.46); gm.material = Mats.paper(2.2)
	glow.mesh = gm; glow.position = at + Vector3(0, 0.98, 0)
	add_child(glow)


func _process(dt: float) -> void:
	var m = get_tree().root.get_node_or_null("Main")
	if m == null or not m.has_method("all_pets"):
		return
	if bell:                                                            # B by the bell rings it
		for p in m.all_pets():
			if not is_instance_valid(p) or p.global_position.distance_to(bell.global_position) > 3.4:
				continue
			var t: float = p.last_interact_t
			if p.power_t - t < 0.2 and _rung_by.get(p, -1.0) != t:
				_rung_by[p] = t
				ring()
		_bell_swing = maxf(0.0, _bell_swing - dt * 0.25)
		var hang := bell.get_node("Hang") as Node3D
		hang.rotation.x = sin(Time.get_ticks_msec() * 0.004) * 0.25 * _bell_swing
	for w in wheels:                                                    # walk past a prayer wheel: it spins
		var spin: float = w.get_meta("spin")
		for p in m.all_pets():
			if is_instance_valid(p) and p.global_position.distance_to(w.global_position) < 1.3:
				spin = maxf(spin, Vector2(p.velocity.x, p.velocity.z).length() * 1.5)
		spin = maxf(0.0, spin - dt * 1.2)
		w.set_meta("spin", spin)
		(w.get_node("Drum") as Node3D).rotation.y += spin * dt


## Spindrift: snow whipped round the monastery yard in gusts (blizzard country).
func _spindrift(c: Vector3, r: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.name = "Spindrift"
	p.position = c + Vector3(0, 1.5, 0); p.amount = 220; p.lifetime = 3.0
	var q := QuadMesh.new(); q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 1, 1, 0.8); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(r, 1.5, r)
	p.direction = Vector3(1, 0.2, 0.3); p.spread = 30.0
	p.initial_velocity_min = 4.0; p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -0.8, 0)
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.6
	return p
