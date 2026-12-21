extends Node3D
class_name TownExt
## The town beyond the plaza (after the reference photos):
##  - the lower street: a long flagstone street through the plaza's south wall, lined with two-storey wooden
##    shophouses with balconies and lanterns, ending at a stone lookout over the valley;
##  - the valley city: hundreds of tiled roofs stepping down into the valley and up the slopes, with a great
##    pagoda rising in the middle (one MultiMesh, so it's cheap);
##  - cliff temples: orange-roofed pavilions perched on stilts along the canyon tops and the summit walls.

const STREET_Z0 := 16.0
const STREET_Z1 := 58.0
const STREET_X := 8.0
# Three lived-in terraces sit beside the original town floor. The wide
# through-route remains at the delivery and quest actors' original height.
const LOWER_LANE := [
	Vector3(0,0,17.9), Vector3(0.25,0,21.5), Vector3(0.50,0,26.3),
	Vector3(-1.60,0,32.9), Vector3(-1.68,0,38.7), Vector3(-0.2,0,44.0),
	Vector3(1.65,0,49.0), Vector3(1.44,0,54.0), Vector3(0.2,0,59.3),
]
const TERRACE_ROUTES := [
	[Vector3(-5.0,0,33.8), Vector3(-6.3,0,33.9), Vector3(-8.30,0.88,32.4), Vector3(-9.70,0.84,32.0)],
	[Vector3(-5.1,0,40.75), Vector3(-6.4,0,41.40), Vector3(-8.42,1.79,43.7), Vector3(-9.78,1.74,43.46)],
	[Vector3(5.05,0,34.7), Vector3(8.43,1.91,40.14), Vector3(9.15,1.88,40.90), Vector3(10.18,1.86,41.05)],
]
const SHELF_BOUNDS := [
	[Vector3(-15.90,0.84,24.80), Vector3(-8.79,0.84,34.65)],
	[Vector3(-16.05,1.74,36.4), Vector3(-8.91,1.74,45.0)],
	[Vector3(8.91,1.86,32.7), Vector3(16.60,1.86,43.75)],
]
var level
var shophouses: Array = []
var pavilions: Array = []
var skyline: MultiMeshInstance3D
var paths: Array = []               # [points] of each mountain-side path
var sky: SkyLife                   # far penguin flocks and sky lanterns
var dolphins: SkyDolphins          # the great sky dolphins
var clouds: SkyClouds              # cartoon clouds and high wisps
var drifts: Array = []             # snowbanks you can hop over
var pond: Node3D                    # the frozen pond by the lookout
var snowman: Snowman                # the rat kids' snowman
var pots: Array = []                # smashable pots and vases
var statues: Array = []
var perch_gold: Node3D              # the reward at the top of the terrace path


func build(level_) -> TownExt:
	level = level_
	name = "TownExt"
	_street()
	_skyline()
	_cliff_temples()
	_mountain_paths()
	_land()
	sky = SkyLife.new().build()
	add_child(sky)
	dolphins = SkyDolphins.new().build()
	add_child(dolphins)
	clouds = SkyClouds.new().build()
	add_child(clouds)
	return self


# ------------------------------------------------------------------ the lower street

func _street() -> void:
	level.ground(Vector3(-STREET_X, 0, STREET_Z0), Vector3(STREET_X, 0, STREET_Z1 + 4.0))
	# The original continuous floor stays under the curved stone lane.
	level.snow_ground.walkway(LOWER_LANE, 4.7)
	level.ground(Vector3(-14, 0, STREET_Z0), Vector3(-STREET_X, 0, STREET_Z1 + 4.0))
	level.ground(Vector3(STREET_X, 0, STREET_Z0), Vector3(14, 0, STREET_Z1 + 4.0))
	_lane_paving()
	_masonry_benches()
	var profiles := ["Cookshop","Teahouse","Inn","Granary","Lodge","Teahouse","Granary","Lodge","Cookshop","Inn"]
	var shop := 0
	# Each facade follows its particular corner of the lane, not a grid.
	for e in [
			[Vector3(-11.8,0.0,20.43), 1.82, 4.35],
			[Vector3(-13.02,0.84,28.56), 1.47, 5.75],
			[Vector3(-13.17,1.74,39.33), 1.25, 5.50],
			[Vector3(-12.2,0.0,48.22), 1.93, 4.40],
			[Vector3(-10.9,0.0,55.05), 1.60, 4.53],
			[Vector3(11.25,0.0,21.95), -1.26, 4.92],
			[Vector3(11.95,0.0,28.53), -1.75, 5.38],
			[Vector3(13.51,1.86,36.63), -1.71, 5.64],
			[Vector3(11.83,0.0,45.03), -1.39, 4.72],
			[Vector3(11.73,0.0,53.88), -1.92, 4.85],
		]:
		shophouses.append(_shophouse(e[0],e[1],e[2],profiles[shop]))
		shop += 1
	for z in [23.1, 31.3, 39.0, 47.1, 55.1]:
		var at_z: float = z
		var centre := _lane_x(at_z)
		for side in [-1.0, 1.0]:
			var actual_z: float = at_z + side * (0.37 + sin(at_z * 0.5) * 0.66)
			# The paving curves, but the wagon tracks stay at x = ±2.2.
			# Preserve the stagger while leaving the wagon, pole and base clear.
			var verge := maxf(3.96, centre * side + 3.3 + 0.32*sin(actual_z*0.57))
			_lamp_post(Vector3(side * verge, 0, actual_z))
	# a little gateway where the street leaves the plaza
	var gate := Architecture.paifang(9.0, 4.8)
	gate.position = Vector3(0, 0, STREET_Z0 + 1.5)
	add_child(gate)
	_lookout()
	preload("res://scripts/props/lantern_lookout_nooks.gd").install(self)


static func _lane_x(z: float) -> float:
	for i in LOWER_LANE.size()-1:
		var a:Vector3 = LOWER_LANE[i]
		var b:Vector3 = LOWER_LANE[i+1]
		if z <= b.z:
			return lerpf(a.x,b.x,clampf((z-a.z)/(b.z-a.z),0,1))
	return LOWER_LANE[-1].x


# Preserve the walkable town floor underneath, making the swept stone
# follow the skewed gathering places and subtly widen toward the lookout.
func _lane_paving() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LOWER_LANE.size():
		var p:Vector3 = LOWER_LANE[i]
		var width := 1.70 + .23*sin(i*.94)
		# The pets have flat box feet. Even a 1.8 cm lip presents a
		# vertical contact at the start of an otherwise walkable slope.
		# Sink the whole perimeter so the underlying floor takes over.
		var crown := .28
		const TOE := -.035
		if i == 0 or i == LOWER_LANE.size()-1:
			width = 1.25
			crown = TOE
		var edge := 0
		for pair in [Vector2(-width-.74,TOE),Vector2(-width,crown),Vector2(width,crown),Vector2(width+.74,TOE)]:
			var snow_cover := 1.0 if edge == 0 or edge == 3 else (0.26 if i == 0 or i == LOWER_LANE.size()-1 else .06)
			st.set_color(Color(snow_cover,0,0,1))
			st.add_vertex(p + Vector3(pair.x,pair.y,0))
			edge += 1
	for i in LOWER_LANE.size()-1:
		for k in 3:
			var j := i*4+k
			st.add_index(j);st.add_index(j+1);st.add_index(j+4)
			st.add_index(j+1);st.add_index(j+5);st.add_index(j+4)
	st.generate_normals()
	var surface := st.commit()
	var base := StaticBody3D.new()
	base.name = "LowerTownContourLane"
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface
	mesh.material_override = Mats.snow_feathered(Mats.market_architecture("walkstone"))
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(mesh)
	var collider:=CollisionShape3D.new()
	var shape:=surface.create_trimesh_shape()
	shape.backface_collision=true
	collider.shape=shape
	base.add_child(collider)
	add_child(base)


func _masonry_benches() -> void:
	var wood := Mats.dark_wood()
	for i in SHELF_BOUNDS.size():
		var a:Vector3 = SHELF_BOUNDS[i][0]
		var b:Vector3 = SHELF_BOUNDS[i][1]
		var c := (a+b)*.5
		var w := b.x-a.x
		var d := b.z-a.z
		var side := -1.0 if c.x < 0 else 1.0
		var ledge := StaticBody3D.new()
		ledge.name = "ShophouseStoneBench%d" % i
		ledge.position = c
		var size := Vector3(w,c.y+0.9,d)
		var stone := Mats.stone()
		Architecture._box(ledge,size,Vector3(0,-size.y*.5,0),stone)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new();shape.size=size
		collider.shape=shape;collider.position.y=-size.y*.5
		ledge.add_child(collider)
		# Foundation shoulders and capped seams make the shelves read as built
		# out of the natural grade rather than as hovering rectangles.
		for z in [-d*.37,-d*.10,d*.28]:
			Architecture._box(ledge,Vector3(.55,c.y+.30,.82),
				Vector3(-side*(w*.5+.15),-c.y*.5-.15,z),stone)
		Architecture._box(ledge,Vector3(.24,.23,d+.16),
			Vector3(-side*w*.50,-0.16,0),stone)
		# A handrail on the exposed long edge, leaving the stair mouth open.
		var landing:Vector3=TERRACE_ROUTES[i][-1]
		var edge := -side*(w*.5-.12)
		for z in range(-floori(d*0.5),floori(d*0.5)+1):
			if absf(c.z+z-landing.z)<2.25:
				continue
			Architecture._box(ledge,Vector3(.13,.84,.13),Vector3(edge,.42,z),wood)
			if absf(c.z+z+0.5-landing.z)>2.7 and z<floori(d*.5):
				Architecture._box(ledge,Vector3(.10,.12,1.08),Vector3(edge,.75,z+.5),wood)
		add_child(ledge)
		_bench_ramp(TERRACE_ROUTES[i],i)


# Use one continuous collision surface through each bend, not separate
# oriented boxes that can catch a pet's feet where ramp sections overlap.
func _bench_ramp(points: Array,index: int) -> void:
	paths.append(points)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := PackedVector3Array()
	for i in points.size():
		var p:Vector3=points[i]
		var a:Vector3=points[maxi(0,i-1)]
		var b:Vector3=points[mini(points.size()-1,i+1)]
		var tangent:Vector3=(b-a).slide(Vector3.UP).normalized()
		var side := tangent.cross(Vector3.UP) * 1.25
		vertices.append(p-side)
		vertices.append(p+side)
	for i in vertices.size():
		st.add_vertex(vertices[i])
	for i in points.size()-1:
		var j := i*2
		st.add_index(j);st.add_index(j+2);st.add_index(j+1)
		st.add_index(j+1);st.add_index(j+2);st.add_index(j+3)
	st.generate_normals()
	var surface := st.commit()
	var ramp := StaticBody3D.new()
	ramp.name="MarketContourRamp%d"%index
	var mi:=MeshInstance3D.new()
	mi.mesh=surface
	mi.material_override=Mats.stone()
	mi.position.y=.024
	ramp.add_child(mi)
	var collider:=CollisionShape3D.new()
	var shape:=surface.create_trimesh_shape()
	shape.backface_collision=true
	collider.shape=shape
	ramp.add_child(collider)
	add_child(ramp)


## Lower Market shops share their construction kit but not their silhouettes.
func _shophouse(at: Vector3, yaw: float, w: float, profile: String) -> Node3D:
	var root := market_house(w,profile,false)
	root.position = at
	root.rotation.y = yaw
	var eave: Vector3 = root.get_meta("eave_anchor")
	var lantern_count := 2 if profile in ["Inn","Teahouse"] else 1
	for i in lantern_count:
		var sx := w*.3*(i*2-1) if lantern_count==2 else -w*.33
		add_child.call_deferred(HangingLantern.new().build(root.transform*(eave+Vector3.RIGHT*sx),.34))
	add_child(root)
	return root


## A small set of distinct building forms around the snowy bazaar. Each house
## gets a local material batch, so the windows, posts and brackets are not
## individual draw calls, and an out-of-view house can still be culled.
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")

static func market_house(w: float, profile: String, tall_guard: bool) -> Node3D:
	var house := Node3D.new()
	house.name = "Market_" + profile
	var batch: Dictionary = {}
	var cube := BoxMesh.new().surface_get_arrays(0)
	var timber := Mats.market_architecture("joinery")
	var red := Mats.lacquer()
	var plaster := Mats.market_architecture("lime")
	var stone := Mats.town_footing()
	var metal := Mats.gold()
	var slate := Mats.market_architecture("grey")
	var front := 1.25
	var wh := 2.88
	var porch := 2.43
	var ridge := 0.0
	var cap_y := 3.05
	var lift := 0.38
	var height := 1.40
	var tiles: Material = slate
	match profile:
		"Teahouse":
			wh=2.59; porch=2.78; cap_y=2.93; height=.94; lift=.49
			tiles=Mats.market_architecture("green")
		"Inn":
			wh=2.86; porch=2.71; cap_y=3.06; height=1.05; lift=.43
			tiles=Mats.market_architecture("green")
		"Granary":
			wh=3.52; front=1.82; porch=2.34; cap_y=3.82; height=2.20; lift=.08
		"Cookshop":
			wh=2.64; porch=2.42; cap_y=2.94; height=.70; lift=.17
			tiles=Mats.market_architecture("red")
		"Lodge":
			wh=3.14; porch=2.50; cap_y=3.42; height=1.18; lift=.53
	var boards := Mats.market_architecture("weatherboard")
	var wall_mat: Material = boards if profile in ["Granary","Lodge"] else plaster
	var frame: Material = red if profile in ["Teahouse","Inn"] else timber
	var wall_depth := front+2.25
	var wall_centre := (front-2.25)*.5
	var gallery:=CLOSED_ROOM.new()
	var ground_holes:Array[Rect2]=[]
	var upper_holes:Array[Rect2]=[]
	_market_box(batch,cube,stone,Vector3(w+.58,.29,4.87),Vector3(0,.045,.03))
	_market_box(batch,cube,timber,Vector3(w+.2,.13,porch-front+.10),Vector3(0,.235,(porch+front)*.5))
	
	_market_box(batch,cube,frame,Vector3(w+.22,.25,wall_depth+.11),Vector3(0,cap_y-.18,wall_centre))
	# A deep front girder actually rests on the veranda posts, catches
	# the curved soffit above, and carries the curtain rod below.
	_market_box(batch,cube,frame,Vector3(w+.14,.25,.36),Vector3(0,cap_y-.17,porch-.24))
	_market_box(batch,cube,timber,Vector3(w+.24,.078,.085),Vector3(0,cap_y-.28,porch-.105))
	_market_solid(house,Vector3(w+.22,wh+.21,wall_depth+.09),Vector3(0,(wh+.21)*.5,wall_centre))
	_market_solid(house,Vector3(w+.44,.185,4.85),Vector3(0,.092,.04))
	for x in [-w*.46,w*.46]:
		_market_box(batch,cube,frame,Vector3(.21,cap_y-.30,.23),Vector3(x,cap_y*.5,porch-.28))
		_market_box(batch,cube,stone,Vector3(.31,.24,.34),Vector3(x,.30,porch-.28))
		_market_box(batch,cube,frame,Vector3(.14,.76,.18),Vector3(x*.93,cap_y-.62,porch-.28),Basis(Vector3.FORWARD,-signf(x)*.55))
		_market_box(batch,cube,frame,Vector3(.16,wh,.16),Vector3(x,.21+wh*.5,-2.23))
		var flank := signf(x)*w*.49
		_market_box(batch,cube,frame,Vector3(.17,.14,wall_depth-.14),Vector3(flank,wh*.66,wall_centre))
		for z in [-1.68,-.24,front-.24]:
			_market_box(batch,cube,frame,Vector3(.17,.67,.19),Vector3(flank,cap_y-.49,z),Basis(Vector3.RIGHT,-.56))
		for bend in 3:
			var gamma := float(bend)*.39
			_market_box(batch,cube,stone,Vector3(.24,.12,.30),Vector3(flank,.095,-1.70+1.37*bend),Basis(Vector3.UP,gamma))
	# Low roofs hug the compact headwall but extend out over the porch.
	var roof_width := w+.74
	var roof_centre := (porch+.32-2.62)*.5
	var roof_depth := porch+.32+2.62
	var ratio := .93 if profile=="Granary" else (.59 if profile=="Teahouse" else .46)
	ridge=cap_y+height
	_market_roof(batch,tiles,timber,Vector3(0,cap_y,roof_centre),roof_width,roof_depth,height,lift,ratio)
	_market_box(batch,cube,slate,Vector3(roof_width*ratio+.17,.15,.19),Vector3(0,ridge+.03,roof_centre))
	match profile:
		"Teahouse":
			for x in [-w*.31,0.0,w*.31]:
				_market_window(batch,cube,gallery,ground_holes,frame,Vector3(x,1.65,front+.04),w*.24,1.39,2)
			_market_box(batch,cube,timber,Vector3(w*.81,.125,.45),Vector3(0,1.07,front+.20))
			_market_box(batch,cube,red,Vector3(w*.67,.19,.12),Vector3(0,cap_y-.48,porch-.22))
		"Granary":
			for x in [-w*.30,w*.30]:
				_market_box(batch,cube,red,Vector3(w*.25,1.90,.09),Vector3(x,1.18,front+.07))
				_market_box(batch,cube,timber,Vector3(w*.24,.13,.12),Vector3(x,1.18,front+.15),Basis(Vector3.FORWARD,-signf(x)*.33))
			_market_window(batch,cube,gallery,ground_holes,timber,Vector3(0,2.71,front+.04),w*.50,.57,4)
			_market_box(batch,cube,timber,Vector3(.14,1.50,.14),Vector3(w*.43,cap_y+.51,front+.04))
		"Cookshop":
			_market_window(batch,cube,gallery,ground_holes,timber,Vector3(-w*.12,1.65,front+.04),w*.58,1.06,4,true)
			_market_box(batch,cube,timber,Vector3(w*.68,.15,.58),Vector3(-w*.12,1.07,front+.24))
			_market_box(batch,cube,red,Vector3(w*.17,1.87,.09),Vector3(w*.35,1.17,front+.05))
			# Masonry kitchen flue, not an identical chimney on every shop.
			var flue := Vector3(w*.32,2.70,-1.11)
			_market_box(batch,cube,stone,Vector3(.69,2.88,.70),flue)
			_market_box(batch,cube,stone,Vector3(.88,.17,.89),flue+Vector3.UP*1.42)
		_:
			_market_window(batch,cube,gallery,ground_holes,frame,Vector3(-w*.27,1.62,front+.04),w*.30,1.16,2)
			_market_window(batch,cube,gallery,ground_holes,frame,Vector3(w*.27,1.62,front+.04),w*.30,1.16,2)
			_market_box(batch,cube,red,Vector3(w*.15,1.95,.08),Vector3(0,1.18,front+.055))
	var mid:=Vector3(0,.21+wh*.5,wall_centre)
	var size:=Vector3(w-.07,wh,wall_depth)
	for part:AABB in CLOSED_ROOM.shell(mid,size,ground_holes):
		_market_box(batch,cube,wall_mat,part.size,part.get_center())
	gallery.furnish(mid,size,1 if profile in ["Cookshop","Teahouse"] else (2 if profile=="Granary" else 0))
	# A few inns and lodges have stepped-back upper rooms. One with an
	# asymmetrical transverse cap and one with a long skyline-facing gallery.
	if profile in ["Inn","Lodge"]:
		var upper := w*(.71 if profile=="Inn" else .58)
		var off := .42 if profile=="Inn" else -.52
		var up := 2.44 if profile=="Inn" else 2.89
		var rez := -0.99
		var d := 2.45
		var y := cap_y+.24
		
		_market_solid(house,Vector3(upper,up,d),Vector3(off,y+up*.5,rez))
		var balcony := rez+d*.50+.49
		_market_box(batch,cube,timber,Vector3(upper+.58,.16,1.20),Vector3(off,y+.62,balcony))
		_market_box(batch,cube,frame,Vector3(upper+.58,.13,.12),Vector3(off,y+1.42,balcony+.55))
		for i in 5:
			var x := off+(-.49+i*.245)*upper
			_market_box(batch,cube,frame,Vector3(.07,.76,.08),Vector3(x,y+1.03,balcony+.54))
		for x in [-upper*.26,upper*.26]:
			_market_window(batch,cube,gallery,upper_holes,frame,Vector3(off+x,y+up*.62,rez+d*.5+.04),upper*.31,.92,2)
		var upper_mid:=Vector3(off,y+up*.5,rez)
		var upper_size:=Vector3(upper,up,d)
		for part:AABB in CLOSED_ROOM.shell(upper_mid,upper_size,upper_holes):
			_market_box(batch,cube,plaster if profile=="Inn" else boards,part.size,part.get_center())
		gallery.furnish(upper_mid,upper_size,0)
		var cap := 1.12 if profile=="Inn" else 1.66
		var turn := PI*.5 if profile=="Lodge" else 0.0
		var roof_span := upper+.64 if turn==0.0 else d+1.10
		var roof_run := d+1.55 if turn==0.0 else upper+1.07
		var crown := Vector3(off,y+up,rez+.19)
		_market_roof(batch,tiles,timber,crown,roof_span,roof_run,cap,.47,.48,turn)
		_market_box(batch,cube,slate,Vector3(roof_span*.48+.15,.15,.20),crown+Vector3.UP*(cap+.035),Basis(Vector3.UP,turn))
		ridge=y+up+cap
	elif tall_guard:
		# Preserve the original inaccessible roof bulk above the perimeter
		# wall where the lower single-volume roof still reaches two heights.
		_market_solid(house,Vector3(w*.67,.55,2.1),Vector3(0,cap_y+.32,roof_centre))
	_market_box(batch,cube,metal,Vector3(.11,.33,.14),Vector3(0,cap_y-.25,porch-.27))
	var mesh := ArrayMesh.new()
	for mat in batch:
		var builder: SurfaceTool = batch[mat]
		builder.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	var skin := MeshInstance3D.new(); skin.name="MarketArchitectureBatch"; skin.mesh=mesh
	house.add_child(skin)
	gallery.install(house)
	_market_cloth(house,w,porch,cap_y,profile)
	# Small props are the existing Town and Market / Signs and Camping kit.
	# Keep them inside the shop frontage, not on the walking line.
	if profile == "Granary":
		Kit.place(house,"market_goods",Vector3(-w*.27,.30,2.01),.18,minf(w*.24,1.08))
	elif profile == "Cookshop":
		Kit.place(house,"firewood",Vector3(w*.33,.31,1.98),-.06,.65)
	house.set_meta("eave_anchor",Vector3(0,cap_y-.12,porch-.25))
	house.set_meta("roof_ridge",ridge+.18)
	if profile in ["Inn","Cookshop"]:
		var win_x:=w*(-.12 if profile=="Cookshop" else .27)
		preload("res://scripts/visual/dusk_spill.gd").window(house,Vector3(win_x,1.64,front+.22))
	return house


static func _market_solid(host: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size=size
	collider.shape=box; collider.position=pos
	body.add_child(collider)
	host.add_child(body)


static func _market_box(batch: Dictionary, cube: Array, mat: Material, size: Vector3, pos: Vector3, yaw: Basis = Basis.IDENTITY) -> void:
	var surf := _market_surface(batch,mat)
	var points: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = cube[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = cube[Mesh.ARRAY_TEX_UV]
	var tangents: PackedFloat32Array = cube[Mesh.ARRAY_TANGENT]
	var tx := yaw.scaled_local(size)
	for idx in cube[Mesh.ARRAY_INDEX]:
		surf.set_normal(yaw * normals[idx])
		surf.set_tangent(Plane(yaw * Vector3(tangents[idx*4],tangents[idx*4+1],tangents[idx*4+2]),tangents[idx*4+3]))
		surf.set_uv(uvs[idx])
		surf.add_vertex(tx*points[idx]+pos)


static func _market_surface(batch: Dictionary, mat: Material) -> SurfaceTool:
	if not batch.has(mat):
		var surf := SurfaceTool.new(); surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[mat]=surf
	return batch[mat]


static func _market_window(batch: Dictionary, cube: Array, gallery, holes:Array[Rect2], frame: Material, pos: Vector3, w: float, h: float, divisions: int, honey:=false) -> void:
	holes.append(CLOSED_ROOM.aperture(pos,w,h))
	gallery.pane(pos-Vector3.BACK*.074,w,h,honey)
	for s:float in [-1.,1.]:
		_market_box(batch,cube,frame,Vector3(.061,h+.098,.131),pos+Vector3(s*w*.5,0.,.002))
		_market_box(batch,cube,frame,Vector3(w+.085,.061,.131),pos+Vector3(0.,s*h*.5,.002))
	for i in divisions+1:
		_market_box(batch,cube,frame,Vector3(.057,h+.09,.075),pos+Vector3(w*(float(i)/divisions-.5),0,.036))
	for v in [-.5,.0,.5]:
		_market_box(batch,cube,frame,Vector3(w+.08,.07,.075),pos+Vector3(0,h*v,.037))


static func _market_roof(batch: Dictionary, tiles: Material, trim: Material, mid: Vector3, w: float, d: float,
		rise: float, lift: float, ridge: float, yaw := 0.0) -> void:
	var ts := _market_surface(batch,tiles)
	var bottom := _market_surface(batch,trim)
	var r := Basis(Vector3.UP,yaw)
	var corners := [Vector3(-w*.5,0,d*.5),Vector3(w*.5,0,d*.5),Vector3(w*.5,0,-d*.5),Vector3(-w*.5,0,-d*.5)]
	var peak := [Vector3(-w*ridge*.5,rise,0),Vector3(w*ridge*.5,rise,0),Vector3(w*ridge*.5,rise,0),Vector3(-w*ridge*.5,rise,0)]
	const NX := 8
	const NY := 4
	for f in 4:
		var j := (f+1)%4
		var grid: Array[Vector3]=[]
		for v in NY+1:
			var t := float(v)/NY
			for u in NX+1:
				var q := float(u)/NX
				var low: Vector3 = corners[f].lerp(corners[j],q)
				var high: Vector3 = peak[f].lerp(peak[j],q)
				var p := low.lerp(high,t)
				# Short, smooth upturns at the ends only.
				p.y=rise*pow(t,1.54)+lift*pow(1-t,2.0)*lerpf(1.0,.24,sin(q*PI))
				grid.append(mid+r*p)
		for v in NY:
			for u in NX:
				var a:=v*(NX+1)+u
				var b:=a+1
				var c:=a+NX+2
				var e:=a+NX+1
				_market_triangle(ts,grid[a],grid[c],grid[b])
				_market_triangle(ts,grid[a],grid[e],grid[c])
				if v == 0:
					var down:=Vector3.DOWN*.105
					_market_triangle(bottom,grid[a],grid[b],grid[b]+down)
					_market_triangle(bottom,grid[a],grid[b]+down,grid[a]+down)
					_market_triangle(bottom,mid+Vector3.UP*.05,grid[a]+down,grid[b]+down)


static func _market_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared()<.000001:
		return
	normal=normal.normalized()
	for p in [a,b,c]:
		st.set_normal(normal)
		st.set_tangent(Plane(Vector3.RIGHT if absf(normal.x)<.95 else Vector3.FORWARD,1.0))
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)


static var _market_fabric: ShaderMaterial


static func _market_cloth(house: Node3D,w: float,porch: float,y: float,profile: String) -> void:
	if _market_fabric==null:
		var shader := Shader.new()
		shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fiber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fiber_roughness : filter_linear_mipmap, repeat_enable;
varying vec4 dye;
void vertex(){
	dye = COLOR;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.z += UV.y * sin(TIME*2.1 + at.x*.91 + at.z*.16) * .072;
	VERTEX.y += UV.y * sin(TIME*3.7 + at.x*1.8) * .023;
}
void fragment(){
	float stitch = step(.948,UV.y)*.32 + step(.976,abs(UV.x*2.0-1.0))*.26;
	vec2 grain_uv=UV*vec2(2.6,1.8);
	float thread=dot(texture(fiber,grain_uv).rgb,vec3(.2126,.7152,.0722));
	ALBEDO = mix(dye.rgb * (.68+thread*.85),vec3(.71,.39,.16),stitch);
	ROUGHNESS = mix(.78,.98,texture(fiber_roughness,grain_uv).r);
}"""
		_market_fabric=ShaderMaterial.new()
		_market_fabric.shader=shader
		_market_fabric.set_shader_parameter("fiber",preload("res://assets/shared/world_detail/wool_016_color.webp"))
		_market_fabric.set_shader_parameter("fiber_roughness",preload("res://assets/shared/world_detail/wool_016_roughness.webp"))
	var surf := SurfaceTool.new(); surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lengths: Array[float]
	var hues: Array[Color]
	match profile:
		"Teahouse":
			lengths=[.47,.59,.52,.62,.48]
			hues=[Color("#8e3025"),Color("#8e3025"),Color("#ad5438")]
		"Cookshop":
			lengths=[.49,.52,.62,.55]
			hues=[Color("#a04425"),Color("#ad6041"),Color("#a04425")]
		"Inn":
			lengths=[.82,.46,.45,.80]
			hues=[Color("#9d4c33"),Color("#386069"),Color("#386069")]
		_:
			lengths=[.62,.82]
			hues=[Color("#5f4654"),Color("#75483a")]
	var broad := w*.89/lengths.size() if lengths.size()>2 else w*.19
	for stripe in lengths.size():
		var end := lengths[stripe]
		var centre := (stripe-(lengths.size()-1)*.5)*broad*1.025 if lengths.size()>2 else (stripe*2-1)*w*.38
		var front := porch-.13
		var grid: Array[Vector3]=[]
		for row in 4:
			var v:=float(row)/3
			for column in 7:
				var u:=float(column)/6
				var pleat := sin(u*TAU*2.0+stripe*.8)
				var z := front + .17*sin(v*PI*.6)+.055*pleat*v
				grid.append(Vector3(centre + (u-.5)*broad,y-.27-(end+.058*pleat)*v,z))
		for row in 3:
			for column in 6:
				var base := row*7+column
				for i in [base,base+1,base+8,base,base+8,base+7]:
					var u := float(i%7)/6
					var v := floorf(float(i)/7.0)/3.0
					surf.set_uv(Vector2(u,v))
					var hue: Color=hues[stripe%hues.size()]
					surf.set_color(hue)
					surf.add_vertex(grid[i])
	surf.generate_normals()
	var panel := MeshInstance3D.new()
	panel.name="HangingMarketTextiles"; panel.mesh=surf.commit(); panel.material_override=_market_fabric
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house.add_child(panel)


# Every lamp on the curved street uses these same two meshes.
static var _lamp_frame: ArrayMesh
static var _lamp_paper: BoxMesh


static func _lantern_post_meshes() -> void:
	if _lamp_frame != null:
		return
	var kit := preload("res://scripts/visual/painted_mesh.gd").new()
	const WOOD := Color("#4e2a25")
	const TILE := Color("#263138")
	const GOLD := Color("#dc9942")
	kit.box(Vector3.UP*1.54,Vector3(.16,3.07,.16),WOOD)
	kit.box(Vector3.UP*.27,Vector3(.32,.56,.32),Color("#81756c"))
	kit.box(Vector3.UP*.55,Vector3(.36,.11,.36),TILE)
	for y: float in [.67,2.79]:
		kit.box(Vector3.UP*y,Vector3(.208,.096,.208),GOLD)
	kit.box(Vector3.UP*2.95,Vector3(.46,.14,.46),WOOD)
	kit.box(Vector3.UP*3.02,Vector3(.54,.048,.54),GOLD)
	for i in 4:
		var frame := Basis(Vector3.UP,i*PI*.5)
		kit.box(frame*Vector3(.213,3.28,.213),Vector3(.054,.51,.054),WOOD)
		kit.box(frame*Vector3(0,3.11,.213),Vector3(.43,.019,.023),WOOD,frame)
		kit.box(frame*Vector3(0,3.45,.213),Vector3(.43,.019,.023),WOOD,frame)
		var peak := Vector3.UP*3.8
		var a := frame*Vector3(-.37,3.6,.37)
		var b := frame*Vector3(.37,3.6,.37)
		kit.tri(a,peak,b,Color("#e1eaf5"))
		kit.beam(a,b,.065,.068,TILE)
	kit.box(Vector3.UP*3.54,Vector3(.61,.104,.61),WOOD)
	kit.box(Vector3.UP*3.8,Vector3(.084,.15,.084),GOLD)
	_lamp_frame = kit.finish(Mats.town_painted_fixture())
	_lamp_paper = BoxMesh.new()
	_lamp_paper.size = Vector3(.414,.49,.414)
	_lamp_paper.material = Mats.lantern_paper()


func _lamp_post(at: Vector3) -> void:
	_lantern_post_meshes()
	var b := StaticBody3D.new()
	b.position = at
	var post := MeshInstance3D.new()
	post.mesh = _lamp_frame
	b.add_child(post)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = .14
	sh.height = 3.2
	cs.shape = sh
	cs.position.y = 1.6
	b.add_child(cs)
	var lamp := MeshInstance3D.new()
	lamp.mesh = _lamp_paper
	lamp.position.y = 3.28
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(lamp)
	var lt := OmniLight3D.new()
	lt.light_color = Color(1,.55,.3)
	lt.omni_range = 5.0
	lt.position.y = 3.28
	preload("res://scripts/visual/dusk_spill.gd").tag(lt,.70,2.1,5.7)
	b.add_child(lt)
	add_child(b)


## The end of the street: a stone terrace with a balustrade, looking out over the valley city.
func _lookout() -> void:
	var z := STREET_Z1 + 3.6
	var b := StaticBody3D.new(); b.position = Vector3(0, 0, z)
	# Keep the existing safety collider. Open bays let the low camera
	# see through the railing. The two centre posts frame the avenue.
	var art := preload("res://scripts/visual/painted_mesh.gd").new()
	var stone := Color("#847b73")
	var snow := Color("#edf2ff")
	var bronze := Color("#bc8641")
	art.box(Vector3(0,.12,0),Vector3(28,.24,.42),stone)
	art.box(Vector3(0,.82,0),Vector3(28,.13,.23),Color("#614637"))
	art.box(Vector3(0,.91,0),Vector3(28,.07,.245),snow)
	for x in [-14.,-11.,-8.,-5.,-2.,2.,5.,8.,11.,14.]:
		art.box(Vector3(x,.58,0),Vector3(.23,1.12,.26),stone)
		art.box(Vector3(x,.3,0),Vector3(.34,.22,.36),Color("#5e5550"))
		art.box(Vector3(x,1.,0),Vector3(.28,.095,.30),bronze)
		art.box(Vector3(x,1.13,0),Vector3(.34,.16,.36),stone)
		art.box(Vector3(x,1.24,0),Vector3(.36,.075,.38),snow)
	art.install(b,"LookoutBalustrade",Mats.town_painted_fixture(),true)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(STREET_X * 2.0 + 12.0, 4.0, 0.6)
	cs.shape = sh; cs.position.y = 2.0; b.add_child(cs)                        # (nobody falls off the end)
	add_child(b)


# ------------------------------------------------------------------ the valley city

const SouthCity := preload("res://scripts/visual/valley_city.gd")


static func far_house_mesh() -> ArrayMesh:
	return SouthCity.house_mesh()


func _skyline() -> void:
	skyline = SouthCity.new().build(self)


# ------------------------------------------------------------------ cliff temples

## A pavilion perched on a cliff: a platform on tall wooden stilts, red pillars, a railing, and one or two
## tiers of orange glazed roof.
func _pavilion(at: Vector3, size: float, tiers: int, stilts: float, yaw := 0.0) -> Node3D:
	var root := Node3D.new(); root.position = at; root.rotation.y = yaw
	var wood := Mats.dark_wood()
	Architecture._box(root, Vector3(size + 1.0, 0.3, size + 1.0), Vector3(0, 0.15, 0), wood)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			Architecture._box(root, Vector3(0.22, stilts, 0.22), Vector3(sx * size, -stilts * 0.5, sz * size), wood)
	var y := 0.3
	for t in tiers:
		var s := size * (1.0 - t * 0.25)
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				Architecture._pillar(root, Vector3(sx * s, y, sz * s), 2.2, 0.12)
		y += 2.2
		var r := Architecture.roof(s, s, 0.9, 0.9, 0.6, Mats.roof("gold"))
		r.position.y = y
		root.add_child(r)
		y += 0.6
	Architecture._box(root, Vector3(size + 0.9, 0.08, 0.06), Vector3(0, 1.1, (size + 0.9) * 0.5), Mats.lacquer())
	add_child(root)
	pavilions.append(root)
	return root


func _cliff_temples() -> void:
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	# along the canyon's rims, looking down into it
	_pavilion(Vector3(-5.5, top + 1.5, c0 - 3.0), 3.2, 2, 6.0, PI * 0.5)
	_pavilion(Vector3(6.0, top + 1.0, c0 - 9.0), 2.6, 1, 5.0, -PI * 0.5)
	_pavilion(Vector3(-6.5, top + 0.5, c1 + 4.0), 2.8, 1, 4.0, PI * 0.5)
	_pavilion(Vector3(5.0, top + 2.0, c1 + 1.5), 3.6, 2, 7.0, -PI * 0.5)
	# above the way to the summit, on the walls either side
	_pavilion(Vector3(-15.0, top + 0.5, -140.0), 3.0, 2, 5.0, PI * 0.5)
	_pavilion(Vector3(15.5, top + 0.5, -158.0), 2.6, 1, 4.0, -PI * 0.5)
	_pavilion(Vector3(-14.5, top + 1.0, -172.0), 3.4, 3, 6.0, PI * 0.5)


# ------------------------------------------------------------------ mountain-side paths

## A path of stone steps from point to point (stairs where it climbs, flagstones where it's level), with a
## railing of carved stone "log" posts and rails along the open side. [walkable]: a smooth ramp under the steps
## so the pets can climb it.
func path(points: Array, width := 1.8, open_side := 1.0, walkable := true, finish := &"") -> void:
	paths.append(points)
	var stone := Mats.stone()
	# Batch rigid geometry per path, so the individual flights still cull.
	var stairs := SurfaceTool.new()
	var rails := SurfaceTool.new()
	stairs.begin(Mesh.PRIMITIVE_TRIANGLES)
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_steps := false
	var has_rails := false
	var block := BoxMesh.new()
	var post := CylinderMesh.new()
	post.radial_segments = 10
	post.rings = 0
	post.top_radius = .09
	post.bottom_radius = .10
	post.height = 1.10
	var bar := CylinderMesh.new()
	bar.radial_segments = 8
	bar.rings = 0
	bar.top_radius = .06
	bar.bottom_radius = .06
	bar.height = 1.
	for i in points.size() - 1:
		var a: Vector3 = points[i]; var b: Vector3 = points[i + 1]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var run := flat.length()
		if run < 0.05:
			continue
		var dir := flat / run
		var side := dir.cross(Vector3.UP) * open_side                     # the open (railed) side
		var yaw := atan2(dir.x, dir.z)
		var rise := b.y - a.y
		if walkable:                                                     # the ramp you actually walk on
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new(); var sh := BoxShape3D.new()
			var slope_len := sqrt(run * run + rise * rise)
			sh.size = Vector3(width, 0.3, slope_len + 0.2)
			cs.shape = sh
			body.add_child(cs)
			body.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(rise, run)), (a + b) * 0.5 - Vector3(0, 0.15, 0))
			add_child(body)
		# The west lookout uses real timber geometry over the same walkable ramp.
		var kit_drew := false
		if finish == &"cliff_stairs":
			kit_drew = _lookout_stair_finish(a, yaw, run, rise, width)
		elif finish == &"platform_wood":
			kit_drew = _lookout_landing_finish(a, b, yaw, run, width)
		# the steps you see
		var n := maxi(1, int(run / 0.5)) if absf(rise) > 0.1 else maxi(1, int(run / 1.2))
		for k in (0 if kit_drew else n):
			var t0 := float(k) / n; var t1 := float(k + 1) / n
			var p0 := a.lerp(b, t0); var p1 := a.lerp(b, t1)
			var centre := (p0+p1)*.5
			centre.y = maxf(p0.y,p1.y)-.11
			var dims := Vector3(width,.22,run/n+.04)
			has_steps = true
			stairs.append_from(block,0,Transform3D(Basis(Vector3.UP,yaw).scaled_local(dims),centre))
		var posts := maxi(1, int(run / 1.6))
		var prev := Vector3.ZERO
		for k in (0 if kit_drew and finish == &"cliff_stairs" else posts + 1):
			var p := a.lerp(b, float(k) / posts) + side * (width * .5 - .1)
			has_rails = true
			rails.append_from(post,0,Transform3D(Basis.IDENTITY,p+Vector3.UP*.55))
			if k > 0:
				var along := Basis.looking_at((p-prev).normalized(),Vector3.UP)*Basis(Vector3.RIGHT,PI*.5)
				along = along.scaled_local(Vector3(1,p.distance_to(prev),1))
				for h: float in [.5,.95]:
					rails.append_from(bar,0,Transform3D(along,(p+prev)*.5+Vector3.UP*h))
			prev = p
		if walkable:
			# Leave clearance at entry and exit only. Adjacent rails need
			# to overlap where a slope changes into a landing.
			var length := a.distance_to(b)
			var inset := minf(.65,length*.3)
			var start := inset if i == 0 else -.10
			var end := inset if i == points.size()-2 else -.10
			var rb := StaticBody3D.new()
			var rcs := CollisionShape3D.new()
			var rsh := BoxShape3D.new()
			rsh.size = Vector3(.17,1.13,length-start-end)
			rcs.shape = rsh
			rb.add_child(rcs)
			var centre := (a+b)*.5 + (b-a).normalized()*(start-end)*.5
			centre += side*(width*.5-.06) + Vector3.UP*.54
			rb.transform = Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-atan2(rise,run)),centre)
			add_child(rb)
	if has_steps:
		var steps := MeshInstance3D.new()
		steps.mesh = stairs.commit()
		steps.material_override = stone
		add_child(steps)
	if has_rails:
		var log_mat := StandardMaterial3D.new()
		log_mat.albedo_color = Color(.74,.7,.62)
		log_mat.roughness = .95
		var railing := MeshInstance3D.new()
		railing.mesh = rails.commit()
		railing.material_override = log_mat
		add_child(railing)


## Fit the banked kit flight to the existing lookout ramp without importing its collision.
## The wood mesh's +X points uphill; deform only its run, leaving the original baked UVs intact.
func _lookout_stair_finish(a: Vector3, yaw: float, run: float, rise: float, width: float) -> bool:
	var art := Kit.place(self, "cliff_stairs", a, yaw - PI * 0.5, 1.2590747)
	if art == null:
		return false
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := instance.get_active_material(0)
	var shell := instance.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = shell[Mesh.ARRAY_TANGENT]
	var y_scale := rise / 0.64
	var z_scale := width / 0.36
	for i in positions.size():
		var v := positions[i]
		# The last quarter of the source mesh is its level rock cap, not more stairs.
		# Keep that cap short enough to end on the turn rather than through its deck.
		var x_scale := run * (0.945 / 0.915 if v.x <= 0.305 else 0.095 / 0.325)
		var local_x := (v.x + 0.61) * x_scale if v.x <= 0.305 else run * 0.945 + (v.x - 0.305) * x_scale
		positions[i] = Vector3(local_x, (v.y - 0.06) * y_scale - 0.04, v.z * z_scale)
		var n := normals[i]
		normals[i] = Vector3(n.x / x_scale, n.y / y_scale, n.z / z_scale).normalized()
		if i * 4 + 3 < tangents.size():
			var t := Vector3(tangents[i * 4] * x_scale, tangents[i * 4 + 1] * y_scale, tangents[i * 4 + 2] * z_scale).normalized()
			tangents[i * 4] = t.x; tangents[i * 4 + 1] = t.y; tangents[i * 4 + 2] = t.z
	shell[Mesh.ARRAY_VERTEX] = positions
	shell[Mesh.ARRAY_NORMAL] = normals
	shell[Mesh.ARRAY_TANGENT] = tangents
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shell)
	instance.mesh = fitted
	instance.set_surface_override_material(0, material)
	return true


func _lookout_landing_finish(a: Vector3, b: Vector3, yaw: float, run: float, width: float) -> bool:
	var art := Kit.place(self, "platform_wood", (a + b) * 0.5 - Vector3.UP * 0.95, yaw, 0.8845613)
	if art == null:
		return false
	# Keep the deck's top near the existing plate; its rail and walk collision are unchanged.
	art.scale = Vector3((width + 0.04) / 0.7751409, 3.45, (run + 0.06) / 0.8845613)
	# This dormant kit model is only used here; bring its fresh orange timber in line
	# with the older stair without adding a material layer or another sampled texture.
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var timber := instance.get_active_material(0) as BaseMaterial3D
	if timber != null:
		timber.albedo_color = Color(0.77, 0.74, 0.70)
	return true


## Stone pillars holding a path up off the ground below.
func _piers(points: Array, below: float) -> void:
	for p in points:
		var h: float = p.y - below
		if h < 0.5:
			continue
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.6, h, 0.6); bm.material = Mats.stone()
		m.mesh = bm; m.position = Vector3(p.x, below + h * 0.5, p.z)
		add_child(m)


func _mountain_paths() -> void:
	var t: float = level.TERRACE_TOP
	# up the terrace's west wall: a switchback of steps to a little lookout perch (a gold nugget for the climb)
	var lane1 := [Vector3(-12.9, t, -28.5), Vector3(-12.9, t + 4.6, -37.0)]
	var lane2 := [Vector3(-10.9, t + 4.6, -38.0), Vector3(-10.9, t + 9.2, -29.6), Vector3(-10.9, t + 9.2, -28.6)]   # (starts clear of the landing's crossing)
	path(lane1, 1.8, 1.0, true, &"cliff_stairs")                                       # (railed on the side over the terrace...)
	path([Vector3(-13.9, t + 4.6, -38.8), Vector3(-9.8, t + 4.6, -38.8)], 3.6, -1.0, true, &"platform_wood")   # the turn: a landing, railed at the back
	path(lane2, 2.2, -1.0)                                      # (...and this one too, once it's above the first)
	path([Vector3(-9.3, t + 4.6, -40.4), Vector3(-9.3, t + 4.6, -37.2)], 0.4, 1.0, false)   # a rail across the landing's open end...
	var stop := StaticBody3D.new(); stop.position = Vector3(-9.0, t + 5.2, -38.8)                    # ...that stops you, just past it
	var scs := CollisionShape3D.new(); var ssh := BoxShape3D.new(); ssh.size = Vector3(0.2, 1.2, 3.6); scs.shape = ssh
	stop.add_child(scs); add_child(stop)
	_piers([lane2[1], lane2[2], lane1[1]], t)
	var perch := _pavilion(Vector3(-11.9, t + 9.2, -27.4), 2.6, 1, 0.0, 0.0)
	var floor_ := StaticBody3D.new(); floor_.position = Vector3(-11.9, t + 9.05, -27.4)
	var fcs := CollisionShape3D.new(); var fsh := BoxShape3D.new(); fsh.size = Vector3(3.8, 0.3, 3.4); fcs.shape = fsh
	floor_.add_child(fcs)
	for wall in [[Vector3(0, 0.75, -1.75), Vector3(3.8, 1.2, 0.2)], [Vector3(1.95, 0.75, 0), Vector3(0.2, 1.2, 3.4)]]:   # railed in
		var wcs := CollisionShape3D.new(); var wsh := BoxShape3D.new(); wsh.size = wall[1]; wcs.shape = wsh; wcs.position = wall[0]
		floor_.add_child(wcs)
	add_child(floor_)
	_piers([Vector3(-11.9, t + 9.0, -27.4)], t)
	perch_gold = GoldNugget.new().build(Vector3(-11.9, t + 9.2, -27.0))
	add_child(perch_gold)
	# scenery: stairways along the canyon tops between the cliff temples, and up the summit walls
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	path([Vector3(-5.5, top + 1.5, c0 - 5.5), Vector3(-8.5, top + 0.3, c0 - 12.0), Vector3(-6.5, top + 0.5, c1 + 6.0)], 1.4, 1.0, false)
	path([Vector3(5.0, top + 2.0, c1 + 4.0), Vector3(8.0, top + 0.3, c0 - 15.0), Vector3(6.0, top + 1.0, c0 - 11.5)], 1.4, -1.0, false)
	path([Vector3(-15.0, top + 0.5, -143.0), Vector3(-14.0, top + 0.3, -160.0), Vector3(-14.5, top + 1.0, -169.0)], 1.4, 1.0, false)


# ------------------------------------------------------------------ the lie of the land

## Not a flat floor: snowbanks heaped against the walls and lamp posts (low enough to hop, high enough to
## matter), boulders, a few pines down the street, and a frozen pond by the lookout.
func _land() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	var snow: Material = level.snow_mat
	var banks := [   # [centre, size (x, height, z), turn]
		[Vector3(-6.6, 0, 22.5), Vector3(1.6, 0.6, 3.2), 0.1], [Vector3(6.7, 0, 27.0), Vector3(1.5, 0.55, 2.8), -0.1],
		[Vector3(-7.36, 0, 38.95), Vector3(0.8, 0.43, 1.35), 0.0], [Vector3(6.6, 0, 46.0), Vector3(1.5, 0.5, 2.0), 0.2],
		[Vector3(-6.4, 0, 53.0), Vector3(1.8, 0.65, 2.6), -0.15], [Vector3(11.0, 0, -12.0), Vector3(2.4, 0.8, 1.4), 0.6],

		[Vector3(9.5, 0, 12.0), Vector3(2.0, 0.6, 1.4), 0.3], [Vector3(-11.5, 0, 55.5), Vector3(2.6, 0.9, 2.0), 0.2],
	]
	for b in banks:
		drifts.append(_mound(b[0], b[1], b[2], snow))
	for at in [Vector3(-12.5, 0, 50.0), Vector3(12.0, 0, 56.5), Vector3(-12.6, 0, 40.0), Vector3(12.5, 0, -6.0)]:
		var r := rng.randf_range(0.6, 1.1)
		_mound(at + Vector3(0, -r * 0.25, 0), Vector3(r, r * 0.8, r * 1.2), rng.randf() * TAU, Mats.stone(), true)
	var pine := StandardMaterial3D.new(); pine.albedo_color = Color(0.13, 0.32, 0.22); pine.roughness = 0.9
	for at in [Vector3(-11.8, 0, 47.0), Vector3(-12.6, 0, 52.5), Vector3(12.2, 0, 49.5), Vector3(11.6, 0, 53.5), Vector3(12.8, 0, 46.0)]:
		add_child(PineTree.new().build(at, rng.randf_range(3.2, 5.0), pine, snow))
	_pond(Vector3(6.0, 0, 50.5), Vector2(2.1, 2.8))
	snowman = Snowman.new().build(Vector3(-5.0, 0, 50.0))
	add_child(snowman)
	_garden()


## A smooth heap (a squashed half-sphere), with a matching solid shape so you can climb it.
func _mound(at: Vector3, size: Vector3, turn: float, mat: Material, whole := false) -> Node3D:
	var b := StaticBody3D.new()
	b.position = at; b.rotation.y = turn
	var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 20; sm.rings = 10
	if not whole:
		sm.is_hemisphere = true; sm.height = 1.0
	var mi := MeshInstance3D.new(); mi.mesh = sm; mi.material_override = mat
	mi.scale = size
	b.add_child(mi)
	var pts := PackedVector3Array()
	for v in sm.get_faces():
		pts.append(v * size)
	var cs := CollisionShape3D.new(); var sh := ConvexPolygonShape3D.new(); sh.points = pts
	cs.shape = sh
	b.add_child(cs)
	add_child(b)
	return b


## A frozen pond: clear ice over dark water, the snow packed flat round it and heaped at the rim.
func _pond(at: Vector3, r: Vector2) -> void:
	pond = Node3D.new(); pond.name = "Pond"; pond.position = at
	var water := MeshInstance3D.new(); var wm := CylinderMesh.new(); wm.top_radius = 1.0; wm.bottom_radius = 1.0; wm.height = 0.02
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.08, 0.16, 0.26)
	wm.material = dark; water.mesh = wm; water.scale = Vector3(r.x, 1, r.y); water.position.y = 0.01
	pond.add_child(water)
	var ice := MeshInstance3D.new(); var im := CylinderMesh.new(); im.top_radius = 1.0; im.bottom_radius = 1.0; im.height = 0.04
	im.material = Mats.ice(); ice.mesh = im; ice.scale = Vector3(r.x, 1, r.y); ice.position.y = 0.05
	pond.add_child(ice)
	add_child(pond)
	var g = level.snow_ground
	if g:                                                                       # no snow on the ice
		for k in 18:
			var a := TAU * k / 18.0
			for f in [0.0, 0.35, 0.7]:
				g.stamp(at + Vector3(cos(a) * r.x * f, 0, sin(a) * r.y * f), maxf(r.x, r.y) * 0.45, 1.0, 0.9)


# ------------------------------------------------------------------ gardens, pots and statues

## Flower pots and porcelain vases by the doors (smash them!), evergreen bushes and winter roses in the
## beds, and stone statues: a pair of guardian cats at the street gate and the town hero in the plaza.
func _garden() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	for z in [19.0, 34.0, 46.0, 56.0]:                                  # pots along the shop fronts
		_pot(Vector3(-7.5, 0, z), "pot", rng.randf_range(0.9, 1.15))
	for z in [19.0, 24.0, 31.0, 44.0, 55.0]:
		_pot(Vector3(7.5, 0, z), "pot", rng.randf_range(0.9, 1.15))
	for at in [Vector3(-9.2, 0, 57.8), Vector3(9.2, 0, 57.8), Vector3(-10.2, 0, 13.2), Vector3(10.4, 0, -10.2), Vector3(-3.4, 0, 19.0), Vector3(3.4, 0, 19.0)]:
		_pot(at, "vase", rng.randf_range(0.9, 1.2))
	for at in [Vector3(-11.0, 0, 9.6), Vector3(10.8, 0, 2.5), Vector3(-10.6, 0, -1.0), Vector3(11.0, 0, 44.0), Vector3(-10.70, 1.74, 44.35)]:
		_pot(at, "pot", rng.randf_range(1.0, 1.3))
	# bushes and rose beds
	for at in [Vector3(-10.5, 0, 58.6), Vector3(10.6, 0, 58.4), Vector3(-7.2, 0, 31.3), Vector3(11.4, 0, 30.0),
			Vector3(-11.3, 0, 21.0), Vector3(11.2, 0, 20.5), Vector3(-11.4, 0, -11.0), Vector3(11.6, 0, 6.5)]:
		_bush(at, rng.randf_range(0.8, 1.3), false, rng)
	for at in [Vector3(-7.3, 0, 21.6), Vector3(7.3, 0, 21.6), Vector3(-4.8, 0, 58.6), Vector3(4.6, 0, 58.6), Vector3(-1.6, 0, -11.4), Vector3(1.6, 0, -11.4)]:
		_bush(at, rng.randf_range(0.7, 0.95), true, rng)
	# statues: guardian cats (Gomez, in stone) at the street gate, and the town hero in the plaza
	_statue("gomez", Vector3(-5.6, 0, 20.5), PI * 0.5, 1.6)              # (just through the gate, facing in)
	_statue("gomez", Vector3(5.6, 0, 20.5), -PI * 0.5, 1.6)
	_statue("belton", Vector3(3.0, 0, -3.0), PI * 0.75, 2.2, "OUR HERO")


func _pot(at: Vector3, kind: String, sc: float) -> void:
	var p := Smashable.new().build(at, kind, sc)
	add_child(p)
	pots.append(p)


## All the snow caps, evergreens and winter berries use one unit sphere.
## Scale each instance to fit the original shape. Keep each bed's solid
## base independent and preserve the gardener's seeded placement order.
static var _garden_sphere: SphereMesh
static var _garden_finishes := {}


func _garden_part(group: Node3D, at: Vector3, radii: Vector3, tint: Color, glossy := false) -> void:
	if not _garden_sphere:
		_garden_sphere = SphereMesh.new()
		_garden_sphere.radius = 1.0
		_garden_sphere.height = 2.0
		_garden_sphere.radial_segments = 18
		_garden_sphere.rings = 8
	if not _garden_finishes.has(tint):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = tint
		finish.roughness = 0.50 if glossy else 0.91
		if glossy:
			finish.emission_enabled = true
			finish.emission = Color(0.3,0.0,0.02)
		_garden_finishes[tint] = finish
	var part := MeshInstance3D.new()
	part.mesh = _garden_sphere
	part.material_override = _garden_finishes[tint]
	part.scale = radii
	part.position = at
	group.add_child(part)


func _bush(at: Vector3, size: float, roses: bool, rng: RandomNumberGenerator) -> void:
	var b := StaticBody3D.new()
	b.position = at
	var leaf := Color(0.1,0.3,0.16) if roses else Color(0.16,0.38,0.2)
	for k in 3:
		var r := size * rng.randf_range(0.42,0.55)
		var center := Vector3(rng.randf_range(-0.3,0.3) * size, r * 0.7, rng.randf_range(-0.3,0.3) * size)
		_garden_part(b,center,Vector3(r,r*0.8,r),leaf)
		_garden_part(b,center+Vector3.UP*r*0.62,Vector3(0.75,0.25,0.75)*r,Color(0.92,0.94,1.0))
	if roses:
		for k in 9:
			var a := rng.randf() * TAU
			var pos := Vector3(cos(a)*0.45,rng.randf_range(0.35,0.85),sin(a)*0.45)*size
			_garden_part(b,pos,Vector3(0.07,0.05,0.07)*size,Color(0.82,0.06,0.14),true)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = size * 0.5; sh.height = size * 0.9
	cs.shape = sh; cs.position.y = size * 0.45
	b.add_child(cs)
	add_child(b)


## A stone statue of one of the townsfolk on a plinth.
func _statue(who: String, at: Vector3, turn: float, tall: float, plaque := "") -> void:
	var b := StaticBody3D.new(); b.position = at; b.rotation.y = turn
	var stone := Mats.stone()
	Architecture._box(b, Vector3(1.3, 0.7, 1.3), Vector3(0, 0.35, 0), stone)
	var path := "res://assets/models/folk/%s.glb" % who
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		m.scale = Vector3.ONE * tall
		m.position.y = 0.7
		b.add_child(m)
		var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.62, 0.63, 0.68); grey.roughness = 0.95
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = grey
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0] if m.find_children("*", "AnimationPlayer", true, false).size() > 0 else null
		if ap:
			ap.stop()
	if plaque != "":
		var l := Label3D.new(); l.text = plaque; l.font_size = 48; l.pixel_size = 0.006; l.outline_size = 8
		l.modulate = Color(0.95, 0.85, 0.5); l.position = Vector3(0, 0.4, 0.67)
		b.add_child(l)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.3, 0.7 + tall, 1.3)
	cs.shape = sh; cs.position.y = (0.7 + tall) * 0.5
	b.add_child(cs)
	add_child(b)
	statues.append(b)
