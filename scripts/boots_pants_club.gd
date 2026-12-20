extends Node3D
## First Boots and Pants silhouette and walkable deck. No dancing/party logic yet.
const ANCHOR := Vector3(103.0,54.65,-382.0)
const OUT := [Vector2(95.2,-372.35),Vector2(97.8,-375.35),Vector2(101.0,-378.48)]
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
var pieces: Dictionary[Color,Array] = {}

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
	_boards(Vector3(-5.0,-.10,-5.88),Vector3(7.0,.0,3.55),true)
	_braced_foundation()
	_hall()
	for z in [-4.75,-1.50]:
		_piece(Vector3(-.52,.007,z),Vector3(5.53,.014,.067),FRAME)
	for x in [-3.28,2.24]:
		_piece(Vector3(x,.007,-3.125),Vector3(.067,.014,3.25),FRAME)
	_rails()
	_lantern_line(Vector3(-4.22,2.8,.02),Vector3(5.92,2.8,.02))
	_plaque("BOOTS & PANTS CLUB",Vector3(-.5,2.68,.57),.0108)
	_flush()

func _footpath() -> void:
	var top: float = ground.land_face_y(OUT[0].x,OUT[0].y)-.07
	nav = PackedVector3Array([
		Vector3(OUT[0].x,top,OUT[0].y)-ANCHOR,
		Vector3(OUT[1].x,lerpf(top,ANCHOR.y,.56),OUT[1].y)-ANCHOR,
		Vector3(OUT[2].x,ANCHOR.y,OUT[2].y)-ANCHOR,
		Vector3(-1.98,0,2.35),Vector3(-.55,0,.70),Vector3(-.55,0,-2.67)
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

func _boards(a: Vector3,b: Vector3,solid: bool) -> void:
	var n := ceili((b.z-a.z)/.38)
	for i in n:
		var z := lerpf(a.z,b.z,(i+.5)/n)
		_piece(Vector3((a.x+b.x)*.5,-.072,z),Vector3(b.x-a.x,.144,(b.z-a.z)/n-.01),TRIM if i%7==4 else PLANK)
	_piece(Vector3((a.x+b.x)*.5,-.24,b.z),Vector3(b.x-a.x,.33,.24),FRAME)
	if solid: _solid(Vector3((a.x+b.x)*.5,-.13,(a.z+b.z)*.5),Vector3(b.x-a.x,.26,b.z-a.z),"ClubDeck")

func _braced_foundation() -> void:
	for x in [-4.55,-.55,3.33,6.45]:
		var a := Vector3(x,-.25,-5.42)
		var b := Vector3(x,-.25,3.08)
		_foot(a,.30)
		_foot(b,.30)
		_beam(a,b,.31,FRAME)
		for z in [-5.42,3.08]:
			var w := ANCHOR+Vector3(x,0,z)
			var surface: float = ground.land_face_y(w.x,w.z)-ANCHOR.y
			if x>0 and surface < -1.2:
				var back:=Vector3(x-3.6,-.28,z)
				var lower:=Vector3(x,maxf(surface-.24,-4.4),z)
				var lower_in:=Vector3(x-3.6,lower.y,z)
				_beam(back,lower,.22,FRAME)
				_beam(Vector3(x,-.28,z),lower_in,.22,FRAME)
				_beam(lower,lower_in,.21,FRAME)

func _foot(p:Vector3,thickness:=.16) -> void:
	var w := p+ANCHOR
	var y:float = ground.land_face_y(w.x,w.z)-ANCHOR.y-.32
	if y<p.y-.13:
		_beam(p,Vector3(p.x,y,p.z),thickness,FRAME)

func _hall() -> void:
	var left := -4.52; var right := 3.38; var rear := -5.47; var front := -.38
	for x: float in [left,right]:
		for z: float in [rear,-3.34,front]:
			_piece(Vector3(x,2.08,z),Vector3(.22,4.16,.24),FRAME)
		_piece(Vector3(x,1.85,(rear+front)*.5),Vector3(.18,3.70,front-rear),TRIM)
		_solid(Vector3(x,1.11,(rear+front)*.5),Vector3(.16,2.22,front-rear),"ClubSide")
	_piece(Vector3((left+right)*.5,1.85,rear),Vector3(right-left,3.70,.19),TRIM)
	_solid(Vector3((left+right)*.5,1.11,rear),Vector3(right-left,2.22,.16),"ClubRear")
	for x in [-2.97,1.86]:
		_piece(Vector3(x,1.09,front),Vector3(2.9,2.18,.17),FRAME)
		_solid(Vector3(x,1.08,front),Vector3(2.92,2.16,.17),"ClubFrontJamb")
	for i in 8:
		var x := left+(i+.5)*(right-left)/8.
		_piece(Vector3(x,3.29,front),Vector3((right-left)/8.-.028,1.2,.17),TRIM)
		if i in [2,3,4,5]:
			_piece(Vector3(x,3.37,front+.104),Vector3(.73,.58,.035),AMBER)
			_piece(Vector3(x,3.37,front+.128),Vector3(.045,.58,.019),FRAME)
	# Barndoor wings pushed out of the opening. Only the jambs have collision.
	for side in [-1.,1.]:
		var p := Vector3(-.55+side*1.70,1.04,front+.29)
		var orient := Basis(Vector3.UP,side*.81)
		_piece(p,Vector3(1.07,2.01,.145),PLANK,orient)
		for y in [.44,1.58]: _piece(Vector3(p.x,y,p.z)+orient.z*.088,Vector3(1.10,.14,.09),FRAME,orient)
	_beam(Vector3(left,2.30,front+.09),Vector3(right,2.30,front+.09),.22,FRAME)
	_beam(Vector3(left,4.08,front+.07),Vector3(right,4.08,front+.07),.23,FRAME)
	for end in [rear,front]:
		for j in 13:
			var x: float = lerpf(left,right,(j+.5)/13.)
			var rise := maxf(.15,1.46-absf(x+.56)*.32)
			_piece(Vector3(x,4.05+rise*.5,end),Vector3((right-left)/13.-.025,rise,.14),TRIM)
	# Twin steep roof faces, then patchy trapped snow strips.
	for side in [-1.,1.]:
		var apex := Vector3(-.56,5.62,-2.91)
		var eave := Vector3(-.56+side*4.75,3.88,-2.91)
		var orix := (eave-apex).normalized()
		var up := Vector3(-orix.y*side,orix.x*side,0)
		var basis := Basis(orix*side,up,Vector3.BACK)
		var center := (apex+eave)*.5
		_piece(center,Vector3(apex.distance_to(eave),.22,6.79),ROOF,basis)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 16:
			var z0 := -3.33+i*.416
			var z1 := z0+.416
			var w0 := .62+.29*sin(i*1.08)+.16*sin(i*2.3)
			var w1 := .62+.29*sin((i+1)*1.08)+.16*sin((i+1)*2.3)
			var a := apex+Vector3(0,0,z0)+up*.134
			var b := apex+Vector3(0,0,z1)+up*.134
			var c := a+orix*(2.9+w0)
			var d := b+orix*(2.9+w1)
			for v in ([a,b,d,a,d,c] if side>0 else [a,d,b,a,c,d]): st.add_vertex(v)
		st.generate_normals()
		var layer := MeshInstance3D.new()
		layer.mesh=st.commit(); layer.material_override=_material(SNOW)
		layer.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		add_child(layer)
	_piece(Vector3(-.56,5.62,-2.91),Vector3(.16,.15,6.97),FRAME)

func _rails() -> void:
	var a:=Vector3(-4.9,0,3.45);var b:=Vector3(6.9,0,3.45)
	_rail(a,Vector3(-3.44,0,3.45))
	_rail(Vector3(-.54,0,3.45),b)
	_rail(b,Vector3(6.9,0,-5.75))
	_rail(Vector3(6.9,0,-5.75),Vector3(-4.9,0,-5.75))
	_rail(Vector3(-4.9,0,-5.75),a)

func _rail(a:Vector3,b:Vector3,shortening:=false) -> void:
	if shortening: a=a.lerp(b,.24)
	var length := a.distance_to(b)
	var n := maxi(1,ceili(length/1.7))
	for i in n+1: _piece(a.lerp(b,float(i)/n)+Vector3.UP*.53,Vector3(.135,1.08,.135),FRAME)
	for h in [.37,.86]: _beam(a+Vector3.UP*h,b+Vector3.UP*h,.089,TRIM)
	var z := Vector3(b.x-a.x,0,b.z-a.z).normalized()
	_solid((a+b)*.5+Vector3.UP*.51,Vector3(.13,1.02,length),"ClubGuard",Basis(Vector3.UP.cross(z),Vector3.UP,z))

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
	if not pieces.has(color): pieces[color]=[]
	pieces[color].append(Transform3D(basis.scaled_local(size),at))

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
	for k in pieces:
		var draw:=MultiMeshInstance3D.new();var batch:=MultiMesh.new();var block:=BoxMesh.new()
		block.size=Vector3.ONE;block.material=_material(k)
		batch.mesh=block;batch.transform_format=MultiMesh.TRANSFORM_3D;batch.instance_count=pieces[k].size()
		for i in batch.instance_count: batch.set_instance_transform(i,pieces[k][i])
		draw.multimesh=batch;add_child(draw)
	pieces.clear()
