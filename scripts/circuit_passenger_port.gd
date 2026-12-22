extends Node3D
## Two passenger architecture packages. Local +Z is the unobstructed air side.
## Origin is the ferry saddle center; a standard 6 x 5 saddle ends at z = -2.5.
const ART := preload("res://scripts/dock_harbor_art.gd")
const ROCK := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const HALF_W := 10.5
const APRON_EDGE := -2.74
const BACK := -19.35
const PATH_Z := -23.2
const GATE_W := 7.1

var _terrain: Node
var _body: StaticBody3D
var _a: Node3D
var _foundation: Material
var _wood: Material
var _dark: Material
var _stone: Material
var _snow: Material
var _jade: Material
var _metal: Material
var _paper: Material
var _trim: Material
var _bear: bool
var _landing := Vector3.ZERO
var _path := Vector3.ZERO
var footing_seats: Array[Vector3] = []

## Landing and saddle tops normally share a Y so boarding has no step. When
## path_ground is supplied, it gives the final vestibule path height only.
func build(terrain: Node, saddle: Vector3, landing: Vector3, yaw: float, region: StringName, path_ground := INF) -> Node3D:
	_terrain = terrain
	_bear = region == &"bear_east"
	name = "BearEastPassengerPort" if _bear else "LanternRidgePassengerPort"
	position = saddle
	rotation.y = yaw
	_landing = transform.affine_inverse() * landing
	_path = Vector3(0., 0. if is_inf(path_ground) else path_ground-saddle.y, PATH_Z)
	# Bear uses a continuous elevated stone concourse, not a dip into the soil.
	if _bear: _path.y = 0.
	if absf(_path.y)>1.05: _path.y = clampf(_path.y,-1.05,1.05)
	assert(absf(_landing.y) <= .26 and absf(_landing.x) < 4.0 and _landing.z < -3.55 and _landing.z > -10.4, "Passenger apron must contain the supplied landing")
	_materials()
	_body = StaticBody3D.new()
	_body.name = "WalkablePort"
	add_child(_body)
	_a = ART.new()
	_a.timber = _wood
	_a.dark_timber = _dark
	add_child(_a)
	_apron()
	_footings()
	_side_shelter()
	_secondary()
	_perimeter_snow()
	_fittings()
	_a.flush("RegionalPortJoinery")
	return self


func path_anchor() -> Vector3:
	return global_transform * _path if is_inside_tree() else transform * _path


func landing_point() -> Vector3:
	return global_transform * _landing if is_inside_tree() else transform * _landing


func _materials() -> void:
	_wood = Mats.snowy(Mats.wood_texture(), .94, .06, Color("#c6b4a3") if _bear else Color("#c38c68"), false, .88, .73)
	_dark = Mats.snowy(Mats.wood_texture(), .88, .02, Color("#635650") if _bear else Color("#754934"), false, .92, .77)
	_stone = Mats.snowy(ROCK, .67, .20, Color("#8d9698") if _bear else Color("#a3a399"), true, .94, .91)
	_foundation = Mats.snowy(ROCK, .62, .04, Color("#686b6b"), true, .97, .89)
	_snow = Mats.world_powder_shell()
	_jade = Mats.roof("grey" if _bear else "green")
	_metal = ART._finish(Color("#413a37"), .55, .40)
	_trim = ART._finish(Color("#9a7951") if _bear else Color("#b77c48"), .53, .32)
	_paper = Mats.paper(.88)


func _slab(center: Vector3, dimensions: Vector3, label: String, axes := Basis.IDENTITY) -> void:
	var sh := BoxShape3D.new()
	sh.size = dimensions
	var col := CollisionShape3D.new()
	col.name = label
	col.shape = sh
	col.transform = Transform3D(axes,center)
	_body.add_child(col)


func _apron() -> void:
	var depth := APRON_EDGE-BACK
	var zmid := (APRON_EDGE+BACK)*.5
	_slab(Vector3(0.,-.24,zmid),Vector3(HALF_W*2.,.48,depth),"PassengerDeck")
	_a.box(Vector3(0.,-.41,zmid),Vector3(HALF_W*2.,.56,depth),_foundation)
	# Alternating staggered board joints, not a repeated single plank strip.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5497 if _bear else 3182
	var n := 44
	for row in n:
		var z := lerpf(BACK,APRON_EDGE,(float(row)+.5)/n)
		var dz := depth/n-.014
		var joints := [-HALF_W,-5.65+rng.randf_range(-.55,.55),rng.randf_range(-.48,.48),5.15+rng.randf_range(-.58,.58),HALF_W]
		for j in joints.size()-1:
			var lx: float = joints[j]
			var rx: float = joints[j+1]
			_a.box(Vector3((lx+rx)*.5,-.055,z),Vector3(rx-lx-.016,.11,dz),_wood if rng.randf()>.20 else _dark)
	# Lightly raised graphic made of bronze strips, no collision surprise.
	for x in [-2.8,2.8]:
		_a.box(Vector3(x,.009,-5.4),Vector3(.045,.012,4.5),_trim)
	_a.box(Vector3(0.,.009,-7.62),Vector3(5.6,.012,.045),_trim)
	for x in [-5.0,5.0]:
		_a.box(Vector3(x,.014,-3.25),Vector3(1.7,.025,.55),_trim)
	# Boarding nose stays no closer than z=-2.74. The other edges are guarded.
	for s: float in [-1.,1.]:
		_guard(Vector3(s*GATE_W*.5,0.,APRON_EDGE-.10),Vector3(s*(HALF_W-.15),0.,APRON_EDGE-.10))
		_guard(Vector3(s*(HALF_W-.15),0.,APRON_EDGE-.12),Vector3(s*(HALF_W-.15),0.,BACK+.12))
		_guard(Vector3(s*(HALF_W-.15),0.,BACK+.10),Vector3(s*2.78,0.,BACK+.10))
		for i in 11:
			var z := lerpf(BACK+.37, APRON_EDGE-.28, i/10.)
			var x := s*(HALF_W-.36)
			_a.box(Vector3(x,.018,z),Vector3(.46,.035,.4+.19*sin(i*1.81)),_snow)
	# Wide closed joist fascia and a ramp with a matching actual collision.
	for z in [APRON_EDGE-.21,BACK+.24]:
		_a.box(Vector3(0.,-.22,z),Vector3(HALF_W*2.,.50,.36),_dark)
	var start := Vector3(0.,0.,BACK+.12)
	var span := _path-start
	var right := Vector3.RIGHT
	var fwd := -span.normalized()
	var axes := Basis(right,fwd.cross(right).normalized(),fwd)
	var mid := (start+_path)*.5-axes.y*.16
	_slab(mid,Vector3(5.45,.32,span.length()),"TrailTieInRamp",axes)
	_a.box(mid,Vector3(5.45,.32,span.length()),_stone,axes)
	# Flagstones laid flat to the ramp; call attention with real edge lantern posts.
	for i in 7:
		var c := start.lerp(_path,(float(i)+.5)/7.0)
		for s: float in [-1.,1.]:
			_a.box(c+Vector3(s*1.34,-.025,0),Vector3(2.64,.068,span.length()/7.0-.020),_stone,axes)
	var rise := minf(_path.y,0.)
	for s: float in [-1.,1.]:
		_a.box(Vector3(s*2.56,rise+.07,(_path.z+BACK)*.5),Vector3(.24,.36,span.length()),_dark,axes)


func _guard(a: Vector3, b: Vector3) -> void:
	var d := b-a
	var l := d.length()
	var basis_ := Basis.looking_at(d,Vector3.UP)
	var center := (a+b)*.5
	_slab(center+Vector3.UP*.49, Vector3(.18,.98,l),"SolidRailing",basis_)
	_a.strut(a+Vector3.UP*.96,b+Vector3.UP*.96,Vector2(.18,.15),_dark)
	_a.strut(a+Vector3.UP*.32,b+Vector3.UP*.32,Vector2(.105,.12),_dark)
	var count := maxi(2,ceili(l/1.58))
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		_a.box(p+Vector3.UP*.52,Vector3(.195,1.04,.195),_wood)
		_a.box(p+Vector3.UP*1.055,Vector3(.245,.09,.245),_trim)
		if i%2==0:
			_a.box(p+Vector3.UP*1.115,Vector3(.23,.031,.23),_snow)


func _surface_height(local: Vector3) -> float:
	if not is_instance_valid(_terrain): return 0.0
	var at := transform * local
	if _terrain.has_method("land_face_y"):
		return float(_terrain.call("land_face_y",at.x,at.z))-position.y
	if _terrain.has_method("ground_y"):
		return float(_terrain.call("ground_y",at.x,at.z))-position.y
	return 0.0


func _footings() -> void:
	# Port and ramp join actual terrain, rather than a side skirt ending
	# midair. Bents stop underground even when the rim overhangs steep land.
	for z in [APRON_EDGE-.75,-7.8,-13.75,BACK+.90]:
		var span: Array[Vector3] = []
		var feet: Array[Vector3] = []
		for x in [-8.85,-2.40,3.2,8.85]:
			var top := Vector3(x,-.72,z)
			var floor := _surface_height(top)
			var foot := Vector3(x,minf(floor-.85,-1.32),z)
			# At the outer sheer bents use a sloped masonry pier keyed into
			# the inland face, not a sixty-metre matchstick to the ravine.
			if floor < -11.5:
				_masonry_buttress(top)
				continue
			# Skip visible uprights fully within native soil.
			footing_seats.append(transform*foot)
			if floor >= -.76: continue
			span.append(top)
			feet.append(foot)
			var sock := foot+Vector3.UP*.88
			_a.box(sock,Vector3(1.04,1.68,1.08),_foundation)
			var beam_foot := foot+Vector3.UP*.35
			_a.strut(top,beam_foot,Vector2(.39,.43),_dark)
			_a.box(top-Vector3.UP*.32,Vector3(.50,.25,.50),_metal)
		for i in span.size()-1:
			var a := span[i];var b := span[i+1]
			var lo := maxf(feet[i].y,feet[i+1].y)
			if minf(a.y,b.y)-lo>1.18:
				_a.strut(a-Vector3.UP*.32,Vector3(b.x,lerpf(lo,b.y,.36),b.z),Vector2(.22,.23),_dark)
				_a.strut(b-Vector3.UP*.34,Vector3(a.x,lerpf(lo,a.y,.36),a.z),Vector2(.19,.23),_wood)
	_a.box(Vector3(0.,-.87,-11.05),Vector3(19.6,.34,.38),_dark)
	for s:float in [-1.,1.]:
		for z in [-21.55,-23.03]:
			var top := Vector3(s*2.15,lerpf(0.,_path.y,inverse_lerp(BACK,_path.z,z))-.28,z)
			var floor := _surface_height(top)
			if floor < top.y-.14:
				var foot := Vector3(top.x,floor-.40,z)
				footing_seats.append(transform*foot)
				_a.strut(top,foot,Vector2(.58,.58),_foundation)


func _masonry_buttress(top: Vector3) -> void:
	var foot:=Vector3(top.x,0.,top.z-5.35)
	for dz in [7.25,9.2,11.15]:
		var option:=Vector3(top.x,0.,top.z-float(dz))
		if _surface_height(option)>_surface_height(foot)+1.7: foot=option
	var g:=_surface_height(foot)
	foot.y=minf(g-1.0,top.y-1.5)
	footing_seats.append(transform*foot)
	var tone: Material = _stone if _bear else _foundation
	var h:=top.distance_to(foot)
	var axis:=(top-foot).normalized()
	var right:=Vector3.RIGHT
	var fwd:=right.cross(axis).normalized()
	var axes:=Basis(right,axis,fwd)
	_a.box(foot.lerp(top,.50),Vector3(1.46,h,1.68),tone,axes)
	var length:=ceili(h/1.20)
	for i in length:
		var t:=(i+.5)/length
		var w:=lerpf(2.55,1.54,t)
		_a.box(foot.lerp(top,t),Vector3(w,h/length*.975,w*1.05),tone,axes)
	for t:float in [.11,.47,.82]:
		var w:=lerpf(2.55,1.54,t)
		_a.box(foot.lerp(top,t),Vector3(w+.15,.125,w*1.05+.13),_foundation,axes)
	_a.box(top+Vector3.UP*.08,Vector3(2.16,.21,2.34),_stone)


func _side_shelter() -> void:
	var sign_: float = -1. if _bear else 1.
	var c := Vector3(sign_*6.63,0.,-13.35)
	var w := 5.56
	var d := 7.10
	var roof_h := 3.25 if _bear else 3.85
	for x in [-w*.5,w*.5]:
		for z in [-d*.5,d*.5]:
			var p := c+Vector3(x,0,z)
			_a.box(p+Vector3.UP*.23,Vector3(.64,.46,.64),_stone)
			_a.box(p+Vector3.UP*(roof_h*.5),Vector3(.32,roof_h,.32),_dark)
			_slab(p+Vector3.UP*(roof_h*.5),Vector3(.34,roof_h,.34),"ShelterColumn")
			_a.box(p+Vector3.UP*(roof_h-.38),Vector3(.51,.22,.46),_trim)
	for z in [-d*.5,d*.5]:
		_a.box(c+Vector3(0.,roof_h-.29,z),Vector3(w+.23,.29,.31),_dark)
	for x in [-w*.5,w*.5]:
		_a.box(c+Vector3(x,roof_h-.29,0.),Vector3(.31,.29,d+.26),_dark)
	# A layered wind wall on the outer wall and uphill corner. The
	# center aisle and all approaches stay open. Warm clerestory slots.
	for wall in [[Vector3(sign_*w*.5,1.4,0),Vector3(.27,2.8,d)],
			[Vector3(0,1.26,-d*.5),Vector3(w,2.52,.22)]]:
		var at: Vector3 = c+wall[0]
		var dim_: Vector3 = wall[1]
		_slab(at,dim_,"WindScreen")
		var sock_h:=1.34 if _bear else .60
		_a.box(at-Vector3.UP*(dim_.y*.5-sock_h*.50),Vector3(dim_.x,sock_h,dim_.z),_stone)
		_a.box(at+Vector3.UP*(sock_h*.50),Vector3(dim_.x,dim_.y-sock_h,dim_.z),_dark if _bear else _wood)
		if _bear:
			# Real uneven slate courses visually weather the wind shelter;
			# these are separate blocks whose shadows reveal actual depth.
			var along:=Vector3.RIGHT if dim_.x>.3 else Vector3.BACK
			var inset:Vector3 = Vector3(0.,0.,.022) if dim_.x>.3 else Vector3(-sign_*.028,0.,0.)
			var run := maxf(dim_.x,dim_.z)
			var n:=ceili(run/.79)
			for row in 4:
				for index in n:
					var s:=lerpf(-run*.5,run*.5,(index+.5)/float(n))
					s += .11*sin(row*2.+index*1.25)
					var p:=at+along*s+Vector3.UP*(-dim_.y*.5+.167+row*.329)+inset
					var w_:=run/n-.046
					var block:=Vector3(w_,.302,dim_.z+.06) if dim_.x>.3 else Vector3(dim_.x+.06,.302,w_)
					_a.box(p,block,_stone if (index+row)%3 else _foundation)
		if dim_.x>.3:
			for xx in [-1.81,-.9,0.,.9,1.81]:
				var y_:=1.92 if _bear else 1.86
				var wh:=Vector2(.62,.26) if _bear else Vector2(.70,.48)
				_a.box(c+Vector3(xx,y_,-d*.5+.117),Vector3(wh.x,wh.y,.033),_paper)
				for b in [-.19,0.,.19]:
					_a.box(c+Vector3(xx+b,y_,-d*.5+.147),Vector3(.043,wh.y,.046),_dark)
				if not _bear:
					_a.box(c+Vector3(xx,y_,-d*.5+.151),Vector3(wh.x,.031,.043),_dark)
	# Bench and floor rug on the protected side; authentic bevel-edged freight
	# bench. No decorations in the center arrival lanes.
	var bench := c+Vector3(sign_*1.8,.54,-.25)
	_a.box(bench,Vector3(.79,.19,4.32),_wood)
	for z in [-1.74,1.74]:
		_a.box(bench+Vector3(0,-.29,z),Vector3(.34,.55,.36),_stone)
	_slab(bench-Vector3.UP*.19,Vector3(.80,.56,4.33),"WaitingBench")
	_roof(c,w*.5+.64,d*.5+.65,roof_h)
	# Sign above the open waiting face.
	var caption := "BEAR RIDGE  ·  SKY POST" if _bear else "LANTERN RIDGE  ·  SKY DOCK"
	var sign_at := c+Vector3(0.,roof_h-.57,d*.5+.19)
	_a.box(sign_at,Vector3(4.85,.58,.15),_dark)
	_a.box(sign_at-Vector3.UP*.258+Vector3(0,0,.08),Vector3(4.70,.041,.025),_trim)
	var l := Label3D.new()
	l.name = "PortName"
	l.text = caption
	l.font_size = 48
	l.pixel_size = .0070
	l.modulate = Color("#f4dcb6")
	l.position = sign_at+Vector3(0.,0.,.089)
	add_child(l)
	for x in [-2.02,2.02]:
		_lantern(c+Vector3(x,roof_h-.90,d*.5+.26), .31 if _bear else .36, true)


func _roof(c: Vector3, hw: float, hd: float, y: float) -> void:
	var rise := .92 if _bear else 1.43
	var curl := .18 if _bear else .58
	var ridge := hd*.52
	var edges := [[Vector3(-hw,0,-hd),Vector3(-hw,0,hd),Vector3(0,0,-ridge),Vector3(0,0,ridge)],
		[Vector3(hw,0,hd),Vector3(hw,0,-hd),Vector3(0,0,ridge),Vector3(0,0,-ridge)],
		[Vector3(-hw,0,hd),Vector3(hw,0,hd),Vector3(0,0,ridge),Vector3(0,0,ridge)],
		[Vector3(hw,0,-hd),Vector3(-hw,0,-hd),Vector3(0,0,-ridge),Vector3(0,0,-ridge)]]
	var tile := SurfaceTool.new()
	var underside := SurfaceTool.new()
	tile.begin(Mesh.PRIMITIVE_TRIANGLES)
	underside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patch := SurfaceTool.new()
	patch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in edges:
		var sample := func(u:float,v:float):
			var e: Vector3 = f[0].lerp(f[1],u)
			var r: Vector3 = f[2].lerp(f[3],u)
			var p := e.lerp(r,v)
			p.y = y+rise*pow(v,1.58)+curl*pow(absf(2.*u-1.),4.2)*pow(1.-v,2.3)
			return c+p
		var cols := ceili((f[1]-f[0]).length()/.37)
		var rows := 10
		for i in cols:
			var u := float(i)/cols
			var u1 := float(i+1)/cols
			var m := (u+u1)*.5
			_a.strut(sample.call(u,.018),sample.call(u1,.018),Vector2(.14,.17),_dark)
			var e0: Vector3 = sample.call(m,.012)
			var e1: Vector3 = sample.call(m,.22)
			_a.strut(e0+Vector3.UP*.036,e1+Vector3.UP*.036,Vector2(.15,.10),_jade)
			for j in rows:
				var v := float(j)/rows
				var v1 := float(j+1)/rows
				var a: Vector3 = sample.call(u,v)
				var b: Vector3 = sample.call(u1,v)
				var cc: Vector3 = sample.call(u1,v1)
				var d: Vector3 = sample.call(u,v1)
				for tri: Array in [[a,b,cc],[a,cc,d]]:
					var n: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0])
					if n.length_squared()<.000001:continue
					if n.y<0.:tri.reverse()
					for p:Vector3 in tri:
						tile.set_uv(Vector2(p.x,p.z)*.49)
						tile.add_vertex(p)
					for k:int in [0,2,1]:
						var p:Vector3=tri[k]-Vector3.UP*.105
						underside.set_uv(Vector2(p.x,p.z)*.58)
						underside.add_vertex(p)
					var edge := .63+.21*sin(8.6*m+float(j)*.24+(2.8 if _bear else 1.3))
					if v > edge or (_bear and v>.34 and u>.65 and u<.89):
						for p:Vector3 in tri:
							patch.set_uv(Vector2(p.x,p.z)*.52)
							patch.add_vertex(p+Vector3.UP*.043)
		tile.set_smooth_group(0)
	_a.strut(c+Vector3(0,y+rise+.07,-ridge-.16),c+Vector3(0,y+rise+.07,ridge+.16),Vector2(.20,.23),_jade)
	for s:float in [-1.,1.]:
		_a.strut(c+Vector3(0,y+rise+.11,s*ridge),c+Vector3(0,y+rise+.30,s*(ridge+.35)),Vector2(.17,.17),_trim)
	_surface(tile,_jade,"CurvedHippedTile")
	_surface(underside,_dark,"HandJoinedTimberSoffit")
	_surface(patch,_snow,"RoofSnowDrifts")


func _surface(st: SurfaceTool, mat: Material, label: String) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.material_override = mat
	add_child(mesh)


func _lantern(at: Vector3, r: float, hang := false) -> void:
	if hang:
		_a.strut(at+Vector3.UP*.21,at+Vector3.UP*.73,Vector2(.035,.035),_metal)
	_a.round_piece(at,r,.43,_paper,1.00)
	_a.round_piece(at+Vector3.UP*.246,r*.98,.066,_metal,.83)
	_a.round_piece(at-Vector3.UP*.229,r*.86,.072,_metal,.96)
	for i in 8:
		var a := TAU*i/8.
		var o := Vector3(cos(a),0,sin(a))*r
		_a.strut(at+o-Vector3.UP*.216,at+o+Vector3.UP*.215,Vector2(.028,.026),_dark)


func _fittings() -> void:
	for side:float in [-1.,1.]:
		var p := Vector3(side*4.30,0.,-3.33)
		_a.mooring(p,2)
		_a.box(Vector3(side*3.25,.59,-18.42),Vector3(.23,1.18,.23),_dark)
		_lantern(Vector3(side*3.25,1.46,-18.42),.245)
	var sign_:float = 1. if _bear else -1.
	for i in 4:
		var x := sign_*(7.25+1.55*sin(i*.76))
		var p := Vector3(x,0.,-5.85-i*.84)
		_a.crate(p,.78+.17*(i%3),"jade" if _bear else "honey")
	for i in 3:
		var p := Vector3(sign_*(8.32+.38*sin(i)),.50,-9.75+i*.86)
		_a.round_piece(p,.33,.84,_wood,.85)
		_a.round_piece(p-Vector3.UP*.31,.34,.075,_metal,.96)
		_a.round_piece(p+Vector3.UP*.26,.32,.064,_metal,.94)
	_a.mast(Vector3(sign_*8.63,0.,-5.36),Color("#92524a") if _bear else Color("#3d8476"),.7 if _bear else 1.8)
	# An already existing regional dock fitting keeps the mast from being
	# the only visual cue. Imported decorative posts have no physics.
	if not _bear:
		_a.cloth_panel(Vector3(-9.65,.75,-6.90),Vector3(-9.65,.75,-9.45),.33,Color("#527c6b"))
		_a.cloth_panel(Vector3(-9.65,.75,-9.63),Vector3(-9.65,.75,-11.21),.28,Color("#87483b"))
	else:
		var rope_mat:=ART.laid_rope_finish()
		_a.laid_rope(Vector3(9.94,.48,-9.),Vector3(9.94,.48,-11.65),.039,.19,rope_mat)
		_a.laid_rope(Vector3(9.94,.48,-11.65),Vector3(9.94,.48,-14.12),.039,.16,rope_mat)

## The second service bay is visually/dimensionally different at each
## port. Keep all architecture outside x=±4.65. All collision is authored,
## so the open center and passenger landing rectangle remain uninterrupted.
func _secondary() -> void:
	var s:float = 1. if _bear else -1.
	var c := Vector3(s*7.50,0.,-14.43 if _bear else -14.66)
	var width := 4.30 if _bear else 4.23
	var depth := 5.98 if _bear else 4.95
	var height_ := 2.63 if _bear else 2.71
	var plinth := .15 if _bear else .12
	_a.box(c+Vector3(0.,plinth*.5,0.),Vector3(width+.20,plinth,depth+.12),_stone)
	_slab(c+Vector3(0.,plinth*.5,0.),Vector3(width+.20,plinth,depth+.12),"ServiceAnnexThreshold")
	for a:float in [-1.,1.]:
		for b:float in [-1.,1.]:
			var p:=c+Vector3(a*width*.48,0.,b*depth*.48)
			var h:=height_+(.86 if _bear else .64) if a==s else height_+.12
			_a.box(p+Vector3.UP*.16,Vector3(.38,.33,.38),_stone)
			_a.box(p+Vector3.UP*(h*.5),Vector3(.23,h,.24),_dark)
			_slab(p+Vector3.UP*(h*.5),Vector3(.24,h,.25),"AnnexPost")
			_a.box(p+Vector3.UP*(h-.12),Vector3(.37,.17,.37),_wood)
	var rear:=c+Vector3(s*width*.47,1.08,0.)
	_a.box(rear,Vector3(.21,2.17,depth),_stone if _bear else _wood)
	_slab(rear,Vector3(.24,2.17,depth),"AnnexRetainingBack")
	var end:=c+Vector3(0,1.08,-depth*.49)
	_a.box(end,Vector3(width,2.17,.20),_stone if _bear else _wood)
	_slab(end,Vector3(width,2.17,.21),"AnnexReturn")
	# Lean-to projects toward the aisle, visually dividing the apron.
	# Tilted courses use independent texture directions, with a raked
	# counterface and weathered stone at the cold expedition station.
	var roof := Mats.roof("grey" if _bear else "red")
	var half := width*.5+.33
	var front := c+Vector3(-s*half,height_+.085,0.)
	var back := c+Vector3(s*half,height_+.95 if _bear else height_+.72,0.)
	var cross:=back-front
	var along:=Vector3(0,0,-s)
	var f := cross.normalized()
	var axes := Basis(f,along.cross(f),along)
	_a.box((front+back)*.5,Vector3(cross.length()+.07,.102,depth+1.01),roof,axes)
	_a.box(front-Vector3.UP*.075,Vector3(.21,.20,depth+1.06),_dark)
	_a.box(back-Vector3.UP*.14,Vector3(.27,.25,depth+.65),_dark)
	for edge:float in [-1.,1.]:
		var z := edge*(depth*.5+.48)
		_a.strut(front+Vector3(0.,-.08,z),back+Vector3(0.,-.08,z),Vector2(.18,.15),_dark)
	# Raised rear framing joins the roof to the masonry or timber back.
	for j in 7:
		var zp:=lerpf(-depth*.46,depth*.46,j/6.)
		_a.strut(rear+Vector3(0,1.08,zp),back+Vector3(-s*.13,-.22,zp),Vector2(.069,.078),_wood)
	for i in ceili((depth+.92)/.27):
		var z := -depth*.5-.42+(i+.5)*.27
		_a.strut(front+Vector3(0,.045,z),back+Vector3(0,.045,z),Vector2(.092,.086),roof)
	for index in 7:
		var z := lerpf(-depth*.49,depth*.49,index/6.)
		_a.strut(front+Vector3(0,-.13,z),back+Vector3(0,-.10,z),Vector2(.13,.13),_dark)
		var t:=.54+sin(index*2.0)*.15
		var p:=front.lerp(back,t*.5+.45)+Vector3(0,.078,z)
		_a.box(p,Vector3(cross.length()*(.28+.12*sin(index*1.77)),.044,.36+.11*sin(index*2.1)),_snow,axes)
	if _bear:
		# Climber's cold-weather depot: split stone cheeks, strapped
		# chests, burnished iron and a low ridge lantern under the lintel.
		for z in [-1.79,-.78,.26,1.27]:
			var p:=c+Vector3(-s*.75,.0,z)
			_a.crate(p+Vector3.UP*.16,1.18,"jade" if z<-.3 else "")
			_a.box(p+Vector3.UP*.72,Vector3(.89,.16,.60),_dark)
			for k:float in [-1.,1.]:
				_a.box(p+Vector3(k*.31,.81,0.),Vector3(.074,.047,.64),_trim)
		for k:float in [-1.,1.]:
			var p:=front+Vector3(s*.14,-1.32,k*(depth*.5-.37))
			_a.box(p,Vector3(.44,2.57,.53),_foundation)
		_lantern(front+Vector3(s*.14,-.69,depth*.33),.26,true)
		_annex_sign("RIDGE SUPPLIES",front+Vector3(-s*.125,-.31,-.31),-s,.0061)
		# Locked winter stores for the visual storytelling. Keep the
		# stock along the post line so the side lane remains walkable.
		_a.box(c+Vector3(-s*.92,.94,-1.54),Vector3(.83,.15,1.76),_wood)
	else:
		# Tea and tickets: open stall, shelves, jars, hanging honey-bronze
		# lanterns and painted window panels on the quieter cargo side.
		var bar:=c+Vector3(-s*1.73,.86,.39)
		_a.box(bar-Vector3.UP*.25,Vector3(.52,.84,3.49),_wood)
		_slab(bar-Vector3.UP*.25,Vector3(.55,.86,3.49),"TicketCounter")
		_a.box(bar+Vector3.UP*.22,Vector3(.81,.13,3.74),_dark)
		for i in 7:
			var at:=bar+Vector3(s*.18,.35,-1.52+i*.44)
			_a.round_piece(at,.12+.033*sin(i*1.91),.21+.04*(i%3),_trim,.84)
			_a.round_piece(at+Vector3.UP*.122,.116,.052,_dark,.92)
		for h:float in [.63,1.20,1.79]:
			_a.box(c+Vector3(s*1.62,h,-.42),Vector3(.72,.12,3.15),_dark)
		for i in 5:
			var at:=c+Vector3(s*1.53,1.39,-1.42+i*.57)
			_a.round_piece(at,.133,.24,_paper,.85)
			_a.round_piece(at+Vector3.UP*.124,.14,.066,_trim,.93)
		_annex_sign("WARM TEA  ·  TICKETS",front+Vector3(-s*.12,-.315,-.25),-s,.0063)
		_lantern(front+Vector3(s*.15,-.63,1.64),.28,true)
		_lantern(front+Vector3(s*.15,-.63,-1.75),.28,true)
		var bell_at:=c+Vector3(-s*1.48,1.96,depth*.53)
		_a.strut(bell_at+Vector3.UP*.15,bell_at+Vector3.UP*.68,Vector2(.032,.032),_metal)
		_a.round_piece(bell_at,.22,.27,_trim,.63)
		_a.round_piece(bell_at-Vector3.UP*.167,.053,.105,_dark)


func _annex_sign(caption:String,at:Vector3,facing:float,pixels:float)->void:
	_a.box(at,Vector3(.13,.45,3.34),_dark)
	var label_:Label3D=Label3D.new()
	label_.text=caption
	label_.font_size=42
	label_.pixel_size=pixels
	label_.modulate=Color("#f2d4a1")
	label_.position=at+Vector3(facing*.075,0.,0.)
	label_.rotation.y=facing*PI*.5
	add_child(label_)


func _perimeter_snow() -> void:
	# Compact snow at the sheltered board edge; material/geometry provide
	# natural asymmetry without placing physics obstructions in walk lanes.
	var drift:=SurfaceTool.new()
	drift.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		for i in 5:
			var c:=Vector2(side*(10.1-.17*sin(i*2.1)), -4.35-i*3.01)
			var spread:=Vector2(.52+.20*cos(i*1.91),1.13+.47*sin(i*2.72))
			var height_:=.115+.045*sin(i*1.48)+(.06 if _bear else 0.)
			var vtx:=func(x:float,z:float):
				var p:=c+Vector2(x*spread.x,z*spread.y)
				var edge:=clampf(1.-(x*x+z*z)*.77,0.,1.)
				return Vector3(p.x,.012+height_*pow(edge,1.46),p.y)
			for u in 8:
				for v in 9:
					var x0:float=lerpf(-1.15,1.15,u/8.)
					var z0:float=lerpf(-1.18,1.18,v/9.)
					var x1:float=lerpf(-1.15,1.15,(u+1.)/8.)
					var z1:float=lerpf(-1.18,1.18,(v+1.)/9.)
					for p:Vector3 in [vtx.call(x0,z0),vtx.call(x1,z0),vtx.call(x1,z1),vtx.call(x0,z0),vtx.call(x1,z1),vtx.call(x0,z1)]:
						if absf(p.x)>HALF_W-.03:
							p.x=side*(HALF_W-.03)
						drift.set_uv(Vector2(p.x,p.z)*.48)
						drift.add_vertex(p)
	_surface(drift,_snow,"WindPackedApronDrifts")
