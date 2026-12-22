extends Node3D
## Three-dock expedition silhouette, two service berths plus the unmodified
## ferry berth. Service markers are scenery, never boarding/arrival targets.
## North is world -Z. Connect from the real preexisting ramp inland only.
const ART := preload("res://scripts/dock_harbor_art.gd")
const ROCK := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const W := Vector3(19.,195.45,-946.2)
const E := Vector3(115.,204.7,-947.3)
const HALF := 13.2
const DEPTH := 9.5
const CONCOURSE_JUNCTION := Vector3(63.,205.5,-935.3)
const BAYS := [Vector3(19.,195.45,-960.2),Vector3(115.,204.7,-961.3)]

var _terrain: Node
var _frame: Node3D
var _body: StaticBody3D
var _stone: Material
var _caps: Material
var _wood: Material
var _warm: Material
var _edge: Material
var _iron: Material
var _roof: Material
var _snow: Material
var _glass: StandardMaterial3D
var footing_seats: Array[Vector3] = []
var walk_paths: Array[PackedVector3Array] = []


func build(terrain: Node, active_saddle: Vector3, active_path_anchor: Vector3) -> Node3D:
	name = "BearEastExpeditionHarbor"
	_terrain = terrain
	for mark: Vector3 in BAYS:
		assert(Vector2(mark.x,mark.z).distance_to(Vector2(active_saddle.x,active_saddle.z))>=40.)
	_stone = Mats.snowy(ROCK,.65,.10,Color("#687278"),true,.94,.82)
	_caps = Mats.snowy(ROCK,.94,.19,Color("#a09e8d"),true,.94,.82)
	_wood = Mats.snowy(Mats.wood_texture(),.86,.07,Color("#62564f"),false,.92,.72)
	_warm = Mats.snowy(Mats.wood_texture(),.87,.03,Color("#926b50"),false,.92,.72)
	_edge = ART._finish(Color("#923e34"),.73)
	_iron = ART._finish(Color("#38444b"),.69,.38)
	_roof = Mats.roof("grey")
	_snow = Mats.world_powder_shell()
	_glass = ART._finish(Color("#facc9b"),.66)
	_glass.emission_enabled = true
	_glass.emission = Color("#f8ad70")
	_glass.emission_energy_multiplier = 1.23
	_body = StaticBody3D.new()
	_body.name = "HarborPlazasAndRailings"
	add_child(_body)
	_frame = ART.new()
	_frame.timber = _warm
	_frame.dark_timber = _wood
	add_child(_frame)
	_plaza(W,BAYS[0],false)
	_plaza(E,BAYS[1],true)
	var entry := active_path_anchor + Vector3(0.,0.,-.16)
	# Overlap the port tread by 16cm, at the exact same height. No exposed cliff lip.
	var hinge := Vector3(65.,maxf(205.5,.47+_ground(Vector3(65.,0.,-939.7))),-939.7)
	_path(PackedVector3Array([entry,hinge,Vector3(65.,205.5,-938.95)]),4.5)
	# The native mountain road enters a recessed opening in the meeting
	# plaza. Its packed stone grade is continuous; no separate ramp or
	# duplicate floor collider overlaps the lower terrain.
	var w_gate := W+Vector3(0.,0.,DEPTH-.03)
	var e_gate := E+Vector3(0.,0.,DEPTH-.03)
	_path(PackedVector3Array([Vector3(58.6,205.5,-935.3),Vector3(58.,205.5,-933.3),Vector3(55.,204.82,-932.3),
		Vector3(43.,201.71,-931.4),Vector3(32.,197.6,-932.2),Vector3(24.,195.6,-934.0),w_gate]),5.25)
	_path(PackedVector3Array([Vector3(67.4,205.5,-935.3),Vector3(72.,207.7,-934.7),
		Vector3(82.,211.39,-933.6),Vector3(93.,207.3,-932.7),Vector3(105.,205.3,-933.8),e_gate]),5.25)
	_junction()
	_frame.flush("ExpeditionHarborBatchedStoneAndTimber")
	return self


func service_berths() -> PackedVector3Array:
	return PackedVector3Array(BAYS)


func _ground(at: Vector3) -> float:
	if is_instance_valid(_terrain) and _terrain.has_method("land_face_y"):
		return float(_terrain.call("land_face_y",at.x,at.z))
	if is_instance_valid(_terrain) and _terrain.has_method("ground_y"):
		return float(_terrain.call("ground_y",at.x,at.z))
	return at.y-6.


func _collision(p: Vector3,size: Vector3,label: String,axes := Basis.IDENTITY) -> void:
	var sh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	sh.name = label
	sh.shape = box
	sh.transform = Transform3D(axes,p)
	_body.add_child(sh)


func _plaza(at: Vector3, berth: Vector3, provision: bool) -> void:
	# Rectangular quay foundation, segmented carved stone coping, and pockets
	# of tracked grit rather than a single repetition across an empty slab.
	var width := HALF*2.
	var length := DEPTH*2.
	_frame.box(at+Vector3.DOWN*.57,Vector3(width,1.10,length),_stone)
	_collision(at+Vector3.DOWN*.51,Vector3(width,1.02,length),"SolidQuay")
	for i in 11:
		for j in 9:
			var x := (float(i)-5.)*width/11.
			var z := (float(j)-4.)*length/9.
			var y := -.024-.018*sin(float(i*5+j*6))
			_frame.box(at+Vector3(x,y,z),Vector3(width/11.-.045,.065,length/9.-.047),_caps)
	for s: float in [-1.,1.]:
		_guard(at+Vector3(s*(HALF-.22),0.,-DEPTH),at+Vector3(s*(HALF-.22),0.,DEPTH),true)
		_guard(at+Vector3(s*(HALF-.24),0.,DEPTH-.18),at+Vector3(s*3.13,0.,DEPTH-.18),true)
		_guard(at+Vector3(s*(HALF-.22),0.,-DEPTH+.19),at+Vector3(s*4.37,0.,-DEPTH+.19),true)
		for j in 5:
			var top := at+Vector3(s*(HALF-1.05),-.75,-8.+float(j)*4.0)
			_abutment(top,Vector3.BACK)
		_lantern(at+Vector3(s*4.56,0.,-8.56),2.1)
		_lantern(at+Vector3(s*12.1,0.,-.4),1.75)
	# A reserved mooring deck reads as a service bay, not a ride button.
	var access := at+Vector3(0.,0.,-DEPTH+.11)
	var platform := Vector3(berth.x,at.y,berth.z+.53)
	_span(access,platform,8.5)
	_guard(access+Vector3(4.11,0.,0.),platform+Vector3(4.11,0.,0.),false)
	_guard(access-Vector3(4.11,0.,0.),platform-Vector3(4.11,0.,0.),false)
	_frame.box(platform+Vector3(0.,-.55,0.),Vector3(9.6,.55,1.07),_wood)
	_abutment(access+Vector3(0.,-.50,-.28),Vector3.BACK)
	for x: float in [-3.82,3.82]:
		_frame.mooring(platform+Vector3(x,0.,.67),4)
		_frame.crate(platform+Vector3(x,0.,1.35),.77,"jade" if provision else "cloth")
	# Expedition base has snow-sheltered open frontage, useful tables, tools
	# and windbreaks; roof orientation and massing differ at the supply wing.
	var sgn := -1. if provision else 1.
	var lodge := at+Vector3(sgn*7.28,0.,2.04 if provision else 1.55)
	_lodge(lodge,provision)
	_crane(at+Vector3(-sgn*9.14,0.,-3.96),sgn)
	_banner(at+Vector3(-sgn*9.75,0.,5.8),provision)
	_mark(at+Vector3(0.,2.35,8.40),"SUPPLY PIER" if provision else "SURVEY PIER")
	for side:float in [-1.,1.]:
		for k in 8:
			var p := at+Vector3(side*(HALF-.67-.12*sin(k)),.055,-7.2+1.98*float(k))
			_frame.round_piece(p,.51+.19*sin(k*2.13),.15,_snow,.68)
	_frame.box(at+Vector3(-sgn*10.3,.10,3.2),Vector3(2.24,.18,2.54),_wood)
	for j in 5:
		var cargo := at+Vector3(-sgn*(8.18+float(j%2)*.94),0.,.78+floorf(float(j)*.5)*1.03)
		_frame.crate(cargo,.76+j*.075,"jade" if provision else "cloth")


func _abutment(top: Vector3,inland: Vector3) -> void:
	var foot := top
	var h := _ground(foot)
	for d:float in [3.,6.,9.,12.]:
		var p := top+inland*d
		var y := _ground(p)
		if y>h+d*.24 and y<top.y-1.5: foot=p;h=y
	if h>=top.y+.04: return
	foot.y = h-.82
	footing_seats.append(foot)
	var knee := top.lerp(foot,.62)
	_frame.strut(top,knee,Vector2(1.28,1.34),_stone)
	_frame.strut(knee,foot,Vector2(1.74,1.61),_stone)
	_frame.box(foot+Vector3.UP*.6,Vector3(2.0,1.30,1.64),_caps)
	_frame.box(top,Vector3(1.8,.71,1.42),_caps)


func _span(a: Vector3,b: Vector3,width: float,solid:=true) -> void:
	var dir := b-a
	var axes := Basis.looking_at(dir,Vector3.UP)
	var center := (a+b)*.5-axes.y*.25
	if solid:_collision(center,Vector3(width,.50,dir.length()+.078),"LinkedExpeditionWalkway",axes)
	_frame.box(center,Vector3(width,.50,dir.length()+.078),_wood,axes)
	var count := maxi(2,ceili(dir.length()/.63))
	for i in count:
		var p := a.lerp(b,(float(i)+.5)/float(count))-.026*axes.y
		_frame.box(p,Vector3(width-.09,.061,dir.length()/count-.018),_warm,axes)
		for s:float in [-1.,1.]:
			_frame.box(p+axes.x*s*(width*.5-.18)+axes.y*.041,Vector3(.23,.063,.51),_caps,axes)


func _junction() -> void:
	var p := CONCOURSE_JUNCTION
	# Leave an open south channel for the native road; the flat central
	# deck begins at the junction where the grade reaches its height.
	var north:=p+Vector3(0.,-.25,-1.875)
	_frame.box(north,Vector3(8.8,.50,3.75),_stone)
	_collision(north,Vector3(8.8,.50,3.75),"ThreeWayMeetingPlaza")
	for sign_:float in [-1.,1.]:
		var bank:=p+Vector3(sign_*3.65,-.25,1.875)
		_frame.box(bank,Vector3(1.50,.50,3.75),_stone)
		_collision(bank,Vector3(1.50,.50,3.75),"StoneJunctionWing")
		for i in 2:
			_frame.box(bank+Vector3((float(i)-.5)*.72,.232,0.),Vector3(.69,.057,3.62),_warm)
	for i in 12:
		_frame.box(north+Vector3((float(i)-5.5)*.72,.232,0.),Vector3(.69,.057,3.63),_warm)
	_guard(p+Vector3(-4.25,0.,3.63),p+Vector3(-2.4,0.,3.63),true)
	_guard(p+Vector3(2.4,0.,3.63),p+Vector3(4.25,0.,3.63),true)
	_guard(p+Vector3(-4.29,0.,-3.58),p+Vector3(-2.55,0.,-3.58),true)
	_lantern(p+Vector3(-3.86,0.,2.89),2.12)
	_lantern(p+Vector3(3.83,0.,2.89),2.12)
	for x:float in [-3.72,3.72]:
		_abutment(p+Vector3(x,-.45,2.87),Vector3.ZERO)


func _path(authored: PackedVector3Array,width: float) -> void:
	var samples := PackedVector3Array()
	for i in authored.size()-1:
		var a := authored[maxi(0,i-1)]
		var b := authored[i]
		var c := authored[i+1]
		var d := authored[mini(authored.size()-1,i+2)]
		var count := ceili(b.distance_to(c)/2.50)
		for j in count:
			var t := float(j)/float(count)
			var p := b.cubic_interpolate(c,a,d,t)
			p.y = lerpf(b.y,c.y,t)
			samples.append(p)
	samples.append(authored[-1])
	walk_paths.append(samples)
	_path_collision(samples,width)
	for i in samples.size()-1:
		var a := samples[i]
		var b := samples[i+1]
		_span(a,b,width,false)
		var m := (a+b)*.5
		var side := (b-a).cross(Vector3.UP).normalized()
		if i%3==0:
			for s:float in [-1.,1.]:
				_abutment(m+side*s*(width*.5-.52)+Vector3.DOWN*.46,Vector3.ZERO)
		if Vector2(m.x,m.z).distance_to(Vector2(CONCOURSE_JUNCTION.x,CONCOURSE_JUNCTION.z))<9.5: continue
		for s:float in [-1.,1.]:
			var delta := side*s*(width*.5-.12)
			_guard(a+delta,b+delta,false)
		if i%7==2: _lantern(m+side*(width*.5-.42),1.53)


## One welded, continuous tread collider along the curved walkway. Adjacent
## tilted plank boxes used to overlap at their exposed ends, producing tiny
## vertical faces that stopped the actual square Stiffles/Larry body uphill.
## This strip shares the same corners as the visible deck, with no interior
## end caps or overlapping ledges.
func _path_collision(samples:PackedVector3Array,width:float)->void:
	var left:=PackedVector3Array()
	var right:=PackedVector3Array()
	for i in samples.size():
		var a:=samples[maxi(0,i-1)]
		var b:=samples[mini(samples.size()-1,i+1)]
		var tangent:=Vector3(b.x-a.x,0.,b.z-a.z).normalized()
		var side:=tangent.cross(Vector3.UP)*width*.5
		left.append(samples[i]-side)
		right.append(samples[i]+side)
	var faces:=PackedVector3Array()
	for i in samples.size()-1:
		faces.append_array([left[i],right[i],left[i+1],right[i],right[i+1],left[i+1]])
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision=true
	var collider:=CollisionShape3D.new()
	collider.name="ContinuousExpeditionTread"
	collider.shape=shape
	_body.add_child(collider)


func _guard(a: Vector3,b: Vector3, masonry: bool) -> void:
	var len := a.distance_to(b)
	var y := .86 if masonry else .9
	var basis_ := Basis.looking_at(b-a,Vector3.UP)
	_collision((a+b)*.5+Vector3.UP*y*.49,Vector3(.143,y,len+.033),"SolidExpeditionRail",basis_)
	var top := y*.98
	_frame.strut(a+Vector3.UP*top,b+Vector3.UP*top,Vector2(.22,.14),_caps if masonry else _wood)
	_frame.strut(a+Vector3.UP*.32,b+Vector3.UP*.32,Vector2(.11,.15),_wood)
	var steps := maxi(1,ceili(len/1.9))
	for i in steps:
		var p := a.lerp(b,float(i)/float(steps))
		var w := .29 if masonry else .19
		_frame.box(p+Vector3.UP*.48,Vector3(w,1.01,w),_stone if masonry else _wood,basis_)
		_frame.box(p+Vector3.UP*1.008,Vector3(w+.09,.08,w+.09),_caps,basis_)
		if masonry and i%2==0:
			_frame.box(p+Vector3.UP*1.064,Vector3(w+.05,.032,w+.04),_snow,basis_)


func _lantern(p: Vector3,h: float) -> void:
	_frame.box(p+Vector3.UP*h*.47,Vector3(.15,h*.93,.15),_wood)
	_frame.box(p+Vector3.UP*(h-.06),Vector3(.54,.09,.39),_iron)
	_frame.round_piece(p+Vector3.UP*(h+.12),.174,.28,_glass,.87)
	_frame.round_piece(p+Vector3.UP*(h+.305),.237,.08,_iron,.68)
	_frame.round_piece(p+Vector3.UP*(h+.362),.13,.039,_snow,.72)


func _lodge(c: Vector3, provisioning: bool) -> void:
	var hw := 4.34 if provisioning else 4.08
	var hd := 3.86 if provisioning else 4.24
	_frame.box(c+Vector3.UP*.12,Vector3(hw*2.,.24,hd*2.),_stone)
	for x: float in [-hw+.25,hw-.25]:
		for z: float in [-hd+.24,0.,hd-.25]:
			_frame.box(c+Vector3(x,1.76,z),Vector3(.33,3.51,.33),_wood)
			_frame.box(c+Vector3(x,.25,z),Vector3(.50,.49,.48),_caps)
			_collision(c+Vector3(x,1.76,z),Vector3(.34,3.51,.34),"LodgeColumn")
	_frame.box(c+Vector3(0.,1.44,hd-.21),Vector3(hw*2.,2.87,.26),_warm)
	_frame.box(c+Vector3(hw-.21,1.38,0.),Vector3(.26,2.79,hd*2.),_wood)
	_collision(c+Vector3(0.,1.44,hd-.21),Vector3(hw*2.,2.87,.26),"ShelteredBackWall")
	_collision(c+Vector3(hw-.21,1.38,0.),Vector3(.26,2.79,hd*2.),"ShelteredSideWall")
	for s:float in [-1.,1.]:
		_frame.box(c+Vector3(0.,3.32,s*hd),Vector3(hw*2.04,.43,.32),_wood)
		_frame.box(c+Vector3(s*hw,3.32,0.),Vector3(.32,.43,hd*2.04),_wood)
		_frame.box(c+Vector3(s*2.1,2.11,hd-.37),Vector3(1.47,.91,.08),_glass)
		for k in 4:
			_frame.box(c+Vector3(s*2.1+(.38*float(k)-.57),2.11,hd-.44),Vector3(.082,.94,.10),_wood)
		_frame.box(c+Vector3(s*2.25,.51,hd-1.09),Vector3(3.2,.22,.73),_wood)
		_lantern(c+Vector3(s*(hw-.27),0.,-hd-.27),2.55)
	var rise := 1.45 if provisioning else 2.20
	var r := hw+.67
	var pitch: Array[Vector2] = [Vector2(-r,.20),Vector2(-r+.50,0.),Vector2(-hw*.47,rise*.63),
		Vector2(0,rise),Vector2(hw*.47,rise*.63),Vector2(r-.50,0.),Vector2(r,.20)]
	_frame.working_roof(c+Vector3.UP*3.50,pitch,hd+.61,_roof,_wood,10,true)
	var snowline: Array[Vector2] = [pitch[1].lerp(pitch[2],.31)+Vector2(0.,.041),
		pitch[2]+Vector2(0.,.046),pitch[3]+Vector2(0.,.062),pitch[4]+Vector2(0.,.047),
		pitch[5].lerp(pitch[4],.39)+Vector2(0.,.043)]
	_frame.working_roof(c+Vector3.UP*3.50,snowline,hd*.96,_snow,_wood,0,false)
	_frame.strut(c+Vector3(0.,rise+3.59,-hd-.68),c+Vector3(0.,rise+3.59,hd+.68),Vector2(.22,.21),_caps)
	var table := c+Vector3(0.,0.,1.11)
	_frame.box(table+Vector3.UP*.98,Vector3(3.12,.14,1.61),_wood)
	for x:float in [-1.25,1.25]:
		for z:float in [-.52,.52]:
			_frame.box(table+Vector3(x,.50,z),Vector3(.17,.98,.16),_warm)
	for i in 3:
		_frame.crate(table+Vector3((float(i)-1.)*.94,1.049,.19),.47,"jade")
	_frame.cloth_panel(c+Vector3(-1.84,3.09,-hd+.04),c+Vector3(1.81,3.09,-hd+.04),.421,Color("#85524a"))


func _crane(c: Vector3,side: float) -> void:
	_frame.box(c+Vector3.UP*.18,Vector3(1.32,.36,1.42),_stone)
	_frame.strut(c+Vector3.UP*.28,c+Vector3.UP*4.44,Vector2(.43,.47),_wood)
	var tip := c+Vector3(side*2.4,4.57,-1.81)
	_frame.strut(c+Vector3(-side*.73,4.16,.46),tip,Vector2(.32,.40),_wood)
	_frame.strut(c+Vector3.UP*2.31,c.lerp(tip,.70)+Vector3.UP*.89,Vector2(.22,.23),_warm)
	_frame.laid_rope(tip,c+Vector3(side*2.4,1.51,-1.81),.048,.11,ART.laid_rope_finish())
	_frame.box(c+Vector3(side*2.4,1.42,-1.81),Vector3(.22,.21,.21),_iron)


func _banner(c: Vector3,provision: bool) -> void:
	for x:float in [-.97,.97]:
		_frame.box(c+Vector3(x,1.57,0.),Vector3(.16,3.14,.18),_wood)
		_frame.box(c+Vector3(x,.19,0.),Vector3(.38,.38,.36),_stone)
	_frame.box(c+Vector3.UP*3.04,Vector3(2.14,.13,.13),_warm)
	_frame.cloth_panel(c+Vector3(-.84,2.92,-.09),c+Vector3(.84,2.92,-.09),1.05,
		Color("#864b3f") if provision else Color("#495f6a"))
	_frame.box(c+Vector3(0.,.14,.47),Vector3(1.94,.28,.67),_caps)


func _mark(c: Vector3, caption: String) -> void:
	_frame.box(c,Vector3(3.66,.68,.20),_wood)
	for x:float in [-1.65,1.65]:
		_frame.box(c+Vector3(x,-1.11,0.),Vector3(.18,2.46,.23),_wood)
	var l := Label3D.new()
	l.text = caption
	l.pixel_size = .0087
	l.font_size = 52
	l.outline_size = 6
	l.modulate = Color("#e7c6a1")
	l.outline_modulate = Color("#43362e")
	l.position = c+Vector3(0.,0.,.116)
	add_child(l)
