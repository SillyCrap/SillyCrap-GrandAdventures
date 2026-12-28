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
var meditation_guru: Node3D          # the sole authentic meditation sculpture in the campaign
var sky: SkyLanterns
var rising: SkyLanterns
var bell_rings := 0

const FROST_PLAN := preload("res://scripts/frostbite_monastery_plan.gd")
const FROST_EDGE := preload("res://scripts/frostbite_packed_edges.gd")
const FROST_BELL := preload("res://scripts/frostbite_court_bell.gd")

const MARKET_ROUTE := [
	Vector2(-69.0, -410.2), Vector2(-72.6, -405.2), Vector2(-78.5, -403.5),
	Vector2(-86.2, -403.1), Vector2(-94.0, -407.2), Vector2(-98.9, -414.1),
	Vector2(-94.6, -421.13),
]
# Launch from the edges of the pass, not one spot over the uphill gate.
# X/Z offsets from the pass floor; y gets adjusted to the local terrain.
const PASS_RELEASE_TERRACES := [
	Vector2(-24.0, -8.5), Vector2(-17.0, 13.0), Vector2(-6.5, 23.5),
	Vector2(10.0, 13.0), Vector2(21.0, -3.5),
]
const MARKET_INN := Vector2(-84.1, -397.8)
const MARKET_STALLS := [Vector2(-76.2, -400.3), Vector2(-92.9, -402.7), Vector2(-91.0, -412.1)]

# Unequal plots grouped around the inn and town track, not concentric rings.
# x, z, width, depth, levels, tile, yaw, terrace rise
const PASS_SHELVES := [
	[-64.0,-398.1,4.5,3.4,1,"red",194.0,1.35],
	[-72.0,-395.8,5.0,3.9,1,"grey",193.0,2.2],
	[-96.0,-397.4,5.8,4.2,2,"green",194.0,3.0],
	[-101.6,-405.3,4.0,3.8,1,"red",117.0,2.2],
	[-74.6,-421.3,5.3,4.2,2,"grey",10.0,2.4],
	[-84.3,-429.0,6.1,3.8,1,"green",191.0,3.15],
	[-91.8,-431.7,4.2,4.0,1,"red",205.0,3.2],
	[-98.6,-433.6,4.6,4.2,2,"grey",213.0,3.2],
]
const FROST_FINISH := preload("res://scripts/frostbite_finishes.gd")
const CLOISTER_SHELVES := [
	[-82.6,-777.2,9.0,5.6,2,"gold",-24.0,3.55],
	[-91.0,-773.1,5.0,5.0,4,"gold",47.0,3.6],
	[-72.8,-776.0,5.0,3.8,1,"grey",-44.0,3.95],
	[-68.8,-767.0,3.9,3.2,1,"grey",-102.0,1.35],
	[-91.0,-756.0,4.9,3.5,1,"red",169.0,1.8],
]
const CLOISTER_BELL := Vector2(-78.2,-769.1)

const STREET := 1.2                     # extra clear room either side of the trail


func build(level, mountain: HighMountain = null) -> ClimbTowns:
	name = "ClimbTowns"
	_lantern_pass(_pad("lantern_pass"), mountain)
	_monastery(_pad("monastery"), mountain)
	_spires()
	add_child(preload("res://scripts/penguin_town_first_pass.gd").new().build(mountain))
	add_child(preload("res://scripts/visual/spires_honey_runoff.gd").new().build(mountain))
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
	for t: Array in [HighMountain.TRAIL, HighMountain.MINE_SPUR]:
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


static func shelves_clear(x:float,z:float)->bool:
	var p:=Vector2(x,z)
	var shelf_plots:Array
	if z>-442.0 and z<-389.0 and x>-109.0 and x<-56.0:
		shelf_plots=PASS_SHELVES
	elif z>-787.0 and z<-749.0 and x>-100.0 and x<-60.0:
		shelf_plots=CLOISTER_SHELVES
	else:
		return false
	for row in shelf_plots:
		if p.distance_to(Vector2(row[0],row[1]))<maxf(row[2],row[3])*0.59+2.1:
			return true
	return false


## The new lane begins and ends on the old climb, so the market never blocks it.
## Its whole length sits on the same leveled, collidable town shelf.
func _market_lane(y:float,mountain:HighMountain=null)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var route:Array[Vector2]=[]
	route.assign(MARKET_ROUTE)
	_paving_strip(st,route,2.03,y,mountain,0.63)
	_paving_mesh(st,"LanternMarketFlagstones")
	# The packed center stays clear; only windblown edges by occupied
	# frontage hold tracks. Both deposits are part of the existing paving.
	add_child(preload("res://scripts/frostbite_packed_edges.gd").new().build(self,
		"LanternMarketFlagstones",Rect2(-101.0,-422.0,24.0,21.0),
		[Vector4(-82.44,-405.05,3.00,.72),Vector4(-95.24,-416.72,2.35,.73)],
		[-.052,-1.02],y,"LanternMarketPackedEdges"))

	var inn := Architecture.house(7.0, 4.2, 2, "gold")
	inn.name = "WarmMugInn"
	inn.position = Vector3(MARKET_INN.x, y, MARKET_INN.y)
	inn.rotation.y = PI
	add_child(inn)
	houses.append(inn)
	# Existing market-pack props, tucked into the inn's leeward corner.
	Kit.place(self,"firewood",Vector3(MARKET_INN.x-3.3,y,MARKET_INN.y+0.4),-0.24,1.15)
	Kit.place(self,"cook_pot",Vector3(MARKET_INN.x+3.65,y,MARKET_INN.y+0.45),0.16,0.72)
	_caravan_veranda(inn)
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


## Shaxi-inspired market frontage: a caravan inn should have somewhere
## to wait or set down a load. The roof and benches hug the inn's facade,
## leaving the paired public routes and their building footprints intact.
func _caravan_veranda(inn:Node3D)->void:
	var groups:Dictionary={}
	var timber:=Mats.dark_wood()
	var lower:=Mats.wood()
	var red:=Mats.lacquer()
	var stone:=Mats.stone()
	for x in [-3.18,3.18]:
		_reg_box(groups,stone,Vector3(.38,.26,.41),Vector3(x,.13,3.20))
		_reg_box(groups,red,Vector3(.22,2.64,.22),Vector3(x,1.54,3.20))
		for k in 3:
			_reg_box(groups,timber,Vector3(.25+.18*k,.10,.32+.10*k),Vector3(x,2.47+.09*k,3.20))
	_reg_box(groups,timber,Vector3(6.75,.24,.31),Vector3(0,2.72,3.17))
	_reg_box(groups,lower,Vector3(6.6,.12,.27),Vector3(0,2.50,3.17))
	var roof:=SurfaceTool.new();roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		for i in 12:
			var f0:=float(k)/6.0;var f1:=float(k+1)/6.0
			var u0:=float(i)/12.0;var u1:=float(i+1)/12.0
			var a:=_caravan_eave(u0,f0); var b:=_caravan_eave(u1,f0)
			var c:=_caravan_eave(u0,f1); var d:=_caravan_eave(u1,f1)
			for v:Vector3 in [a,b,c,b,d,c]:
				roof.set_uv(Vector2(v.x*.79,v.z*.64))
				roof.add_vertex(v)
	roof.generate_normals()
	var tile:=Mats.painted("tiles")
	var clay:=Mats.snowy(tile,0.77,0.43,Color("#6d766c"),false,0.88,0.52) if tile else Mats.roof("green")
	_reg_batch(groups,clay,roof.commit(),Transform3D.IDENTITY)
	for side in [-1.0,1.0]:
		var center:float=side*2.09
		_reg_box(groups,lower,Vector3(1.88,.15,.37),Vector3(center,.48,2.43))
		for leg in [-.67,.67]:
			_reg_box(groups,timber,Vector3(.13,.41,.26),Vector3(center+leg,.22,2.42))
		inn.add_child(HangingLantern.new().build(Vector3(side*2.54,2.37,3.14),.32,false))
	# Mount the plate to the veranda beam instead of letting a title
	# float above the door. Keep the old in-world destination name.
	_reg_box(groups,red,Vector3(2.1,.43,.18),Vector3(0,2.57,3.34))
	_reg_box(groups,timber,Vector3(1.96,.32,.07),Vector3(0,2.57,3.45))
	_install_regions(inn,groups,"CaravanVeranda")
	var text:=Label3D.new();text.text="THE WARM MUG";text.font_size=48;text.pixel_size=.0036
	text.modulate=Color("#eccea0");text.outline_size=5;text.outline_modulate=Color("#392214")
	text.position=Vector3(0,2.57,3.495)
	inn.add_child(text)


static func _caravan_eave(u:float,v:float)->Vector3:
	return Vector3((u-.5)*7.12,2.77+.60*pow(1.0-v,1.62)+v*v*.24*pow(absf(2.0*u-1.0),4.0),1.92+v*1.58)


func _install_regions(node:Node3D,groups:Dictionary,prefix:String)->void:
	var i:=0
	for key in groups:
		var st:SurfaceTool=groups[key]
		st.set_material(key)
		var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.name="%s_%d"%[prefix,i]
		node.add_child(mesh)
		i+=1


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


static func pass_release_lanes(center: Vector3, mountain: HighMountain) -> PackedVector3Array:
	var lanes := PackedVector3Array()
	for p: Vector2 in PASS_RELEASE_TERRACES:
		var base_y := center.y
		if is_instance_valid(mountain):
			base_y = maxf(base_y - 3.0, mountain.ground_y(center.x + p.x, center.z + p.y))
		lanes.append(Vector3(p.x, base_y - center.y, p.y))
	return lanes


func _lantern_pass(pad: Array, mountain: HighMountain = null) -> void:
	var c: Vector3 = pad[0]; var r: float = pad[1]
	_market_lane(c.y,mountain)
	for row in PASS_SHELVES:
		_shelf_house(row,c.y,mountain,false)
	_town_toe_drifts(mountain,c.y,false)
	var st := street(c, r - 2.0, 6.0)
	for j in st.size():                                                  # lanterns strung across the street
		var p: Vector3 = st[j][0]; var dir: Vector3 = st[j][1]
		var side := Vector3(-dir.z, 0, dir.x) * (HighMountain.TRAIL_W + 0.8)
		_post(p + side, 3.6); _post(p - side, 3.6)
		_wire(p + side + Vector3(0, 3.5, 0), p - side + Vector3(0, 3.5, 0))
		for f in [0.3, 0.7]:
			var anchor := (p+side).lerp(p-side,f) + Vector3.UP*3.5
			add_child(HangingLantern.new().build(anchor, .60, j % 3 == 0 and f < .5))
	sky = SkyLanterns.new().build(c+Vector3(-8.0,0.0,1.6), 60, r * 0.95, true, PackedVector3Array(), true) # spaced over the pass, not a pile in one gust
	add_child(sky)
	rising = SkyLanterns.new().build(c, 20, r * 0.42, false, pass_release_lanes(c, mountain)).with_near_spill()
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


func _post(at: Vector3, h: float) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.16, h, 0.16); bm.material = Mats.dark_wood()
	m.mesh = bm; m.position = at + Vector3(0, h * 0.5, 0)
	add_child(m)


func _wire(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.015; cm.bottom_radius = 0.015
	cm.height = a.distance_to(b); cm.radial_segments = 5; cm.rings = 0; m.mesh = cm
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

func _monastery(pad: Array, mountain: HighMountain = null) -> void:
	var c: Vector3 = pad[0]; var r: float = pad[1]
	# The old circular plaza gives way to an irregular forecourt beneath the hall.
	_court_paving(c.y,mountain)
	add_child(FROST_EDGE.new().build(self,"BentCloisterCourt",FROST_EDGE.BOUNDS,FROST_EDGE.BANKS,FROST_EDGE.ANGLES,c.y))
	for row in CLOISTER_SHELVES:
		_shelf_house(row,c.y,mountain,true)
	_town_toe_drifts(mountain,c.y,true)
	_sign(Vector3(-82.6,c.y+14.7,-777.2), "FROSTBITE MONASTERY", Color(0.85, 0.92, 1.0), 0.0)
	var bat := Vector3(CLOISTER_BELL.x, mountain.land_face_y(CLOISTER_BELL.x,CLOISTER_BELL.y) if mountain else c.y, CLOISTER_BELL.y)
	_bell(bat)

	# The prayer wheels trace the public edge of the forecourt. They remain
	# reachable without climbing a house stair.
	for i in 6:
		var x := -88.6 + float(i) * 1.17
		var z := -766.55 + float(i) * 0.20
		var y := mountain.land_face_y(x,z) if mountain else c.y
		wheels.append(_wheel(Vector3(x,y,z)))
	for w in wheels.slice(0, 1):                                          # incense by the wheels
		add_child(Smoke.new().build(w.position + Vector3(0.0, 0.2, 0.9), "incense"))
	add_child(Smoke.new().build(bat + Vector3(1.8, 0.2, 0), "incense"))
	for pair in [[Vector3(-81.9,c.y+11.2,-774.0),Vector3(-73.8,c.y+5.4,-769.2)],
			[Vector3(-85.25,c.y+11.2,-774.8),Vector3(-90.1,c.y+5.0,-768.1)]]:
		var peg: Vector3=pair[1]
		var foot_y:=mountain.land_face_y(peg.x,peg.z) if mountain else c.y
		_post(Vector3(peg.x,foot_y,peg.z),peg.y-foot_y)
		Decor.flags(self,pair[0],peg)
	add_child(_spindrift(c, r))
	add_child(preload("res://scripts/frostbite_snow_play.gd").new())
	if mountain != null:
		add_child(preload("res://scripts/frostbite_windgrass.gd").new().build(mountain))
	for i in 6:                                                          # stone lanterns round the yard
		var a := TAU * i / 6.0 + 0.5
		var at := c + Vector3(cos(a), 0, sin(a)) * r * 0.6
		if off_street(at, 0.6):
			at.y=mountain.land_face_y(at.x,at.z) if mountain else c.y
			_stone_lantern(at)
	if mountain:
		_frost_entry(mountain)
		_frost_meditation_guru(mountain)


## The owner moved the sole existing Stiffles meditation statue to the
## surveyed court-side snowy shoulder; no new quest, reward or checkpoint.
## Use native authored terrain, the real intact guru mesh and exact physical
## footprints. A future terrain edit must not leave a floating monument.
func _frost_meditation_guru(mountain:HighMountain)->void:
	if is_instance_valid(meditation_guru):return
	var at:=FROST_PLAN.GURU_SPOT
	var lo:=mountain.land_face_y(at.x,at.y);var hi:=lo
	for i in 8:
		var q:=at+Vector2.from_angle(TAU*float(i)/8.)*1.15
		var y:=mountain.land_face_y(q.x,q.y)
		lo=minf(lo,y);hi=maxf(hi,y)
	if hi-lo>.24:return
	var path:="res://assets/models/props/stiffles_guru.glb"
	if not ResourceLoader.exists(path):return
	var packed:=load(path) as PackedScene
	if packed==null:return
	var model:=packed.instantiate() as Node3D
	if model==null:return
	# Preserve the authentic art and its original toon material: proportional
	# 2.4m scale fits the monastery shoulder, with no reshaped mesh.
	model.scale=Vector3.ONE*2.4
	model.position.y=.55
	Anime.toonify(model)
	var native_hulls:Array[ConvexPolygonShape3D]=[]
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if part.mesh==null:continue
		var shape:=part.mesh.create_convex_shape(true,true)
		if shape==null or shape.points.size()<4:continue
		# Transform real native convex points into the body-local coordinates.
		var xf:=Transform3D.IDENTITY
		var node:Node3D=part
		while node!=model:
			xf=node.transform*xf
			node=node.get_parent() as Node3D
		xf=model.transform*xf
		var pts:=PackedVector3Array()
		for p in shape.points:pts.append(xf*p)
		var hull:=ConvexPolygonShape3D.new();hull.points=pts;native_hulls.append(hull)
	if native_hulls.is_empty():
		model.free();return
	var root:=StaticBody3D.new();root.name="MeditatingStiffles"
	root.position=Vector3(at.x,lo,at.y)
	var look:=FROST_PLAN.GURU_COURT-at
	root.rotation.y=atan2(look.x,look.y)
	# The two stone/gold tiers are actual visible plinth geometry. Convex
	# collisions follow the taper instead of extending where there is no art.
	for spec in [[1.17,1.09,.32,.16,FROST_FINISH.stone("trim")],
			[1.09,1.04,.23,.435,Mats.gold()]]:
		var mesh:=CylinderMesh.new();mesh.bottom_radius=spec[0];mesh.top_radius=spec[1];mesh.height=spec[2];mesh.material=spec[4]
		var mi:=MeshInstance3D.new();mi.mesh=mesh;mi.position.y=spec[3];root.add_child(mi)
		var cs:=CollisionShape3D.new();cs.shape=mesh.create_convex_shape(true,true);cs.position.y=mi.position.y;root.add_child(cs)
	root.add_child(model)
	for hull in native_hulls:
		var cs:=CollisionShape3D.new();cs.shape=hull;root.add_child(cs)
	meditation_guru=root
	add_child(root)


func _frost_entry(mountain:HighMountain)->void:
	var road:Array=FROST_PLAN.ROAD
	var branch:=Vector2(-133.,-756.2)
	var base:=_path_point(branch,FROST_PLAN.Y,mountain,0.)
	_post(base,2.3)
	_sign(base+Vector3.UP*2.45,"FROSTBITE MONASTERY  ↑",Color("#ffe3a1"),-PI*.16)
	# Ceramic roof gate: both columns flank the broad court approach and
	# the player crosses an unobstructed 4.8m middle opening.
	var at:=Vector2(-93.,-765.)
	var center:=_path_point(at,FROST_PLAN.Y,mountain,0.)
	var gate:=Node3D.new();gate.name="PilgrimGate";gate.position=center;gate.rotation.y=PI*.5;add_child(gate)
	for side in [-1.,1.]:
		var x:float=side*2.75
		Architecture._box(gate,Vector3(.83,.5,.83),Vector3(x,.25,0),FROST_FINISH.stone("trim"))
		Architecture._box(gate,Vector3(.40,3.78,.4),Vector3(x,2.2,0),Mats.lacquer())
		Architecture._box(gate,Vector3(.76,.22,.66),Vector3(x,3.88,0),Mats.gold())
		Architecture._box(gate,Vector3(.40,.50,.38),Vector3(x+side*.50,2.84,.15),Mats.paper(2.0))
	Architecture._box(gate,Vector3(6.45,.38,.52),Vector3(0,4.02,0),Mats.dark_wood())
	var roof:=Architecture.roof(7.1,2.9,.98,.62,.42,FROST_FINISH.tile("gold"));roof.position.y=4.15;gate.add_child(roof)
	var plaque:=Label3D.new();plaque.text="FROSTBITE  /  COURT OF THE QUIET BELL";plaque.font_size=52;plaque.pixel_size=.006;plaque.modulate=Color("#ffe8af");plaque.outline_size=8;plaque.position=Vector3(0,3.72,-.34);plaque.rotation.y=PI;gate.add_child(plaque)
	# The approach carries the same scanned stone lantern family, seated
	# exactly on triangular terrain. Keep the center open for large pets.
	for i in range(1,road.size()-2):
		var p:Vector3=road[i];var d:Vector3=(road[i+1]-road[i-1]).slide(Vector3.UP).normalized()
		var q:=Vector2(p.x-d.z*3.85,p.z+d.x*3.85)
		_stone_lantern(_path_point(q,FROST_PLAN.Y,mountain,0.))
	# A sparse grove of snow-laden pines shelters the rear of the temple,
	# without covering the bell forecourt or blocking the signed road.
	var kit:=Terrain.kit_mesh("pines")
	if not kit.is_empty():
		var mesh:Mesh=kit[0]
		var grove:=MultiMesh.new();grove.transform_format=MultiMesh.TRANSFORM_3D;grove.mesh=mesh
		var points:Array[Vector2]=[Vector2(-95,-751),Vector2(-88,-752),Vector2(-82,-754),Vector2(-67,-753),Vector2(-67,-758),Vector2(-69,-762),Vector2(-95,-778),Vector2(-87,-783),Vector2(-78,-781),Vector2(-71,-781)]
		var xfs:Array[Transform3D]=[]
		for i in points.size():
			var q:=points[i]
			if FROST_PLAN.LAKE.sample(q,FROST_PLAN.ROAD).x<4.2:continue
			var y:=mountain.land_face_y(q.x,q.y)
			var height:=4.6+float(i%4)*.9
			var scale:=float(kit[1])*height
			if absf(mountain.land_face_y(q.x+.7,q.y)-y)>1.2 or absf(mountain.land_face_y(q.x,q.y+.7)-y)>1.2:continue
			xfs.append(Transform3D(Basis(Vector3.UP,float(i)*1.7).scaled(Vector3.ONE*scale),Vector3(q.x,y-mesh.get_aabb().position.y*scale-.09,q.y)))
		grove.instance_count=xfs.size()
		for i in xfs.size():grove.set_instance_transform(i,xfs[i])
		var pines:=MultiMeshInstance3D.new();pines.name="FrostbiteShelterGrove";pines.multimesh=grove;pines.visibility_range_end=165.;add_child(pines)


## Raise rock only under the carved shelves. Protect the existing paired
## market lanes, the pass-through trail, and the complete lower bell court.
static func settlement_grade(p: Vector2, original: float, base: float, is_pass: bool) -> float:
	var trail_clear: float
	if is_pass:
		trail_clear = minf(_seg_dist(p,Vector2(-55,-405),Vector2(-90,-418)),
			_seg_dist(p,Vector2(-90,-418),Vector2(-140,-452)))
		for i in MARKET_ROUTE.size()-1:
			if _seg_dist(p,MARKET_ROUTE[i],MARKET_ROUTE[i+1]) < 5.8:
				return original
		if p.distance_to(MARKET_INN) < 5.6:
			return original
		for at in MARKET_STALLS:
			if p.distance_to(at)<3.1:
				return original
	else:
		trail_clear = minf(_seg_dist(p,Vector2(-10,-748),Vector2(-62,-758)),
			_seg_dist(p,Vector2(-62,-758),Vector2(-110,-770)))
		if p.distance_to(CLOISTER_BELL)<4.3:
			return original
	var blend := smoothstep(6.2,9.4,trail_clear)
	if blend<=0.0:
		return original
	var target := original
	for row in (PASS_SHELVES if is_pass else CLOISTER_SHELVES):
		var rel := p - Vector2(row[0],row[1])
		var radial := Vector2((rel.x + rel.y * 0.16)/7.1,rel.y/5.8).length()
		var weight := (1.0-smoothstep(0.34,1.0,radial))*blend
		target=maxf(target,lerpf(original,base+float(row[7])*0.79,weight))
	return target


static func _seg_dist(p:Vector2,a:Vector2,b:Vector2)->float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))


func _shelf_house(row:Array,y:float,mountain:HighMountain,holy:bool)->void:
	var origin := Vector2(row[0],row[1])
	var w:float=row[2]; var d:float=row[3]; var yaw:=deg_to_rad(float(row[6]))
	var floor_y := y+float(row[7])
	var low:=y
	if mountain:
		low=INF
		for u in [-0.5,0.0,0.5]:
			for v in [-0.5,0.0,0.5]:
				var p := origin+Vector2((w+0.75)*u,(d+0.75)*v).rotated(-yaw)
				var land:=mountain.land_face_y(p.x,p.y)
				low=minf(low,land)
				floor_y=maxf(floor_y,land+0.33)
	var rock:=FROST_FINISH.stone("trim") if holy else Mats.snowy(Mats.stone_texture(),0.41,0.25,Color("#aaa99b"),false,0.94,0.60)
	var cap:=FROST_FINISH.stone("tread") if holy else Mats.snowy(Mats.stone_texture(),0.76,0.34,Color("#cfccbb"),false,0.93,0.53)
	var root:=Node3D.new()
	root.name = "RaisedCliffShelf"
	root.position=Vector3(origin.x,floor_y,origin.y)
	root.rotation.y=yaw
	add_child(root)
	# Irregular courses kick out toward the toe; the platform follows the
	# house rather than covering the surrounding slope with a flat slab.
	var height:=maxf(0.72,floor_y-low+0.31)
	_rock_footing(root,w,d,height,rock,mountain)
	Architecture._box(root,Vector3(w+1.10,0.15,d+1.02),Vector3(0,-0.075,0),cap)
	var body:=StaticBody3D.new()
	var cs:=CollisionShape3D.new(); var shape:=BoxShape3D.new()
	body.name = "CliffFoundation"
	cs.name = "FootingVolume"
	shape.size=Vector3(w+1.20,height,d+1.22); cs.shape=shape
	cs.position.y=-height*0.5
	body.add_child(cs); root.add_child(body)
	var house:=_regional_shelter(w,d,row[4],row[5],holy)
	house.name="ShelfHouse"
	root.add_child(house)
	houses.append(root)
	# Solid stairs with a matching continuous ramp collider so hoof IK
	# never snags on the individual stone treads.
	var run:=6.0 if holy and row[2]==9.0 else float(row[7])*1.65+1.55
	var hall_landing:=1.22 if holy and w>=8.9 else 0.0
	var toe_local:=Vector3(0,0,d*0.5+run+0.63+hall_landing*1.35)
	var toe:=root.transform*toe_local
	var bottom:=mountain.land_face_y(toe.x,toe.z) if mountain else y
	var front := root.transform*Vector3(0,0,d*0.5+0.58+hall_landing)
	var approach_open := true
	for j in 8:
		var a := front.lerp(toe,float(j)/7.0)
		var q := Vector2(a.x,a.z)
		if holy:
			if FROST_PLAN.LAKE.sample(q,FROST_PLAN.ROAD).x<(1.3 if hall_landing>0. else 2.6) or q.distance_to(CLOISTER_BELL)<2.25:
				approach_open=false
		else:
			if minf(_seg_dist(q,Vector2(-55,-405),Vector2(-90,-418)),_seg_dist(q,Vector2(-90,-418),Vector2(-140,-452)))<2.9:
				approach_open=false
			for k in MARKET_ROUTE.size()-1:
				if _seg_dist(q,MARKET_ROUTE[k],MARKET_ROUTE[k+1])<2.55:
					approach_open=false
			for at in MARKET_STALLS:
				if q.distance_to(at)<2.3:
					approach_open=false
	if approach_open and bottom<floor_y-0.22 and floor_y-bottom<run*0.70:
		if hall_landing>0.:
			var landing:=Node3D.new();landing.name="TempleHallLanding"
			var landing_z:=d*.5+.48+hall_landing*.5+.265
			var landing_depth:=hall_landing+.25+.53
			Architecture._box(landing,Vector3(2.9,.32,landing_depth),Vector3(0,-.16,landing_z),cap)
			root.add_child(landing)
		_shelf_stair(root,Vector3(0,0,d*0.5+0.58+hall_landing),Vector3(0,bottom-floor_y+0.04,toe_local.z),cap,hall_landing>0.)


## These are different building types, not different colors of the same house.
## Visual components sharing a material are batched within each footprint.
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")

func _regional_shelter(w:float,d:float,levels:int,tiles:String,holy:bool)->Node3D:
	var root:=Node3D.new()
	var plaster:=FROST_FINISH.stone("hall") if holy else Mats.wood()
	var timber:=Mats.dark_wood()
	var gallery:=CLOSED_ROOM.new()
	var trim:=FROST_FINISH.stone("trim") if holy else Mats.wood()
	var tile:=Mats.painted("tiles")
	var finish:=FROST_FINISH.tile(tiles) if holy else (Mats.snowy(tile,0.68,0.40,({"red":Color("#9d6654"),"green":Color("#648777"),"grey":Color("#7c8086")}.get(tiles,Color("#81776b")) as Color),true,0.76,0.68) if tile else Mats.roof(tiles))
	var groups:Dictionary={}
	var open_hall:=holy and w>=8.9 and levels==2
	var body:=StaticBody3D.new()
	body.name="RegionalShelterCollision"
	root.add_child(body)
	if open_hall:
		# Only the principal courtyard hall opens. Keep the upper story
		# sealed and the other cloister houses and pagoda untouched.
		_hall_collision(body,w,d)
		root.set_meta("open_cloister",true)
	else:
		var cb:=BoxShape3D.new(); var cs:=CollisionShape3D.new()
		cb.size=Vector3(w+0.4,3.0 if levels==4 else 3.2*levels+0.4,(w if levels==4 else d)+0.4)
		if levels==4: cb.size.x=w+0.6; cb.size.z=w+0.6
		cs.shape=cb; cs.position.y=cb.size.y*0.5
		body.add_child(cs)
	if not holy:
		# Windward plank shutters almost fill the upper face; on the leeward
		# side a long opening and a deep sloping awning shelter the counter.
		var h:=3.75 if levels==2 else 2.66
		var holes:Array[Rect2]=[]
		for x in [-w*0.46,0.0,w*0.46]:
			_reg_box(groups,timber,Vector3(0.18,h,0.19),Vector3(x,h*0.5,d*0.5-0.05))
		for side in [-1.0,1.0]:
			var x:float=side*w*0.24
			var at:=Vector3(x,1.55,d*.5-.136)
			holes.append(CLOSED_ROOM.aperture(at,w*.38,.54))
			gallery.pane(at,w*.38,.54)
			for k in [-1.0,0.0,1.0]:
				_reg_box(groups,timber,Vector3(0.055,0.6,0.08),Vector3(x+k*w*0.10,1.55,d*0.5-0.035))
		_reg_box(groups,timber,Vector3(w*0.86,0.145,0.31),Vector3(0,1.21,d*0.5+0.02))
		_reg_box(groups,finish,Vector3(w+0.28,0.16,0.64),Vector3(0,2.12,d*0.5+0.12),Basis(Vector3.RIGHT,0.30))
		for x in [-w*0.39,w*0.39]:
			_reg_box(groups,timber,Vector3(0.12,0.62,0.13),Vector3(x,1.9,d*0.5+0.02),Basis(Vector3.RIGHT,-0.57))
		if levels==2:
			for x in [-w*0.29,0.0,w*0.29]:
				_reg_box(groups,trim,Vector3(w*0.18,0.98,0.10),Vector3(x,2.99,d*0.5-0.055))
				_reg_box(groups,timber,Vector3(w*0.20,0.075,0.13),Vector3(x,2.66,d*0.5-0.016))
		var size:=Vector3(w-.10,h,d-.20)
		var mid:=Vector3.UP*h*.5
		for part:AABB in CLOSED_ROOM.shell(mid,size,holes):
			_reg_box(groups,plaster,part.size,part.get_center())
		gallery.furnish(mid,size,2)
		_reg_roof(groups,finish,timber,w,d,h,false)
		_region_cloth(root,w,d,h,false)
	else:
		# Recess-like slit windows, thick quoins and a stone crown give the
		# cloister the mass of a refuge; the trader awnings never appear here.
		var floors:=levels
		var y:=0.0
		for i in floors:
			var sw:=w*(1.0-float(i)*0.145)
			var sd:=(w if levels==4 else d)*(1.0-float(i)*0.15)
			var h:=2.2 if levels==4 else (3.35 if i==0 else 2.38)
			if i>0: y-=0.08
			var holes:Array[Rect2]=[]
			if open_hall and i==0:
				# An actual smooth floor at the stair landing; don't leave
				# the older decorative .25m tall stone sill across the door.
				_reg_box(groups,trim,Vector3(sw-.19,.046,sd-.12),Vector3(0,-.023,0))
				holes.append(Rect2(Vector2(-1.33,-.02),Vector2(2.66,2.75)))
			else:
				_reg_box(groups,trim,Vector3(sw+0.09,0.22,sd+0.09),Vector3(0,y+0.14,0))
			_reg_box(groups,trim,Vector3(sw+0.17,0.32,sd+0.16),Vector3(0,y+h-0.08,0))
			for x in [-sw*0.47,sw*0.47]:
				for z in [-sd*0.47,sd*0.47]:
					_reg_box(groups,trim,Vector3(0.33,h,0.32),Vector3(x,y+h*0.5,z))
			var front:=sd*0.5-0.032
			for x in [-sw*0.28,0.0,sw*0.28]:
				if w>=8.9 and i==0 and x==0.0: continue
				var slit:=0.38 if sw>4.4 else 0.26
				var aperture:=1.78 if i==0 and x==0.0 else 1.12
				var at:=Vector3(x,y+h*.48,sd*.5-.103)
				holes.append(CLOSED_ROOM.aperture(at,slit,aperture))
				gallery.pane(at,slit,aperture)
				for side in [-1.0,1.0]:
					_reg_box(groups,trim,Vector3(0.13,aperture+0.21,0.17),Vector3(x+side*(slit*0.5+0.067),y+h*0.48,front+0.06))
				_reg_box(groups,trim,Vector3(slit+0.31,0.15,0.23),Vector3(x,y+h*0.48+aperture*0.5+0.07,front+0.07))
			var size:=Vector3(sw-.15,h,sd-.14)
			var mid:=Vector3(0,y+h*.5,0)
			for part:AABB in CLOSED_ROOM.shell(mid,size,holes):
				_reg_box(groups,plaster,part.size,part.get_center())
			if not (open_hall and i==0):gallery.furnish(mid,size,0)
			y+=h
			if levels==4 or i==floors-1:
				_reg_roof(groups,finish,trim,sw,sd,y,true)
		if open_hall:
			_cloister_open_front(groups,w,d)
			_cloister_interior(root,groups,body,w,d)
		elif w>=8.9:
			_cloister_hall_front(groups,w,d)
		if levels>=2:
			_region_cloth(root,w,d,3.35,true)
	_install_regions(root,groups,"RegionalShelter")
	gallery.install(root)
	return root


## An axial timber and bronze entrance gives the monastery a single
## focal point. Pilgrims reach it by the already playable hall stair.
## The panels sit inside the existing facade collision.
func _hall_box_collision(body:StaticBody3D,at:Vector3,size:Vector3)->void:
	var box:=BoxShape3D.new();box.size=size
	var cs:=CollisionShape3D.new();cs.shape=box;cs.position=at;body.add_child(cs)

func _hall_collision(body:StaticBody3D,w:float,d:float)->void:
	# Containing walls, solid windows, overhead second story and a 2.66m
	# by 2.73m real unobstructed entrance. The stone shelf is the floor.
	var half:=w*.5
	for side in [-1.,1.]:
		_hall_box_collision(body,Vector3(side*(half-.15),1.675,0),Vector3(.30,3.35,d))
		var panel_width:=half-1.33
		_hall_box_collision(body,Vector3(side*(1.33+panel_width*.5),1.675,d*.5-.14),Vector3(panel_width,3.35,.28))
	_hall_box_collision(body,Vector3(0,1.675,-d*.5+.15),Vector3(w,3.35,.30))
	_hall_box_collision(body,Vector3(0,3.04,d*.5-.14),Vector3(2.66,.62,.28))
	_hall_box_collision(body,Vector3(0,4.49,0),Vector3(w+.1,2.42,d+.1))

func _cloister_open_front(groups:Dictionary,w:float,d:float)->void:
	var timber:=Mats.dark_wood()
	var vermilion:=Mats.snowy(Mats.wood_texture(),.52,.08,Color("#785042"),false,.95,.27)
	var bronze:=Mats.gold()
	var z:=d*.5+.022
	# Heavy timber jambs, opened doors resting flush against the side
	# wall, carved brackets, and a gilt lintel; no fake door in the aisle.
	for side in [-1.,1.]:
		var x:float=side*1.46
		_reg_box(groups,vermilion,Vector3(.24,2.94,.28),Vector3(x,1.46,z+.06))
		_reg_box(groups,timber,Vector3(.32,.28,.45),Vector3(x,.14,z+.05))
		for j in 3:
			var jh:=float(j)
			_reg_box(groups,timber,Vector3(.33+.16*jh,.105,.19+.18*jh),Vector3(x,2.58+jh*.1,z+.12))
		for j in 4:
			var lx:float=side*(1.64+float(j)*.255)
			_reg_box(groups,vermilion,Vector3(.243,2.27,.12),Vector3(lx,1.16,z+.078))
			for ny in [.44,1.16,1.89]:
				_reg_box(groups,bronze,Vector3(.06,.06,.037),Vector3(lx,ny,z+.163))
	_reg_box(groups,vermilion,Vector3(4.42,.18,.27),Vector3(0,2.94,z+.15))
	_reg_box(groups,timber,Vector3(2.65,.26,.16),Vector3(0,3.09,z+.15))
	_reg_box(groups,bronze,Vector3(2.45,.042,.19),Vector3(0,3.23,z+.15))

func _cloister_interior(root:Node3D,groups:Dictionary,body:StaticBody3D,w:float,d:float)->void:
	var timber:=Mats.dark_wood();var painted:=Mats.lacquer();var gold:=Mats.gold()
	var stone:=FROST_FINISH.stone("tread")
	# True walk-in room, center aisle 2.7m, shelves and low offering table
	# rooted in the stone floor. Both sides retain real lit window apertures.
	_reg_box(groups,timber,Vector3(w-.27,.028,d-.30),Vector3(0,.014,0))
	for side in [-1.,1.]:
		var x:float=side*3.30
		for zz in [-1.2,.75]:
			_reg_box(groups,painted,Vector3(.21,3.14,.21),Vector3(x,1.57,zz))
			_reg_box(groups,gold,Vector3(.33,.16,.33),Vector3(x,2.92,zz))
		_reg_box(groups,timber,Vector3(.65,.13,2.7),Vector3(x,.46,-.05))
		for zz in [-1.08,.98]:
			_reg_box(groups,timber,Vector3(.51,.39,.20),Vector3(x,.22,zz))
		_hall_box_collision(body,Vector3(x,.27,-.05),Vector3(.65,.54,2.7))
		for j in 2:
			var at:=Vector3(side*(1.86+float(j)*.66),.037,.48+float(j)*.70)
			_reg_box(groups,painted,Vector3(.67,.035,.62),at)
		_reg_box(groups,painted,Vector3(.14,.43,1.12),Vector3(side*2.98,2.64,-1.21))
	# A honey offering altar, off the walkable path.
	_reg_box(groups,stone,Vector3(2.7,.18,.74),Vector3(0,.09,-2.23))
	_reg_box(groups,timber,Vector3(2.20,.76,.61),Vector3(0,.56,-2.23))
	_reg_box(groups,painted,Vector3(2.47,.12,.82),Vector3(0,1.02,-2.23))
	_hall_box_collision(body,Vector3(0,.54,-2.23),Vector3(2.70,1.12,.82))
	# Real imported honey jar art, set down as decorations; no duplicate
	# collectable IDs, false gold or changes to campaign completion.
	for i in 4:
		var jar:Node3D=preload("res://assets/models/props/honey_jar.glb").instantiate()
		jar.name="TempleOfferingJar%d"%(i+1)
		jar.position=Vector3((float(i)-1.5)*.53,1.08,-2.23)
		jar.scale=Vector3.ONE*[.40,.49,.56,.43][i]
		jar.rotation.y=float(i)*.41
		root.add_child(jar)
	# Recessed red-and-black wooden lattice behind the honey altar, in
	# front of the actual stone wall. Discreet gold carvings and paper
	# lanterns break up the blank room without narrowing the center aisle.
	_reg_box(groups,timber,Vector3(4.38,2.52,.09),Vector3(0,1.34,-d*.5+.18))
	_reg_box(groups,painted,Vector3(3.86,2.19,.057),Vector3(0,1.38,-d*.5+.235))
	for x in [-2.05,-1.46,1.46,2.05]:
		_reg_box(groups,gold,Vector3(.065,2.25,.08),Vector3(x,1.39,-d*.5+.286))
	for y in [.32,2.46]:
		_reg_box(groups,gold,Vector3(4.14,.055,.08),Vector3(0,y,-d*.5+.286))
	var halo:=TorusMesh.new();halo.inner_radius=.53;halo.outer_radius=.59;halo.rings=40;halo.ring_segments=10
	_reg_batch(groups,gold,halo,Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,1.87,-d*.5+.32)))
	for i in 8:
		var a:=TAU*float(i)/8.
		_reg_box(groups,gold,Vector3(.10,.28,.055),Vector3(sin(a)*.79,1.87+cos(a)*.79,-d*.5+.315),Basis(Vector3.BACK,-a))
	for z in [-1.90,-.35,1.55]:
		_reg_box(groups,timber,Vector3(w-.37,.17,.18),Vector3(0,3.15,z))
	for side in [-1.,1.]:
		var x:float=side*2.77
		_reg_box(groups,timber,Vector3(.18,.16,d-.31),Vector3(x,3.04,0))
		for z in [-1.3,1.0]:
			_reg_box(groups,painted,Vector3(.38,.08,.38),Vector3(x,2.75,z))
			_reg_box(groups,Mats.paper(1.5),Vector3(.29,.42,.29),Vector3(x,2.48,z))
			_reg_box(groups,painted,Vector3(.35,.07,.35),Vector3(x,2.22,z))
			for j in [-1.,1.]:
				_reg_box(groups,timber,Vector3(.028,.43,.035),Vector3(x+j*.151,2.48,z+.15))
		# Decorative honey-gold strips around the two side meditation mats.
		for j in 2:
			var at:=Vector3(side*(1.86+float(j)*.66),.053,.48+float(j)*.70)
			for q in [-1.,1.]:
				_reg_box(groups,gold,Vector3(.66,.009,.027),at+Vector3(0,0,q*.29))
	for x in [-1.29,1.29]:
		var lamp:=OmniLight3D.new();lamp.position=Vector3(x,1.98,-1.64);lamp.light_color=Color("#ffcf88");lamp.light_energy=.62;lamp.omni_range=4.6;lamp.shadow_enabled=false;root.add_child(lamp)
	var plaque:=Label3D.new();plaque.text="QUIET PLEASE • HONEY EXCEPTIONS APPLY";plaque.font_size=44;plaque.pixel_size=.0044;plaque.outline_size=5;plaque.modulate=Color("#ffdf9c");plaque.position=Vector3(0,2.82,-d*.5+.30);root.add_child(plaque)
	# In-world real view, from the open threshold and same interior through front slit windows.
	var interior:=Marker3D.new();interior.name="QuietHallCenter";interior.position=Vector3(0,.015,.20);root.add_child(interior)

func _cloister_hall_front(groups:Dictionary,w:float,d:float)->void:
	var timber:=Mats.dark_wood()
	var red:=Mats.snowy(Mats.wood_texture(),0.52,0.08,Color("#785042"),false,0.95,0.27)
	var bronze:=Mats.gold()
	var z:=d*.5+0.018
	_reg_box(groups,timber,Vector3(2.60,2.72,.24),Vector3(0,1.42,z))
	for j in 7:
		var x:float=(j-3)*.31
		_reg_box(groups,red,Vector3(.286,2.10,.079),Vector3(x,1.26,z+.17))
		if j!=3:
			for y in [0.54,1.08,1.59,2.08]:
				_reg_box(groups,bronze,Vector3(.052,.052,.036),Vector3(x,y,z+.221))
	for side in [-1.0,1.0]:
		var x:float=side*1.26
		_reg_box(groups,red,Vector3(.24,2.93,.29),Vector3(x,1.46,z+.083))
		for j in 3:
			var f:=float(j)
			_reg_box(groups,timber,Vector3(.31+.16*f,.105,.19+.18*f),Vector3(x,2.57+f*.102,z+.14))
		_reg_box(groups,bronze,Vector3(.09,.17,.062),Vector3(side*.136,1.20,z+.226))
	_reg_box(groups,red,Vector3(4.07,.19,.28),Vector3(-.02,2.93,z+.145))
	_reg_box(groups,timber,Vector3(2.35,.29,.13),Vector3(0,3.09,z+.145))
	_reg_box(groups,bronze,Vector3(2.20,.026,.15),Vector3(0,3.222,z+.153))


func _reg_box(groups:Dictionary,mat:Material,size:Vector3,at:Vector3,basis:=Basis.IDENTITY)->void:
	var m:=BoxMesh.new(); m.size=size
	_reg_batch(groups,mat,m,Transform3D(basis,at))


func _reg_batch(groups:Dictionary,mat:Material,m:Mesh,xf:Transform3D)->void:
	if not groups.has(mat):
		var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		groups[mat]=st
	var batch:SurfaceTool=groups[mat]
	batch.append_from(m,0,xf)


func _reg_roof(groups:Dictionary,mat:Material,edge:Material,w:float,d:float,y:float,holy:bool)->void:
	# A straight, steep board roof braces the traders against wind; the
	# monastery has a low, heavy four-sided tiled cap with broad stone eaves.
	if holy:
		var r:=Architecture.roof(w,d,1.04,0.76,0.46,mat)
		for n in r.get_children():
			var m:=n as MeshInstance3D
			if m:
				var t:=m.transform; t.origin.y+=y
				_reg_batch(groups,mat if m.mesh is ArrayMesh and m.material_override==mat else edge,m.mesh,t)
		r.free()
	else:
		var span:=d*0.5+0.36
		var rise:=span*0.43
		var sweep:=SurfaceTool.new(); sweep.begin(Mesh.PRIMITIVE_TRIANGLES)
		const NX:=10
		const NZ:=4
		for side in [-1.0,1.0]:
			var base:int=0 if side<0.0 else (NX+1)*(NZ+1)
			for z in NZ+1:
				var v:=float(z)/NZ
				for x in NX+1:
					var u:=float(x)/NX
					var ends:=pow(absf(u*2.0-1.0),5.0)
					sweep.set_uv(Vector2(u,0.5+v*side*0.5))
					sweep.add_vertex(Vector3((u-0.5)*(w+0.73),y+rise*pow(1.0-v,1.42)+ends*0.42*v*v,span*v*side))
			for z in NZ:
				for x in NX:
					var a:=base+z*(NX+1)+x
					var b:=a+NX+1
					var tris:=[a,b,a+1,a+1,b,b+1] if side<0.0 else [a,a+1,b,a+1,b+1,b]
					for v in tris: sweep.add_index(v)
		sweep.generate_normals()
		var top:=sweep.commit()
		_reg_batch(groups,mat,top,Transform3D.IDENTITY)
		var surf:=top.surface_get_arrays(0)
		var under_idx:PackedInt32Array=surf[Mesh.ARRAY_INDEX]
		for i in range(0,under_idx.size(),3):
			var tmp:=under_idx[i]
			under_idx[i]=under_idx[i+2];under_idx[i+2]=tmp
		surf[Mesh.ARRAY_INDEX]=under_idx
		var under_normals:PackedVector3Array=surf[Mesh.ARRAY_NORMAL]
		for i in under_normals.size(): under_normals[i]=-under_normals[i]
		surf[Mesh.ARRAY_NORMAL]=under_normals
		var under:=ArrayMesh.new();under.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surf)
		_reg_batch(groups,edge,under,Transform3D(Basis.IDENTITY,Vector3.DOWN*0.049))
		_reg_box(groups,edge,Vector3(w+0.76,0.16,0.17),Vector3(0,y+rise,0))
		for x in [-w*0.43,w*0.43]:
			for sid in [-1.0,1.0]:
				_reg_box(groups,edge,Vector3(0.12,0.2,0.36),Vector3(x,y-0.10,sid*d*0.49))
				_reg_box(groups,edge,Vector3(0.34,0.16,0.23),Vector3(x,y+0.02,sid*d*0.50))
		var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1.0,1.0]:
			var x:float=side*(w*0.5-0.055)
			var verts:=[Vector3(x,y,-d*0.5),Vector3(x,y+rise-0.06,0),Vector3(x,y,d*0.5)]
			if side>0.0: verts.reverse()
			for v in verts:
				st.set_uv(Vector2(v.z,v.y)*0.56)
				st.add_vertex(v)
		st.generate_normals()
		_reg_batch(groups,edge,st.commit(),Transform3D.IDENTITY)


static var _regional_cloth_mat:ShaderMaterial

func _region_cloth(root:Node3D,w:float,d:float,h:float,holy:bool)->void:
	if not _regional_cloth_mat:
		var sh:=Shader.new()
		sh.code="""
shader_type spatial;
render_mode cull_disabled;
global uniform vec3 wind;
void vertex(){
	float hang = UV.y;
	float tick = TIME*(2.9 + length(wind)*0.10) + MODEL_MATRIX[3].x*0.30 + VERTEX.x*4.3;
	VERTEX.z += (sin(tick)*0.055 + length(wind)*0.018)*hang*hang;
	VERTEX.x += sin(tick*0.71)*0.055*hang;
}
void fragment(){
	float weave = sin(UV.x*128.0)*sin(UV.y*82.0);
	ALBEDO = COLOR.rgb*(0.95 + weave*0.05);
	ROUGHNESS = 0.91;
}
"""
		_regional_cloth_mat=ShaderMaterial.new()
		_regional_cloth_mat.shader=sh
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var swatches:=[Color("#c2a566"),Color("#9a342a"),Color("#6b1e28")] if holy else [Color("#8f4b37"),Color("#d1b588"),Color("#536a70")]
	for k in (2 if holy else 3):
		var x:float=([-0.34,0.34] if holy else [-0.29,0.0,0.29])[k]*w
		var width:=0.48 if holy else w*0.225
		var tall:float=1.66 if holy else [0.85,0.48,0.69][k]
		var top:=h-0.24 if holy else 2.04
		var at:=Vector3(x,top,d*0.5+0.115)
		var start:=k*30
		for j in 6:
			var v:=float(j)/5.0
			for i in 5:
				var u:=float(i)/4.0
				var pinch:=1.0-smoothstep(0.68,1.0,v)*0.51 if holy else 1.0-v*0.065
				var q:=at+Vector3((u-0.5)*width*pinch,-v*tall+0.046*sin(i*1.72+k)*v,0.024*sin(i*1.64)*v)
				st.set_uv(Vector2(u,v))
				st.set_color(swatches[(k+1)%3] if i==0 or i==4 or j==4 else swatches[k])
				st.add_vertex(q)
		for j in 5:
			for i in 4:
				var n:=start+j*5+i
				for id in [n,n+5,n+1,n+1,n+5,n+6]:
					st.add_index(id)
	st.generate_normals()
	var fabric:=MeshInstance3D.new(); fabric.name="CliffPennants" if holy else "TraderWindScreens"
	fabric.mesh=st.commit(); fabric.material_override=_regional_cloth_mat
	fabric.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fabric)


func _rock_footing(root:Node3D,w:float,d:float,h:float,mat:Material,mountain:HighMountain)->void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile:=[Vector2(-0.5,-0.29),Vector2(-0.32,-0.51),Vector2(0.28,-0.52),
		Vector2(0.56,-0.18),Vector2(0.53,0.44),Vector2(0.09,0.56),Vector2(-0.47,0.53)]
	var bands:=[]; var world:=Vector2(root.position.x,root.position.z)
	for r in 4:
		var level:=float(r)/3.0
		var ring:=PackedVector3Array()
		for i in profile.size():
			var p:Vector2=profile[i]
			var flare:=lerpf(1.31,1.0,level)+sin(float(i)*3.32+world.x)*0.069*(1.0-level)
			var jag:=sin(float(i)*9.21+float(r)*5.1+world.y)*0.19*sin(PI*level)
			var vertex := Vector3(p.x*(w+1.35)*flare,-h*(1.0-level)+jag,p.y*(d+1.25)*flare)
			# The lowest course flares beyond the surveyed house footprint.
			# Bury the downhill corners in the actual triangles of the mountain.
			if r == 0 and mountain != null:
				var at := root.transform * vertex
				vertex.y = minf(vertex.y, mountain.land_face_y(at.x,at.z)-root.position.y-.24)
			ring.append(vertex)
		bands.append(ring)
	for r in 3:
		for i in profile.size():
			var j: int = (i+1)%profile.size()
			for p:Vector3 in [bands[r][i],bands[r][j],bands[r+1][i],bands[r][j],bands[r+1][j],bands[r+1][i]]:
				st.set_smooth_group(-1);st.set_uv(Vector2(p.x+p.z,p.y)*0.38);st.add_vertex(p)
	for i in profile.size():
		var j:int = (i+1)%profile.size()
		for p:Vector3 in [Vector3.ZERO,bands[3][i],bands[3][j]]:
			st.set_smooth_group(-1);st.set_uv(Vector2(p.x,p.z)*0.38);st.add_vertex(p)
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.material_override=mat;m.name="HewnRockShelf"
	root.add_child(m)


func _shelf_stair(root:Node3D,a:Vector3,b:Vector3,mat:Material,hall_access:=false)->void:
	var n:=maxi(3,ceili(absf(a.y-b.y)/0.21))
	var visible_top:=a+Vector3(0,0,.53 if hall_access else 0.)
	if hall_access:
		Architecture._box(root,Vector3(1.92,.22,.85),a+Vector3(0,-.11,.13),mat)
	for i in n:
		var from:=visible_top.lerp(b,float(i)/n)
		var to:=visible_top.lerp(b,float(i+1)/n)
		Architecture._box(root,Vector3(1.92,0.43,to.z-from.z+0.065),Vector3(0,from.y-0.215,(from.z+to.z)*0.5),mat)
	var body:=StaticBody3D.new(); body.name="ShelfAccessRamp"
	var ramp:=SurfaceTool.new(); ramp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot:=b+Vector3(0,(b.y-a.y)/(b.z-a.z)*0.73,0.73)
	var top:=a+Vector3(0,.018,.53 if hall_access else -.14)
	# Continuous single collision mesh from the existing foundation up
	# to the ramp, no overlapping box/ramp faces or tiny vertical lip.
	if hall_access:
		var inner:=Vector3(0.,0.,a.z-1.25)
		var line:=[top+Vector3.LEFT*.95,top+Vector3.RIGHT*.95,inner+Vector3.LEFT*1.45,inner+Vector3.RIGHT*1.45]
		for i in [0,2,1,1,2,3]:ramp.add_vertex(line[i])
	var ends:=[foot+Vector3.LEFT*0.95,foot+Vector3.RIGHT*0.95,
		top+Vector3.LEFT*0.95,top+Vector3.RIGHT*0.95]
	for i in [0,2,1,1,2,3]:
		ramp.add_vertex(ends[i])
	var shape:=ramp.commit().create_trimesh_shape() as ConcavePolygonShape3D
	shape.backface_collision=true
	var cs:=CollisionShape3D.new(); cs.shape=shape
	body.set_meta("top",top); body.set_meta("toe",b)
	body.add_child(cs); root.add_child(body)


static var _toe_snow:ShaderMaterial


func _town_toe_drifts(high:HighMountain,y:float,holy:bool)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=0
	for idx in (CLOISTER_SHELVES.size() if holy else PASS_SHELVES.size()):
		var row:Array=CLOISTER_SHELVES[idx] if holy else PASS_SHELVES[idx]
		var half:float=row[2]*0.5
		var depth:float=row[3]*0.5
		var yaw:=deg_to_rad(float(row[6]))
		var at:=Vector2(row[0],row[1])
		var windward:float=-1.0 if (idx+int(holy))%3==0 else 1.0
		# One sweep accumulates against the side masonry and one shorter
		# sweep runs into the back toe. Landings and doors remain open.
		var along:=Vector2(0,1).rotated(-yaw)
		var side:=Vector2(windward,0).rotated(-yaw)
		_drift_lip(st,at+side*(half+0.59)-along*0.18,along,side,depth*0.89+0.43,
			1.38 if holy else 1.10,0.44 if holy else 0.35,y,high,idx,n)
		n+=45
		var rear:=(-along)
		_drift_lip(st,at+rear*(depth+0.56)+side*0.32,side,rear,half*0.67,
			0.96,0.31,y,high,idx+12,n)
		n+=45
	st.generate_normals()
	var snow:=MeshInstance3D.new();snow.name="CloisterStoneFootDrifts" if holy else "MarketWallFootDrifts"
	snow.mesh=st.commit();snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _toe_snow:
		var sh:=Shader.new()
		sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D powder : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
float h(vec2 p){return fract(sin(dot(p,vec2(46.79,123.37)))*18342.7);}
float coarse(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
void fragment(){
	float noise=coarse(UV*6.5);
	if(COLOR.r<.94 && COLOR.r<.10+.38*noise) discard;
	vec3 winter = texture(powder,UV*.42).rgb;
	ALBEDO=mix(vec3(.76,.80,.92),winter*vec3(.90,.94,1.0),.35)*(.93+.09*noise);
	ROUGHNESS=.99;
}
"""
		_toe_snow=ShaderMaterial.new();_toe_snow.shader=sh
		var snow_tex:=Mats.painted("snow")
		_toe_snow.set_shader_parameter("powder",snow_tex if snow_tex else Mats.plaster_texture())
	snow.material_override=_toe_snow
	add_child(snow)


func _drift_lip(st:SurfaceTool,a:Vector2,tangent:Vector2,outer:Vector2,half:float,depth:float,height:float,y:float,
		high:HighMountain,seed_:int,base:int)->void:
	for j in 9:
		var t:=float(j)/8.0
		var end_fade:=pow(sin(t*PI),0.65)
		var width:=depth*(0.74+0.24*sin(t*PI)+0.10*sin(float(seed_)+t*9.5))
		for i in 5:
			var u:=float(i)/4.0
			var q:=a+tangent*(half*(t*2.0-1.0))+outer*u*width
			var lift:=height*end_fade*pow(1.0-u,1.68)*(0.85+0.17*sin(float(seed_)+t*10.3))
			var v:=_path_point(q,y,high,lift-.01)
			st.set_color(Color(end_fade*(1.0-smoothstep(.72,1.0,u)),0,0,1))
			st.set_uv(q*.77)
			st.add_vertex(v)
	var flip:=tangent.cross(outer)<0.0
	for j in 8:
		for i in 4:
			var k:=base+j*5+i;var l:=k+5
			for n in ([k,k+1,l,k+1,l+1,l] if flip else [k,l,k+1,k+1,l,l+1]):
				st.add_index(n)


static var _edge_paving:ShaderMaterial


static func _path_point(q:Vector2,y:float,mountain:HighMountain,bias:float)->Vector3:
	var h:=mountain.land_face_y(q.x,q.y) if mountain else y
	return Vector3(q.x,h+bias,q.y)


func _paint_vertex(st:SurfaceTool,q:Vector2,y:float,mountain:HighMountain,keep:float,stone:float,bias:float)->void:
	st.set_color(Color(keep,stone,0.0,1.0))
	st.set_uv(q*.54)
	st.add_vertex(_path_point(q,y,mountain,bias))


func _paving_strip(st:SurfaceTool,path:Array[Vector2],half:float,y:float,mountain:HighMountain,stone:float,bias:=0.067,base:=0)->int:
	var axis:=PackedVector2Array()
	var normals:=PackedVector2Array()
	for p in path.size()-1:
		var a:=path[p];var b:=path[p+1]
		var n:=ceili(a.distance_to(b)/0.92)
		var ab:=(b-a).normalized()
		for k in n:
			var v:=float(k)/n
			var tangent:Vector2=ab
			if p>0 and k==0: tangent=(ab+(a-path[p-1]).normalized()).normalized()
			axis.append(a.lerp(b,v))
			normals.append(Vector2(-tangent.y,tangent.x))
	var last:Vector2=(path[-1]-path[-2]).normalized()
	axis.append(path[-1]);normals.append(Vector2(-last.y,last.x))
	for j in axis.size():
		var q:=axis[j]; var n:=normals[j]
		var goal:=minf(1.0,minf(float(j),float(axis.size()-1-j))/2.0)
		for k in 7:
			var t:float=[-1.30,-1.05,-0.74,0.0,0.74,1.05,1.30][k]
			var cov:float=[0.0,0.36,0.94,1.0,0.94,0.36,0.0][k]
			var wiggle:=sin(q.x*2.05+q.y*1.74)*0.095+0.084*sin(q.x*4.22-q.y*0.73)
			_paint_vertex(st,q+n*(half*t + wiggle*absf(t)),y,mountain,cov*goal,stone,bias)
	for j in axis.size()-1:
		for k in 6:
			var a:=base+j*7+k;var b:=a+7
			for vi in [a,b,a+1,a+1,b,b+1]: st.add_index(vi)
	return base+axis.size()*7


func _court_paving(y:float,mountain:HighMountain)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline:Array[Vector2]=[Vector2(-88.6,-766.2),Vector2(-85.6,-770.7),Vector2(-81.6,-771.95),
		Vector2(-75.6,-772.7),Vector2(-72.1,-769.2),Vector2(-72.5,-765.0),
		Vector2(-77.4,-763.9),Vector2(-84.0,-764.15)]
	var c:=Vector2(-79.7,-767.4)
	var edge:=PackedVector2Array()
	for i in outline.size():
		var a:=outline[i];var b:=outline[(i+1)%outline.size()]
		var n:=ceili(a.distance_to(b)/0.89)
		for j in n:
			var q:=a.lerp(b,float(j)/n)
			edge.append(q+(q-c).normalized()*(0.27*sin(q.x*1.97+q.y*3.45)))
	var rings:=[0.14,0.38,0.61,0.78,0.90,1.0,1.12]
	for j in rings.size():
		var rad:float=rings[j]
		var keep:float=[1.0,1.0,1.0,0.94,0.62,0.29,0.0][j]
		for q in edge:
			_paint_vertex(st,c.lerp(q,rad),y,mountain,keep,0.91,0.079)
	for j in rings.size()-1:
		for k in edge.size():
			var a:=j*edge.size()+k;var b:=j*edge.size()+(k+1)%edge.size()
			for vi in [a,b+edge.size(),b,a,a+edge.size(),b+edge.size()]: st.add_index(vi)
	var center:=rings.size()*edge.size()
	_paint_vertex(st,c,y,mountain,1.0,0.91,0.079)
	for k in edge.size():
		for vi in [center,k,(k+1)%edge.size()]: st.add_index(vi)
	_paving_mesh(st,"BentCloisterCourt",FROST_FINISH.court())


func _paving_mesh(st:SurfaceTool,label:String,local_finish:Material=null)->void:
	st.generate_normals()
	var m:=MeshInstance3D.new();m.name=label;m.mesh=st.commit()
	if not local_finish and not _edge_paving:
		var sh:=Shader.new()
		sh.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone_tex : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
float hash21(vec2 p){ vec3 h=fract(vec3(p.xyx)*.1031); h+=dot(h,h.yzx+19.19); return fract((h.x+h.y)*h.z);}
float noise2(vec2 p){
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	float noise_w = noise2(UV*5.8);
	float cover = COLOR.r;
	if(cover<.98 && cover < .16+noise_w*.64) discard;
	vec3 src = texture(stone_tex,UV).rgb;
	vec3 walk = mix(vec3(.36,.29,.22),src,.31);
	vec3 paving = mix(vec3(.40,.37,.31),src,.67);
	vec3 base = mix(walk,paving,COLOR.g);
	float powder = (1.-smoothstep(.34,.90,cover))*(.69+noise_w*.22);
	ALBEDO = mix(base,vec3(.74,.80,.92),powder);
	ROUGHNESS = .96;
}
"""
		_edge_paving=ShaderMaterial.new();_edge_paving.shader=sh
		_edge_paving.set_shader_parameter("stone_tex",Mats.stone_texture())
	m.material_override=local_finish if local_finish else _edge_paving
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _bell(at: Vector3) -> void:
	bell=FROST_BELL.new().build(at)
	bell.rang.connect(_bell_rang)
	add_child(bell)
	for x in [-1.3,1.3]:
		for z in [-1.3,1.3]:
			Architecture._box(bell,Vector3(.22,3.60,.22),Vector3(x,1.80,z),Mats.lacquer())
	var roof := Architecture.roof(3.4,3.4,.9,.6,.45,FROST_FINISH.tile("gold"))
	roof.position.y=3.6
	bell.add_child(roof)
	var frame:Dictionary={}
	var wood:=Mats.dark_wood()
	var brass:=Mats.gold()
	_reg_box(frame,wood,Vector3(2.92,.25,.19),Vector3(0,3.44,1.24))
	_reg_box(frame,brass,Vector3(.92,.025,.24),Vector3(0,3.56,1.24))
	for side in [-1.0,1.0]:
		for z in [-1.30,1.30]:
			_reg_box(frame,brass,Vector3(.26,.075,.26),Vector3(side*1.30,0.22,z))
			_reg_box(frame,wood,Vector3(.40,.14,.37),Vector3(side*1.30,3.37,z))
	_install_regions(bell,frame,"BronzeBellFrame")
	var plaque:=Label3D.new();plaque.text="BUMP THE ROPE  /  B TO RING";plaque.font_size=42;plaque.pixel_size=.0021
	plaque.modulate=Color("#f6dead");plaque.outline_size=4;plaque.position=Vector3(0,3.437,1.35)
	bell.add_child(plaque)
	bell.install_reflection(get_node_or_null("BentCloisterCourt") as MeshInstance3D)


func ring() -> void:
	if is_instance_valid(bell):
		bell.push_ring(Vector3.FORWARD,false)


func _bell_rang() -> void:
	bell_rings+=1
	var m=get_tree().root.get_node_or_null("Main")
	if m and m.has_method("folk_note"):
		m.folk_note("BONGGG…",bell.global_position)
		if is_instance_valid(m.folk) and m.folk.by_name.has("Brother Tenzo"):
			var monk=m.folk.by_name["Brother Tenzo"]
			if monk.global_position.distance_to(bell.global_position)<30.:
				monk.say("A vow of silence, not a vow of MORE BELL!",true)
				monk.play_act()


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
