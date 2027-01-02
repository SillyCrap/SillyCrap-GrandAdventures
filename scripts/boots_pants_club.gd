extends Node3D
## Massive cliffside music hall. Three physically connected levels,
## backstage passages, an atrium, coat-check maze and open-air perches.
const PLAN:=preload("res://scripts/boots_pants_plan.gd")
const ANCHOR:=PLAN.ANCHOR
const LEFT:=0.
const RIGHT:=36.
const REAR:=-14.
const ENTRY:=11.
const UPPER:=PLAN.UPPER
const SKY:=PLAN.SKY
const EAST_EDGE:=52.
const PATIO_EDGE:=22.
const LOWER_DOOR:=5.0
const OUT:=PLAN.ROUTE
const FRAME:=Color("#4c2f24")
const PLANK:=Color("#ab7954")
const TRIM:=Color("#754635")
const ROOF:=Color("#405858")
const SNOW:=Color("#ebf1f1")
const AMBER:=Color("#ffc26b")
const IRON:=Color("#373739")
const DENIM:=Color("#456e82")
const RED:=Color("#9c4430")
const JADE:=Color("#496c62")
const STONE:=Color("#7c8582")
const FABRIC:=Color("#794c69")
const VELVET:=Color("#963d54")
const GOLD_CLOTH:=Color("#d8a03f")
const INDIGO:=Color("#314f7a")
const IVORY:=Color("#dccab0")
const MOSS:=Color("#426d61")
const WINE:=Color("#642e47")
const GILT:=Color("#bd8b42")
var ground:Node
var nav:=PackedVector3Array()
var explore_nav:=PackedVector3Array()
var upper_nav:=PackedVector3Array()
var sky_nav:=PackedVector3Array()
var support_bottoms:=PackedVector3Array()
var pieces:Dictionary[Color,Array]={}
var upper_pieces:Dictionary[Color,Array]={}
var upper_art:Node3D
var _animate_upper:=false
var _fixed_opening:=false

static func install(level:Node3D,high:Node)->Node3D:
	var prior:=level.get_node_or_null("BootsAndPantsClub") as Node3D
	if prior:return prior
	var hall:=load("res://scripts/boots_pants_club.gd").new() as Node3D
	hall.name="BootsAndPantsClub";hall.position=ANCHOR;hall.ground=high
	level.add_child(hall)
	hall._build()
	return hall

func _build()->void:
	# Lower floor and contiguous wraparound patios, with genuinely deep
	# cliff supports at the outermost cantilever edge.
	_platform(LEFT,REAR,RIGHT,ENTRY,0.,"MainDanceHallFloor")
	_platform(LEFT,ENTRY,EAST_EDGE,PATIO_EDGE,0.,"FrontArrivalPatio")
	_platform(RIGHT,REAR,EAST_EDGE,ENTRY,0.,"EastGorgeDeck")
	_approach()
	_foundations()
	_lower()
	explore_nav=PackedVector3Array([Vector3(15.,0.,1.),Vector3(8.5,0.,-5.3),Vector3(8.5,0.,-7.75),Vector3(12.,0.,-7.75),
		Vector3(17.5,0.,-12.6),Vector3(20.0,0.,-12.8),Vector3(23.2,0.,-12.8),Vector3(23.2,0.,-9.3),Vector3(20.2,0.,-9.3),Vector3(20.2,0.,-5.3),Vector3(22.5,0.,-.8),
		Vector3(23.1,0.,2.7),Vector3(27.0,0.,2.7),Vector3(33.2,0.,2.7),Vector3(33.2,0.,6.3),
		Vector3(27.6,0.,8.0),Vector3(26.5,0.,13.3),Vector3(36.,0.,19.6),Vector3(44.,0.,19.6),Vector3(44.,0.,17.)])
	# Upper ring leaves the enormous dance atrium open to the balcony.
	_platform(0.,-14.,10.,11.,UPPER,"UpperWestFloor")
	_platform(24.5,-14.,36.,11.,UPPER,"UpperEastFloor")
	_platform(10.,-14.,24.5,-5.5,UPPER,"UpperBackstageGallery")
	_platform(10.,4.5,24.5,11.,UPPER,"UpperFrontGallery")
	_platform(0.,11.,36.,15.,UPPER,"UpperFrontBalcony")
	_platform(36.,-14.,46.,-7.,UPPER,"UpperEastLanding")
	_platform(36.,-7.,40.8,11.,UPPER,"UpperGorgeBalcony")
	_platform(0.,-21.,36.,-14.,UPPER,"UpperNorthGallery")
	_upper()
	_rail(Vector3(10.,UPPER,-5.5),Vector3(24.5,UPPER,-5.5))
	_rail(Vector3(24.5,UPPER,-5.5),Vector3(24.5,UPPER,4.5))
	_rail(Vector3(24.5,UPPER,4.5),Vector3(10.,UPPER,4.5))
	_rail(Vector3(10.,UPPER,4.5),Vector3(10.,UPPER,-5.5))
	# A long exterior switchback with independent floors and clear doors.
	_ramp(Vector3(44.,0.,17.),Vector3(44.,UPPER,-7.02),3.4,"GorgeRamp")
	_waypoint(Vector3(46.5,0.,19.5),"BALCONY ↑")
	_ramp(Vector3(30.,UPPER,-18.),Vector3(10.,SKY,-18.),3.4,"SkyRamp")
	_waypoint(Vector3(34.9,UPPER,-18.8),"CLOUD NINE ↑")
	_platform(6.,-20.,10.,-10.,SKY,"SkyAccessLanding")
	_platform(5.,-10.,25.,5.,SKY,"SkyLounge")
	_platform(25.,-10.,32.,5.,SKY,"SkyLookout")
	_sky()
	_exterior_trim()
	_outer_guards()
	upper_art=preload("res://scripts/visual/boots_pants_roof_beat.gd").new()
	upper_art.pivot=Vector3(15.,SKY,-2.5)
	add_child(upper_art)
	# Static roofs over the fixed upper side rooms. Only the high central
	# lantern roof and decorative gable rise and settle to the song.
	_roof_box(Vector3(2.4,8.72,-1.5),Vector2(4.9,26.5),1.45,false)
	_roof_box(Vector3(34.2,8.72,-1.5),Vector2(3.8,26.5),1.1,false)
	_roof_box(Vector3(17.7,8.72,-12.2),Vector2(15.1,3.9),1.2,false)
	_roof_box(Vector3(17.0,8.72,8.2),Vector2(15.5,6.4),1.25,false)
	_roof_box(Vector3(15.,12.65,-2.5),Vector2(21.5,16.5),2.55,true)
	_lantern_line(Vector3(2.,3.12,11.65),Vector3(32.,3.12,11.65))
	_lantern_line(Vector3(38.,3.25,21.2),Vector3(51.,3.25,21.2))
	_room_sign(Vector3(18.0,8.24,11.22),"BOOTS & PANTS CLUB",0.,6.3,WINE)
	_banner(Vector3(26.5,3.65,11.23),"THE GORGE REEL")
	_dance_border(Vector2(6.0,-4.7),Vector2(23.5,6.5),0.)
	_dance_border(Vector2(38.,-5.),Vector2(50.,12.),0.)
	_club_interior_art()
	_club_emblems()
	var screen:=preload("res://scripts/boots_pants_screen.gd").new()
	add_child(screen)
	screen.build()
	var arcade_router:=preload("res://scripts/arcade/club_arcade_coordinator.gd").new()
	arcade_router.name="ClubArcadeCoordinator";add_child(arcade_router)
	var cabinet:=preload("res://scripts/arcade/pet_world_cabinet.gd")
	add_child(cabinet.new().build("pet_world",Vector3(31.,0.,-1.95),arcade_router))
	add_child(cabinet.new().build("pinball",Vector3(28.8,0.,-1.95),arcade_router))
	_arcade_poster()
	_flush()
	var patrons:=preload("res://scripts/visual/boots_pants_patrons.gd").new();patrons.name="DeckReel";add_child(patrons)
	var music:=preload("res://scripts/boots_pants_music.gd").new();add_child(music)
	upper_art.follow(music);patrons.music=music

func _arcade_poster()->void:
	# The actual owner-supplied art in the existing arcade wall, next to
	# the cabinets, facing the public aisle. Visual only; no new physics,
	# animation, lights, or independent viewport.
	var art:=load("res://assets/scenery/boots_pants/can_it_run_stiffles.jpg") as Texture2D
	if art==null:return
	var at:=Vector3(33.65,2.03,-2.54)
	var height:=2.3
	var width:=height*float(art.get_width())/maxf(1.,float(art.get_height()))
	_piece(at-Vector3(0.,0.,.037),Vector3(width+.14,height+.14,.056),FRAME)
	var surface:=QuadMesh.new();surface.size=Vector2(width,height)
	var paper:=StandardMaterial3D.new();paper.albedo_texture=art;paper.roughness=.92
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var poster:=MeshInstance3D.new();poster.name="CanItRunStifflesPoster";poster.mesh=surface;poster.material_override=paper;poster.position=at
	poster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	poster.visibility_range_end=36.
	add_child(poster)

func _approach()->void:
	# Country path follows actual surveyed terrain with safe miter joins.
	var line:=PackedVector3Array()
	for p:Vector3 in PLAN.ROUTE:line.append(p-ANCHOR)
	_strip(line,3.65,"SpiresClubApproach")
	for i in line.size()-1:
		var a:Vector3=line[i];var b:Vector3=line[i+1]
		var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*1.72
		for sign_:float in [-1.,1.]:
			_rail(a+side*sign_,b+side*sign_) if i>0 else _rail(a.lerp(b,.65)+side*sign_,b+side*sign_)
			_foot(a.lerp(b,.5)+side*sign_,.23)
	nav=line.duplicate()
	for p:Vector3 in [Vector3(3.,0,17.),Vector3(5.,0,13.),Vector3(5.,0,9.),Vector3(9.,0,4.),Vector3(15.,0,1.)]:nav.append(p)
	# Two signposts announce the real turn without blocking the highway.
	_waypoint(line[1]+Vector3(-2.5,0,1.0),"BOOTS & PANTS →")
	_waypoint(Vector3(1.1,0,19.6),"THE CLUB • ALL WELCOME")

func _strip(line:PackedVector3Array,width:float,title:String)->void:
	var rims:Array[PackedVector3Array]=[]
	for i in line.size():
		var p:Vector3=line[i]
		var a:Vector3=(p-line[maxi(0,i-1)]).slide(Vector3.UP).normalized()
		var b:Vector3=(line[mini(i+1,line.size()-1)]-p).slide(Vector3.UP).normalized()
		if i==0:a=b
		if i==line.size()-1:b=a
		var s:=a.cross(Vector3.UP);var t:=b.cross(Vector3.UP)
		var mid:Vector3=(s+t).normalized()*width*.5/maxf(.65,(s+t).normalized().dot(t))
		rims.append(PackedVector3Array([p-mid,p+mid]))
	var faces:=PackedVector3Array()
	for i in line.size()-1:
		var a:Vector3=line[i];var b:Vector3=line[i+1]
		for q:Vector3 in [rims[i][0],rims[i+1][0],rims[i][1],rims[i][1],rims[i+1][0],rims[i+1][1]]:faces.append(q)
		var orient:=Basis.looking_at(b-a)
		var n:=ceili(a.distance_to(b)/.32)
		for j in n:
			_piece(a.lerp(b,(j+.5)/n)-orient.y*.071,Vector3(width,.142,a.distance_to(b)/n-.008),PLANK if j%7 else TRIM,orient)
	var b:=StaticBody3D.new();b.name=title
	var col:=CollisionShape3D.new();var shape:=ConcavePolygonShape3D.new();shape.backface_collision=true;shape.set_faces(faces);col.shape=shape;b.add_child(col);add_child(b)

func _ramp(a:Vector3,b:Vector3,width:float,title:String)->void:
	_strip(PackedVector3Array([a,b]),width,title)
	var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*width*.5
	for s:float in [-1.,1.]:
		if title!="StageRamp":_rail(a+side*s,b+side*s)
		for t:float in [.23,.48,.73]:_foot(a.lerp(b,t)+side*s,.31)
	_beam(a-Vector3.UP*.25,b-Vector3.UP*.25,.36,FRAME)

func _foundations()->void:
	# 50+m anchored tapered bents under gorge-facing patios. Long outer
	# timber legs are tied horizontally at repeated height courses.
	var xs:=[1.,9.,18.,27.,35.,43.,50.]
	var zs:=[-12.4,-3.8,6.0,15.0,20.6]
	for z:float in zs:
		for i in xs.size():
			var x:float=xs[i]
			if x<36. and z>11. and z<15.:continue
			var top:=Vector3(x,-.23,z)
			var heel:=Vector3(x,_bearing(x,z),z)
			_beam(top,heel,.66 if x>35. else .46,FRAME)
			support_bottoms.append(heel)
			_piece(heel+Vector3.UP*.46,Vector3(1.35,.92,1.30),STONE)
			if i==0:continue
			var inner:=Vector3(xs[i-1],-.23,z)
			_beam(inner,top,.46,FRAME)
			var base_y:=maxf(_bearing(xs[i-1],z),heel.y)+1.1
			var last:=0.
			while last-8.4>base_y:
				var low:=last-8.4
				_beam(Vector3(inner.x,last,z),Vector3(x,low,z),.42,TRIM)
				_beam(Vector3(x,last,z),Vector3(inner.x,low,z),.42,FRAME)
				_beam(Vector3(inner.x,low,z),Vector3(x,low,z),.36,FRAME)
				last=low
	for x:float in [1.,9.,18.,27.,35.,43.,50.]:
		for i in zs.size()-1:
			var a:=Vector3(x,-.32,zs[i]);var b:=Vector3(x,-.32,zs[i+1])
			_beam(a,b,.53,FRAME)
			var depth:=maxf(_bearing(x,a.z),_bearing(x,b.z))
			for y:float in [-8.,-16.,-24.,-32.,-40.,-48.]:
				if y>depth+1.:
					_beam(Vector3(x,y,a.z),Vector3(x,y,b.z),.39,FRAME)
					_beam(Vector3(x,y+7.4,a.z),Vector3(x,y,b.z),.34,TRIM)
	for x:float in [6.,16.,26.,34.]:
		_beam(Vector3(x,-.28,21.75),Vector3(x,-4.1,15.5),.44,FRAME)
		_beam(Vector3(x,-.35,21.7),Vector3(x,-.35,15.),.46,FRAME)

func _bearing(x:float,z:float)->float:
	var p:=ANCHOR+Vector3(x,0,z)
	return minf(-.62,ground.land_face_y(p.x,p.z)-ANCHOR.y-.48)
func _foot(p:Vector3,thickness:=.16)->void:
	var w:=p+ANCHOR;var y:float=ground.land_face_y(w.x,w.z)-ANCHOR.y-.35
	if y<p.y-.13:_beam(p,Vector3(p.x,y,p.z),thickness,FRAME)

func _lower()->void:
	# All doors are intentionally open and physically wider than both
	# player footprints. Alternate gaps make loops, never dead ends.
	_wall_z(REAR,0.,36.,0.,UPPER,"LowerBackWall")
	_wall_x(0.,REAR,4.,0.,UPPER,"LowerWestNorth")
	_wall_x(0.,8.5,11.,0.,UPPER,"LowerWestSouth")
	_wall_x(0.,4.,8.5,3.1,UPPER,"LowerWestLintel")
	_wall_x(36.,REAR,-5.,0.,UPPER,"LowerEastNorth")
	_wall_x(36.,0.,11.,0.,UPPER,"LowerEastSouth")
	_wall_x(36.,-5.,0.,3.1,UPPER,"LowerEastLintel")
	for piece:Array in [[0.,2.8],[8.2,24.],[29.2,36.]]:
		_wall_z(11.,piece[0],piece[1],0.,UPPER,"LowerSouthWall")
	for pair:Array in [[2.8,8.2],[24.,29.2]]:
		_wall_z(11.,pair[0],pair[1],3.15,UPPER,"FixedLowerLintel")
	# Backstage maze connects stage, green room, hall and coat check.
	for span:Array in [[4.7,7.0],[10.4,18.4],[22.0,30.]]:
		_wall_z(-6.4,span[0],span[1],0.,UPPER,"BackstagePartition")
	_wall_x(4.7,-14.,-4.5,0.,UPPER,"WestLoungePartition")
	_wall_x(4.7,-1.0,3.,0.,UPPER,"WestLoungePartition")
	_wall_x(25.,-6.4,1.0,0.,UPPER,"ArcadePartition")
	_wall_x(25.,4.2,11.,0.,UPPER,"ArcadePartition")
	_wall_z(-2.7,28.6,36.,0.,UPPER,"CoatCheckMaze")
	_wall_z(4.1,25.,31.8,0.,UPPER,"CoatCheckMaze")
	_wall_x(13.,-14.,-10.8,0.,UPPER,"GreenRoomDivider")
	_wall_x(19.,-10.7,-6.4,0.,UPPER,"SoundBoothDivider")
	# Flush dance stage with rail-free ramps; side-facing props away from aisles.
	_platform(7.9,-12.7,16.4,-10.7,.38,"DJStage")
	_ramp(Vector3(10.,0.,-9.25),Vector3(10.,.38,-10.75),2.25,"StageRamp")
	_console(Vector3(10.55,.38,-12.15))
	_room_sign(Vector3(10.55,3.35,-13.84),"DJ HONEY DROP",0.,3.4,WINE)
	_room_sign(Vector3(29.3,2.55,4.22),"COAT CHECK",0.,2.45,INDIGO)
	_room_sign(Vector3(13.6,2.85,-6.27),"BACKSTAGE",0.,2.6,WINE)
	_room_sign(Vector3(4.57,2.7,-3.2),"BOOT LOUNGE",-PI*.5,2.15,INDIGO)
	for p:Vector3 in [Vector3(1.4,0,-9.),Vector3(1.4,0,-4.8),Vector3(31.7,0,-11.3),Vector3(33.4,0,8.5),Vector3(27.8,0,-12.6)]:_lounge(p)
	for x:float in [8.,17.,24.,32.]:
		_lamp(Vector3(x,3.75,8.8),.33)
		_lamp(Vector3(x,3.72,-8.6),.31)
	_light(Vector3(16.,3.7,1.),8.5,1.1)
	_light(Vector3(10.,3.8,-10.),6.0,.85)
	_light(Vector3(32.,3.4,5.),5.0,.72)

func _upper()->void:
	# Balconies, split lounges, maze of little corners with mirrored signs.
	_wall_z(REAR,0.,5.2,UPPER,SKY,"UpperRearWest")
	_wall_z(REAR,9.,28.,UPPER,SKY,"UpperRearMiddle")
	_wall_z(REAR,32.,36.,UPPER,SKY,"UpperRearEast")
	_wall_z(REAR,5.2,9.,UPPER+3.,SKY,"FixedUpperDoor")
	_wall_z(REAR,28.,32.,UPPER+3.,SKY,"FixedUpperDoor")
	_wall_x(0.,REAR,ENTRY,UPPER,SKY,"UpperWestWall")
	_wall_x(36.,REAR,-11.,UPPER,SKY,"UpperEastWall")
	_wall_x(36.,-7.,ENTRY,UPPER,SKY,"UpperEastWall")
	_wall_x(36.,-11.,-7.,UPPER+3.,SKY,"FixedUpperDoor")
	for span:Array in [[0.,3.2],[7.,16.],[20.,29.],[33.,36.]]:
		_wall_z(ENTRY,span[0],span[1],UPPER,SKY,"UpperFrontWall")
	for gap:Array in [[3.2,7.],[16.,20.],[29.,33.]]:
		_wall_z(ENTRY,gap[0],gap[1],UPPER+3.,SKY,"FixedUpperDoor")
	_wall_z(-2.5,0.,6.7,UPPER,SKY,"UpperWestMaze")
	_wall_z(2.3,3.3,10.,UPPER,SKY,"UpperWestMaze")
	_wall_x(29.,-14.,-10.,UPPER,SKY,"UpperEastMaze")
	_wall_x(28.,-6.,-.4,UPPER,SKY,"UpperEastMaze")
	_wall_z(3.4,24.5,32.,UPPER,SKY,"UpperEastMaze")
	_wall_z(-10.5,11.,19.,UPPER,SKY,"GalleryBooth")
	_wall_z(-10.5,22.,24.5,UPPER,SKY,"GalleryBooth")
	_room_sign(Vector3(.13,UPPER+2.65,6.5),"BOOT BAR",PI*.5,2.25,INDIGO)
	_room_sign(Vector3(33.5,UPPER+2.6,10.87),"CLOUD NINE ↑",PI,2.9,WINE)
	for p:Vector3 in [Vector3(1.1,UPPER,-11.3),Vector3(1.1,UPPER,-5.4),Vector3(8.4,UPPER,10.15),Vector3(34.0,UPPER,-5.7),Vector3(18.2,UPPER,-12.8)]:_lounge(p)
	for p:Vector3 in [Vector3(5.,UPPER+3.2,-8.),Vector3(31.,UPPER+3.2,-6.),Vector3(17.,UPPER+3.2,8.)]:_light(p,5.5,.65)
	upper_nav=PackedVector3Array([Vector3(44.,0.,17.),Vector3(44.,UPPER,-7.02),Vector3(44.,UPPER,-11.3),Vector3(36.,UPPER,-9.),Vector3(33.,UPPER,-9.),Vector3(26.1,UPPER,-9.3),Vector3(26.1,UPPER,-4.),Vector3(26.1,UPPER,1.4),Vector3(33.7,UPPER,1.4),Vector3(33.7,UPPER,7.),Vector3(28.,UPPER,8.5),Vector3(18.,UPPER,8.5),Vector3(8.,UPPER,8.5),Vector3(1.6,UPPER,4.),Vector3(1.6,UPPER,-.2),Vector3(8.3,UPPER,-.2),Vector3(8.3,UPPER,-8.9),Vector3(6.8,UPPER,-15.6),Vector3(21.,UPPER,-15.2),Vector3(33.0,UPPER,-15.2),Vector3(33.,UPPER,-18.),Vector3(30.,UPPER,-18.)])

func _sky()->void:
	_wall_x(5.,-10.,5.,SKY,12.45,"SkyWest")
	_wall_x(25.,-10.,-3.,SKY,12.45,"SkyEast")
	_wall_x(25.,1.8,5.,SKY,12.45,"SkyEast")
	_wall_x(25.,-3.,1.8,SKY+2.7,12.45,"FixedSkyDoor")
	_wall_z(-10.,5.,6.2,SKY,12.45,"SkyBack")
	_wall_z(-10.,9.8,25.,SKY,12.45,"SkyBack")
	_wall_z(-10.,6.2,9.8,SKY+2.7,12.45,"FixedSkyLintel")
	_wall_z(5.,5.,25.,SKY,12.45,"SkyFront")
	_wall_x(14.8,-10.,-3.,SKY,12.45,"SkySecretWall")
	_wall_z(1.5,5.,11.,SKY,12.45,"SkySecretWall")
	_lounge(Vector3(7.5,SKY,3.5));_lounge(Vector3(21.8,SKY,-8.5))
	_room_sign(Vector3(18.,SKY+2.6,4.86),"THE CLOUD NINE ROOM",PI,4.1,INDIGO)
	_light(Vector3(17.,SKY+2.6,0.),9.,.83)
	sky_nav=PackedVector3Array([Vector3(30.,UPPER,-18.),Vector3(10.,SKY,-18.),Vector3(7.,SKY,-18.),Vector3(7.,SKY,-15.),Vector3(8.,SKY,-10.),Vector3(8.,SKY,-5.),Vector3(12.,SKY,-.3),Vector3(18.,SKY,-.3),Vector3(25.,SKY,-.3),Vector3(30.,SKY,-.3)])


func _exterior_trim()->void:
	# Layered lattice windows and dark carved lintels give the massive
	# timber barn a lived-in eastern mountain character. Doors stay fixed.
	for x:float in [10.3,15.2,20.2,31.8]:
		_window(Vector3(x,2.12,11.125),2.55,1.35)
	for x:float in [1.45,10.2,13.3,22.5,26.2,34.4]:
		_window(Vector3(x,UPPER+1.82,11.125),1.85,1.40)
	for z:float in [-10.9,-7.7,3.6,8.4]:
		_window(Vector3(36.125,2.05,z),2.1,1.26,PI*.5)
	for z:float in [-12.6,-4.9,.4,7.4]:
		_window(Vector3(36.125,UPPER+1.94,z),2.,1.33,PI*.5)
	for z:float in [-10.8,-6.,.0,7.7]:
		_window(Vector3(-.125,UPPER+1.98,z),2.,1.3,-PI*.5)
	for x:float in [7.3,12.4,18.2,23.1]:
		_window(Vector3(x,SKY+1.80,5.125),1.90,1.22)
	for x:float in [1.0,6.0,12.0,18.0,24.0,30.0,35.0]:
		_beam(Vector3(x,.26,11.20),Vector3(x,8.73,11.20),.35,FRAME)
		for y:float in [UPPER-.19,SKY-.18]:
			_piece(Vector3(x,y,11.52),Vector3(.59,.33,.63),RED)
	# Fixed eaves and diagonal corner joinery. Doorway fascia covers
	# the seam below the moving third-level roof.
	_beam(Vector3(0,UPPER-.20,11.14),Vector3(36,UPPER-.20,11.14),.48,FRAME)
	_beam(Vector3(0,SKY-.16,11.2),Vector3(36,SKY-.16,11.2),.44,FRAME)
	for x:float in [2.,9.,17.,23.6,30.,35.]:
		_beam(Vector3(x,UPPER-.32,11.42),Vector3(x,UPPER-.95,12.23),.28,TRIM)
	# Exterior clothing-lines echo the reference, with more variety
	# than generic decorative banners; clear of every walking lane.
	_lantern_line(Vector3(7.5,UPPER+3.1,15.0),Vector3(28.3,UPPER+3.1,15.0))
	for p:Vector3 in [Vector3(2.4,0,21.0),Vector3(32.8,0,20.8),Vector3(51.25,0,-12.5),Vector3(51.25,0,11.0)]:
		_beam(p,p+Vector3.UP*3.5,.20,FRAME)
		_beam(p+Vector3.UP*3.3,p+Vector3(.78,3.3,0.),.12,TRIM)
		_lamp(p+Vector3(.78,2.9,0.),.37)
	# Battered outer rock pedestals at genuine terrain contacts.
	for i in support_bottoms.size():
		var p:Vector3=support_bottoms[i]
		if p.x>35.:
			_piece(p+Vector3.UP*.78,Vector3(2.15,1.57,2.0),STONE)
			_piece(p+Vector3.UP*1.43,Vector3(1.62,.38,1.59),STONE)

func _window(p:Vector3,w:float,h:float,yaw:=0.)->void:
	var basis:=Basis(Vector3.UP,yaw)
	_piece(p,Vector3(w+.18,h+.18,.13),FRAME,basis)
	_piece(p+basis.z*.075,Vector3(w,h,.045),AMBER,basis)
	for s:float in [-.33,0.,.33]:
		_piece(p+basis*Vector3(w*s,0,.105),Vector3(.067,h,.054),FRAME,basis)
	for y:float in [-.21,.21]:
		_piece(p+basis*Vector3(0,h*y,.107),Vector3(w,.068,.052),TRIM,basis)
	_piece(p+basis*Vector3(0,-h*.5-.08,.16),Vector3(w+.26,.16,.25),RED,basis)
	_piece(p+basis*Vector3(0,h*.5+.1,.08),Vector3(w+.31,.18,.24),TRIM,basis)

func _outer_guards()->void:
	# Lower approach opening at x=0, z=17. Upper and sky ramps retain
	# their open end mouths, with the rest of every exposed lip guarded.
	for edge:Array in [[Vector3(0,0,-14),Vector3(52,0,-14)],[Vector3(52,0,-14),Vector3(52,0,22)],[Vector3(52,0,22),Vector3(0,0,22)],[Vector3(0,0,22),Vector3(0,0,19)],[Vector3(0,0,15),Vector3(0,0,11)]]:
		_rail(edge[0],edge[1])
	for edge:Array in [[Vector3(0,UPPER,-21),Vector3(36,UPPER,-21)],[Vector3(36,UPPER,-21),Vector3(36,UPPER,-14)],[Vector3(36,UPPER,-14),Vector3(46,UPPER,-14)],[Vector3(46,UPPER,-14),Vector3(46,UPPER,-7)],[Vector3(46,UPPER,-7),Vector3(45.7,UPPER,-7)],[Vector3(42.3,UPPER,-7),Vector3(40.8,UPPER,-7)],[Vector3(40.8,UPPER,-7),Vector3(40.8,UPPER,11)],[Vector3(40.8,UPPER,11),Vector3(36,UPPER,11)],[Vector3(36,UPPER,11),Vector3(36,UPPER,15)],[Vector3(36,UPPER,15),Vector3(0,UPPER,15)],[Vector3(0,UPPER,15),Vector3(0,UPPER,-21)]]:
		_rail(edge[0],edge[1])
	for edge:Array in [[Vector3(6,SKY,-20),Vector3(10,SKY,-20)],[Vector3(6,SKY,-20),Vector3(6,SKY,-10)],[Vector3(10,SKY,-20),Vector3(10,SKY,-19.8)],[Vector3(10,SKY,-16.2),Vector3(10,SKY,-10)],[Vector3(25,SKY,-10),Vector3(32,SKY,-10)],[Vector3(32,SKY,-10),Vector3(32,SKY,5)],[Vector3(32,SKY,5),Vector3(25,SKY,5)]]:
		_rail(edge[0],edge[1])

func _wall_z(z:float,a:float,b:float,low:float,high:float,label:String)->void:
	if b<=a:return
	var n:=ceili((high-low)/.34)
	for i in n:_piece(Vector3((a+b)*.5,lerpf(low,high,(i+.5)/n),z),Vector3(b-a,(high-low)/n-.009,.20),PLANK if i%8!=5 else TRIM)
	_solid(Vector3((a+b)*.5,(low+high)*.5,z),Vector3(b-a,high-low,.20),label)
	for x:float in [a,b]:_piece(Vector3(x,(low+high)*.5,z),Vector3(.25,high-low,.28),FRAME)

func _wall_x(x:float,a:float,b:float,low:float,high:float,label:String)->void:
	if b<=a:return
	var n:=ceili((high-low)/.34)
	for i in n:_piece(Vector3(x,lerpf(low,high,(i+.5)/n),(a+b)*.5),Vector3(.20,(high-low)/n-.009,b-a),PLANK if i%8!=5 else TRIM)
	_solid(Vector3(x,(low+high)*.5,(a+b)*.5),Vector3(.20,high-low,b-a),label)
	for z:float in [a,b]:_piece(Vector3(x,(low+high)*.5,z),Vector3(.28,high-low,.25),FRAME)

func _roof_box(center:Vector3,span:Vector2,rise:float,moves:bool)->void:
	_animate_upper=moves
	for side:float in [-1.,1.]:
		var a:=center+Vector3.UP*rise
		var b:=center+Vector3(side*span.x*.5,0.,0.)
		var cross:Vector3=(b-a).normalized()
		var up:=Vector3(-cross.y*side,cross.x*side,0.)
		var basis:=Basis(cross*side,up,Vector3.BACK)
		_piece((a+b)*.5,Vector3(a.distance_to(b),.28,span.y),ROOF,basis)
		for i in ceili(span.y/.62):
			var q:Vector3=(a+b)*.5+up*.18;q.z=center.z-span.y*.5+(i+.5)*span.y/ceili(span.y/.62)
			_piece(q,Vector3(a.distance_to(b),.065,.04),JADE,basis)
		if moves:
			var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 12:
				for j in 12:
					var u:=float(j)/12.;var v:=float(i)/12.;var u1:=float(j+1)/12.;var v1:=float(i+1)/12.
					for uv:Vector2 in [Vector2(u,v),Vector2(u,v1),Vector2(u1,v1),Vector2(u,v),Vector2(u1,v1),Vector2(u1,v)]:
						st.set_uv(uv);st.add_vertex(a.lerp(b,uv.x*.88)+Vector3(0,0,(uv.y-.5)*span.y*.94)+up*.20)
			st.generate_normals();var snow:=MeshInstance3D.new();snow.name="RoofPowderWest" if side<0 else "RoofPowderEast";snow.mesh=st.commit();snow.material_override=upper_art.powder_material;snow.extra_cull_margin=1.5;upper_art.add_child(snow)
		else:
			_piece((a+b)*.5+up*.20,Vector3(a.distance_to(b)*.83,.13,span.y*.92),SNOW,basis)
	for z:float in [-span.y*.49,span.y*.49]:
		for i in ceili(span.x/.55):
			var x:float=-span.x*.5+(i+.5)*span.x/ceili(span.x/.55)
			var h:=maxf(.1,rise*(1.-absf(x)/(span.x*.5)))
			_piece(center+Vector3(x,h*.5,z),Vector3(span.x/ceili(span.x/.55),h,.24),TRIM)
	_piece(center+Vector3.UP*rise,Vector3(.27,.27,span.y+.72),FRAME)
	# Raised jade ridge ornaments and turned eave tips, all visual.
	for side:float in [-1.,1.]:
		for zside:float in [-1.,1.]:
			var tip:=center+Vector3(side*span.x*.5,.0,zside*(span.y*.5-.1))
			_beam(tip,tip+Vector3(side*.54,.38,zside*.28),.20,ROOF)
			_beam(tip+Vector3(side*.54,.38,zside*.28),tip+Vector3(side*.78,.79,zside*.43),.15,JADE)
			_piece(tip+Vector3(side*.75,.82,zside*.42),Vector3(.18,.11,.20),GILT)
	for zside:float in [-1.,1.]:
		var ridge:=center+Vector3(0.,rise,zside*span.y*.5)
		_beam(ridge,ridge+Vector3(0,.54,zside*.47),.22,ROOF)
		_beam(ridge+Vector3(0,.54,zside*.47),ridge+Vector3(0,.90,zside*.32),.16,GILT)
	_animate_upper=false

func _room_sign(at:Vector3,title:String,yaw:float,width:float,tint:Color)->void:
	var b:=Basis(Vector3.UP,yaw)
	_piece(at-b.z*.015,Vector3(width,.64,.09),FRAME,b)
	_piece(at+b.z*.045,Vector3(width-.12,.50,.055),tint,b)
	var l:=Label3D.new();l.text=title;l.font_size=48;l.pixel_size=minf(.015,width/(maxi(1,title.length())*28.0));l.outline_size=4;l.modulate=Color("#ffe2a3")
	l.position=at+b.z*.085;l.rotation.y=yaw;add_child(l)

func _cloth_panel(at:Vector3,yaw:float,w:float,h:float,tint:Color)->void:
	# Small folded textile panels on the walls, not hanging in walking lanes.
	var b:=Basis(Vector3.UP,yaw)
	for n in 14:
		var q:=at+b*Vector3((float(n)+.5)*w/14.-w*.5,0,sin(float(n)*1.8)*.033)
		_piece(q,Vector3(w/14.+.005,h,.048),tint,b)
	for y:float in [-h*.48,h*.48]:_piece(at+b*Vector3(0,y,.040),Vector3(w,.072,.036),GILT,b)
	_piece(at+b*Vector3(0,h*.5+.07,0),Vector3(w+.20,.105,.10),FRAME,b)

func _rug(at:Vector3,w:float,d:float,tint:Color)->void:
	_piece(at+Vector3.UP*.012,Vector3(w,.010,d),tint)
	for s:float in [-1.,1.]:
		_piece(at+Vector3(s*(w*.5-.13),.019,0),Vector3(.06,.011,d-.14),GOLD_CLOTH)
		_piece(at+Vector3(0,.019,s*(d*.5-.13)),Vector3(w-.14,.011,.06),GOLD_CLOTH)
	for j in 3:
		var c:=at+Vector3(0,.023,(float(j)-1.)*d*.27)
		_piece(c,Vector3(minf(w,d)*.27,.008,minf(w,d)*.27),GILT,Basis(Vector3.UP,PI*.25))
		_piece(c+Vector3.UP*.006,Vector3(minf(w,d)*.15,.006,minf(w,d)*.15),IVORY,Basis(Vector3.UP,PI*.25))

func _colored_light(at:Vector3,c:Color,r:float,e:float)->void:
	var l:=OmniLight3D.new();l.position=at;l.light_color=c;l.light_energy=e;l.omni_range=r;l.shadow_enabled=false;l.distance_fade_enabled=true;l.distance_fade_begin=29.;l.distance_fade_length=8.;add_child(l)

func _club_interior_art()->void:
	# The dance atrium is a painted inlaid parquet rather than an unbroken
	# brown warehouse: every shape is a thin visual overlay with no collider.
	for row in 5:
		for col in 8:
			var q:=Vector3(7.25+col*2.03,.009,-3.77+row*2.02)
			_piece(q,Vector3(1.95,.008,1.94),INDIGO if (row+col)%2==0 else WINE)
			_piece(q+Vector3.UP*.006,Vector3(.75,.006,.75),GILT,Basis(Vector3.UP,PI*.25))
			_piece(q+Vector3.UP*.010,Vector3(.46,.004,.46),MOSS if (row+col)%2==0 else IVORY,Basis(Vector3.UP,PI*.25))
	for x:float in [6.3,23.2]:
		_piece(Vector3(x,.018,.27),Vector3(.13,.018,10.35),GILT)
	for z:float in [-4.65,5.18]:
		_piece(Vector3(14.75,.018,z),Vector3(17.0,.018,.13),GILT)
	# Lantern strings, coat and boot bunting in the high atrium.
	_lantern_line(Vector3(10.3,6.7,-4.9),Vector3(23.8,6.7,-4.9))
	_lantern_line(Vector3(10.3,6.7,4.0),Vector3(23.8,6.7,4.0))
	for x:float in [11.1,14.7,18.3,22.0]:
		_beam(Vector3(x,7.96,1.0),Vector3(x,6.74,1.0),.035,IRON)
		_lamp(Vector3(x,6.72,1.0),.56)
	_colored_light(Vector3(11.4,3.4,1.2),Color("#ffa951"),7.7,1.5)
	_colored_light(Vector3(21.,3.4,.5),Color("#b19cff"),7.5,1.4)
	_colored_light(Vector3(16.,5.95,-.2),Color("#ffb867"),8.5,1.2)
	# Backstage wall treatment, hanging instruments/costumes and storage
	# visuals strictly tucked against existing partitions, not route floor.
	for x:float in [11.2,14.3,17.0]:_cloth_panel(Vector3(x,1.9,-6.26),0.,1.75,2.1,VELVET if x<15. else INDIGO)
	for x:float in [8.7,12.0,15.7]:_cloth_panel(Vector3(x,1.9,-13.86),0.,1.4,1.65,WINE)
	for x:float in [14.2,16.4]:
		_piece(Vector3(x,2.75,-13.77),Vector3(1.05,.13,.24),FRAME)
		for dx:float in [-.3,.25]:
			_piece(Vector3(x+dx,2.92,-13.68),Vector3(.25,.28,.22),GOLD_CLOTH)
	_colored_light(Vector3(12.,3.15,-11.6),Color("#ff8865"),5.8,1.25)
	# Coat-check and hidden side lounges in plum and teal textiles.
	for z:float in [2.6,5.8,8.9]:_cloth_panel(Vector3(35.85,1.92,z),-PI*.5,1.65,2.05,INDIGO)
	for x:float in [27.,29.2,31.3]:_cloth_panel(Vector3(x,1.8,4.24),0.,1.18,2.1,MOSS)
	for x:float in [28.,30.5,33.]:_cloth_panel(Vector3(x,2.,-2.84),PI,1.33,2.1,WINE)
	for x:float in [2.6,6.3]:_cloth_panel(Vector3(.14,1.9,-x),PI*.5,1.4,2.08,VELVET)
	_rug(Vector3(2.25,0.,-10.2),2.6,4.2,WINE)
	_rug(Vector3(32.1,0.,8.2),3.2,3.6,INDIGO)
	_rug(Vector3(29.5,0.,-11.6),3.4,3.2,MOSS)
	_colored_light(Vector3(2.3,3.,-9.),Color("#ffae6b"),4.6,1.20)
	_colored_light(Vector3(32.4,3.,7.9),Color("#87c9d0"),4.9,1.10)
	# Upper gallery framed cloth and diamond runners, and a starry sky lounge.
	for x:float in [12.5,15.5,22.9]:_cloth_panel(Vector3(x,UPPER+1.9,10.85),PI,1.8,2.3,MOSS)
	for z:float in [-10.5,-7.5,4.8]:_cloth_panel(Vector3(.14,UPPER+1.9,z),PI*.5,1.8,2.2,WINE)
	_rug(Vector3(17.2,UPPER,8.5),11.5,3.4,MOSS)
	_rug(Vector3(20.,SKY,-1.6),7.0,10.0,INDIGO)
	for x:float in [16.8,20.6,23.3]:_cloth_panel(Vector3(x,SKY+1.75,4.86),PI,1.75,2.1,INDIGO)
	for x:float in [10.5,13.0,19.,22.2]:
		if x>14.8:_cloth_panel(Vector3(x,SKY+1.75,-9.86),0.,1.55,2.1,VELVET)
		_lamp(Vector3(x,SKY+2.8,2.7),.38)
	_colored_light(Vector3(20.,SKY+2.7,-2.),Color("#b3b3ff"),6.5,1.3)
	_colored_light(Vector3(10.,SKY+2.75,0.),Color("#edb479"),5.0,1.0)

func _club_emblems()->void:
	# Giant stitched boots and denim trousers on the outer facade. The
	# playful silhouette is visible from the incoming cliff walk, and the
	# same motif hangs over the interior atrium without touching its floor.
	for pos:Vector3 in [Vector3(12.8,6.7,11.30),Vector3(21.5,6.7,11.30)]:
		_piece(pos,Vector3(2.5,2.8,.18),FRAME)
		_piece(pos+Vector3.BACK*.13,Vector3(2.29,2.59,.10),WINE)
		for y:float in [-1.18,1.18]:_piece(pos+Vector3(0,y,.205),Vector3(2.29,.065,.058),GILT)
	var boot:=Vector3(12.72,6.67,11.56)
	for s:float in [-1.,1.]:
		var q:=boot+Vector3(s*.51,.0,0.)
		_piece(q+Vector3.UP*.27,Vector3(.48,1.28,.22),TRIM,Basis(Vector3.FORWARD,s*.12))
		_piece(q+Vector3(s*.10,-.55,.015),Vector3(.77,.39,.27),TRIM)
		_piece(q+Vector3(s*.13,-.74,.045),Vector3(.84,.13,.27),IRON)
		_piece(q+Vector3(0,.79,.05),Vector3(.54,.16,.27),GILT)
		for y:float in [-.1,.13,.36]:_piece(q+Vector3(0,y,.16),Vector3(.33,.035,.034),IVORY)
	var pants:=Vector3(21.5,6.68,11.57)
	_piece(pants+Vector3.UP*.70,Vector3(1.35,.55,.26),INDIGO)
	_piece(pants+Vector3.UP*.98,Vector3(1.37,.13,.29),GILT)
	for s:float in [-1.,1.]:
		var q:=pants+Vector3(s*.37,-.24,0.)
		_piece(q,Vector3(.58,1.5,.25),DENIM,Basis(Vector3.FORWARD,s*.11))
		_piece(q+Vector3(s*.08,.04,.136),Vector3(.024,1.36,.022),IVORY,Basis(Vector3.FORWARD,s*.11))
		_piece(q+Vector3(s*.08,-.73,.045),Vector3(.62,.13,.27),INDIGO)
	# Full-size cloth pants and boot decorations strung high across the
	# atrium. No physics, no additional shadowed lights.
	for x:float in [12.6,17.0,21.3]:
		_beam(Vector3(x,7.95,-1.7),Vector3(x,7.18,-1.7),.025,IRON)
		if x==17.:
			_piece(Vector3(x,7.02,-1.7),Vector3(.82,.32,.07),DENIM)
			for s:float in [-1.,1.]:_piece(Vector3(x+s*.21,6.50,-1.7),Vector3(.34,.92,.07),INDIGO,Basis(Vector3.FORWARD,s*.19))
		else:
			for s:float in [-1.,1.]:
				_piece(Vector3(x+s*.28,6.92,-1.7),Vector3(.31,.62,.14),TRIM)
				_piece(Vector3(x+s*.35,6.58,-1.65),Vector3(.50,.20,.22),IRON)
				_piece(Vector3(x+s*.28,7.22,-1.7),Vector3(.34,.11,.17),GILT)

func _console(at:Vector3)->void:
	_piece(at+Vector3.UP*.48,Vector3(3.5,.96,.94),FRAME)
	_piece(at+Vector3.UP*1.01,Vector3(3.64,.13,1.03),TRIM)
	_solid(at+Vector3.UP*.55,Vector3(3.64,1.10,1.03),"DJConsole")
	for x:float in [-1.05,1.05]:
		_piece(at+Vector3(x,1.13,0),Vector3(.75,.12,.63),IRON)
		_piece(at+Vector3(x,1.20,0),Vector3(.51,.035,.51),JADE)
func _lounge(at:Vector3)->void:
	_piece(at+Vector3.UP*.29,Vector3(1.65,.58,.68),FRAME)
	_piece(at+Vector3.UP*.63,Vector3(1.67,.25,.70),FABRIC)
	_piece(at+Vector3(0,.85,-.27),Vector3(1.68,.65,.18),FABRIC)
	_solid(at+Vector3.UP*.48,Vector3(1.68,.98,.70),"LoungeBench")
func _banner(at:Vector3,title:String)->void:
	_piece(at,Vector3(4.2,.65,.1),RED)
	var l:=Label3D.new();l.text=title;l.font_size=40;l.pixel_size=.012;l.modulate=Color("#ffe3a6");l.outline_size=5;l.position=at+Vector3.BACK*.06;add_child(l)
func _waypoint(at:Vector3,title:String)->void:
	_piece(at+Vector3.UP*.9,Vector3(.12,1.8,.12),FRAME);_banner(at+Vector3.UP*1.67,title)
	(get_child(-1) as Label3D).billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
func _light(at:Vector3,range_:float,energy:float)->void:
	var lamp:=OmniLight3D.new();lamp.position=at;lamp.omni_range=range_;lamp.light_energy=energy;lamp.light_color=Color("#ffd19e");lamp.shadow_enabled=false;lamp.distance_fade_enabled=true;lamp.distance_fade_begin=30.;lamp.distance_fade_length=12.;add_child(lamp)

func _dance_border(a:Vector2,b:Vector2,level:float) -> void:
	for z:float in [a.y,b.y]:
		_piece(Vector3((a.x+b.x)*.5,level+.008,z),Vector3(b.x-a.x,.014,.077),TRIM)
	for x:float in [a.x,b.x]:
		_piece(Vector3(x,level+.008,(a.y+b.y)*.5),Vector3(.077,.014,b.y-a.y),TRIM)


func _platform(x0:float,z0:float,x1:float,z1:float,y:float,label:String) -> void:
	var run:=z1-z0
	var n:=ceili(run/.39)
	for i in n:
		var z:=lerpf(z0,z1,(i+.5)/n)
		_piece(Vector3((x0+x1)*.5,y-.073,z),Vector3(x1-x0,.146,run/n-.008),TRIM if i%11==6 else PLANK)
	_piece(Vector3((x0+x1)*.5,y-.23,z1),Vector3(x1-x0,.32,.23),FRAME)
	_solid(Vector3((x0+x1)*.5,y-.12,(z0+z1)*.5),Vector3(x1-x0,.24,run+.035),label)


func _lamp(p:Vector3,size:float) -> void:
	_piece(p,Vector3(size*.76,size,size*.76),AMBER)
	for y in [-size*.51,size*.51]:
		_piece(p+Vector3.UP*y,Vector3(size*.98,.047,size*.98),FRAME)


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
	if color in [FRAME,PLANK,TRIM,RED,JADE]:
		m.albedo_texture=preload("res://assets/textures/painted/timber.png")
		m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/timber_n.png");m.normal_scale=.54
		m.albedo_color=color.lightened(.46);m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*1.15
	elif color==ROOF:
		m.albedo_texture=preload("res://assets/textures/painted/tiles.png")
		m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/painted/tiles_n.png");m.normal_scale=.46
		m.albedo_color=color.lightened(.23);m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*.9
	elif color in [INDIGO,WINE,VELVET,MOSS,GOLD_CLOTH,IVORY,FABRIC]:
		m.roughness=.98
	elif color==GILT:
		m.roughness=.56;m.metallic=.26
	elif color==STONE:
		m.albedo_texture=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
		m.normal_enabled=true;m.normal_texture=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp");m.normal_scale=.38;m.uv1_triplanar=true
		m.uv1_scale=Vector3.ONE*.7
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
