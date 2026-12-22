extends Node3D
## A terrain-seated passenger annex for the original Cloud and Gloom ports.
## Station origin is the saddle center, +Z is the open air side. The original
## ferry and its previous gangway are intentionally not changed by this builder.
const ART := preload("res://scripts/dock_harbor_art.gd")
const GLOOM := preload("res://scripts/gloom_wharf_finishes.gd")
const ROCK := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const NOSE := -2.39
const SHOULDER := -4.55
const EDGE_Y := .018
const DEPTH := .40
const PORT_HALF := 6.2
const TIE_HALF := 1.71

var footing_seats: Array[Vector3] = []
var _terrain: Node
var _terrain_vertices := PackedVector3Array()
var _fittings: Node3D
var _body: StaticBody3D
var _stone: Material
var _timber: Material
var _frame: Material
var _deck: Material
var _accent: Material
var _lamp: StandardMaterial3D
var _powder: Material
var _landing: Vector3
var _tie: Vector3
var _center := PackedVector3Array()
var _width := PackedFloat32Array()
var _side := PackedVector3Array()
var _gloom := false
var _exit_side := 0.
var _branch := false
var _report_points := PackedVector3Array()
var _report_widths := PackedFloat32Array()
const SIDE_OPEN_A := -5.82
const SIDE_OPEN_B := -9.66


## Caller supplies a supported opening in the existing deck (with roughly
## 3.4 m free width). Local -Z is the land side. Grading/rail removal at the
## original port belongs to the caller. The surface at the old anchor is flush.
func build(terrain: Node, existing_deck_anchor: Vector3, new_saddle: Vector3, new_landing: Vector3, berth_yaw: float, region: StringName) -> Node3D:
	_terrain = terrain
	if is_instance_valid(terrain) and terrain.has_method("visual_surface_vertices") and terrain.has_method("visual_surface_y"):
		_terrain_vertices = terrain.call("visual_surface_vertices")
	_gloom = region == &"gloom"
	name = "BasaltJadeitePassengerQuay" if _gloom else "CloudJadePassengerAnnex"
	position = new_saddle
	rotation.y = berth_yaw
	var local := transform.affine_inverse()
	_tie = local * existing_deck_anchor
	_landing = local * new_landing
	_materials()
	_body = StaticBody3D.new()
	_body.name = "AnnexWalkAndGuards"
	add_child(_body)
	_fittings = ART.new()
	_fittings.timber = _timber
	_fittings.dark_timber = _frame
	add_child(_fittings)
	_plan()
	_deckwork()
	_bents()
	_details()
	_report_points = _center.duplicate()
	_report_widths = _width.duplicate()
	if not is_zero_approx(_exit_side):
		_report_points.resize(3)
		_report_widths.resize(3)
		_side_connector()
		_deckwork()
		_bents()
		_report_points.append_array(_center)
		_report_widths.append_array(_width)
	_terrain_vertices = PackedVector3Array()
	_fittings.flush("SeatedDockJoinery")
	return self


func path_anchor() -> Vector3:
	return _world(_tie)


func landing_point() -> Vector3:
	return _world(_landing)


func deck_centerline() -> PackedVector3Array:
	var result := PackedVector3Array()
	for p in _report_points:
		result.append(_world(p))
	return result


## Nominal half-width at the corresponding world-space deck_centerline index,
## useful to the integration survey; the guard sits 0.08 m inside this edge.
func deck_half_widths() -> PackedFloat32Array:
	return _report_widths.duplicate()


func _world(local: Vector3) -> Vector3:
	return global_transform * local if is_inside_tree() else transform * local


func _materials() -> void:
	_stone = GLOOM.fittings("basalt") if _gloom else Mats.snowy(ROCK, .68, .08, Color("#a99e91"), true, .95, .91)
	if _gloom:
		var carved:=GLOOM.fittings("basalt")
		carved.albedo_color=Color("#4e5b59")
		carved.uv1_scale=Vector3.ONE*1.06
		_frame=carved
		var paver:=GLOOM.fittings("basalt")
		paver.albedo_color=Color("#888d85")
		paver.uv1_scale=Vector3.ONE*1.72
		_deck=paver
		_timber=GLOOM.fittings("basalt")
		_accent=ART._finish(Color("#407d68"),.35,.31)
		_accent.albedo_texture=ROCK
		_accent.uv1_triplanar=true
		_accent.uv1_scale=Vector3.ONE*.94
	else:
		_timber=Mats.snowy(Mats.wood_texture(),.87,.035,Color("#b08c68"),false,.91,.76)
		_frame=Mats.snowy(Mats.wood_texture(),.87,.015,Color("#70543b"),false,.96,.78)
		_deck=_timber
		_accent=ART._finish(Color("#557f65"),.54,.33)
	_lamp=ART._finish(Color("#7adfa9") if _gloom else Color("#ffe5b3"),.67)
	_lamp.emission_enabled=true
	_lamp.emission=_lamp.albedo_color
	_lamp.emission_energy_multiplier=1.23
	_powder=Mats.world_powder_shell()


func _plan() -> void:
	_center.append(Vector3(0.,EDGE_Y,NOSE))
	_width.append(2.93)
	_side.append(Vector3.RIGHT)
	_center.append(Vector3(0.,EDGE_Y,SHOULDER))
	_width.append(PORT_HALF)
	_side.append(Vector3.RIGHT)
	var start := Vector3(0.,EDGE_Y,minf(-9.7,_landing.z-2.1))
	if absf(_tie.x)>5.25 and _tie.z>start.z-5.6:
		_exit_side = signf(_tie.x)
		for z: float in [SIDE_OPEN_A, SIDE_OPEN_B, minf(-11.30,_landing.z-2.55)]:
			_center.append(Vector3(0.,EDGE_Y,z))
			_width.append(PORT_HALF)
			_side.append(Vector3.RIGHT)
		return
	var delta := _tie-start
	delta.y = 0.0
	var run := delta.length()
	var heading := delta.normalized() if run > 0.02 else Vector3.FORWARD
	var deflection := heading.angle_to(Vector3.FORWARD)
	# Full curvature is reserved for the guarded connector, not the fixed
	# saddle joint and boarding lanes. For an oblique approach, leave more
	# room for the central outside railing and turn across multiple spans.
	var control_a := start + Vector3.FORWARD * clampf(run*.36, 2.5, 13.)
	var control_b := _tie - heading * clampf(run*.26, 1.9, 10.)
	control_a.y = start.y
	control_b.y = _tie.y
	var spans := maxi(7, ceili(run/3.75))
	for i in spans+1:
		var t := float(i)/float(spans)
		var p := start.bezier_interpolate(control_a,control_b,_tie,t)
		var tangent := start.bezier_derivative(control_a,control_b,_tie,t)
		tangent.y = 0.
		if tangent.length_squared() < .001: tangent = heading
		var edge_direction := tangent.normalized().cross(Vector3.UP)
		var flare_end := .29 if deflection < .65 else .17
		var w := lerpf(PORT_HALF, 2.65, smoothstep(0.,flare_end,t))
		w = lerpf(w,TIE_HALF,smoothstep(.72,1.,t))
		_center.append(p)
		_side.append(edge_direction)
		_width.append(w)


func _side_connector() -> void:
	_branch = true
	_center.clear()
	_width.clear()
	_side.clear()
	var outward := Vector3.RIGHT * _exit_side
	var start := Vector3(_exit_side*(PORT_HALF-.10),EDGE_Y,(SIDE_OPEN_A+SIDE_OPEN_B)*.5)
	var flat := _tie - start
	flat.y = 0.
	var span := flat.length()
	# Attach at right angles to the side exit, then make a smooth little
	# turn with exposed railing on both edges. Close-in Gloom approach
	# bends away from the saddle before returning to the existing deck.
	var toward_front := flat.z > 2.4
	var end_dir := Vector3(0.,0.,1.) if toward_front else flat.normalized()
	var control_a := start+outward*clampf(span*.42,2.3,6.)
	var control_b := _tie-end_dir*clampf(span*.33,1.7,4.4)
	control_a.y = start.y
	control_b.y = _tie.y
	var subdivisions := maxi(5,ceili(span/1.42))
	for i in subdivisions+1:
		var t := float(i)/float(subdivisions)
		var p := start.bezier_interpolate(control_a,control_b,_tie,t)
		var tan := start.bezier_derivative(control_a,control_b,_tie,t)
		tan.y = 0.
		_center.append(p)
		_width.append(lerpf(1.91,TIE_HALF,t))
		_side.append(tan.normalized().cross(Vector3.UP))


func _edge(i: int, sign_: float) -> Vector3:
	return _center[i]+_side[i]*_width[i]*sign_


func _deckwork() -> void:
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_material(_deck)
	var fascia := SurfaceTool.new()
	fascia.begin(Mesh.PRIMITIVE_TRIANGLES)
	fascia.set_material(_frame)
	var v := 0.
	for i in _center.size()-1:
		var a := _edge(i,-1.)
		var b := _edge(i,1.)
		var c := _edge(i+1,-1.)
		var d := _edge(i+1,1.)
		var span := _center[i].distance_to(_center[i+1])
		_quad(top,a,b,c,d,v,v+span)
		var drop := Vector3.DOWN*DEPTH
		_quad(fascia,c,a,c+drop,a+drop,0.,DEPTH)
		_quad(fascia,b,d,b+drop,d+drop,0.,DEPTH)
		if i==0: _quad(fascia,a,b,a+drop,b+drop,0.,DEPTH)
		if i==_center.size()-2: _quad(fascia,d,c,d+drop,c+drop,0.,DEPTH)
		var hull := ConvexPolygonShape3D.new()
		hull.points = PackedVector3Array([a,b,c,d,a+drop,b+drop,c+drop,d+drop])
		var sh := CollisionShape3D.new()
		sh.shape = hull
		sh.name = "ContinuousBoardwalk%d"%i
		_body.add_child(sh)
		# Light flared queue marks at the shoulder on either side of the
		# flush boarding throat, never across its path.
		for s: float in [-1.,1.]:
			if not _branch and i == 2 and s == _exit_side: continue
			if i > 0 or _branch:
				_rail(_edge(i,s)-_side[i]*s*.08,_edge(i+1,s)-_side[i+1]*s*.08)
			else:
				var rail_start := _edge(i,s).lerp(_edge(i+1,s),.56)
				_rail(rail_start,_edge(i+1,s)-_side[i+1]*s*.08)
		if not _branch and i==_center.size()-2 and not is_zero_approx(_exit_side):
			_rail(c+Vector3(0.,0.,.08),d+Vector3(0.,0.,.08))
		v += span
		var crosscuts := maxi(1, ceili(span/(1.12 if _gloom else .38)))
		for j in crosscuts:
			var t := (float(j)+.5)/float(crosscuts)
			_fittings.strut(a.lerp(c,t)-Vector3.UP*.018,b.lerp(d,t)-Vector3.UP*.018,
				Vector2(.037,.106),_frame)
			if _gloom:
				# Offset cut stone joints and jadeite inlays match the mine, not plank decking.
				for band in [.24,.53,.78]:
					var p1:=a.lerp(c,float(j)/crosscuts).lerp(b.lerp(d,float(j)/crosscuts),band)
					var p2:=a.lerp(c,float(j+1)/crosscuts).lerp(b.lerp(d,float(j+1)/crosscuts),band)
					_fittings.strut(p1-Vector3.UP*.019,p2-Vector3.UP*.019,Vector2(.038,.08),_frame)
				if i>0 and j%2==0:
					for s in [-1.,1.]:
						var edge:Vector3=_edge(i,s).lerp(_edge(i+1,s),t)-_side[i]*s*.45
						_fittings.round_piece(edge+Vector3.UP*.015,.125,.035,_accent,.8)
	_surface(top,"TexturedDeck")
	_surface(fascia,"CarvedBasaltFascia" if _gloom else "ClosedTimberFascia")


func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,v0: float,v1: float) -> void:
	var wid := a.distance_to(b)
	_face(st,a,c,b,Vector2(0.,v0),Vector2(0.,v1),Vector2(wid,v0))
	_face(st,b,c,d,Vector2(wid,v0),Vector2(0.,v1),Vector2(c.distance_to(d),v1))


func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,u: Vector2,v: Vector2,w: Vector2) -> void:
	st.set_uv(u);st.add_vertex(a)
	st.set_uv(v);st.add_vertex(b)
	st.set_uv(w);st.add_vertex(c)


func _surface(st: SurfaceTool,label: String) -> void:
	st.generate_normals()
	st.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	add_child(mesh)


func _rail(a: Vector3,b: Vector3) -> void:
	var axis := Basis.looking_at(b-a,Vector3.UP)
	var sh := BoxShape3D.new()
	sh.size = Vector3(.27 if _gloom else .115,.99,a.distance_to(b)+.075)
	var col := CollisionShape3D.new()
	col.shape = sh
	col.transform = Transform3D(axis,(a+b)*.5+Vector3.UP*.48)
	_body.add_child(col)
	if _gloom:
		_fittings.strut(a+Vector3.UP*.46,b+Vector3.UP*.46,Vector2(.24,.91),_frame)
		_fittings.strut(a+Vector3.UP*.98,b+Vector3.UP*.98,Vector2(.27,.14),_accent)
	else:
		_fittings.strut(a+Vector3.UP*.96,b+Vector3.UP*.96,Vector2(.139,.16),_frame)
		_fittings.strut(a+Vector3.UP*.29,b+Vector3.UP*.29,Vector2(.077,.084),_accent)
	var count := maxi(1,ceili(a.distance_to(b)/1.75))
	for i in count:
		var p := a.lerp(b,float(i)/float(count))
		_fittings.box(p+Vector3.UP*.53,Vector3(.32 if _gloom else .165,1.06,.32 if _gloom else .165),_frame,axis)
		_fittings.box(p+Vector3.UP*1.07,Vector3(.38 if _gloom else .229,.076,.38 if _gloom else .229),_accent,axis)
		if not _gloom and i%2==0:
			_fittings.box(p+Vector3.UP*1.12,Vector3(.214,.027,.218),_powder,axis)


func _ground(local: Vector3) -> float:
	if is_instance_valid(_terrain):
		var p := _world(local)
		if _terrain.has_method("land_face_y"): return float(_terrain.call("land_face_y",p.x,p.z))-_world(Vector3.ZERO).y
		if _terrain.has_method("ground_y"):
			var rim := float(_terrain.call("ground_y",p.x,p.z))
			if not _terrain_vertices.is_empty():
				rim = minf(rim,float(_terrain.call("visual_surface_y",p.x,p.z,_terrain_vertices)))
			return rim-_world(Vector3.ZERO).y
	return _tie.y-2.0


func _seat(head: Vector3, inland: Vector3, ordinal: int) -> Vector3:
	var ground := _ground(head)
	var original := ground
	var point := head
	# Use laid-back load paths to sound slope: a shallow, seated brace is
	# preferable to an unnecessary 40 m vertical tower in a ravine.
	if head.y-ground>8.0:
		for back in [2.4,4.7,7.1,10.3]:
			var p: Vector3 = head+inland*back
			var here := _ground(p)
			if here > ground+back*.35 and here < head.y-1.8:
				point = p
				ground = here
	if original>=head.y-.12:
		return Vector3(head.x,original-.75,head.z)
	var foot := Vector3(point.x,ground-.61,point.z)
	footing_seats.append(_world(foot))
	_fittings.box(foot+Vector3.UP*.63,Vector3(1.08,1.39,1.18),_stone)
	var base := foot+Vector3.UP*.56
	var drop := head.y-base.y
	if _gloom and drop>7.1:
		# Massive stepped basalt buttresses make the raised quay a stone structure.
		for j in 4:
			var lower:=base.lerp(head,float(j)/4.)
			var upper:=base.lerp(head,float(j+1)/4.)
			var width:=lerpf(2.16,1.01,float(j)/3.)
			_fittings.strut(lower,upper,Vector2(width,width*.93),_stone)
			_fittings.box(upper,Vector3(width*1.27,.43,width*1.21),_frame)
			if j%2==0:_fittings.box(upper+Vector3.DOWN*.31,Vector3(width*1.03,.13,width*.98),_accent)
	elif drop>7.1:
		var knee := base.lerp(head, .47)
		_fittings.strut(base,knee,Vector2(1.04,1.12),_stone)
		_fittings.box(knee,Vector3(1.04,.68,1.17),_stone)
		_fittings.strut(knee-Vector3.UP*.15,head,Vector2(.53,.58),_frame)
	else:
		_fittings.strut(base,head,Vector2(.42,.48),_frame)
	_fittings.box(head+Vector3.DOWN*.16,Vector3(.58,.22,.58),_accent)
	if ordinal%2==0:
		_fittings.foot_socket(base, (head-base).normalized(), .56, _stone)
	return foot


func _bents() -> void:
	var last := 0
	for i in range(1,_center.size()):
		if i>1 and _center[i].distance_to(_center[last]) < 4.2 and i<_center.size()-2: continue
		last=i
		var left := _center[i]-_side[i]*(_width[i]-.34)+Vector3.DOWN*.56
		var right := _center[i]+_side[i]*(_width[i]-.34)+Vector3.DOWN*.56
		var near := mini(i+1,_center.size()-1)
		var inland := _center[near]-_center[maxi(i-1,0)]
		inland.y = 0.
		inland = inland.normalized()
		_fittings.strut(left,right,Vector2(.38,.39),_frame)
		var lf := _seat(left,inland,i)
		var rf := _seat(right,inland,i+1)
		if _width[i]>4.1: _seat((left+right)*.5,inland,i)
		if minf(left.y-lf.y,right.y-rf.y)>1.6:
			_fittings.strut(left+Vector3.DOWN*.2,right.lerp(rf,.39),Vector2(.22,.23),_timber)
			_fittings.strut(right+Vector3.DOWN*.38,left.lerp(lf,.39),Vector2(.22,.23),_frame)


func _details() -> void:
	for i in range(2,_center.size()-1):
		if i%3!=2: continue
		for s: float in [-1.,1.]:
			if s==_exit_side and i==2: continue
			var p: Vector3 = _edge(i,s)-_side[i]*s*.29
			var h := 1.29 if _gloom else 1.53
			_fittings.box(p+Vector3.UP*h*.5,Vector3(.18,h,.18),_frame)
			_fittings.box(p+Vector3.UP*h,Vector3(.36,.09,.36),_accent)
			_fittings.box(p+Vector3.UP*(h+.158),Vector3(.23,.235,.23),_lamp)
			_fittings.box(p+Vector3.UP*(h+.304),Vector3(.36,.085,.34),_accent)
			_fittings.round_piece(p+Vector3.UP*(h+.365),.104,.05,_accent,.46)
			if not _gloom:
				_fittings.box(p+Vector3.UP*(h+.407),Vector3(.19,.033,.19),_powder)
	for s: float in [-1.,1.]:
		if s == _exit_side: continue
		var p: Vector3 = _center[2]+Vector3(s*(PORT_HALF-.92),0.,-.36)
		# Keep the 5-seat transfer and moving wildlife clear of parcels.
		_fittings.crate(p,.64,"jade" if _gloom else "cloth")
		if _gloom:
			_fittings.round_piece(p+Vector3(s*.12,.28,-.82),.32,.52,_stone,.93)
			# Faceted jade casts a green glow from a mined, shallow stone socket.
			for j in 3:
				var jewel:=p+Vector3(s*(.12+float(j)*.12),.22+float(j)*.04,-.82+.1*sin(j))
				_fittings.round_piece(jewel,.12,.46-float(j)*.052,_accent,0.0,Basis(Vector3.FORWARD,.24*sin(j*2.1)))
		else:
			for j in 4:
				_fittings.round_piece(p+Vector3(s*(.32+.075*j),.04,-.83-j*.22),.22,.10,_powder,.64)
