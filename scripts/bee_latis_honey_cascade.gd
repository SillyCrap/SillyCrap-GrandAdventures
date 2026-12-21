extends RefCounted
## Authored drops keep their original top, width, and fall trajectory.
## Replaces disconnected squared bars with one rounded, tapered liquid curtain
## and two fine overflow strands. Geometry is visual only.

static func append(st: SurfaceTool, at: Vector3, width: float, depth: float, seed: int) -> void:
	st.set_smooth_group(1)
	_tongue(st, at, width, depth, seed, 0)
	for side in [-1, 1]:
		_tongue(st, at, width, depth, seed, side)
	# The two main catch cups have visible liquid caps. Outer cliff falls
	# remain hanging falls rather than spawning floating splash geometry.
	var source := Vector2(at.x,at.z)
	if source.distance_to(Vector2(-5.25,-35.7)) < .10 or source.distance_to(Vector2(8.05,-36.75)) < .10:
		var foot := at + Vector3(0.0,-depth,1.1)
		_impact(st, foot, width, seed)
	st.set_smooth_group(-1)
	st.set_uv(Vector2.ZERO)

static func _tongue(st: SurfaceTool, at: Vector3, w: float, depth: float, seed: int, side: int) -> void:
	var bands := clampi(ceili(depth * 1.55), 12, 35)
	var sides := 16 if side == 0 else 6
	for j in bands:
		var v := float(j) / bands
		var vn := float(j + 1) / bands
		for x in sides:
			var u := float(x) / sides
			var un := float(x + 1) / sides
			_vertex(st, at, w, depth, seed, side, u, v)
			_vertex(st, at, w, depth, seed, side, un, vn)
			_vertex(st, at, w, depth, seed, side, un, v)
			_vertex(st, at, w, depth, seed, side, u, v)
			_vertex(st, at, w, depth, seed, side, u, vn)
			_vertex(st, at, w, depth, seed, side, un, vn)

static func _vertex(st: SurfaceTool, at: Vector3, w: float, depth: float, seed: int, side: int, u: float, t: float) -> void:
	var theta := TAU * u
	var taper := 1.0 - 0.48 * pow(t, 0.64) + .16 * smoothstep(.88, 1.0, t)
	var lip := .86 + .14 * smoothstep(.0, .13, t)
	var r := w * (0.49 if side == 0 else .037) * taper
	var lobe := 1.0 + .12 * sin(theta * 5.0 + seed*.7 + t*5.7) + .048 * sin(theta * 8.0 - t*8.2)
	var drift := w * .055 * sin(t * 5.1 + seed) * sin(PI * t)
	var center := at + Vector3(drift, -t * depth, t*t*1.1)
	if side != 0:
		center.x += side * w * (.55 - t*.24 + .11*sin(PI*t) - .10*smoothstep(.76,1.0,t))
		center.z += side * .071 * sin(t*3.0+.6)
	center += Vector3(cos(theta)*r*lobe, 0.0, sin(theta)*r*lobe*(.32 if side == 0 else .72)*lip)
	st.set_color(Color(.88, .51, .13) if side == 0 else Color(.96, .61, .21))
	st.set_uv(Vector2(u, 2.0 + t))
	st.add_vertex(center)


static func _impact(st: SurfaceTool, foot: Vector3, width: float, seed: int) -> void:
	const SECTORS := 24
	const RINGS := 7
	for y in RINGS:
		var r := float(y)/RINGS
		var rn := float(y+1)/RINGS
		for i in SECTORS:
			var u := float(i)/SECTORS
			var un := float(i+1)/SECTORS
			if y > 0:
				_mound_vertex(st,foot,width,seed,u,r)
				_mound_vertex(st,foot,width,seed,un,rn)
				_mound_vertex(st,foot,width,seed,un,r)
			_mound_vertex(st,foot,width,seed,u,r)
			_mound_vertex(st,foot,width,seed,u,rn)
			_mound_vertex(st,foot,width,seed,un,rn)
	# One slowly spreading, tapered rope across the raised contact. Like
	# syrup folding over itself, not a fizzy spray or a repeated metal ring.
	for i in 54:
		var t := float(i)/54
		var tn := float(i+1)/54
		for j in 8:
			var u := float(j)/8
			var un := float(j+1)/8
			_coil_vertex(st,foot,width,seed,t,u)
			_coil_vertex(st,foot,width,seed,tn,un)
			_coil_vertex(st,foot,width,seed,tn,u)
			_coil_vertex(st,foot,width,seed,t,u)
			_coil_vertex(st,foot,width,seed,t,un)
			_coil_vertex(st,foot,width,seed,tn,un)

static func _mound_vertex(st: SurfaceTool, foot: Vector3, width: float, seed: int, u: float, r: float) -> void:
	var a := TAU*u
	var spread := width*r*.63*(1.0+.10*cos(3.0*a+seed)+.037*sin(7.0*a))
	var dome := .39 * pow(1.0-r*r,1.47) + .014 - .037 * smoothstep(.76,1.0,r)
	var p := foot + Vector3(cos(a)*spread+r*.026, dome, sin(a)*spread*.84)
	st.set_uv(Vector2(u,4.0+r))
	st.set_color(Color(.98,.74,.26))
	st.add_vertex(p)

static func _coil_vertex(st: SurfaceTool, foot: Vector3, width: float, seed: int, t: float, u: float) -> void:
	var a := seed*.7 + t*TAU*1.27
	var wide := width * (.135+.48*t)
	var radius := width*(.065-.057*t)
	var elevation := .39 * pow(1.0-pow(wide/(width*.69),2.0),1.47) + radius*.37
	var shell := TAU*u
	var p := foot + Vector3(cos(a)*(wide+radius*cos(shell)),elevation+radius*sin(shell),sin(a)*(wide+radius*cos(shell))*.84)
	st.set_uv(Vector2(u,5.1+t))
	st.set_color(Color(.99,.80,.33))
	st.add_vertex(p)


# A shallow continuous meniscus instead of a polygon cap and separate skirt.
# The visible shoulder rolls under itself; the center stays at the impact height.
static func catch_pool(st: SurfaceTool, origin: Vector3, crown: PackedVector3Array) -> void:
	const PROFILE := [
		Vector2(0.0,.39),Vector2(.38,.39),Vector2(.76,.39),Vector2(.91,.393),
		Vector2(.96,.387),Vector2(.986,.374),Vector2(.999,.347),Vector2(1.0,.315),
		Vector2(.994,.280),Vector2(.976,.246),Vector2(.948,.216),Vector2(.909,.192),
		Vector2(.85,.169),Vector2(.76,.142),Vector2(0.0,.095),
	]
	const SIDES := 72
	st.set_smooth_group(4)
	for j in PROFILE.size()-1:
		for i in SIDES:
			var a := TAU*float(i)/SIDES
			var b := TAU*float((i+1)%SIDES)/SIDES
			if j>0:
				_pool_vertex(st,origin,crown,a,PROFILE[j],j)
				_pool_vertex(st,origin,crown,b,PROFILE[j+1],j+1)
				_pool_vertex(st,origin,crown,b,PROFILE[j],j)
			if j<PROFILE.size()-2:
				_pool_vertex(st,origin,crown,a,PROFILE[j],j)
				_pool_vertex(st,origin,crown,a,PROFILE[j+1],j+1)
				_pool_vertex(st,origin,crown,b,PROFILE[j+1],j+1)
	st.set_smooth_group(-1)
	st.set_uv(Vector2.ZERO)


static func _pool_vertex(st: SurfaceTool, origin: Vector3, crown: PackedVector3Array, angle: float, profile: Vector2, row: int) -> void:
	st.set_uv(Vector2(0.0,float(row)*.060))
	st.set_color(Color(1.0,.71,.23))
	st.add_vertex(_rim_point(origin,crown,angle,profile.x,profile.y))


# The wet perimeter is derived from the actual island's top ring rather
# than from an ellipse; undercut facets stay exposed and the pool stays
# at landing height at its center. Sector rotation matches _island().
static func _rim_point(origin: Vector3, crown: PackedVector3Array,
		angle: float, radius: float, height: float) -> Vector3:
	var phase := .55 if origin.x < 0.0 else 2.44
	var q := fposmod((angle-.31)/TAU,1.0)*crown.size()
	var f := floori(q)
	var cliff := crown[f].lerp(crown[(f+1)%crown.size()],q-float(f))
	# Wet crevices reach the rim; exposed shoulder facets hold the drier gaps.
	var spread := radius*(.94+.055*sin(angle*3.0+phase)+.031*cos(angle*7.0-phase))
	var p := origin.lerp(cliff,spread)
	var swell := (.018*sin(angle*5.0+phase)+.010*cos(angle*9.0))*smoothstep(.80,1.0,radius)
	p.y = origin.y + height + (cliff.y-origin.y-.24)*smoothstep(.46,1.0,radius)+swell
	return p


# A wide sticky wash on the rock, with thicker outlets tearing into slow drops.
static func overflow(st: SurfaceTool, bowl: Vector3, rims: Array[PackedVector3Array]) -> void:
	st.set_smooth_group(3)
	_wash(st,bowl,rims,1.1 if bowl.x < 0.0 else 2.7)
	st.set_smooth_group(2)
	for lane in 5:
		var facet := [3,2,1,4,0][lane] as int
		var f := [.43,.56,.83,.08,.91][lane] as float
		if bowl.x > 0.0:
			f = 1.0-f*.81
		var angle := .31 + TAU * (facet+f)/13.0
		var outward := Vector3(cos(angle),0,sin(angle))
		var edge := (rims[0][(facet+1)%13]-rims[0][facet]).slide(Vector3.UP).normalized()
		var sill := _rim_point(bowl,rims[0],angle,.981,.408)
		var crown := rims[0][facet].lerp(rims[0][facet+1],f)
		var ledge := rims[1][facet].lerp(rims[1][facet+1],f*.72+.10)
		var shoulder := rims[2][facet].lerp(rims[2][facet+1],f*.66+.16)
		var toe := rims[3][facet].lerp(rims[3][facet+1],f*.70+.16)
		var seed := (lane + .23) if bowl.x < 0.0 else (lane + 1.07)
		var width := [0.28,0.55,0.24,0.10,0.14][lane] as float
		var release := shoulder.lerp(toe,[.11,.45,.29,-.045,.06][lane]) + outward*.16
		var tip := release + Vector3.DOWN*float([.30,.81,.53,.48,.34][lane]) + outward*.17
		var points := PackedVector3Array([
			sill-outward*.58+Vector3.UP*.012, sill-outward*.22+Vector3.UP*.036,
			sill+Vector3.UP*.028, crown+Vector3.UP*.105+outward*.06,
			crown.lerp(ledge,.33)+Vector3.UP*.035+outward*.10,
			ledge+outward*.12, ledge.lerp(shoulder,.47)+outward*.13,
			shoulder+outward*.12, release, tip,
		])
		var breadth := PackedFloat32Array([.30,.79,1.04,.93,.76,.82,.54,.42,.26,.028])
		_spill(st,points,breadth,edge,width,seed)
		for drop in (3 if lane==1 else (2 if lane==2 else 1)):
			_drip(st,tip+outward*.025,width*(.18-float(drop)*.025),seed*.27+float(drop)*.35)
	st.set_smooth_group(-1)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)


static func _spill(st: SurfaceTool, points: PackedVector3Array, breadth: PackedFloat32Array,
		across: Vector3, width: float, seed: float) -> void:
	for j in points.size()-1:
		var from := points[maxi(0,j-1)]
		var to := points[mini(points.size()-1,j+2)]
		var n0 := across.cross(points[j+1]-from).normalized()
		var n1 := across.cross(to-points[j]).normalized()
		for k in 4:
			var v := float(k)/4.0
			var vn := float(k+1)/4.0
			for x in 8:
				var u := float(x)/8.0
				var un := float(x+1)/8.0
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,v).normalized(),width,seed,j,v,u)
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,vn).normalized(),width,seed,j,vn,un)
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,v).normalized(),width,seed,j,v,un)
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,v).normalized(),width,seed,j,v,u)
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,vn).normalized(),width,seed,j,vn,u)
				_spill_vertex(st,points,breadth,across,n0.lerp(n1,vn).normalized(),width,seed,j,vn,un)


static func _spill_vertex(st: SurfaceTool, points: PackedVector3Array, breadth: PackedFloat32Array,
		across: Vector3, normal: Vector3, width: float, seed: float, j: int, v: float, u: float) -> void:
	var t := (float(j)+v)/float(points.size()-1)
	var theta := TAU*u
	var size := width*lerpf(breadth[j],breadth[j+1],v)
	var profile := 1.0+.10*sin(t*42.0+theta*3.0+seed)
	var p := points[j].lerp(points[j+1],v)
	p += profile*size*(across*cos(theta)+normal*sin(theta)*lerpf(.19,.48,smoothstep(.67,1.0,t)))
	st.set_uv(Vector2(u, 7.0+t))
	st.set_uv2(Vector2(seed,t))
	st.set_color(Color(1.0,.68,.21))
	st.add_vertex(p)


static func _drip(st: SurfaceTool, tip: Vector3, width: float, phase: float) -> void:
	for j in 8:
		for i in 8:
			for corner in [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]:
				var u := float(i+corner[0])/8.0
				var v := float(j+corner[1])/8.0
				var a := TAU*u
				var radius := sin(PI*v)*width*(.58+.51*v)
				st.set_uv(Vector2(u,9.0+v))
				st.set_uv2(Vector2(phase,tip.y))
				st.set_color(Color(1.0,.73,.25))
				st.add_vertex(tip+Vector3(radius*cos(a),lerpf(.13,-.24,v)*width/.10,radius*sin(a)))


# Follow the same diagonal as the rock quad. Bilinear interpolation would
# cut through (or float above) the actual slanted, non-planar facets.
static func _face(upper: PackedVector3Array, lower: PackedVector3Array, side: float, t: float) -> Vector3:
	var f := floori(side)
	var n := (f+1)%upper.size()
	var s := side-float(f)
	if s+t <= 1.0:
		return upper[f]*(1.0-s-t)+upper[n]*s+lower[f]*t
	return upper[n]*(1.0-t)+lower[f]*(1.0-s)+lower[n]*(s+t-1.0)


static func _face_normal(upper: PackedVector3Array, lower: PackedVector3Array,
		side: float, t: float, outward: Vector3) -> Vector3:
	var f := floori(side)
	var n := (f+1)%upper.size()
	var left := upper[f] if side-float(f)+t <= 1.0 else lower[n]
	var fit := (upper[n]-left).cross(lower[f]-left).normalized()
	return fit if fit.dot(outward)>=0.0 else -fit


static func _wash(st: SurfaceTool, bowl: Vector3, rims: Array[PackedVector3Array], seed: float) -> void:
	const ACROSS := 48
	const DOWN := 26
	for i in ACROSS:
		for j in DOWN:
			for corner in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),
					Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var u := float(i+corner.x)/ACROSS
				var v := float(j+corner.y)/DOWN
				_wash_vertex(st,bowl,rims,seed,u,v)


static func _wash_vertex(st: SurfaceTool, bowl: Vector3, rims: Array[PackedVector3Array],
		seed: float, u: float, v: float) -> void:
	var side := lerpf(.63,4.30,u)+.16*sin(v*6.0+seed)*sin(PI*u)
	var f := floori(side)
	var radial := .31 + TAU*side/13.0
	var outward := Vector3(cos(radial),0.0,sin(radial))
	var p := rims[0][f].lerp(rims[0][f+1],(side-floorf(side)))
	var lip := _rim_point(bowl,rims[0],radial,.978,.405)
	if v < .25:
		var start := lip.lerp(bowl+Vector3.UP*.394,.072+.032*sin(u*26.0+seed))
		var crest := p + _face_normal(rims[0],rims[1],side,0.0,outward)*(.032+.012*sin(u*45.0+.25*18.0))
		crest.y = maxf(lip.y,p.y)+.066
		var control := lip + Vector3.UP*.073
		var across := v/.25
		p = start.lerp(control,across).lerp(control.lerp(crest,across),across)
	else:
		# Lopsided lobes spread, merge and leave dry stone between the deeper runs.
		var skirt := .54+.93*pow(.5+.5*sin(u*18.7+seed),1.85)
		skirt += .30*pow(.5+.5*sin(u*37.0-seed),3.0)
		skirt *= smoothstep(0.0,.16,u)*(1.0-smoothstep(.82,1.0,u))
		var h := (v-.25)/.75 * skirt
		var tier := mini(1,floori(h))
		p = _face(rims[tier],rims[tier+1],side,h-float(tier))
		var normal := _face_normal(rims[tier],rims[tier+1],side,h-float(tier),outward)
		p += normal*(.032+.012*sin(u*45.0+v*18.0)) + Vector3.UP*(.066*(1.0-smoothstep(.25,.38,v)))
		if v < .37:
			p.y += maxf(0.0,lip.y-rims[0][f].lerp(rims[0][f+1],(side-floorf(side))).y)*(
				1.0-smoothstep(.25,.37,v))
	st.set_uv(Vector2(u,11.0+v))
	st.set_uv2(Vector2(seed,0.0))
	st.set_color(Color(1.0,.67,.24))
	st.add_vertex(p)


static func hive_glaze(st: SurfaceTool, crown: PackedVector3Array, seed: float, scale: float,
		is_eave: bool = false) -> void:
	st.set_smooth_group(5)
	var sides := crown.size()
	for lane in (2 if is_eave else 3):
		var i := posmod((floori(sides/8.0) if is_eave else floori(sides/8.0)+1) + lane*maxi(2,floori(sides/4.0))
			+ (0 if lane==0 else roundi(seed)%2),sides)
		var next := (i+1)%sides
		var across := (crown[next]-crown[i]).slide(Vector3.UP).normalized()
		var outward := Vector3.UP.cross(across).normalized()
		var f := .48+.19*sin(seed*.7+lane*3.23)
		var root := crown[i].lerp(crown[next],f)+outward*.045
		var width := clampf(scale*(.12+.048*sin(seed+lane*2.3)),.035,.44)
		var reach := clampf(scale*(.40+.21*cos(seed*.6+lane*2.73)),.12,1.27)
		for row in 9:
			for col in 8:
				for corner in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),
						Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
					var u := float(col+corner.x)/8.0
					var v := float(row+corner.y)/9.0
					var theta := u*TAU
					var skirt := width*lerpf(.98,.016,pow(v,.83))
					var sag := v*reach
					var p := root + across*(skirt*cos(theta)+width*.38*sin(v*2.8+lane)*v)
					p += Vector3.DOWN*sag + outward*(skirt*.57*sin(theta)+width*.20*sin(v*PI))
					_district_vertex(st,p,u,v,13.0,seed+lane)
	st.set_smooth_group(-1)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)


static func rock_glaze(st: SurfaceTool, rims: Array[PackedVector3Array], seed: float,
		broad: bool) -> void:
	st.set_smooth_group(6)
	var n := rims[0].size()
	for lane in (4 if broad else 3):
		var facet := posmod(roundi(float(n)*(.19+float(lane)*.242))
			+ (0 if lane==0 else roundi(seed)%2),n)
		var a := rims[0][facet]
		var b := rims[0][(facet+1)%n]
		var normal := Vector3.UP.cross((b-a).slide(Vector3.UP)).normalized()
		var center := float(facet) + .45+.18*sin(seed+lane*4.07)
		var span := lerpf(.68,1.19,.5+.5*sin(seed*.47+lane*2.7)) if broad else lerpf(.48,.88,.5+.5*cos(seed+lane))
		for row in 12:
			for col in 14:
				for corner in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),
						Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
					var u := float(col+corner.x)/14.0
					var v := float(row+corner.y)/12.0
					var q := fposmod(center+(u-.5)*span*(1.0+.19*sin(v*7.5+seed)),float(n))
					var scallop := pow(maxf(0.0,sin(PI*u)),.60)*(.63+.37*pow(.5+.5*sin(u*15.8+seed),2.0))
					var max_drop := lerpf(.66,1.65,.5+.5*cos(seed+lane*2.3)) if broad else .82
					var h := v*scallop*max_drop
					var tier := mini(rims.size()-2,floori(h))
					var p := _face(rims[tier],rims[tier+1],q,h-float(tier))
					var fit := _face_normal(rims[tier],rims[tier+1],q,h-float(tier),normal)
					var lift := (.019+.010*sin(u*14.0+v*6.3))*sin(PI*u)
					p += fit*(.022+lift)
					_district_vertex(st,p,u,v,15.0,seed+lane)
	st.set_smooth_group(-1)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)


static func _district_vertex(st: SurfaceTool, p: Vector3, u: float, v: float,
		tag: float, seed: float) -> void:
	st.set_uv(Vector2(u,tag+v))
	st.set_uv2(Vector2(seed,0.0))
	st.set_color(Color(1.0,.69,.24))
	st.add_vertex(p)
