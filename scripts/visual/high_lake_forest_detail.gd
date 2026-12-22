extends Node3D
## Understory, not another tree layer. Small dry-shore pockets contrast with
## the darker ferns behind shops and fallen wood among the eastern pines.
## Decorative only; no collision, shadows or per-frame placement.
const LAND := preload("res://scripts/high_lake_landform.gd")
const MARKET := preload("res://scripts/high_lake_market_plan.gd")
const RAIL := preload("res://scripts/high_lake_rail_plan.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const SHORE_ARCS := [
	Vector2(0.11,0.85), Vector2(1.11,1.78), Vector2(2.48,2.88),
	Vector2(-2.51,-1.66), Vector2(-1.05,-0.38)]
const EAST_GAPS := [Rect2(105.,-897.,43.,40.), Rect2(109.,-847.,51.,61.)]
const SHORE_MAX := 39
const LOG_COUNTS := [2, 4, 2, 2]
const ASSET_COUNTS := [1, 1, 1, 2]
const GRASS_COLORS := [Color("#786d4b"),Color("#83795a"),Color("#647056"),Color("#909376")]
const FERN_COLORS := [Color("#435a45"),Color("#637555"),Color("#718362"),Color("#566c50")]
const BARK := Color("#56534b")
const DEAD_WOOD := Color("#857965")
const FROST := Color("#d7e3e9")
var _terrain
var _rng := RandomNumberGenerator.new()
var _paths: Array = []
var _market_lanes: Array = []
var _market_pads := PackedVector2Array()
var _tree_centers := PackedVector2Array()
var _sites := PackedVector4Array() # center x, root y, z, radius
var _contacts := PackedVector3Array()
var _native_count := 0
var _log_count := 0
var _zone_counts := PackedInt32Array()
var _tool
var _indices := 0
var _mat: StandardMaterial3D

func build(terrain, lake: Node3D = null) -> Node3D:
	name = "HighLakeWinterUnderstory"
	_terrain = terrain
	_rng.seed = 615731
	var mountain = load("res://scripts/high_mountain.gd")
	_paths.append(mountain.MINE_SPUR)
	var main_trail: Array[Vector3] = []
	for raw: Vector3 in mountain.TRAIL:
		if raw.y < -705.0:
			main_trail.append(Vector3(raw.x,raw.z,raw.y))
	_paths.append(main_trail)
	_market_lanes = [MARKET.sidewalk(0),MARKET.sidewalk(4),MARKET.PASSAGE] + MARKET.NORTH_JOIN + MARKET.SOUTH_JOIN
	for i in MARKET.MARKET_ROWS.size()+MARKET.POPUPS.size():
		var row: Array = MARKET.counter(i)
		var at: Vector3 = row[0]
		_market_pads.append(Vector2(at.x,at.z))
	if is_instance_valid(lake):
		for key: StringName in [&"market_tree_seats",&"shore_pine_seats"]:
			for xf: Transform3D in lake.get_meta(key,[]):
				_tree_centers.append(Vector2(xf.origin.x,xf.origin.z))
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.roughness = 0.9
	for zone in 4:
		_tool = PAINT.new()
		var count_before := _sites.size()
		var tris_before := _indices
		_scatter(zone)
		if _indices > tris_before:
			_tool.install(self,["DryShoreSedge","EasternWoodlandFloor","DescentBankCover","MarketBackslopeGreenery"][zone],_mat)
		_zone_counts.append(_sites.size()-count_before)
	set_meta("zone_counts",_zone_counts)
	set_meta("understory_sites",_sites)
	set_meta("root_contacts",_contacts)
	set_meta("deadwood_count",_log_count)
	set_meta("native_mesh_count",_native_count)
	set_meta("procedural_triangles",_indices)
	return self

func _scatter(zone: int) -> void:
	var desired: int = [SHORE_MAX,35,30,26][zone]
	var emitted := 0
	var logs := 0
	var natives := 0
	for i in desired*13:
		if emitted >= desired: break
		var p := _pick(zone,i)
		if not _clear(p,0.76): continue
		var grade := _grade_range(p,0.45)
		if grade.y-grade.x > (1.22 if zone in [2,3] else .82): continue
		if _near_site(p,0.92 if zone==0 else 1.2): continue
		var size := _rng.randf_range(0.66,1.36)
		var cross_slope := _grade_gradient(p,.62).orthogonal()
		var log_angle := cross_slope.angle()+_rng.randf_range(-.30,.30)
		if logs < LOG_COUNTS[zone] and i%4==1 and _deadwood(p,log_angle,(1.32+size)*_rng.randf_range(.85,1.37)):
			logs += 1
		elif natives < ASSET_COUNTS[zone] and i%3==2 and _native_patch(p,"flower_patch" if zone==3 else "grass_patch"):
			natives += 1
		elif zone!=0 and i%5 in [0,2] and grade.y-grade.x<.9 and _clear(p,1.0):
			_fern_patch(p,size)
		else:
			_sedge_patch(p,size,zone==0)
		emitted += 1

func _pick(zone: int, i: int) -> Vector2:
	if zone==0:
		var arc: Vector2 = SHORE_ARCS[i%SHORE_ARCS.size()]
		return LAND.edge(_rng.randf_range(arc.x,arc.y),_rng.randf_range(1.064,1.117))
	if zone==1:
		var bounds: Rect2 = EAST_GAPS[i%2]
		return bounds.position+Vector2(_rng.randf(),_rng.randf())*bounds.size
	if zone==2:
		var id := i%(LAND.LAKE_DESCENT.size()-2)+1
		var a: Vector3 = LAND.LAKE_DESCENT[id]
		var b: Vector3 = LAND.LAKE_DESCENT[id+1]
		var side := Vector2(b.z-a.z,a.x-b.x).normalized()
		return Vector2(a.x,a.z).lerp(Vector2(b.x,b.z),_rng.randf())+side*_rng.randf_range(4.25,8.2)*(-1.0 if i%3==0 else 1.0)
	var row: Array = MARKET.MARKET_ROWS[i%MARKET.MARKET_ROWS.size()]
	var at: Vector3 = row[0]
	var f := Basis(Vector3.UP,float(row[1])).z
	var forward := Vector2(f.x,f.z)
	return Vector2(at.x,at.z)-forward*_rng.randf_range(5.4,14.1)+forward.orthogonal()*_rng.randf_range(-5.,5.)

func _clear(p:Vector2, radius:float) -> bool:
	# All margins include the footprint: traffic lanes are protected even
	# where a cart switch, a sidewalk bend, or the shore spur intersects.
	if not LAND.BOUNDS.has_point(p) or LAND.clear_plants(p): return false
	if LAND.lake_r(p)<1.058+radius/42.0 or _height(p)<LAND.LAKE_Y+.34: return false
	if p.distance_to(Vector2(LAND.HOME.x,LAND.HOME.z))<20.8+radius: return false
	if LAND.footway(p).x<3.56+radius or LAND.sample(p,LAND.FLOW).x<6.6+radius: return false
	if LAND.sample(p,RAIL.TRACK).x<4.1+radius: return false
	for lane: Array in _paths:
		if LAND.sample(p,lane).x<3.7+radius: return false
	for lane: Array in _market_lanes:
		if LAND.sample(p,lane).x<2.22+radius: return false
	for pad: Vector2 in _market_pads:
		if p.distance_to(pad)<4.36+radius: return false
	for tree: Vector2 in _tree_centers:
		if p.distance_to(tree)<.64+radius: return false
	return true

func _near_site(p: Vector2, radius: float) -> bool:
	for rec: Vector4 in _sites:
		if p.distance_to(Vector2(rec.x,rec.z)) < radius+rec.w: return true
	return false

func _height(p: Vector2) -> float:
	return _terrain.land_face_y(p.x,p.y)

func _grade_gradient(p:Vector2, step:float) -> Vector2:
	return Vector2(_height(p+Vector2.RIGHT*step)-_height(p+Vector2.LEFT*step),
		_height(p+Vector2.DOWN*step)-_height(p+Vector2.UP*step))/(step*2.0)

func _surface_point(p: Vector2, sink := .065) -> Vector3:
	var base := Vector3(p.x,_height(p)-sink,p.y)
	_contacts.append(base)
	return base

func _grade_range(p:Vector2, radius:float) -> Vector2:
	var low:=_height(p)
	var high:=low
	for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(.707,.707),Vector2(-.707,-.707),Vector2(-.707,.707),Vector2(.707,-.707)]:
		var y := _height(p+d*radius)
		low = minf(low,y)
		high = maxf(high,y)
	return Vector2(low,high)

func _sedge_patch(p:Vector2,size:float,wetside:bool) -> void:
	_sites.append(Vector4(p.x,_height(p),p.y,.51))
	for i in (7 if wetside else 5):
		var a := _rng.randf()*TAU
		var d := Vector2.from_angle(a)
		var q := p+d*_rng.randf_range(.06,.34)*size
		var from := _surface_point(q,.063)
		var h := _rng.randf_range(.19,.47)*size*(1.14 if wetside else .85)
		var lean := Vector3(d.x,0.,d.y)*h*_rng.randf_range(.21,.67)
		var top := from+Vector3.UP*h+lean
		var bend := from.lerp(top,.58)+Vector3.UP*h*.12
		var tint: Color = GRASS_COLORS[(i+_rng.randi_range(0,3))%GRASS_COLORS.size()]
		var half:=Vector3(-d.y,0.,d.x)*(.017+.020*size)
		_tool.quad(from-half,from+half,bend+half*.60,bend-half*.60,tint.darkened(.23))
		_tool.tri(bend-half*.60,bend+half*.60,top,tint.lightened(.28))
		_indices += 3
		if wetside and i%3==1:
			_tool.tri(top-half*.25,top+half*.25,top+Vector3.UP*.067+lean*.09,tint.lightened(.39))
			_indices += 1

func _fern_patch(p:Vector2,size:float) -> void:
	var base := _surface_point(p)
	_sites.append(Vector4(p.x,_height(p),p.y,.95))
	var phase := _rng.randf()*TAU
	for j in (4 if size < 1.03 else 5):
		var d := Vector2.from_angle(phase+float(j)*TAU/5.+_rng.randf_range(-.18,.18))
		var wing := Vector3(-d.y,0.,d.x)
		var direction := Vector3(d.x,0.,d.y)
		var reach := _rng.randf_range(.34,.64)*size
		var h := _rng.randf_range(.24,.46)*size
		var color: Color = FERN_COLORS[j%FERN_COLORS.size()]
		var previous := base
		for k in range(1,6):
			var u := float(k)/5.
			var v := base+direction*reach*u+Vector3.UP*h*sin(u*2.09)
			_tool.quad(previous-wing*.009,previous+wing*.009,v+wing*.007,v-wing*.007,color.lightened(.16))
			_indices += 2
			if k < 5:
				for side: float in [-1.,1.]:
					var tip := v+wing*side*reach*(.35-.19*u)+direction*.083*size+Vector3.UP*.037*size
					var back := v-direction*.052*size
					var point := tip.lerp(v,.45)+direction*.043*size+Vector3.UP*.026*size
					_tool.tri(back,point,tip,color.darkened(.12) if side<0. else color)
					_tool.tri(back,tip,v+direction*.049*size,color.lightened(.055))
					_indices += 2
			previous = v

func _deadwood(p:Vector2,yaw:float,length:float) -> bool:
	var d := Vector2.from_angle(yaw)
	var n := d.orthogonal()
	var size := _rng.randf_range(.122,.228)
	# Check every ring in addition to the nominal center. Keep the oak's
	# decomposing branches on the bank, not over a trail or drained cut.
	if _near_site(p,length*.57): return false
	var last_y := INF
	for j in 5:
		var site := p+d*(float(j)*.25-.5)*length
		var grades := _grade_range(site,.31)
		if not _clear(site,.36) or grades.y-grades.x>.36: return false
		var y := _height(site)
		if is_finite(last_y) and absf(last_y-y)>.29: return false
		last_y = y
	var rings: Array[PackedVector3Array] = []
	for j in 5:
		var q := p+d*(float(j)*.25-.5)*length
		var profile := size*(1.+.12*sin(float(j)*2.28+yaw))*(1.-.05*float(j))
		var foot := _surface_point(q,.052)
		var center := foot+Vector3.UP*profile
		var ring := PackedVector3Array()
		for k in 8:
			var a := float(k)*TAU/8.
			var delta := Vector3(n.x*cos(a),sin(a),n.y*cos(a))*profile
			ring.append(center+delta+d_to_3(d)*sin(float(k)*5.1+float(j))*.039)
		rings.append(ring)
	for j in 4:
		for k in 8:
			var kk := (k+1)%8
			var snowed := k in [1,2] and j not in [0,3]
			var tint := FROST.darkened(.12+float(k%2)*.08) if snowed else BARK.lightened(.21 if k%3==0 else .0)
			_tool.quad(rings[j][k],rings[j][kk],rings[j+1][kk],rings[j+1][k],tint)
			_indices += 2
	for end: int in [0,4]:
		var mid := Vector3.ZERO
		for vertex: Vector3 in rings[end]: mid+=vertex*.125
		for k in 8:
			var tint := DEAD_WOOD.darkened(.16 if k%3==0 else .02)
			_tool.tri(mid,rings[end][k],rings[end][(k+1)%8],tint)
			_indices += 1
	for k in 3:
		var u := float(k)*.28+.20
		var from := p+d*length*(u-.5)
		var to := from+n*(.23+size)*(-1.0 if k%2==0 else 1.0)+d*.22
		if not _clear(to,.11): continue
		var a := Vector3(from.x,_height(from)+size*.64,from.y)
		var b := Vector3(to.x,_height(to)+size*1.3,to.y)
		_tool.beam(a,b,size*.36,size*.34,BARK.lightened(.12))
		_indices += 12
	_sites.append(Vector4(p.x,_height(p),p.y,length*.55))
	_log_count += 1
	return true

static func d_to_3(v: Vector2) -> Vector3:
	return Vector3(v.x,0.,v.y)

func _native_patch(p:Vector2,key:String) -> bool:
	var kit: Array = load("res://scripts/terrain.gd").kit_mesh(key)
	if kit.is_empty() or not _clear(p,.76): return false
	var mesh: Mesh = kit[0]
	var aabb := mesh.get_aabb()
	var width := _rng.randf_range(.57,.94)
	var grade := _grade_gradient(p,.44)
	if grade.length()>1.12: return false
	var normal := Vector3(-grade.x,1.0,-grade.y).normalized()
	var yaw := Basis(Vector3.UP,_rng.randf()*TAU)
	var basis := Basis(Quaternion(Vector3.UP,normal))*yaw*Basis.from_scale(Vector3(width,width*.67,width))
	var xf := Transform3D(basis,Vector3(p.x,_height(p),p.y))
	var samples := PackedVector3Array()
	var low := INF
	var high := -INF
	for u: float in [-.46,0.,.46]:
		for v: float in [-.46,0.,.46]:
			var local := Vector3(aabb.get_center().x+u*aabb.size.x,aabb.position.y,aabb.get_center().z+v*aabb.size.z)
			var foot := xf*local
			var ground := _height(Vector2(foot.x,foot.z))
			samples.append(foot)
			low = minf(low,ground-foot.y)
			high = maxf(high,ground-foot.y)
	if high-low>.083: return false
	xf.origin.y+=low-.024
	var node := MeshInstance3D.new()
	node.name = "ShelteredGroundCover"
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = xf
	add_child(node)
	_sites.append(Vector4(p.x,_height(p),p.y,.62))
	for foot:Vector3 in samples:
		_contacts.append(foot+Vector3.UP*(low-.024))
	_native_count += 1
	return true
