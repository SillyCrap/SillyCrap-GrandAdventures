extends RefCounted
## Broad cave forms, not evenly spaced props. Each buttress joins an existing
## wall or roof bed; the south entry, lake boardwalk and throne stay open.
const CAVE_ROCK := preload("res://scripts/cave_rock_finish.gd")
const ROOF_RINGS := 25
const ROOF_SIDES := 68
const MASS := [
	# x, z, height, footing, maximum crown, strike
	[Vector2(-19.9,-14.4),14.65,2.35,2.95,1.28],
	[Vector2(-23.05,-11.80),9.18,1.36,1.65,2.03],
	[Vector2(17.36,-16.4),13.34,1.89,2.45,0.36],
	[Vector2(22.4,13.0),8.75,1.53,2.35,0.73],
	[Vector2(-22.7,15.0),10.94,1.72,2.16,1.69],
	[Vector2(2.4,-25.3),10.23,2.24,3.02,2.35],
]

static func material() -> ShaderMaterial:
	return CAVE_ROCK.profile("amber")


## Patches of ceiling bow down in the dark rear, and buckle up by the east
## terraces. Fade to the original surface at all roof holes and entry seam.
static func ceiling_delta(pos: Vector2, t: float) -> float:
	var drift := sin(pos.x*0.28+pos.y*0.147+sin(pos.y*0.37)*0.92)
	var high := sin(pos.x*0.105-pos.y*0.22)
	var side := (1.0-smoothstep(-12.0,4.0,pos.y))*1.06
	side -= smoothstep(-4.0,19.0,pos.x)*0.68
	var edge := smoothstep(0.09,0.35,t)*(1.0-smoothstep(0.78,0.99,t))
	if pos.y > 13.0:
		edge *= smoothstep(3.7,10.4,absf(pos.x))
	for slot: Vector3 in Valley.CHAMBER_LIGHTS.roof_slots():
		var d := pos.distance_to(Vector2(slot.x,slot.y))
		edge *= smoothstep(slot.z+0.84,slot.z+3.45,d)
	var strike := pos.x * 0.47 + pos.y * 0.32
	var cross_bed := pos.x * 0.36 - pos.y * 0.67
	# Finite, uneven folds pull the ceiling down in places instead of adding
	# small noise everywhere. None of the original slot boundaries change.
	var seam := sin(strike + sin(cross_bed*0.47)*1.39)
	var ridge := signf(seam)*pow(absf(seam),1.78)
	var snag := sin(cross_bed*1.31 + sin(strike)*1.19)
	var broken := sin(pos.x*1.16+pos.y*0.82+snag*0.82)
	var broad := (0.46+0.54*pow(absf(cos(cross_bed*0.28)),1.31))
	return (drift*1.47+high*0.48-side+(ridge*0.78+snag*0.31+broken*0.18)*broad)*edge


static func dress(parent: Node3D, center: Vector3) -> void:
	var node := Node3D.new()
	node.name = "CaveRibsAndButtresses"
	node.position = center
	parent.add_child(node)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in MASS.size():
		var part: Array = MASS[i]
		var at: Vector2 = part[0]
		var y: float = part[1]
		var foot: float = part[2]
		var top: float = part[3]
		var strike: float = part[4]
		_column(st,at,y,foot,top,strike,i)
		# Match the base, not an invisible bounding box around the entire cave.
		# These solid feet are well off the boards and lower main approach.
		var rock := StaticBody3D.new()
		rock.name="ButtressFoot_%d"%i
		rock.position=Vector3(at.x,1.34,at.y)
		var cs:=CollisionShape3D.new()
		var form:=CylinderShape3D.new()
		form.radius=foot*0.67
		form.height=3.0
		cs.shape=form
		rock.add_child(cs)
		node.add_child(rock)
	st.generate_normals()
	var wi:=MeshInstance3D.new()
	wi.name="CoalescedBedrock"
	wi.mesh=st.commit()
	# The crack bands remain readable in unlit pockets from the material,
	# while the much larger old cave shell is still the main shadow caster.
	wi.material_override=material()
	node.add_child(wi)
	_honey_mineral_collars(node)


## Sample the same two planar triangles used by Valley._cavern_shell.
## Not the smooth nominal ellipse: even near the outer bands the root will
## intersect the shell instead of hanging below it or getting lost above it.
static func roof_surface(at: Vector2) -> float:
	var angle := fposmod(atan2(at.y,at.x),TAU)
	var flank := floori(angle*ROOF_SIDES/TAU)
	var guess := floori(at.length()*ROOF_RINGS/(Valley.CAVE_R+0.7))
	for row in range(maxi(0,guess-2),mini(ROOF_RINGS,guess+3)):
		for step in range(-1,2):
			var side := posmod(flank+step,ROOF_SIDES)
			var a := Valley._roof_vertex(Vector3.ZERO,row,side,ROOF_RINGS,ROOF_SIDES)
			var b := Valley._roof_vertex(Vector3.ZERO,row,side+1,ROOF_RINGS,ROOF_SIDES)
			var c := Valley._roof_vertex(Vector3.ZERO,row+1,side,ROOF_RINGS,ROOF_SIDES)
			var d := Valley._roof_vertex(Vector3.ZERO,row+1,side+1,ROOF_RINGS,ROOF_SIDES)
			var h := _on_triangle(at,a,b,c)
			if h > -INF:
				return h
			h = _on_triangle(at,b,d,c)
			if h > -INF:
				return h
	return Valley.chamber_roof_height(at.length())


static func _on_triangle(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> float:
	var v := Vector2(b.x-a.x,b.z-a.z)
	var w := Vector2(c.x-a.x,c.z-a.z)
	var q := p - Vector2(a.x,a.z)
	var det := v.cross(w)
	if absf(det) < 0.00001:
		return -INF
	var u := q.cross(w)/det
	var t := v.cross(q)/det
	if minf(u,t) < -0.0001 or u+t > 1.0001:
		return -INF
	return a.y+(b.y-a.y)*u+(c.y-a.y)*t


## parent is already placed at chamber center, like the Queen Court root.
## An optional wax tip leaves the widest rock root in the same bed as the roof.
static func add_stalactite(parent: Node3D, at: Vector2, length: float, width: float,
		seed: int, wax_tip: Material = null) -> void:
	for slot: Vector3 in Valley.CHAMBER_LIGHTS.roof_slots():
		if at.distance_to(Vector2(slot.x,slot.y)) < slot.z + width*2.7 + 0.22:
			return
	const SIDES := 9
	const DEPTH := [0.0,0.21,0.53,0.79,1.0]
	const WIDTH := [2.46,1.11,0.83,0.40,0.06]
	var root_y := roof_surface(at)
	# The busy walk begins below the roof line; preserve the original tip
	# envelope even if the new ceiling cut hangs asymmetrically lower.
	var nominal := Valley.chamber_roof_height(at.length())
	var down := maxf(0.65,minf(length,root_y-nominal+length+0.48))
	var points := PackedVector3Array()
	for row in DEPTH.size():
		for j in SIDES:
			var a := TAU*j/SIDES + float(seed)*0.19
			var fluted := 0.91 + 0.24*sin(a*3.0+seed) + 0.12*cos(a*5.0-row*1.7)
			var drift := Vector2(sin(seed+0.91),cos(seed*1.13))*float(DEPTH[row])*width*0.62
			var xy := at + Vector2(cos(a),sin(a))*width*float(WIDTH[row])*fluted + drift
			var y := root_y-down*float(DEPTH[row]) + sin(a*3+row+seed)*0.095
			if row == 0:
				# Every shoulder vertex goes safely into its own local roof
				# plane; there is no planar, contrasting cylinder cap.
				y = roof_surface(xy) + 0.32
			points.append(Vector3(xy.x,y,xy.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for row in DEPTH.size()-1:
		if wax_tip and row == DEPTH.size()-2:
			_emit_rock(parent,st,"FoldedStoneStalactite",material())
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
		for j in SIDES:
			var k := (j+1)%SIDES
			var lo := row*SIDES
			var hi := lo+SIDES
			for q in [lo+j,hi+j,lo+k,lo+k,hi+j,hi+k]:
				var v := points[int(q)]
				st.set_uv(Vector2(v.x+v.z*0.21,v.y)*0.26)
				st.add_vertex(v)
	_emit_rock(parent,st,"MineralTip" if wax_tip else "FoldedStoneStalactite",wax_tip if wax_tip else material())


static func _honey_mineral_collars(parent: Node3D) -> void:
	# These five annuli tie honey recesses into the real inclined rock. No
	# vertices enter the cutout. Daylight shafts and existing ray cards are untouched.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const N := 24
	for seed in 5:
		var slot := Valley.CHAMBER_LIGHTS.honey_slot(seed)
		var opening := Vector2(slot.x,slot.y)
		var rim := PackedVector3Array()
		for row in 4:
			for j in N:
				var a := TAU*j/N
				var r: float = slot.z + [0.53,0.25,0.06,0.11][row] 					+ (0.018+float(row%2)*0.012)*sin(a*5.0+seed)
				var xy := opening+Vector2(cos(a),sin(a))*r
				var y: float = roof_surface(xy) + [0.16,-0.14,0.10,1.06][row]
				y += 0.045*float(row)*sin(a*3.0+seed*2.12)
				rim.append(Vector3(xy.x,y,xy.y))
		for row in 3:
			for j in N:
				var k := (j+1)%N
				for q in [row*N+j,(row+1)*N+j,row*N+k,row*N+k,(row+1)*N+j,(row+1)*N+k]:
					st.add_vertex(rim[int(q)])
	_emit_rock(parent,st,"HoneySlotsMineralCollars",material())


static func _emit_rock(parent: Node3D, st: SurfaceTool, label: String, mat: Material) -> void:
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


static func _column(st: SurfaceTool, a: Vector2, tall: float, foot: float, top: float, strike: float, seed: int) -> void:
	const N:=11
	var rings:=PackedVector3Array()
	var levels: Array[Vector2]=[Vector2(-0.16,1.25),Vector2(0.06,1.09),Vector2(0.19,0.75),
		Vector2(0.40,0.61),Vector2(0.58,0.73),Vector2(0.74,0.69),Vector2(0.89,0.85),Vector2(1.0,1.13)]
	for j in levels.size():
		var t:=levels[j]
		var y:=t.x*tall
		var radius:=lerpf(foot,top,clampf(t.x,0.0,1.0))*t.y
		var lean:=Vector2(cos(strike),sin(strike))*sin(t.x*2.42)*(0.98+0.39*cos(seed*1.2))
		for i in N:
			var angle:=TAU * i/N + strike + sin(j*1.4+i*1.7+seed)*0.13
			var flank:=0.93+0.19*sin(angle*5.0+seed*1.8)+0.09*sin(j*2.8+i*1.6)
			var p:=a+Vector2(cos(angle)*1.1,sin(angle))*radius*flank+lean
			var wiggle:=0.46*cos(angle*3.0+float(j)*1.95+seed) * smoothstep(0.0,0.35,t.x)
			rings.append(Vector3(p.x,y+wiggle,p.y))
	for j in levels.size()-1:
		for i in N:
			var ni:=(i+1)%N
			var a0:=rings[j*N+i]; var a1:=rings[j*N+ni]
			var b0:=rings[(j+1)*N+i]; var b1:=rings[(j+1)*N+ni]
			for p:Vector3 in [a0,b0,a1,a1,b0,b1]:
				st.set_uv(Vector2(p.x+p.z*0.21,p.y)*0.26)
				st.add_vertex(p)
	# Close the crown; it disappears into the dome on the tallest columns.
	var cap:=Vector3(a.x,tall-0.02,a.y)
	for i in N:
		st.add_vertex(cap)
		st.add_vertex(rings[(levels.size()-1)*N+(i+1)%N])
		st.add_vertex(rings[(levels.size()-1)*N+i])
