extends RefCounted
## The snowy wood at the bottom of the mountain, west of the honey bog, where Stiffles and Larry live (docs/WORLD_ROUTE.md, stop 1).
## Nobody's supposed to know it's there (the owner: "as long as it's hidden is the big thing"). A hollow with cliffs all round it: the
## house in a clearing, a frozen pond to the south, a brook, tall pines, and a muddy track that leaves by the only gap there is, a crooked
## crack in the rock. It comes out behind a curtain of vines in the corner of the bog. So: no pin on the map, no signpost, no lamps and no
## dock out there, and nothing of it to be seen from anywhere else (tests/stump_wood_qa.gd looks).
##
## All of it's in the world's own metres. The house and what happens there: stump_house.gd, stump_morning.gd.

const BOX := Rect2(-420, -112, 222, 206)          # what's ours; the east edge goes in under the old land
const FLOOR := -28.0
const HOUSE := Vector3(-285, FLOOR, -16)          # the middle of the room; the door's on the east side
const PRIVY := Vector3(-273.5, FLOOR, -34.5)
const POND := Vector2(-292, 45)
const POND_R := 17.0
const TRACK := [Vector2(-272, -13), Vector2(-258, -13), Vector2(-246, -24), Vector2(-239, -36), Vector2(-233, -47), Vector2(-225, -51.5), Vector2(-217, -47), Vector2(-212, -39), Vector2(-206, -35.5), Vector2(-199, -36.5)]      # from the yard to the bog
const CRACK := 4                                  # from here on along it, it's between cliffs
const GATE_Y := -31.9                             # how high it is where it comes out
const BROOK := [Vector2(-258, -84), Vector2(-250, -62), Vector2(-246, -40), Vector2(-251, -16), Vector2(-256, 6), Vector2(-268, 24), Vector2(-281, 37)]
const OPEN := [[Vector2(-277, -17), 21.0, FLOOR], [POND, 21.0, -30.2], [Vector2(-318, 2), 9.0, -26.5], [Vector2(-322, -52), 8.0, -23.0]]      # where there's room between the trees: where, how far, how high
const CLIFF := 74.0

static var _land
static var _old: Callable                         # how high the old land is (world x, z)


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 11, "step": 2.0, "wear": 0.32, "blocky": 0.7, "mend": _mend, "meets": _meets,
		"place": {"snow": 0.85, "cold": 0.75, "wind": 0.15, "mud": 0.22, "green": 0.12}, "frozen": 0.8,
		"scatter": {"tall pine": {"per": 0.0135}, "pine": {"per": 0.016, "size": [0.25, 0.85], "holds": 0.85}, "spire": false, "bush": {"per": 0.015}, "dry bush": {"per": 0.03}, "log": {"per": 0.005}, "stump": {"per": 0.004}, "bamboo": false, "blossom": false, "leafy": false},
		"put": _stones(), "floors": [[Vector2(HOUSE.x, HOUSE.z), 5.1], [Vector2(HOUSE.x + 5.2, HOUSE.z), 1.3], [Vector2(PRIVY.x, PRIVY.z), 1.0]],
		"with": [
			{"add": "lake", "at": POND, "radius": POND_R, "deep": 1.6, "level": -30.6},
			{"add": "river", "through": BROOK, "wide": 2.6, "deep": 0.55, "wander": 1.5, "step": 0.9, "source": 0.6, "ends": -30.7},
			{"add": "flat", "at": Vector2(-279, -17), "size": Vector2(25, 24), "level": FLOOR, "trodden": 0.35},
			{"add": "flat", "at": Vector2(PRIVY.x, PRIVY.z), "size": Vector2(5, 5), "level": FLOOR, "trodden": 0.5},
			{"add": "road", "kind": "track", "through": TRACK, "find": false, "wide": 4.6, "ends": [FLOOR, GATE_Y], "bridge": "wood", "edge": "", "beside": false, "steep": 0.2, "walls": 3.4},
		]}


## The stones in the crack: one that came down and jammed (the ivy hangs off it), and what's fallen in along the foot of the walls.
static func _stones() -> Dictionary:
	var out := {"boulder": [{"at": Vector2(-206.2, -36.0), "size": 3.6, "turn": 0.4, "up": 6.6, "snow": 0.5, "moss": 0.5}, {"at": Vector2(-201.6, -30.6), "size": 0.9, "turn": 2.0, "snow": 0.2, "moss": 0.5}, {"at": Vector2(-201.2, -41.6), "size": 1.2, "turn": 4.0, "snow": 0.2, "moss": 0.5}], "crag": []}
	var r := RandomNumberGenerator.new(); r.seed = 4
	for i in range(CRACK, TRACK.size() - 1):
		var a: Vector2 = TRACK[i]; var b: Vector2 = TRACK[i + 1]; var side := (b - a).normalized().orthogonal()
		for k in 5:
			var t := (k + r.randf()) / 5.0; var way := -1.0 if (k + i) % 2 else 1.0; var tall := r.randf() < 0.35; var s := r.randf_range(0.55, 0.95) if tall else r.randf_range(0.5, 1.15)
			out["crag" if tall else "boulder"].append({"at": a.lerp(b, t) + side * way * ((3.3 if tall else 2.7) + s * 0.9), "size": s, "turn": r.randf() * TAU, "moss": 0.2})
	return out


## The land, worked out once.
static func land():
	if _land == null:
		_land = load("res://scripts/land/land_maker.gd").plan(order()); _cut(_land)
		_bridge_landing(_land)
		_pass_foot_clearance(_land)
	return _land


# The final settled stream bank used to intersect the wooden deck at its
# east landing. Regrade only the raised ground in the last deck section
# against the original road profile; do not fill the brook or move the bridge.
static func _bridge_landing(it) -> void:
	var g=it.g
	for bridge in it.bridges:
		if bridge.kind!="wood":continue
		var line=bridge.road.line
		var end:int=bridge.to
		if end<2 or end>=line.at.size()-1:continue
		var at:Vector2=line.at[end]
		if at.distance_to(Vector2(-247.28,-22.48))>2.0:continue
		var near_line:=PackedVector2Array()
		for i in range(end-2,mini(end+2,line.at.size())):near_line.append(line.at[i])
		for k in it.within(near_line,bridge.wide*.5+g.step):
			var q:Vector2=g.spot(k)
			var best:=INF;var grade:=0.;var along:=0.
			for i in range(end-2,mini(end+1,line.at.size()-1)):
				var a:Vector2=line.at[i];var b:Vector2=line.at[i+1]
				var p:=Geometry2D.get_closest_point_to_segment(q,a,b)
				var dist:=q.distance_to(p)
				if dist<best:
					best=dist;var t:=a.distance_to(p)/maxf(.001,a.distance_to(b))
					grade=lerpf(line.y[i],line.y[i+1],t);along=float(i-end)+t
			if best>bridge.wide*.5+.5:continue
			var blend:=1.-smoothstep(bridge.wide*.5,bridge.wide*.5+.5,best)
			var margin:=lerpf(.16,0.,smoothstep(-.2,1.,along))
			var cap:=grade-margin
			if g.h[k]>cap:g.h[k]=lerpf(g.h[k],cap,blend)


# The authored four-metre track crosses a two-metre terrain grid. A steep
# bank vertex just beyond the road can form a triangle over its walking
# corridor. Feather only the foot of the bank, using the existing graded
# road as authority. Keep the bridge, floor profile and outer cliff intact.
static func _pass_foot_clearance(it) -> void:
	if it.roads.is_empty():return
	var road=it.roads[0];var line=road.line;var g=it.g
	var kept:PackedFloat32Array=g.layer("kept")
	var changed:=0;var biggest:=0.
	for k in it.within(line.at,road.half+g.step):
		var p:Vector2=g.spot(k)
		var along:=_to_line(p,TRACK).y*float(TRACK.size()-1)
		var blend:=smoothstep(4.0,4.7,along)*(1.0-smoothstep(8.3,8.8,along))
		if blend<=0.:continue
		var q:Vector3=line.near(p)
		if q.x>road.half+1.15:continue
		var grade:float=line.level(q.y)
		var cap:=grade+.20+maxf(q.x-road.half,0.)*.95
		if g.h[k]<=cap:continue
		var amount:float=(g.h[k]-cap)*blend
		g.h[k]-=amount
		kept[k]=maxf(kept[k],blend)
		changed+=1;biggest=maxf(biggest,amount)
	g.lies["kept"]=kept
	print("PASS FOOT CLEARANCE changed=",changed," largest_m=",biggest)


## East of the join it lies just under the bog's cliffs, and rock that steep would show through them in stripes: so it stops there, all but the crack.
static func _cut(it) -> void:
	var g = it.g; var open := PackedByteArray(); open.resize(g.w * g.d)
	for k in open.size(): var p: Vector2 = g.spot(k) + Vector2.ONE * g.step * 0.5; if p.x > -217.0 and _to_line(p, TRACK).x > 15.0: open[k] = 3
	it.set_meta("open", open)


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func has(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z))


static func _to_line(p: Vector2, line: Array) -> Vector2:                        # how far from it, and how far along it (0..1)
	var best := Vector2(INF, 0.0)
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]); var d := p.distance_to(q)
		if d < best.x: best = Vector2(d, (i + q.distance_to(line[i]) / line[i].distance_to(line[i + 1])) / (line.size() - 1))
	return best


## The bare land: a level bit wherever there's room, woods climbing gently away from it, and the cliffs.
static func _form(q: Vector2, _half: Vector2, n) -> float:
	var p := q + BOX.get_center(); var near := INF; var sum := 0.0; var y := 0.0
	for o in OPEN: var d: float = maxf(p.distance_to(o[0]) - o[1], 0.0); near = minf(near, d); var w := 1.0 / pow(d + 3.0, 2.0); sum += w; y += w * o[2]
	var t := _to_line(p, TRACK); var crack := smoothstep((CRACK - 1.0) / (TRACK.size() - 1), (CRACK + 0.5) / (TRACK.size() - 1), t.y); var way := maxf(t.x - lerpf(5.0, 2.3, crack), 0.0); near = minf(near, way); var tw := 1.0 / pow(way + 3.0, 2.0); sum += tw; y += tw * lerpf(FLOOR, GATE_Y, smoothstep(0.45, 0.95, t.y)); y /= sum
	var lump: float = land_noise(p * 0.045) * 2.6 + land_noise(p * 0.12) * 0.7; var woods := 0.17 * near + lump * smoothstep(0.0, 14.0, near)
	var rim := minf(minf(p.x - BOX.position.x, -214.0 - p.x), minf(p.y - BOX.position.y, BOX.end.y - p.y)) + land_noise(p * 0.03 + Vector2(40, 7)) * 9.0 + land_noise(p * 0.09) * 3.0
	var wall := smoothstep(46.0, 6.0, rim); var tall := CLIFF * (0.80 + 0.32 * land_noise(p * 0.018 + Vector2(9, 90))); var up := wall * wall * tall
	return y + woods + up * lerpf(smoothstep(1.5, 17.0, way), 1.0, crack)


static var _noise: FastNoiseLite
static func land_noise(p: Vector2) -> float:
	if _noise == null: _noise = FastNoiseLite.new(); _noise.seed = 71; _noise.frequency = 1.0; _noise.fractal_octaves = 3
	return _noise.get_noise_2dv(p)


## The crack in the cliffs, after the rain's been, so its sides are still sheer. It leans over a bit, this way and that.
static func _mend(p: Vector2, h: float) -> float:
	if p.x < -240.0 or p.y < -75.0 or p.y > -8.0: return h
	var t := _to_line(p, TRACK); var into := smoothstep((CRACK - 1.2) / (TRACK.size() - 1), (CRACK + 0.2) / (TRACK.size() - 1), t.y); var side: float = t.x - 2.2 - 1.1 * land_noise(p * 0.10)
	return minf(h, lerpf(FLOOR, GATE_Y, smoothstep(0.45, 0.95, t.y)) + maxf(side, 0.0) * lerpf(1.6, 7.5, into))


## The old land's edge is at x = -220 and it stands 60 to 80 m high there. Ours comes up to just that, and goes in underneath. But the
## crack is ours all the way out: the old land's cut back round it (notch), and ours lines the cut.
static func _meets(p: Vector2) -> Vector2:
	if p.x < -234.0 or not _old.is_valid(): return Vector2.ZERO
	var y: float = _old.call(maxf(p.x, -219.9), p.y); var t := _to_line(p, TRACK); var share := smoothstep(-234.0, -221.0, p.x) * smoothstep(8.0, 13.0, t.x); var mouth := smoothstep(0.90, 0.985, t.y)
	return Vector2(y + lerpf(0.05, -1.6, smoothstep(-220.0, -215.5, p.x)), maxf(share, mouth))


## The doorstep, on the bog side: nothing old gets planted in the way in.
static func doorstep(p: Vector2) -> bool: return Rect2(-216, -46, 27, 17).has_point(p)


## The old land's half of that: how high it is once there's a way through (Valley.shape asks).
static func notch(x: float, z: float, h: float) -> float:
	if x > -190.0 or z < -90.0 or z > 0.0: return h
	var p := Vector2(x, z); var t := _to_line(p, TRACK); var side: float = t.x - 6.5 + land_noise(p * 0.11) * 1.4
	return minf(h, lerpf(-29.6, -31.98, smoothstep(0.75, 0.97, t.y)) - 1.2 * (1.0 - smoothstep(0.88, 0.95, t.y)) + maxf(side, 0.0) * (3.4 + 1.2 * land_noise(p * 0.05)))
