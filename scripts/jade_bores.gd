extends RefCounted
## Survey in world metres. Keep one profile for terrain cuts, weather,
## walk collision, track visuals and the actual moving wagon.
const DESCENT := [
	Vector3(-174.3,160,-800),Vector3(-183,160,-800),Vector3(-183,160,-794),
	Vector3(-183,146,-768),Vector3(-164,98,-683),Vector3(-140,40,-582),
	Vector3(-136,-20,-480),Vector3(-116,-78,-376),Vector3(-93,-137,-272),
	Vector3(-85,-168,-202),Vector3(-79,-183,-114),Vector3(-73,-195,-63),
	Vector3(-65,-204,-38),Vector3(-40,-205,-38),Vector3(-40,-205,-56)
]
const CLIFF := [
	Vector3(8.5,-198.6,-119.4),Vector3(22,-198.6,-124.34),Vector3(50,-191,-149),
	Vector3(78,-160,-217),Vector3(62,-123,-301),Vector3(76,-92,-370),
	Vector3(42,-53,-459),Vector3(38,-18,-533),Vector3(-25,27,-612),
	Vector3(-119,63,-656),Vector3(-181,96,-696),Vector3(-212,121,-711),
	Vector3(-221,144,-746),Vector3(-215,156,-769),Vector3(-206,159.8,-784),
	Vector3(-192,159.8,-784)
]
const GLOOM := [
	Vector3(-41.33,-187.4,-250),Vector3(-41.33,-187.4,-262),Vector3(-62,-158,-326),
	Vector3(-39,-111,-417),Vector3(-74,-62,-509),Vector3(-51,-9,-596),
	Vector3(-85,44,-700),Vector3(-129,98,-792),Vector3(-181,132,-847),
	Vector3(-219,151,-857),Vector3(-246,168,-878),Vector3(-246,172,-901),
	Vector3(-237.94,172,-901.786),Vector3(-227.59,172,-902.795)
]
const ROYAL_PATH := preload("res://scripts/bee_latis_path.gd")
const SECRET := preload("res://scripts/jade_secret_plan.gd")
const SECRET_CUT_WINDOWS := [
	Rect2(-261,-820,82,98),
	Rect2(-262,-310,57,52),
	Rect2(-222,-1000,260,114),
]
const CLEAR := Rect2(-256,-914,125,262)
const FALLS := preload("res://scripts/high_lake_rail_plan.gd")
const MARKET := preload("res://scripts/high_lake_market_plan.gd")
const FALLS_LIFT := preload("res://scripts/high_lake_lift_plan.gd")
const SOUTH_WET := preload("res://scripts/high_lake_south_wet_plan.gd")
const HALF := 3.32
static var lines := {}
static var cells := {}
static var secret_cells := {}
static var falls_cells := {}
static var falls_cover_cells := {}
static var falls_portal_cells := {}
static var market_cells := {}
static var market_south_cells := {}
static var market_south_exit:Array=[]


static func line(knots: Array) -> PackedVector3Array:
	if lines.has(knots):
		return lines[knots]
	var points := PackedVector3Array([knots[0]])
	for i in range(1,knots.size()):
		var p: Vector3 = knots[i]
		var a: Vector3 = knots[i-1]
		var b: Vector3 = knots[mini(i+1,knots.size()-1)]
		var reach := minf(14.,minf(a.distance_to(p),b.distance_to(p))*.44)
		var enter := p.move_toward(a,reach)
		var leave := p.move_toward(b,reach)
		var last := points[-1]
		var count := ceili(last.distance_to(enter)/2.4)
		for j in count:
			points.append(last.lerp(enter,float(j+1)/count))
		count = ceili(reach*1.8)
		for j in count:
			var t := float(j+1)/count
			points.append(enter.lerp(p,t).lerp(p.lerp(leave,t),t))
	lines[knots] = points
	return points


static func _index() -> void:
	for route in [DESCENT,CLIFF,GLOOM,SECRET.WEST,SECRET.EAST,FALLS.ROCK,FALLS.TRACK,MARKET.PASSAGE,SOUTH_WET.KNOTS]:
		var bins := falls_cells if route==FALLS.ROCK else (falls_cover_cells if route==FALLS.TRACK else (secret_cells if route in [SECRET.WEST,SECRET.EAST] else cells))
		if route==MARKET.PASSAGE:bins=market_cells
		if route==SOUTH_WET.KNOTS:bins=market_south_cells
		var points := line(route)
		for i in points.size()-1:
			var a := points[i]
			var b := points[i+1]
			var covered:bool=route!=FALLS.TRACK or not FALLS.is_open_bridge((a+b)*.50)
			var approach:bool=route==FALLS.TRACK and _portal_bank(Vector2((a.x+b.x)*.5,(a.z+b.z)*.5))
			if not covered and not approach:continue
			var lo := Vector2i(floori((minf(a.x,b.x)-9.)/20.), floori((minf(a.z,b.z)-9.)/20.))
			var hi := Vector2i(ceili((maxf(a.x,b.x)+9.)/20.),ceili((maxf(a.z,b.z)+9.)/20.))
			for x in range(lo.x,hi.x):
				for z in range(lo.y,hi.y):
					var key := Vector2i(x,z)
					if covered:
						if not bins.has(key):bins[key]=[]
						bins[key].append([a,b])
					if approach:
						if not falls_portal_cells.has(key):falls_portal_cells[key]=[]
						falls_portal_cells[key].append([a,b])


static func contains(p: Vector3, carving := false) -> bool:
	if carving and FALLS_LIFT.shaft_air(p):return true
	if cells.is_empty():
		_index()
	var key := Vector2i(floori(p.x/20.),floori(p.z/20.))
	if MARKET.PASSAGE_BOUNDS.has_point(Vector2(p.x,p.z)) and market_cells.has(key):
		if _market_passage_air(market_cells[key],p,carving):return true
	if SOUTH_WET.BOUNDS.has_point(Vector2(p.x,p.z)) and market_south_cells.has(key):
		if _market_passage_air(market_south_cells[key],p,carving,2.55,2.16,4.13,3.74):return true
		# The open exit turns sharply into the market. Cut its actual
		# rounded apron too, otherwise a leftover heightfield triangle
		# spans the mouth and blocks a wider player capsule.
		if carving and _south_wet_exit_air(p):return true
	if carving and _portal_bank(Vector2(p.x,p.z)) and falls_portal_cells.has(key) and _portal_air(falls_portal_cells[key],p):
		return true
	if carving and falls_cells.has(key) and FALLS.CUT.has_point(Vector2(p.x,p.z)) and _contains_segments(falls_cells[key],p,carving,FALLS.PORTAL_RADIUS+.13):
		return true
	if not carving and not FALLS.is_open_bridge(p) and falls_cover_cells.has(key) and _contains_segments(falls_cover_cells[key],p,false,0.,3.18,4.28):
		return true
	if secret_cells.has(key) and _contains_segments(secret_cells[key],p,carving):
		return true
	if carving and ((p.x > -174.4 and absf(p.z+800.)<7.) or (p.x > -227.7 and p.z< -895.)):
		return false
	if not carving and p.y>116. and (p.x< -196. or p.z< -889.):
		return false
	return cells.has(key) and _contains_segments(cells[key],p,carving)


static func _market_passage_air(segments:Array,p:Vector3,carving:bool,carve_width:=2.14,weather_width:=1.75,carve_top:=3.55,weather_top:=3.35)->bool:
	for pair:Array in segments:
		var a:Vector3=pair[0]
		var b:Vector3=pair[1]
		var d:Vector3=(b-a).slide(Vector3.UP)
		if d.length_squared()<.0001:continue
		var t:float=(p-a).slide(Vector3.UP).dot(d)/d.length_squared()
		# Correctly feather a threshold cut rather than losing four-metre
		# triangles where the path enters/exits the sloping hillside.
		var reach:float=.42/d.length()
		if t< -reach or t>1.+reach:continue
		var v:Vector3=p-a.lerp(b,clampf(t,0.,1.))
		if v.y<(-.20 if carving else -.36) or v.y>(carve_top if carving else weather_top):continue
		var width:=carve_width if carving else weather_width
		if absf(v.x*v.x+v.z*v.z)<width*width:return true
	return false


## Extend only the collision/render mesh's air cut, not the vault,
## weather zone or mine tunnels. The same authored apron has a continuous
## supported paving strip; rock above it is the stray obstruction.
static func _south_wet_exit_air(p:Vector3)->bool:
	if market_south_exit.is_empty():
		var curve:=MARKET.rounded_join(MARKET.SOUTH_JOIN[0].slice(5))
		var run:=0.
		for i in curve.size()-1:
			var a:Vector3=curve[i]
			var b:Vector3=curve[i+1]
			market_south_exit.append([a,b])
			run+=a.distance_to(b)
			if run>=6.0:break
	return _market_passage_air(market_south_exit,p,true,2.60,2.16,4.10,3.74)


static func _portal_bank(p:Vector2) -> bool:
	for bounds:Rect2 in FALLS.PORTAL_CARVE:
		if bounds.has_point(p):return true
	return false


static func _portal_air(segments:Array,p:Vector3) -> bool:
	for pair:Array in segments:
		var a:Vector3=pair[0]
		var b:Vector3=pair[1]
		var delta:=(b-a).slide(Vector3.UP)
		if delta.length_squared()<.000001:continue
		var ratio:=(p-a).slide(Vector3.UP).dot(delta)/delta.length_squared()
		# Slightly overrun a boundary so the coarse terrain has no
		# one-triangle curtain hanging across the masonry opening.
		var end:float=.72/delta.length()
		if ratio < -end or ratio > 1.+end:continue
		var v:=p-a.lerp(b,clampf(ratio,0.,1.))
		var y:float=v.y
		if y<-.31 or y>4.05:continue
		var radius:float=2.83*sqrt(maxf(.018,1.-pow(maxf(0.,y-.12)/4.10,2.)))
		if p.z>-806.:
			# Preserve the natural shoulders below and alongside this
			# downhill adit; carve the wagon envelope, not a box-shaped hole.
			radius*=lerpf(.68,.94,smoothstep(.06,1.54,y))
		if v.slide(Vector3.UP).length_squared()<radius*radius:return true
	return false


static func _contains_segments(segments: Array,p: Vector3,carving: bool,cut_radius:float=HALF+.13,dry_radius:=5.3,dry_height:=6.4)->bool:
	var radius := cut_radius if carving else dry_radius
	for segment in segments:
		var a: Vector3 = segment[0]
		if absf(p.y-a.y)>10.:
			continue
		var b: Vector3 = segment[1]
		var d := (b-a).slide(Vector3.UP)
		if d.length_squared()<.000001:
			continue
		var t := clampf((p-a).dot(d)/d.length_squared(),0.,1.)
		var v := p-a.lerp(b,t)
		if v.x*v.x+v.z*v.z>radius*radius:
			continue
		if carving:
			if v.y>-.13 and v.y<5.38:
				return true
		elif v.y> -2.4 and v.y<dry_height:
			return true
	return false


## Cut only where rock actually intersects the tunnels. NaN removes
## adjacent triangles, so rebuild their shoulders in both meshes.
static func carve(high: Node3D, surface: Array, preserve_public_approach := true) -> PackedFloat32Array:
	var heights: PackedFloat32Array = high.heights.duplicate()
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var old: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var apron := PackedVector3Array()
	var masked := {}
	for i in vertices.size():
		var p := vertices[i]
		if _can_cut(Vector2(p.x,p.z)) and _near(p,10.):
			masked[i] = true
			heights[roundi((p.z-high.Z0)/high.STEP)*high.w+roundi((p.x-high.X0)/high.STEP)] = NAN
	if preserve_public_approach: # false only used by regression to compare old collision
		# The conservative 10m bore survey marked ordinary mine approach
		# vertices even when their surface triangles contained no tunnel air.
		# Internal edges of that needless concave refit snagged both real pets.
		# Preserve normal heightfield ONLY when every incident triangle is
		# provably uncut by the EXACT original refit recursion. This is crucial
		# here: the Falls Arcade track really crosses higher in this hillside.
		var candidates: Dictionary = {}
		const PUBLIC_APPROACH := Rect2(-179.,-811.,34.,68.)
		for vertex: int in masked:
			var p := vertices[vertex]
			if PUBLIC_APPROACH.has_point(Vector2(p.x,p.z)):
				candidates[vertex] = true
		for i in range(0,old.size(),3):
			var a := old[i]
			var b := old[i+1]
			var c := old[i+2]
			if not (candidates.has(a) or candidates.has(b) or candidates.has(c)):
				continue
			var va := vertices[a]
			var vb := vertices[b]
			var vc := vertices[c]
			if _refit_cuts_air(va,vb,vc,_refit_depth((va+vb+vc)/3.)):
				candidates.erase(a)
				candidates.erase(b)
				candidates.erase(c)
		for vertex: int in candidates:
			var p := vertices[vertex]
			var cell: int = roundi((p.z-high.Z0)/high.STEP)*high.w+roundi((p.x-high.X0)/high.STEP)
			heights[cell] = high.heights[cell]
			masked.erase(vertex)
	for i in range(0,old.size(),3):
		var a := old[i]
		var b := old[i+1]
		var c := old[i+2]
		if masked.has(a) or masked.has(b) or masked.has(c):
			var mid:Vector3=(vertices[a]+vertices[b]+vertices[c])/3.
			_refit(vertices[a],vertices[b],vertices[c],apron,_refit_depth(mid))
		else:
			keep.append(a)
			keep.append(b)
			keep.append(c)
	surface[Mesh.ARRAY_INDEX] = keep
	var body := StaticBody3D.new()
	body.name = "RockAroundMine"
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(apron)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in apron:
		st.set_color(Color(high._trail_wear(p.x,p.z),Paths.scorch(p.x,p.z),0.,0.))
		st.add_vertex(p)
	st.generate_normals()
	st.index()
	var rock := MeshInstance3D.new()
	rock.mesh = st.commit()
	rock.material_override = Terrain.land_material()
	body.add_child(rock)
	high.add_child(body)
	return heights


static func _refit_depth(mid: Vector3) -> int:
	var p:=Vector2(mid.x,mid.z)
	var precise:bool=(mid.z>-805. and _portal_bank(p)) or MARKET.PASSAGE_BOUNDS.has_point(p) or SOUTH_WET.BOUNDS.has_point(p) or FALLS_LIFT.MASK.has_point(p)
	return 4 if precise else 3


## Same subdivision and exclusion conditions as _refit. Returning false
## means restoring this triangle's coarse ground cannot close any bore.
static func _refit_cuts_air(a: Vector3,b: Vector3,c: Vector3,depth: int) -> bool:
	var mid := (a+b+c)/3.
	if depth>0 and _near(mid, maxf(a.distance_to(mid),maxf(b.distance_to(mid),c.distance_to(mid)))):
		var ab := (a+b)*.5
		var ac := (a+c)*.5
		var bc := (b+c)*.5
		return _refit_cuts_air(a,ab,ac,depth-1) or _refit_cuts_air(ab,b,bc,depth-1) or _refit_cuts_air(ac,bc,c,depth-1) or _refit_cuts_air(ab,bc,ac,depth-1)
	return contains(mid,true) or ROYAL_PATH.inside(mid)


static func _refit(a: Vector3,b: Vector3,c: Vector3,faces: PackedVector3Array,depth: int) -> void:
	var mid := (a+b+c)/3.
	if depth>0 and _near(mid, maxf(a.distance_to(mid),maxf(b.distance_to(mid),c.distance_to(mid)))):
		var ab := (a+b)*.5
		var ac := (a+c)*.5
		var bc := (b+c)*.5
		_refit(a,ab,ac,faces,depth-1)
		_refit(ab,b,bc,faces,depth-1)
		_refit(ac,bc,c,faces,depth-1)
		_refit(ab,bc,ac,faces,depth-1)
	elif not contains(mid,true) and not ROYAL_PATH.inside(mid):
		faces.append(a)
		faces.append(b)
		faces.append(c)


static func _can_cut(where: Vector2) -> bool:
	if FALLS_LIFT.MASK.has_point(where):return true
	if MARKET.PASSAGE_BOUNDS.has_point(where) or (SOUTH_WET.BOUNDS.has_point(where) and SOUTH_WET.profile(where).x<4.9) or CLEAR.has_point(where) or FALLS.CUT.has_point(where) or _portal_bank(where) or ROYAL_PATH.MOUNTAIN_CUT.has_point(where):
		return true
	for region: Rect2 in SECRET_CUT_WINDOWS:
		if region.has_point(where):
			return true
	return false


static func _near(mid: Vector3,r: float) -> bool:
	if FALLS_LIFT.shaft_air(mid,r + .21):return true
	if ROYAL_PATH.inside(mid,r):
		return true
	if cells.is_empty():
		_index()
	var key := Vector2i(floori(mid.x/20.),floori(mid.z/20.))
	var reach := pow(6.6+r,2)
	if _portal_bank(Vector2(mid.x,mid.z)):
		for pair:Array in falls_portal_cells.get(key,[]):
			var a:Vector3=pair[0]
			if mid.distance_squared_to(a+Vector3.UP*2.6)<reach:return true
	for bins: Dictionary in [cells,secret_cells,falls_cells,market_cells,market_south_cells]:
		for pair in bins.get(key,[]):
			var a: Vector3 = pair[0]
			if mid.distance_squared_to(a+Vector3.UP*2.6)<reach:
				return true
	return false
