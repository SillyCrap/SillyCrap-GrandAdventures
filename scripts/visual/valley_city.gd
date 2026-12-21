extends RefCounted
## The distant city below the south lookout. All foundations sit beyond
## Terrain.Z1 and terminate in MountainLevel's snow plane. No physics here.
const Paint := preload("res://scripts/visual/painted_mesh.gd")
const LIGHTING := preload("res://shaders/south_city_rooms.gdshader")
const FLOOR_Y := -36.5
const STONE := Color("#72645c")
const SNOW := Color("#e5ecf4")
const TILE := Color("#232938")
const RED := Color("#a2321a")
const GOLD := Color("#edaa43")
# Front, back, elevation, centreline, half-width, rows, bays per side.
# Leave a broad processional lane from the stone bridge to the bell tower.
const BENCHES := [
	[127.,157.,-20.,-6.,83.,4,10],
	[171.,193.,-14.,-6.,91.,3,11],
	[193.,216.,-7.,-1.,84.,3,10],
	[216.,237.,-.5,4.,73.,3,9],
	[237.,261.,4.,8.,64.,3,8],
	[261.,284.,7.,11.,55.,3,7],
]
# x, z, bench, scale, tiers
const TOWERS := [
	[8.,247.,4,1.56,7], [-48.,181.,1,1.45,5], [45.,204.,2,1.48,5],
	[-26.,224.,3,1.01,4], [27.,229.,3,.96,4],
]

const CROSSINGS := [-67.,-6.,59.]

var blocks := Paint.new()
var tower_rooms := Paint.new()
static var _house_mesh: ArrayMesh
static var _finish: ShaderMaterial
var rng := RandomNumberGenerator.new()
var roofs: Array[Transform3D] = []
var washes: Array[Color] = []


func build(parent: Node3D) -> MultiMeshInstance3D:
	rng.seed = 21
	for i in BENCHES.size():
		_district(i)
	for t in TOWERS:
		var y: float = BENCHES[t[2]][2]
		_tower(Vector3(t[0],y,t[1]),t[3],t[4])
	_canal()
	_flanks(parent)
	blocks.install(parent,"SouthCityWallsAndSpires")
	tower_rooms.install(parent,"SouthCityTowerInteriors",_room_finish())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = house_mesh()
	mm.instance_count = roofs.size()
	for i in roofs.size():
		mm.set_instance_transform(i,roofs[i])
		mm.set_instance_color(i,washes[i])
	var skyline := MultiMeshInstance3D.new()
	skyline.name = "FarSouthSkyline"
	skyline.multimesh = mm
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(skyline)
	return skyline


func _district(idx: int) -> void:
	var spec: Array = BENCHES[idx]
	var front: float = spec[0]
	var back: float = spec[1]
	var y: float = spec[2]
	var cx: float = spec[3]
	var width: float = spec[4]
	var rows: int = spec[5]
	var bays: int = spec[6]
	var mid := Vector3(cx,y,(front+back)*.5)
	var h := y-FLOOR_Y+.3
	blocks.box(mid-Vector3.UP*h*.5,Vector3(2*width,h,back-front),STONE)
	blocks.box(mid,Vector3(2*width+.65,.37,back-front+.35),SNOW)
	var spacing := (width-7.0)/bays
	var depth := (back-front-2.)/rows
	for side: int in [-1,1]:
		var wall := Vector3(cx+side*(width+5.)*.5,y+.96,front)
		# The outer canal bridges need a gap in the retaining wall.
		if idx == 1:
			var bridge: float = CROSSINGS[0 if side < 0 else 2]
			_wall(cx+side*5.,bridge-side*3.3,wall)
			_wall(bridge+side*3.3,cx+side*width,wall)
		else:
			_wall(cx+side*5.,cx+side*width,wall)
		for k in 6:
			var foot := Vector3(cx+side*(7.+(width-9.)*k/5.),y-2.,front-.54)
			blocks.box(foot, Vector3(1.65,7.5,1.1),Color("#635552"))
			blocks.box(foot+Vector3.UP*3.81,Vector3(1.94,.28,1.25),SNOW)
			if k == 1 or k == 4:
				_fir(foot+Vector3(side*3.,2.1,1.92),4.5+fposmod(foot.x,4.0))
		for j in rows:
			# A break between blocks makes a cross street; keep courts clear.
			var offset := rng.randf_range(-.54,.54)
			for k in bays:
				var x := cx+side*(6.+spacing*(k+.5)+offset)
				var z := front+1.65+depth*(j+.5)+rng.randf_range(-.26,.26)
				if _in_court(x,z):
					continue
				var size := Vector3(spacing*rng.randf_range(.68,.88),rng.randf_range(3.8,7.4),depth*.82)
				var turn := rng.randf_range(-.12,.12)
				if (k+idx)%4==1:
					turn += PI*.5
					size.x = depth*.76
					size.z = spacing*.80
				roofs.append(Transform3D(Basis(Vector3.UP,turn).scaled_local(size),Vector3(x,y,z)))
				var tint := [Color("#fff1d0"),Color("#bcd7e2"),Color.WHITE,Color("#e1c2ba")][rng.randi_range(0,3)] as Color
				washes.append(tint)
	# Ramps and roofed portals tie the centreline together.
	if idx>=2:
		var lower: Array = BENCHES[idx-1]
		var start := Vector3(lower[3],lower[2],front-12.)
		var end := Vector3(cx,y,front+.2)
		blocks.beam(start,end,6.3,.65,Color("#bbb1a6"))
		for s: int in [-1,1]:
			var rail := Vector3(s*3,.72,0)
			blocks.beam(start+rail,end+rail,.45,1.1,STONE)
	if idx in [0,1,3]:
		for side: int in [-1,1]:
			blocks.box(Vector3(cx+side*4.,y+2.4,front),Vector3(1.2,5,2.2),RED)
		blocks.box(Vector3(cx,y+4.65,front),Vector3(10.3,.9,3.),RED)
		_swept(Vector3(cx,y+5.2,front),6.9,3.35,2.6,GOLD)


func _wall(left: float, right: float, wall: Vector3) -> void:
	wall.x = (left+right)*.5
	var span := absf(right-left)
	blocks.box(wall,Vector3(span,2.,1.2),STONE)
	blocks.box(wall+Vector3.UP,Vector3(span+.30,.52,1.9),TILE)
	blocks.box(wall+Vector3.UP*1.32,Vector3(span+.50,.19,1.96),SNOW)


# Irregular evergreens punctuate long runs of stone and tile.
func _fir(at: Vector3, height: float) -> void:
	blocks.box(at+Vector3.UP*.7,Vector3(.43,1.6,.43),Color("#59352b"))
	for layer in 3:
		var base := at+Vector3.UP*height*(.13+layer*.23)
		var tip := base+Vector3.UP*height*.42
		var r := (.22-layer*.037)*height
		for k in 6:
			var a := base+Basis(Vector3.UP,k*TAU/6.).z*r
			var b := base+Basis(Vector3.UP,(k+1)*TAU/6.).z*r
			blocks.quad(a,a.lerp(tip,.25),b.lerp(tip,.25),b,Color("#21463f"))
			blocks.tri(a.lerp(tip,.25),tip,b.lerp(tip,.25),SNOW)


func _in_court(x: float,z: float) -> bool:
	if absf(z-164.) < 14.:
		for x_bridge: float in CROSSINGS:
			if absf(x-x_bridge) < 5.9:
				return true
	for t in TOWERS:
		if absf(x-t[0])<4.1*t[3]+3.2 and absf(z-t[1])<4.1*t[3]+3.2:
			return true
	return false


# The river is behind the lower ward. All three crossings meet both banks.
func _canal() -> void:
	blocks.box(Vector3(0,-21.45,164),Vector3(160,.3,13.99),Color("#388e9c"))
	for x in CROSSINGS:
		var prev := Vector3(x,-19.8,156.5)
		for k in range(1,9):
			var t := k/8.
			var p := Vector3(x,lerpf(-19.8,-13.8,t)+sin(PI*t)*2.2,156.5+15.*t)
			blocks.beam(prev,p,5.5,.82,STONE)
			for side: int in [-1,1]:
				var rail := Vector3(side*2.52,.76,0)
				blocks.beam(prev+rail,p+rail,.34,.48,SNOW)
				blocks.box(p+rail*.98,Vector3(.46,1.2,.46),STONE)
			prev = p


func _tower(at: Vector3,s: float,tiers: int) -> void:
	blocks.box(at+Vector3.UP*.37*s,Vector3(6.95,.8,6.95)*s,STONE)
	var y := .78
	for i in tiers:
		var half := 2.83-i*.205
		var h := 2.44-.125*i
		var center := at+Vector3.UP*s*(y+h*.5)
		_room(blocks,tower_rooms,center,Vector3(half*2,h,half*2)*s,RED,3)
		y += h
		var lip := half+1.22
		_swept(at+Vector3.UP*s*y,lip*s,lip*s,(1.7 if i==tiers-1 else 1.07)*s,GOLD if tiers==7 or i==tiers-1 else TILE)
		y += .74
	var top := at+Vector3.UP*y*s
	blocks.box(top+Vector3.UP*1.8*s,Vector3(.18,3.6,.18)*s,GOLD)
	for k in 4:
		blocks.box(top+Vector3.UP*(1.08+.49*k)*s,Vector3(.92-.19*k,.22,.92-.19*k)*s,GOLD)


func _swept(at: Vector3,w: float,d: float,h: float,tint: Color) -> void:
	for face in 4:
		var b := Basis(Vector3.UP,face*PI*.5)
		var x := b.x*(w if face%2==0 else d)
		var z := b.z*(d if face%2==0 else w)
		var a := at+z-x+Vector3.UP*h*.41
		var m := at+z
		var c := at+z+x+Vector3.UP*h*.41
		var ridge := at+Vector3.UP*h
		for pair in [[a,m],[m,c]]:
			var left: Vector3 = pair[0]
			var right: Vector3 = pair[1]
			blocks.tri(left,ridge,right,tint)
			blocks.beam(left,right,.22,.27,SNOW)
			blocks.quad(left-Vector3.UP*.37,left,right,right-Vector3.UP*.37,TILE)
			blocks.tri(left,right,at,TILE)


func _flanks(parent: Node3D) -> void:
	# Two ridges return into the mountains behind the town, burying the
	# cut ends of the retaining walls without overlapping playable ground.
	for side: int in [-1,1]:
		for i in 3:
			var m := MeshInstance3D.new()
			m.mesh = Mountains.mountain_mesh(739+i+side*18,128.,74.+i*13.,.22,32)
			m.position = Vector3(side*(125.-i*19.),FLOOR_Y,184.+i*62.)
			m.material_override = Mountains.material()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m)


static func _room_finish()->ShaderMaterial:
	if _finish==null:
		_finish=ShaderMaterial.new()
		_finish.shader=LIGHTING
	return _finish


# Several hundred houses still use one MultiMesh. Four actual cut faces and
# one floor, divider and table per shell instead of solid glowing strips.
# The houses and towers are only viewed across the ravine: no per-pane nodes.
static func _room(shell,interior,center:Vector3,size:Vector3,wall:Color,count:int)->void:
	var half_h:=size.y*.5
	var low:=-size.y*.23
	var high:=size.y*.23
	for face in 4:
		var pose:=Basis(Vector3.UP,face*PI*.5)
		var span:float=size.x if face%2==0 else size.z
		var depth:float=size.z*.5 if face%2==0 else size.x*.5
		var pitch:=span/(count+1.)
		var width:=pitch*.55
		_panel(shell,center,pose,depth,-span*.5,span*.5,-half_h,low,wall)
		_panel(shell,center,pose,depth,-span*.5,span*.5,high,half_h,wall)
		var edge:=-span*.5
		for i in count:
			var x:float=(float(i)-(count-1)*.5)*pitch
			_panel(shell,center,pose,depth,edge,x-width*.5,low,high,wall.darkened(.16))
			edge=x+width*.5
		_panel(shell,center,pose,depth,edge,span*.5,low,high,wall.darkened(.16))
	# These are actual shapes in shared local space. Both the near view
	# through one opening and the far side see the same floor and furniture.
	interior.box(center+Vector3.DOWN*size.y*.31,Vector3(size.x*.97,size.y*.065,size.z*.97),Color(.59,.32,.13,0.))
	interior.box(center+Vector3.UP*size.y*.37,Vector3(size.x*.97,size.y*.06,size.z*.97),Color(.46,.29,.16,0.))
	interior.box(center+Vector3(-size.x*.08,0.,size.z*.014),Vector3(size.x*.28,size.y*.49,size.z*.22),Color(.43,.26,.12,0.))
	interior.box(center+Vector3(size.x*.20,-size.y*.131,-size.z*.14),Vector3(size.x*.27,size.y*.28,size.z*.23),Color(.78,.48,.21,0.))


static func _panel(out,center:Vector3,pose:Basis,depth:float,l:float,r:float,lo:float,hi:float,wall:Color)->void:
	out.quad(center+pose*Vector3(l,lo,depth),center+pose*Vector3(l,hi,depth),
		center+pose*Vector3(r,hi,depth),center+pose*Vector3(r,lo,depth),wall)


static func house_mesh() -> ArrayMesh:
	if _house_mesh!=null:
		return _house_mesh
	var kit := Paint.new()
	_room(kit,kit,Vector3(0,.38,0),Vector3(.79,.76,.68),Color("#ad6243"),2)
	for s: int in [-1,1]:
		var z := Vector3.BACK*s
		var x := Vector3.RIGHT*s
		var p := Vector3.UP*.76
		var a := p-x*.5+z*.5
		var b := p+x*.5+z*.5
		var left := p-x*.29+Vector3.UP*.34
		var right := p+x*.29+Vector3.UP*.34
		kit.quad(a.lerp(left,.20),left,right,b.lerp(right,.20),TILE)
		kit.tri(b,right,b-z,TILE)
		kit.quad(a,a.lerp(left,.20),b.lerp(right,.20),b,SNOW)
	_house_mesh=kit.finish(_room_finish())
	return _house_mesh
