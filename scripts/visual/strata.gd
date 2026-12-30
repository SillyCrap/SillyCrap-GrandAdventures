extends RefCounted
## Build a broken ledge along a local strike. The lowest ring is buried
## in the bed. The offset face and narrower crown make a fractured lip.
const CITY := preload("res://scripts/snow_city_plan.gd")        # (how far the city and the monks' forest reach)
const MONKS := preload("res://scripts/world/monk_land.gd")
const CITY_LAND := preload("res://scripts/world/city_land.gd")
const CITY_TOWN := preload("res://scripts/world/city_town.gd")
const LAKE := preload("res://scripts/high_lake_landform.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const STONE := [Color("#465769"), Color("#686a70"), Color("#41495c"), Color("#786f67")]


const CAMERA_WALLS := preload("res://scripts/camera_walls.gd")
static var _lumps := PackedVector3Array()      # this stretch's rocks, as the camera feels them


static func ledge(art, xf: Transform3D, width: float, height: float, depth: float,
		seed_: int, base: Color, cap: Color, snowy := false) -> void:
	var last := PackedVector3Array()
	var n := float(seed_)
	var strike := sin(n * 1.78) * .22
	var tilt := cos(n * .83) * .085
	for level in 4:
		var rim := PackedVector3Array()
		var radius: float = [1.08, .93, 1.02, .77][level]
		var h: float = [-.34, .56, .72, 1.0][level]
		for i in 6:
			var angle := (float(i) + .16 * sin(n + i * 3.47)) * TAU / 6.0
			var span := radius * (.91 + .11 * sin(6.7 * n + i * 5.17 + level * .71))
			var x := cos(angle) * span
			var z := sin(angle) * span
			var y := h + tilt * x + .075 * sin(n + i * 2.8)
			rim.append(xf * Vector3((x + h * strike) * width, y * height, z * depth))
		if level > 0:
			for i in 6:
				var j := (i + 1) % 6
				var shade: float = [.0, .90, .68, 1.11][level] + .09 * sin(n + 4.9*i)
				var tint: Color = base * shade
				tint.a = 1.0
				if snowy and level == 3:
					tint = tint.lerp(Color("#becfe2"), .52 + .22*sin(n+i))
				art.tri(last[i], last[j], rim[j], tint)
				art.tri(last[i], rim[j], rim[i], tint.lightened(.036))
		last = rim
	var top := xf * Vector3(width*strike, height*1.08, 0)
	for i in 6:
		art.tri(top, last[i], last[(i+1)%6], cap)


## The stone follows the actual rendered triangle, including at turns.
static func mountain(land) -> void:
	var batch = PAINT.new()
	var groups := 0
	var guards := PackedVector3Array()
	for i in range(1, land.TRAIL.size()-1):
		if land._bridged(i):
			continue
		var a: Vector3 = land.TRAIL[i]
		var b: Vector3 = land.TRAIL[i+1]
		var length := Vector2(b.x-a.x,b.y-a.y).length()
		var dir := Vector3(b.x-a.x,0,b.y-a.y).normalized()
		var across := Vector3(-dir.z,0,dir.x)
		for k in range(0, int(length) - 4, 9):
			var seed_ := 53*i + k
			var center := Vector3(a.x,0,a.y) + dir*(k+4.0)
			if center.z > -247.0 or land.rebuilt(center.x,center.z) or _protected(land,center):
				continue
			center.y = land.land_face_y(center.x,center.z)
			var sign_ := 1.0 if sin(seed_*3.12) > 0.0 else -1.0
			var side := across * sign_
			var bank := center + side*4.75
			var rise: float = land.land_face_y(bank.x,bank.z) - center.y
			# Rock ribs on the inside cut, short timber rails on exposed
			# shoulders. Keep both out of the central travel lane.
			if rise > .25:
				if not land.rock: _rocks(land,batch,center,dir,side,seed_)      # (the sculpted mountain has rock of its own there)
			elif k % 18 == 0 or rise < -1.8:
				_rail(land,batch,center,dir,side,seed_,guards)
			if k % 18 == 0 and not land.rock:
				_rocks(land,batch,center+dir*2.7,dir,-side,seed_+9)
			groups += 1
		if groups >= 12 or (groups > 0 and i == land.TRAIL.size()-2):
			batch.install(land,"GlacialCut%d"%i)
			if not _lumps.is_empty():
				land.add_child(CAMERA_WALLS.body(_lumps))
				_lumps = PackedVector3Array()
			if not guards.is_empty():
				_install_guards(land,guards,i)
				guards = PackedVector3Array()
			batch = PAINT.new()
			groups = 0


static func _protected(land, p: Vector3) -> bool:
	for key in land.PADS:
		var pad: Array = land.PADS[key]
		if Vector2(p.x-pad[0], p.z-pad[1]).length() < pad[3] + 6.0:
			return true
	return land.FORTRESS.clear(p.x,p.z) or AlfFarm.clear(p.x,p.z)


static func _rocks(land, art, center: Vector3, dir: Vector3, side: Vector3, seed_: int) -> void:
	var basis := Basis.looking_at(side,Vector3.UP)
	for j in 4:
		var phase := seed_ + j * 2.53
		var pos := center + dir*(j*1.27-1.76) + side*(4.35+.49*sin(phase))
		var floor_y: float = land.land_face_y(pos.x,pos.z)
		var rise := floor_y-center.y
		if rise < -.56 or rise > 10.0 or _market_curb(pos) or _in_lake_descent(pos) or _city_open(land,pos):
			continue
		var h := .39 + .45*(1.0+sin(phase*.82)) + minf(rise*.51,2.95)
		pos.y = floor_y - maxf(0.0,rise)*.42
		ledge(art, Transform3D(basis,pos), .98+.36*cos(phase), h, .81+.18*sin(phase),
			seed_+j, STONE[(seed_+j)%4], Color("#edf5ff"), true)
		if h > .9:                                                  # (tall enough to get between you and the pet)
			CAMERA_WALLS.box(Transform3D(basis,pos+Vector3.UP*h*.36), Vector3((.98+.36*cos(phase))*1.75,h*1.3,(.81+.18*sin(phase))*1.75), _lumps)


# One double-sided strip per visible span, grouped by the same runs as
# the artwork. No cross-trail end caps or collision across missing rails.
static func _install_guards(land, faces: PackedVector3Array, section: int) -> void:
	var fence := StaticBody3D.new()
	fence.name = "SwitchbackFence%d" % section
	var form := ConcavePolygonShape3D.new()
	form.backface_collision = true
	form.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = form
	fence.add_child(shape)
	land.add_child(fence)


static func _near_turn(land, seat: Vector3) -> bool:
	var p := Vector2(seat.x,seat.z)
	for i: int in Paths.upper_segments(p):
		var a: Vector3 = land.TRAIL[i]
		var b: Vector3 = land.TRAIL[i+1]
		var point := Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.y),Vector2(b.x,b.y))
		if p.distance_squared_to(point) < 2.5*2.5:
			return true
	return false


static func _market_curb(p:Vector3) -> bool:
	if p.x< -81. or p.x> -35. or p.z< -870. or p.z> -766.:return false
	var plan=load("res://scripts/high_lake_market_plan.gd")
	var center:=Vector2(p.x,p.z)
	for route:Array in plan.SOUTH_JOIN+plan.NORTH_JOIN:
		for j in route.size()-1:
			var a:Vector3=route[j];var b:Vector3=route[j+1]
			if center.distance_to(Geometry2D.get_closest_point_to_segment(center,Vector2(a.x,a.z),Vector2(b.x,b.z)))<2.45:return true
	return false


static func _in_lake_descent(at: Vector3) -> bool:
	var p := Vector2(at.x,at.z)
	# Cut the gate opening in the rail's artwork AND collider. The
	# retained cliff-side panels away from this fork are unchanged.
	return LAKE.DESCENT_BOUNDS.has_point(p) and LAKE.sample(p,LAKE.LAKE_DESCENT).x < 2.22


static func _in_falls_train_clearance(p:Vector3) -> bool:
	if p.x< -80. or p.x> -25. or p.z> -780. or p.z< -850.:return false
	var plan=load("res://scripts/high_lake_rail_plan.gd")
	for j in plan.OPEN.size()-1:
		var a:Vector3=plan.OPEN[j];var b:Vector3=plan.OPEN[j+1]
		var u:=Vector2(a.x,a.z);var d:=Vector2(b.x-a.x,b.z-a.z)
		var t:=clampf((Vector2(p.x,p.z)-u).dot(d)/d.length_squared(),0.,1.)
		var height:=lerpf(a.y,b.y,t)
		if Vector2(p.x,p.z).distance_to(u+d*t)<2.75 and p.y>height-1.4 and p.y<height+2.8:return true
	return false


static func _rail(land, art, center: Vector3, dir: Vector3, side: Vector3, seed_: int,
		guards: PackedVector3Array) -> void:
	var prev := Vector3.INF
	var wood := Color("#78422a")
	var band := Color("#462e26")
	var snow := Color("#e6f1ff")
	for j in 4:
		var seat := center + side*2.81 + dir*(j-1.5)*2.06
		var foot: float = land.land_face_y(seat.x,seat.z)
		if absf(foot-center.y) > 1.34 or _near_turn(land,seat):
			prev = Vector3.INF
			continue
		seat.y = foot
		if _in_falls_train_clearance(seat) or _market_curb(seat) or _in_lake_descent(seat) or _city_open(land,seat):
			prev=Vector3.INF
			continue
		var stem := Transform3D(Basis.looking_at(side),seat)
		ledge(art,stem,.23,.32,.24,seed_+j,STONE[j],snow,true)
		art.box(seat+Vector3.UP*.42,Vector3(.16,1.47,.16),wood,stem.basis)
		art.box(seat+Vector3.UP*1.08,Vector3(.19,.16,.19),Color("#a73820"),stem.basis)
		art.box(seat+Vector3.UP*1.19,Vector3(.21,.08,.21),snow,stem.basis)
		if prev.is_finite() and not _city_open(land,prev.lerp(seat,.5)):
			var lip := Vector3.UP*1.04
			var a := prev-Vector3.UP*.12
			var b := seat-Vector3.UP*.12
			guards.append_array(PackedVector3Array([a,b,prev+lip,prev+lip,b,seat+lip]))
			var top := Vector3.UP*.94
			art.beam(prev+top,seat+top,.14,.13,wood)
			art.beam(prev+top*1.09,seat+top*1.09,.157,.052,snow)
			art.beam(prev+top*.49,seat+top*.49,.095,.105,band)
			if j == 2:
				art.beam(prev+top*.44,seat+top*.91,.075,.081,wood)
		prev = seat

## The city's roads, and the monks' walk, cross a few old switchback shoulders. Open
## only guard panels whose seats sit on the actual safe new-road grade;
## the exposed original mountain rails outside those junctions stay.
static func _city_open(land,p:Vector3)->bool:
	var at:=Vector2(p.x,p.z)
	if not CITY.BOUNDS.has_point(at):return false
	var near:=INF
	for way in [MONKS.ROAD,MONKS.ROAD_ON,CITY_LAND.MAIN,CITY_LAND.ROAD,CITY_LAND.PIRATES,CITY_LAND.CHEEKS]+CITY_LAND.FOREST:near=minf(near,CITY_TOWN.on_the_way(way,p).x)
	if near>4.55:return false
	var y:float=land.land_face_y(p.x,p.z)
	# Do not remove edge guards if the shoulder is still a steep cliff.
	for off in [Vector2(.72,0),Vector2(-.72,0),Vector2(0,.72),Vector2(0,-.72)]:
		if absf(land.land_face_y(p.x+off.x,p.z+off.y)-y)>.70:return false
	return true
