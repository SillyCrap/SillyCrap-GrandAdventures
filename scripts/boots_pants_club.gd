extends Node3D
## Concept-scale timber hall on the original boardwalk.
const LEFT := -1.85
const RIGHT := 14.95
const REAR := -7.72
const ENTRY := 2.84
const MID := 6.55
const UPPER := 3.35
const LOWER_DOOR := 2.35
const OVERLOOK_END := 5.50
const PATIO_EDGE := 9.60
const EAST_EDGE := 17.67
const ASCENT := [Vector3(16.18,0.,7.5),Vector3(16.18,3.35,-4.7)]
const ANCHOR := Vector3(103.0,54.65,-382.0)
const OUT := [Vector2(95.2,-372.35),Vector2(97.8,-375.35),Vector2(101.59,-378.36)]
const FRAME := Color("#4e3021")
const PLANK := Color("#9f714c")
const TRIM := Color("#70482d")
const ROOF := Color("#3f4142")
const SNOW := Color("#e4e8e9")
const AMBER := Color("#f9ad5c")
const IRON := Color("#383733")
const DENIM := Color("#48747e")
var ground: Node
var nav := PackedVector3Array()
var upper_nav := PackedVector3Array()
var support_bottoms := PackedVector3Array()
var pieces: Dictionary[Color,Array] = {}
var upper_pieces: Dictionary[Color,Array] = {}
var upper_art: Node3D
var _animate_upper := false
var _fixed_opening := false

static func install(level: Node3D, high: Node) -> Node3D:
	var prior := level.get_node_or_null("BootsAndPantsClub") as Node3D
	if prior: return prior
	var hall := load("res://scripts/boots_pants_club.gd").new() as Node3D
	hall.name = "BootsAndPantsClub"
	hall.position = ANCHOR
	hall.ground = high
	level.add_child(hall)
	hall._build()
	return hall

func _build() -> void:
	_footpath()
	# Two joined areas form the lower floor; no west rear pad digs into the cliff.
	_platform(LEFT,-8.09,EAST_EDGE,3.17,0.,"LowerHallDeck")
	_platform(-1.42,3.17,EAST_EDGE,PATIO_EDGE,0.,"OutdoorDanceDeck")
	_platform(LEFT,-8.09,RIGHT,ENTRY,UPPER,"UpperRoomFloor")
	_platform(-1.75,ENTRY,RIGHT,OVERLOOK_END,UPPER,"FrontBalconyFloor")
	_platform(RIGHT-.04,-6.48,17.47,-4.68,UPPER,"UpperArrivalFloor")
	_upper_walk()
	_braced_foundation()
	upper_art=preload("res://scripts/visual/boots_pants_roof_beat.gd").new()
	add_child(upper_art)
	_animate_upper=true
	_hall()
	_animate_upper=false
	_entry_shed_and_glow()
	_rails()
	_lantern_line(Vector3(1.0,2.94,ENTRY+.58),Vector3(13.6,2.94,ENTRY+.58))
	_plaque("BOOTS & PANTS CLUB",Vector3(LOWER_DOOR,2.68,ENTRY+.42),.0108)
	_dance_border(Vector2(.0,-6.90),Vector2(13.07,1.98),0.)
	_dance_border(Vector2(1.15,3.87),Vector2(13.73,8.94),0.)
	_flush()
	var patrons := preload("res://scripts/visual/boots_pants_patrons.gd").new()
	patrons.name = "DeckReel"
	add_child(patrons)
	var music := preload("res://scripts/boots_pants_music.gd").new()
	add_child(music)
	upper_art.follow(music)
	patrons.music=music

func _dance_border(a:Vector2,b:Vector2,level:float) -> void:
	for z:float in [a.y,b.y]:
		_piece(Vector3((a.x+b.x)*.5,level+.008,z),Vector3(b.x-a.x,.014,.077),TRIM)
	for x:float in [a.x,b.x]:
		_piece(Vector3(x,level+.008,(a.y+b.y)*.5),Vector3(.077,.014,b.y-a.y),TRIM)

func _upper_walk() -> void:
	var a:Vector3=ASCENT[0];var b:Vector3=ASCENT[1]
	var z:Vector3=(a-b).normalized()
	var x:=Vector3.RIGHT
	var basis:=Basis(x,z.cross(x),z).orthonormalized()
	var length:=a.distance_to(b)
	var count:=ceili(length/.29)
	for i in count:
		_piece(a.lerp(b,(i+.5)/count)-basis.y*.075,Vector3(2.18,.15,length/count-.008),TRIM if i%6==0 else PLANK,basis)
	_solid((a+b)*.5-basis.y*.105,Vector3(2.18,.21,length+.035),"UpperAccessWalk",basis)
	for offset in [-1.04,1.04]:
		var start:=a+Vector3(offset,0,0);var end:=b+Vector3(offset,0,0)
		_rail(start.lerp(end,.15),start.lerp(end,.96) if offset<0. else end)
		_foot(start.lerp(end,.42)-Vector3.UP*.16,.23)
		_foot(start.lerp(end,.72)-Vector3.UP*.16,.23)
	upper_nav=PackedVector3Array([
		Vector3(16.12,0,8.57),a,Vector3(16.18,1.68,1.40),b,
		Vector3(16.18,UPPER,-5.32),Vector3(15.54,UPPER,-5.32),Vector3(14.05,UPPER,-5.32),
		Vector3(12.0,UPPER,-2.60),Vector3(9.0,UPPER,1.48),
		Vector3(9.0,UPPER,4.12)
	])

func _footpath() -> void:
	var top: float = ground.land_face_y(OUT[0].x,OUT[0].y)-.07
	nav = PackedVector3Array([
		Vector3(OUT[0].x,top,OUT[0].y)-ANCHOR,
		Vector3(OUT[1].x,lerpf(top,ANCHOR.y,.56),OUT[1].y)-ANCHOR,
		Vector3(OUT[2].x,ANCHOR.y,OUT[2].y)-ANCHOR,
		Vector3(-.15,0,3.58),Vector3(LOWER_DOOR,0,4.24),Vector3(LOWER_DOOR,0,1.53),Vector3(6.0,0,-1.78),Vector3(7.25,0,-5.95)
	])
	var rims: Array[PackedVector3Array] = []
	for i in 3:
		var p := nav[i]-nav[maxi(0,i-1)]
		var q := nav[mini(i+1,2)]-nav[i]
		var a := Vector3(-p.z,0,p.x).normalized()
		var b := Vector3(-q.z,0,q.x).normalized()
		if i==0: a=b
		if i==2: b=a
		var mid := (a+b).normalized()
		var side := mid*(1.16/maxf(.8,mid.dot(b)))
		rims.append(PackedVector3Array([nav[i]-side,nav[i]+side]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var l := rims[i];var r := rims[i+1]
		for at in [l[0],r[1],l[1],l[0],r[0],r[1]]: st.add_vertex(at)
		var forward := (nav[i+1]-nav[i]).normalized()
		var side := Vector3(-forward.z,0,forward.x).normalized()
		var basis := Basis(forward,side.cross(forward),side)
		var length := nav[i].distance_to(nav[i+1])
		var n := ceili(length/.30)
		for j in n:
			_piece(nav[i].lerp(nav[i+1],(j+.5)/n)+basis*Vector3(0,-.072,0),Vector3(length/n+.008,.144,2.29),PLANK if j%5 else TRIM,basis)
		for k in 2:
			_rail(l[k].lerp(r[k],.72) if i==0 else l[k],r[k])
			for t: float in [.28,.75]:
				var p := l[k].lerp(r[k],t)
				_foot(p)
	var body := StaticBody3D.new()
	body.name = "ClubFootpath"
	var shape := CollisionShape3D.new()
	shape.shape = st.commit().create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _platform(x0:float,z0:float,x1:float,z1:float,y:float,label:String) -> void:
	var run:=z1-z0
	var n:=ceili(run/.39)
	for i in n:
		var z:=lerpf(z0,z1,(i+.5)/n)
		_piece(Vector3((x0+x1)*.5,y-.073,z),Vector3(x1-x0,.146,run/n-.008),TRIM if i%11==6 else PLANK)
	_piece(Vector3((x0+x1)*.5,y-.23,z1),Vector3(x1-x0,.32,.23),FRAME)
	_solid(Vector3((x0+x1)*.5,y-.12,(z0+z1)*.5),Vector3(x1-x0,.24,run+.035),label)

func _braced_foundation() -> void:
	# Five independent bent lines seat the added floor over the east ravine.
	# The outer perimeter never relies on a thin decorative rail to read as support.
	var stations := [-1.48,2.76,7.23,11.36,16.72]
	for z:float in [-7.24,2.37,7.95]:
		for i in stations.size():
			var x:float=stations[i]
			var top:=Vector3(x,-.27,z)
			var bearing:=_bearing(x,z)
			var heel:=Vector3(x,bearing,z)
			_beam(top,heel,.42 if x>9. else .37,FRAME)
			support_bottoms.append(heel)
			if i==0: continue
			var prior:float=stations[i-1]
			var inland:=Vector3(prior,-.27,z)
			var inner_rock:=_bearing(prior,z)
			_beam(inland,top,.35,FRAME)
			var joint:=maxf(maxf(inner_rock,bearing)+.52,-4.55)
			if joint<-.90:
				_beam(inland,Vector3(x,joint,z),.24,FRAME)
				_beam(top,Vector3(prior,joint,z),.24,FRAME)
				_beam(Vector3(prior,joint,z),Vector3(x,joint,z),.27,TRIM)
			# Carry a second tied chord with a foot into the slope instead of a
			# 15+ metre pure mast. Let the mountain own the far end of the beam.
			if bearing< -6.2:
				var brace_heel_x:=lerpf(prior,x,.42)
				var brace_heel_y:=_bearing(brace_heel_x,z)
				var brace_heel:=Vector3(brace_heel_x,brace_heel_y,z)
				_beam(Vector3(x,maxf(bearing+1.05,-7.55),z),brace_heel,.29,FRAME)
				support_bottoms.append(brace_heel)
	for x:float in [-1.48,2.76,7.23,11.36,16.72]:
		_beam(Vector3(x,-.33,-7.63),Vector3(x,-.33,8.18),.36,FRAME)
	for x:float in [2.76,7.23,11.36,16.72]:
		_beam(Vector3(x,-.31,7.62),Vector3(x,-.31,9.46),.33,FRAME)
		_beam(Vector3(x,-.36,9.40),Vector3(x,-2.22,7.95),.23,FRAME)
	# Two staggered east cross-girders tie the outer bents together.
	for h:float in [-3.86,-7.9]:
		for interval:Vector2 in [Vector2(-7.24,2.37),Vector2(2.37,7.95)]:
			_beam(Vector3(16.72,h,interval.x),Vector3(16.72,h-.42,interval.y),.32,FRAME)
			_beam(Vector3(16.72,h+2.56,interval.x),Vector3(16.72,h-.42,interval.y),.23,FRAME)

func _bearing(x:float,z:float) -> float:
	var w := ANCHOR+Vector3(x,0,z)
	return minf(-.52,ground.land_face_y(w.x,w.z)-ANCHOR.y-.38)

func _foot(p:Vector3,thickness:=.16) -> void:
	var w := p+ANCHOR
	var y:float = ground.land_face_y(w.x,w.z)-ANCHOR.y-.32
	if y<p.y-.13:
		_beam(p,Vector3(p.x,y,p.z),thickness,FRAME)

func _hall() -> void:
	# Tall two-story envelope with its supporting posts outside the open floor.
	for x:float in [LEFT,RIGHT]:
		for z:float in [REAR,-4.77,-1.8,ENTRY]:
			_piece(Vector3(x,3.25,z),Vector3(.29,6.50,.25),FRAME)
	# West wall and rear wall are solid; the east wall has a real upper door.
	_wall_x(LEFT,REAR,ENTRY,0.,6.39,"WestWall")
	_wall_z(REAR,LEFT,RIGHT,0.,6.39,"RearWall")
	_wall_x(RIGHT,REAR,ENTRY,0.,UPPER,"EastLowerWall")
	_wall_x(RIGHT,REAR,-5.83,UPPER,6.39,"EastUpperNorth")
	_wall_x(RIGHT,-3.43,ENTRY,UPPER,6.39,"EastUpperSouth")
	_wall_x(RIGHT,-5.83,-3.43,UPPER+2.42,6.39,"EastDoorLintel")
	# Two wide doors remain physically open on the lower level. The visitor
	# crosses the visible deck, never a separate scene.
	_wall_z(ENTRY,LEFT,LOWER_DOOR-1.75,0.,2.42,"LowerLeftJamb")
	_wall_z(ENTRY,LOWER_DOOR+1.75,RIGHT,0.,2.42,"LowerRightJamb")
	_wall_z(ENTRY,LEFT,RIGHT,2.42,UPPER,"LowerDoorLintel")
	for side in [-1.,1.]:
		var p:=Vector3(LOWER_DOOR+side*2.02,1.13,ENTRY+.48)
		var orient:=Basis(Vector3.UP,side*.82)
		_piece(p,Vector3(1.38,2.26,.145),PLANK,orient)
		for y:float in [.57,1.68]:
			_piece(Vector3(p.x,y,p.z)+orient.z*.088,Vector3(1.4,.145,.084),FRAME,orient)
	# Upper front wall is open to the balcony at two bays; timber posts divide
	# the rhythm while the upstairs interior stays useful, not a façade.
	_wall_z(ENTRY,LEFT,2.50,UPPER,6.39,"UpperFrontWest")
	_wall_z(ENTRY,5.60,7.54,UPPER,6.39,"UpperFrontPost")
	_wall_z(ENTRY,10.50,RIGHT,UPPER,6.39,"UpperFrontEast")
	_wall_z(ENTRY,2.50,5.60,UPPER+2.40,6.39,"UpperWestLintel")
	_wall_z(ENTRY,7.54,10.50,UPPER+2.40,6.39,"UpperEastLintel")
	for p:Vector2 in [Vector2(-.37,1.39),Vector2(6.54,1.38),Vector2(12.74,1.39),Vector2(.29,4.71),Vector2(6.58,4.70),Vector2(12.60,4.71)]:
		_window(Vector3(p.x,p.y,ENTRY+.115),2.05 if p.x>10. else 1.34,0.94)
	for z:float in [-6.43,-2.44,1.05]:
		_window(Vector3(RIGHT+.111,1.77,z),1.24,1.12,PI*.5)
		_window(Vector3(RIGHT+.111,4.91,z),1.22,1.02,PI*.5)
	for y:float in [UPPER-.14,6.39]:
		_beam(Vector3(LEFT,y,ENTRY+.15),Vector3(RIGHT,y,ENTRY+.15),.28,FRAME)
		_beam(Vector3(RIGHT+.12,y,REAR),Vector3(RIGHT+.12,y,ENTRY),.23,FRAME)
	# Continuous floor underside and old light fixtures; no shadow-casting
	# dynamic lights. Small warm moons at intervals are part of the timber hall.
	for x:float in [.3,4.73,9.02,13.4]:
		_beam(Vector3(x,3.03,REAR+.13),Vector3(x,3.03,ENTRY-.10),.21,FRAME)
		for z:float in [-5.35,-1.0]: _lamp(Vector3(x,2.72,z),.18)
	for x:float in [2.,8.0,13.25]:
		_lamp(Vector3(x,5.87,-4.55),.23)
	_roof()

func _entry_shed_and_glow() -> void:
	# The small lean-to announces the barn without intruding on the old spur.
	var a:=Vector3(LEFT+.36,3.14,ENTRY+.10)
	var b:=Vector3(LEFT-1.66,2.78,ENTRY+3.40)
	var q:=Vector3(b.x-a.x,0.,b.z-a.z).normalized()
	var basis:=Basis(Vector3.UP.cross(q),q.cross(Vector3.UP.cross(q)),q)
	_piece((a+b)*.5,Vector3(3.22,.14,a.distance_to(b)),ROOF,basis)
	_piece((a+b)*.5+Vector3.UP*.115,Vector3(2.27,.08,a.distance_to(b)*.72),SNOW,basis)
	for post in [Vector3(LEFT-1.44,2.72,ENTRY+3.26),Vector3(LEFT+1.58,2.72,ENTRY+3.26)]:
		# Wall-hung braces leave both sides of the connecting doorway open.
		_beam(post+Vector3(0,-.76,-1.95),post,.19,FRAME)
	var amber:=OmniLight3D.new()
	amber.name="BootsWarmDoorSpill"
	amber.position=Vector3(LOWER_DOOR,2.28,ENTRY-.39)
	amber.light_color=Color("#ffbf78"); amber.light_energy=.88
	amber.omni_range=6.0; amber.shadow_enabled=false
	add_child(amber)


func _wall_z(z:float,a:float,b:float,low:float,high:float,label:String) -> void:
	_fixed_opening=label.begins_with("Lower") or label.begins_with("Upper")
	var n:=ceili((high-low)/.37)
	for i in n:
		_piece(Vector3((a+b)*.5,lerpf(low,high,(i+.5)/n),z),Vector3(b-a,(high-low)/n-.005,.17),TRIM if i%7==4 else PLANK)
	_solid(Vector3((a+b)*.5,(low+high)*.5,z),Vector3(b-a,high-low,.17),label)
	_fixed_opening=false

func _wall_x(x:float,a:float,b:float,low:float,high:float,label:String) -> void:
	_fixed_opening=label.begins_with("EastUpper") or label=="EastDoorLintel"
	var n:=ceili((high-low)/.37)
	for i in n:
		_piece(Vector3(x,lerpf(low,high,(i+.5)/n),(a+b)*.5),Vector3(.17,(high-low)/n-.005,b-a),TRIM if i%7==4 else PLANK)
	_solid(Vector3(x,(low+high)*.5,(a+b)*.5),Vector3(.17,high-low,b-a),label)
	_fixed_opening=false

func _window(p:Vector3,w:float,h:float,yaw:=0.) -> void:
	var orient:=Basis(Vector3.UP,yaw)
	_piece(p,Vector3(w+.20,h+.17,.065),FRAME,orient)
	_piece(p+orient.z*.05,Vector3(w,h,.04),AMBER,orient)
	for stripe in [-.30,0.,.30]:
		_piece(p+orient*Vector3(w*stripe,0,.086),Vector3(.052,h,.042),FRAME,orient)
	_piece(p+orient.z*.082,Vector3(w,.045,.038),TRIM,orient)

func _lamp(p:Vector3,size:float) -> void:
	_piece(p,Vector3(size*.76,size,size*.76),AMBER)
	for y in [-size*.51,size*.51]:
		_piece(p+Vector3.UP*y,Vector3(size*.98,.047,size*.98),FRAME)

func _roof() -> void:
	var eave:=6.5
	var top:=9.23
	var loc_z:=(REAR+ENTRY)*.5
	# The moving eave must overlap the fixed upper door/wall tops even at
	# the largest kick. A deep timber fascia hides the sliding seam.
	for z:float in [REAR,ENTRY]:
		_piece(Vector3(MID,6.29,z),Vector3(RIGHT-LEFT,.88,.70),FRAME)
	for x:float in [LEFT,RIGHT]:
		_piece(Vector3(x,6.29,loc_z),Vector3(.70,.88,ENTRY-REAR),FRAME)
	for z:float in [REAR,ENTRY]:
		for i in 21:
			var x:=lerpf(LEFT,RIGHT,(i+.5)/21.)
			var h:float=maxf(.09,(top-eave)*(1.-absf(x-MID)/9.23))
			_piece(Vector3(x,eave+h*.5,z),Vector3((RIGHT-LEFT)/21.-.021,h,.16),TRIM)
	for side in [-1.,1.]:
		var a:=Vector3(MID,top,loc_z)
		var b:=Vector3(MID+side*9.10,eave,loc_z)
		var cross:Vector3=(b-a).normalized()
		var up:=Vector3(-cross.y*side,cross.x*side,0.)
		var basis:=Basis(cross*side,up,Vector3.BACK)
		var depth:=ENTRY-REAR+1.53
		_piece((a+b)*.5,Vector3(a.distance_to(b),.235,depth),ROOF,basis)
		# Visible standing seam ribs break the roof planes without a new asset.
		for i in range(23):
			var z:=loc_z-depth*.5+(i+.5)*depth/23.
			var p:=(a+b)*.5+up*.132
			p.z=z
			_piece(p,Vector3(a.distance_to(b),.052,.027),IRON,basis)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 21:
			var z0:= -depth*.5+i*depth/21.
			var z1:=z0+depth/21.
			var w0:=6.11+.82*sin(i*.69)+.25*sin(i*2.9)
			var w1:=6.11+.82*sin((i+1)*.69)+.25*sin((i+1)*2.9)
			var p:=a+Vector3(0,0,z0)+up*.188
			var q:=a+Vector3(0,0,z1)+up*.188
			for j in 10:
				var u0:=j/10.
				var u1:=(j+1)/10.
				var v0:=i/21.
				var v1:=(i+1)/21.
				var verts: Array[Vector3]=[p+cross*w0*u0,q+cross*w1*u0,q+cross*w1*u1,p+cross*w0*u1]
				var uvs: Array[Vector2]=[Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0)]
				for k in ([0,1,2,0,2,3] if side>0 else [0,2,1,0,3,2]):
					st.set_uv(uvs[k])
					st.add_vertex(verts[k])
		st.generate_normals()
		var snow:=MeshInstance3D.new()
		snow.name="RoofPowderWest" if side<0 else "RoofPowderEast"
		snow.mesh=st.commit()
		snow.extra_cull_margin=0.8
		snow.material_override=upper_art.powder_material
		upper_art.add_child(snow)
	_piece(Vector3(MID,top,loc_z),Vector3(.21,.232,ENTRY-REAR+1.76),FRAME)

func _rails() -> void:
	# West doorway is aligned with the existing approach. All other edges guard the drop.
	_rail(Vector3(-1.35,0,6.52),Vector3(-1.35,0,9.48))
	_rail(Vector3(-1.35,0,9.48),Vector3(17.55,0,9.48))
	_rail(Vector3(17.55,0,9.48),Vector3(17.55,0,-7.99))
	_rail(Vector3(17.55,0,-7.99),Vector3(-1.79,0,-7.99))
	_rail(Vector3(-1.79,0,-7.99),Vector3(-1.79,0,2.90))
	_rail(Vector3(-1.79,0,2.90),Vector3(-1.35,0,2.90))
	# The balcony has real deck headroom and its own guard, aligned to lower bents.
	_rail(Vector3(-1.64,UPPER,ENTRY+.02),Vector3(-1.64,UPPER,5.40))
	_rail(Vector3(-1.64,UPPER,5.40),Vector3(14.80,UPPER,5.40))
	_rail(Vector3(14.80,UPPER,5.40),Vector3(14.80,UPPER,ENTRY-.04))
	_rail(Vector3(15.04,UPPER,-6.35),Vector3(17.38,UPPER,-6.35))
	_rail(Vector3(17.38,UPPER,-6.35),Vector3(17.38,UPPER,-4.68))
	for x:float in [-1.34,2.50,6.12,10.44,14.69]:
		_beam(Vector3(x,UPPER-.22,5.34),Vector3(x,2.53,ENTRY+.11),.24,FRAME)

func _rail(a:Vector3,b:Vector3,shortening:=false) -> void:
	if shortening: a=a.lerp(b,.24)
	var length := a.distance_to(b)
	var n := maxi(1,ceili(length/1.7))
	for i in n+1: _piece(a.lerp(b,float(i)/n)+Vector3.UP*.53,Vector3(.135,1.08,.135),FRAME)
	for h in [.37,.86]: _beam(a+Vector3.UP*h,b+Vector3.UP*h,.089,TRIM)
	var z := (b-a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x).normalized()
	_solid((a+b)*.5+y*.51,Vector3(.13,1.02,length),"ClubGuard",Basis(x,y,z))

func _lantern_line(a:Vector3,b:Vector3) -> void:
	var last := a
	for i in range(1,11):
		var t := float(i)/10.
		var p := a.lerp(b,t)-Vector3.UP*sin(PI*t)*.66
		_beam(last,p,.021,IRON)
		if i in [2,5,8]:
			# A work-boot pair and actual cloth trouser legs, not generic bunting.
			for x in [-.085,.085]:
				_beam(p+Vector3(x,.08,0),p+Vector3(x,-.16,0),.018,IRON)
				if i==5:
					var tilt := Basis(Vector3.FORWARD,x*1.7)
					_piece(p+Vector3(x,-.29,0),Vector3(.105,.38,.040),DENIM,tilt)
				else:
					var turn := -1. if i==8 else 1.
					_piece(p+Vector3(x,-.21,.0),Vector3(.102,.25,.10),FRAME)
					_piece(p+Vector3(x+.03*turn,-.333,.031),Vector3(.143,.079,.187),IRON)
			if i==5: _piece(p-Vector3.UP*.099,Vector3(.267,.123,.048),DENIM)
		if i in [1,3,6,9]:
			_beam(p,p-Vector3.UP*.29,.019,IRON)
			_piece(p-Vector3.UP*.25,Vector3(.18,.28,.16),AMBER)
			_piece(p-Vector3.UP*.42,Vector3(.20,.06,.18),TRIM)
		last=p

func _plaque(words:String,p:Vector3,sz:float) -> void:
	_piece(p,Vector3(4.05,.52,.12),FRAME)
	var title:=Label3D.new()
	title.text=words;title.font_size=34;title.pixel_size=sz;title.outline_size=6;title.modulate=Color("#ffe3a6")
	title.position=p+Vector3(0,0,.066)
	add_child(title)

func _beam(a:Vector3,b:Vector3,width:float,color:Color) -> void:
	var y:=(b-a).normalized()
	var x:=y.cross(Vector3.FORWARD).normalized()
	if x.length_squared()<.01: x=y.cross(Vector3.RIGHT).normalized()
	_piece((a+b)*.5,Vector3(width,a.distance_to(b),width),color,Basis(x,y,x.cross(y)))

func _piece(at:Vector3,size:Vector3,color:Color,basis:=Basis.IDENTITY) -> void:
	var vertical_half:=.5*(absf(basis.x.y)*size.x+absf(basis.y.y)*size.y+absf(basis.z.y)*size.z)
	var moves:=_animate_upper and not _fixed_opening and at.y-vertical_half>=UPPER-.015
	var batch:=upper_pieces if moves else pieces
	if not batch.has(color): batch[color]=[]
	batch[color].append(Transform3D(basis.scaled_local(size),at))

func _material(color:Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=.92
	if color in [FRAME,PLANK,TRIM]:
		m.albedo_texture=Mats.wood_texture();m.albedo_color=color.lightened(.54)
	if color==AMBER:
		m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=.37
	return m

func _solid(at:Vector3,size:Vector3,label:String,basis:=Basis.IDENTITY) -> void:
	var b := StaticBody3D.new(); b.name=label;b.transform=Transform3D(basis,at)
	var shape:=CollisionShape3D.new();var block:=BoxShape3D.new();block.size=size;shape.shape=block
	b.add_child(shape);add_child(b)

func _flush() -> void:
	_flush_batch(pieces,self)
	_flush_batch(upper_pieces,upper_art)

func _flush_batch(storage:Dictionary[Color,Array],parent:Node3D)->void:
	for k in storage:
		var draw:=MultiMeshInstance3D.new();var batch:=MultiMesh.new();var block:=BoxMesh.new()
		block.size=Vector3.ONE;block.material=_material(k)
		batch.mesh=block;batch.transform_format=MultiMesh.TRANSFORM_3D;batch.instance_count=storage[k].size()
		for i in batch.instance_count: batch.set_instance_transform(i,storage[k][i])
		draw.multimesh=batch;parent.add_child(draw)
	storage.clear()
