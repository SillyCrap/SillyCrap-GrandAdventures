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
