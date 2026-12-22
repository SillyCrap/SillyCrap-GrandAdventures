extends Node3D
## Golden Spur, the freight terrace of the West Switchback Harbor.
## Scenic freight plaza is deliberately not a ferry dock/boarding trigger.
## The established passenger terminal and its approach remain untouched.
const ART = preload("res://scripts/dock_harbor_art.gd")
const ROCK = preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const HONEY = preload("res://shaders/bee_latis_honey_fluid.gdshader")
const CARGO := Vector2(-181.,-452.)
const HALF := Vector2(11.,14.)
const START := Vector2(-177.,-493.)
const STREAM_START := Vector2(-162.,-430.)
const CATCH := Vector2(-198.,-430.)
var terrain: Node
var art: Node3D
var walk: StaticBody3D
var stone: Material
var wood: Material
var dark: Material
var tile: Material
var paper: Material
var gold: Material
var snow: Material
var honey: ShaderMaterial
var cargo_y := 0.
var catch_y := 0.
var route := PackedVector3Array()
var flume := PackedVector3Array()
var support_clearance := INF

func build(ground: Node) -> Node3D:
	name = "GoldenSpurWestFreightHarbor"
	terrain = ground
	stone = Mats.snowy(ROCK,.61,.06,Color("#958a75"),true,.93,.78)
	wood = Mats.snowy(Mats.wood_texture(),.78,.035,Color("#b7855e"),false,.92,.63)
	dark = Mats.snowy(Mats.wood_texture(),.78,.02,Color("#654936"),false,.89,.69)
	tile = Mats.roof("green")
	paper = Mats.paper(.90)
	gold = ART._finish(Color("#ca9342"),.46,.35)
	snow = Mats.world_powder_shell()
	honey = ShaderMaterial.new()
	honey.shader = HONEY
	honey.set_shader_parameter("catch_centers", Vector4(CATCH.x+2.8,CATCH.y,999.,999.))
	honey.set_shader_parameter("flow_speed",.82)
	art = ART.new()
	art.timber = wood
	art.dark_timber = dark
	add_child(art)
	walk = StaticBody3D.new()
	walk.name = "FreightTerraceAndWalk"
	add_child(walk)
	cargo_y = _max_ground(CARGO,HALF-Vector2(.2,.2))+.85
	_terrace()
	art.flush("GoldenSpurTerraceJoinery")
	_walkway()
	art.flush("GoldenSpurApproach")
	_honeyworks()
	art.flush("GoldenSpurFlumeMasonry")
	return self

func ground_y(x: float,z: float) -> float:
	# Production height map is the visible triangular collision surface.
	if terrain.has_method("land_face_y") and terrain.get("heights") != null and terrain.get("heights").size() > 0:
		return float(terrain.call("land_face_y",x,z))
	return float(terrain.call("height_at",x,z))

func _max_ground(c: Vector2, half: Vector2) -> float:
	var answer := -INF
	for x in range(9):
		for z in range(9):
			var p := c + Vector2(half.x*(float(x)/4.-1.),half.y*(float(z)/4.-1.))
			answer = maxf(answer,ground_y(p.x,p.y))
	return answer

func _box(c: Vector3,s: Vector3,m: Material,collision := false,basis := Basis.IDENTITY) -> void:
	art.box(c,s,m,basis)
	if collision:
		var sh := BoxShape3D.new()
		sh.size = s
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.transform = Transform3D(basis,c)
		walk.add_child(cs)

func _round(at:Vector3,r:float,height:float,finish:Material,ratio:=1.0,axes:=Basis.IDENTITY)->void:
	# Full 48-sector shell on the large visible cistern and freight casks,
	# avoiding the little prop helper's 8-sided silhouette at harbor scale.
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=48
	mesh.rings=1
	mesh.top_radius=r*ratio
	mesh.bottom_radius=r
	mesh.height=height
	art._batch(mesh,finish,Transform3D(axes,at))

func _support(at: Vector3,w: float, depth: float) -> void:
	var floor := ground_y(at.x,at.z)-.7
	var h := at.y-floor
	if h <= 0.: return
	support_clearance = minf(support_clearance, h)
	# Heavy squared piers with broad bedrock shoes rather than hovering timber legs.
	_box(Vector3(at.x,(at.y+floor)*.5,at.z),Vector3(w,h,depth),stone)
	_box(at+Vector3.DOWN*.27,Vector3(w+.48,.54,depth+.48),stone)
	_box(Vector3(at.x,floor+.8,at.z),Vector3(w+.65,1.6,depth+.65),stone)

func _rail(a: Vector3,b: Vector3) -> void:
	var d := b-a
	var n := maxi(1,ceili(d.length()/2.3))
	var basis := Basis.looking_at(d.normalized(),Vector3.UP)
	for i in range(n+1):
		var p := a.lerp(b,float(i)/n)
		_box(p+Vector3.UP*.65,Vector3(.23,1.3,.23),dark)
		_box(p+Vector3.UP*1.32,Vector3(.33,.12,.33),snow)
	for y in [.38,1.12]:
		_box((a+b)*.5+Vector3.UP*y,Vector3(.14,.13,d.length()),wood,false,basis)
	# One continuous rail guard.
	var shape := BoxShape3D.new()
	shape.size = Vector3(.17,1.20,d.length())
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = Transform3D(basis,(a+b)*.5+Vector3.UP*.66)
	walk.add_child(c)

func _lantern(p: Vector3) -> void:
	_box(p+Vector3.UP*1.50,Vector3(.18,3.,.18),dark)
	_box(p+Vector3(0,2.90,.37),Vector3(.20,.18,.88),dark)
	art.round_piece(p+Vector3(0,2.38,.68),.27,.66,paper,1.0)
	art.round_piece(p+Vector3(0,2.76,.68),.36,.11,dark,.72)
	art.round_piece(p+Vector3(0,2.01,.68),.32,.12,dark)
	art.round_piece(p+Vector3(0,2.03,.68),.12,.23,gold)
	var l := OmniLight3D.new()
	l.position = p+Vector3(0,2.38,.68)
	l.light_color = Color("#ffb450")
	l.light_energy = 1.0
	l.omni_range = 5.7
	l.shadow_enabled = false
	add_child(l)

func _terrace() -> void:
	var at := Vector3(CARGO.x,cargo_y,CARGO.y)
	var w := HALF.x*2.
	var d := HALF.y*2.
	_box(at+Vector3.DOWN*.63,Vector3(w,1.26,d),stone,true)
	# Continuous deck, visible paver blocks, and a powder fringe to keep center clear.
	for i in range(16):
		for j in range(20):
			var p := at+Vector3(-HALF.x+(i+.5)*w/16.,.025,-HALF.y+(j+.5)*d/20.)
			_box(p,Vector3(w/16.-.04,.09,d/20.-.04),wood)
	for x in [-9.3,-3.,3.,9.3]:
		for z in [-11.,-4.,4.,11.]:
			_support(at+Vector3(x,-1.12,z),2.0 if x<0 else 1.3,2.05)
	# Cargo berth facing valley; not a second passenger stop.
	for x in [-HALF.x+.25,HALF.x-.25]:
		_rail(at+Vector3(x,.08,-HALF.y+.3),at+Vector3(x,.08,HALF.y-.3))
		_box(at+Vector3(x,.12,0),Vector3(.65,.16,d-.4),snow)
	_rail(at+Vector3(-HALF.x+.3,.08,HALF.y-.25),at+Vector3(HALF.x-.3,.08,HALF.y-.25))
	# North connection opening at x=-177.
	for pair in [[-HALF.x+.3,1.5],[6.5,HALF.x-.3]]:
		_rail(at+Vector3(pair[0],.08,-HALF.y+.25),at+Vector3(pair[1],.08,-HALF.y+.25))
	for z in [-9.,0.,9.]:
		_lantern(at+Vector3(-9.6,.1,z))
	# Long covered freight exchange, distinct from the actual waiting platform.
	_storehouse(at+Vector3(5.,.12,4.))
	for z in [-9.,-3.,5.,10.]:
		art.mooring(at+Vector3(-9.3,.12,z))
		for k in 2:
			art.crate(at+Vector3(-7.1+.8*k,.12,z+.88),1.6 if k==0 else 1.27,"honey")
	# Large casks on the open freight deck.
	for z in [-7.,7.]:
		for x in [-3.5,-1.6]:
			var p := at+Vector3(x,1.03,z)
			_round(p,.70,1.65,dark,1.0)
			for y in [-.63,.63]:
				_round(p+Vector3.UP*y,.72,.11,gold)
			_round(p+Vector3.UP*.86,.65,.13,wood)
	var sign_text := Label3D.new()
	sign_text.text = "GOLDEN SPUR / FREIGHT"
	sign_text.font_size = 58
	sign_text.pixel_size = .027
	sign_text.modulate = Color("#f4d49a")
	sign_text.outline_size = 7
	sign_text.position = at+Vector3(5.,4.0,-4.1)
	sign_text.rotation.y = PI
	add_child(sign_text)

func _storehouse(p: Vector3) -> void:
	for x in [-3.45,3.45]:
		for z in [-6.8,0.,6.8]:
			_box(p+Vector3(x,2.,z),Vector3(.32,4.,.34),dark,true)
			_box(p+Vector3(x,.32,z),Vector3(.61,.64,.61),stone)
	for z in [-6.8,0.,6.8]:
		_box(p+Vector3(0,3.8,z),Vector3(7.4,.36,.39),dark)
	for x in [-3.45,3.45]:
		_box(p+Vector3(x,3.8,0),Vector3(.36,.39,14.),dark)
	var profile:Array[Vector2] = [Vector2(-4.45,.39),Vector2(-3.8,.10),Vector2(-3.1,.38),Vector2(-2.2,.9),Vector2(-1.1,1.58),Vector2(0,2.16),Vector2(1.1,1.58),Vector2(2.2,.9),Vector2(3.1,.38),Vector2(3.8,.10),Vector2(4.45,.39)]
	art.working_roof(p+Vector3.UP*4.02,profile,7.5,tile,dark,22)
	var snowline:Array[Vector2] = []
	for q in profile: snowline.append(q+Vector2(0,.10))
	art.working_roof(p+Vector3.UP*4.02,snowline,7.36,snow,dark,0,false)
	_box(p+Vector3(0,6.24,0),Vector3(.18,.23,15.05),gold)
	for z in [-4.8,-1.,3.,6.]:
		art.crate(p+Vector3(1.05,.02,z),1.6,"honey")
		art.crate(p+Vector3(2.1,.02,z),1.35,"honey")

func _walkway() -> void:
	# Short branch joins an existing pedestrian trail; does not overwrite that trail.
	var finish := Vector2(CARGO.x+4.,CARGO.y-HALF.y+.05)
	var count := 24
	for i in range(count+1):
		var t := float(i)/count
		var xz := START.lerp(finish,t)+Vector2(-2.3*sin(PI*t),0.)
		var y := _max_ground(xz,Vector2(2.1,.42))+.18
		y = maxf(y,lerpf(84.8,cargo_y+.09,t))
		route.append(Vector3(xz.x,y,xz.y))
	route[0].y = ground_y(START.x,START.y)+.10
	route[-1].y = cargo_y+.09
	for i in range(count-1,-1,-1):
		route[i].y = maxf(route[i].y,route[i+1].y-route[i].distance_to(route[i+1])*.37)
	for i in range(1,count+1):
		route[i].y = maxf(route[i].y,route[i-1].y-route[i-1].distance_to(route[i])*.37)
	# Begin on the terrain, omit raised end caps and keep joints flush.
	for i in count:
		var a := route[i]
		var b := route[i+1]
		var v := b-a
		var bas := Basis.looking_at(v.normalized(),Vector3.UP)
		_box((a+b)*.5+Vector3.DOWN*.10,Vector3(4.2,.20,v.length()+.045),wood,true,bas)
		if i>0 and i%4==0:
			_support(a-Vector3.UP*.18,.85,.95)
		if i>2:
			for s in [-1.,1.]:
				_rail(a+bas.x*2.01*s,b+bas.x*2.01*s)

func _honeyworks() -> void:
	# Source is the uphill ground; catch is a contained service cistern, with
	# its foundation sunk into the cliff. No separate fluid gameplay volume.
	var rx := 6.1
	var rz := 7.2
	catch_y = _max_ground(CATCH,Vector2(rx,rz))+.38
	var basin := Vector3(CATCH.x,catch_y,CATCH.y)
	_support(basin-Vector3.UP*.62,9.6,10.8)
	_round(basin-Vector3.UP*.55,6.8,1.2,stone,.94,Basis.from_scale(Vector3(1,1,1.12)))
	var pool := SurfaceTool.new()
	var local_basin := Vector3(CATCH.x,-18.4,CATCH.y)
	var pool_offset := basin-local_basin
	pool.begin(Mesh.PRIMITIVE_TRIANGLES)
	pool.set_material(honey)
	for k in 56:
		var a := TAU*float(k)/56.
		var b := TAU*float(k+1)/56.
		var p := basin+Vector3(cos(a)*rx,.01,sin(a)*rz)
		var q := basin+Vector3(cos(b)*rx,.01,sin(b)*rz)
		_triangle(pool,local_basin,p-pool_offset,q-pool_offset,Vector2(.5,.5),Vector2(.5+.5*cos(a),.5+.5*sin(a)),Vector2(.5+.5*cos(b),.5+.5*sin(b)))
		# Wide irregular quay masonry ring retains the honey.
		var m := (p+q)*.5+Vector3.UP*.25
		var basis := Basis.looking_at((q-p).normalized(),Vector3.UP)
		_box(m,Vector3(.76,.62,p.distance_to(q)+.18),stone,false,basis)
	_surface(pool,"HoneyCatchCistern",pool_offset)
	var steps := 40
	# Viscous flume follows the downhill rock face. Enforce descending elevation,
	# even over small terrain undulations, and terminate *inside* the catch surface.
	for i in range(steps+1):
		var f := float(i)/steps
		var e := STREAM_START.lerp(CATCH+Vector2(2.8,0),f)+Vector2(0.,1.2*sin(PI*f))
		var y := _max_ground(e,Vector2(.27,2.5))+.45
		if i==steps: y=catch_y+.055
		flume.append(Vector3(e.x,y,e.y))
	for i in range(steps-1,-1,-1):
		flume[i].y=maxf(flume[i].y,flume[i+1].y+.055)
	var channel := SurfaceTool.new()
	channel.begin(Mesh.PRIMITIVE_TRIANGLES)
	channel.set_material(honey)
	for i in steps:
		var a := flume[i]
		var b := flume[i+1]
		var f := float(i)/steps
		var g := float(i+1)/steps
		var wa := lerpf(1.4,2.5,smoothstep(.1,.6,f))
		var wb := lerpf(1.4,2.5,smoothstep(.1,.6,g))
		for j in 12:
			var u := float(j)/12.
			var v := float(j+1)/12.
			var pa := a+Vector3(0.,.32*sin(PI*u),wa*(u*2.-1.))
			var pb := a+Vector3(0.,.32*sin(PI*v),wa*(v*2.-1.))
			var qa := b+Vector3(0.,.32*sin(PI*u),wb*(u*2.-1.))
			var qb := b+Vector3(0.,.32*sin(PI*v),wb*(v*2.-1.))
			_triangle(channel,pa,pb,qa,Vector2(u,2.+f),Vector2(v,2.+f),Vector2(u,2.+g))
			_triangle(channel,pb,qb,qa,Vector2(v,2.+f),Vector2(v,2.+g),Vector2(u,2.+g))
		# The band has a real downhill bed and stone sides, even when the grade
		# crosses a shallow depression. Stone face behind translucent honey.
		if i<steps-3:
			var v := b-a
			var bas := Basis.looking_at(v.normalized(),Vector3.UP)
			_box((a+b)*.5+Vector3.DOWN*.40,Vector3(wa*2.+.45,.80,v.length()+.10),stone,false,bas)
			if i%2==0:
				var f_y := ground_y(a.x,a.z)
				if a.y-f_y>.7: _support(a-Vector3.UP*.36,wa*1.65,.88)
	_surface(channel,"GoldenHoneyCliffCascade")
	# Native source reservoir partly buried inside the real mountain shoulder.
	var src := flume[0]
	_round(src+Vector3(.65,-.22,0),2.9,1.0,stone,.94)
	var source := SurfaceTool.new()
	source.begin(Mesh.PRIMITIVE_TRIANGLES)
	source.set_material(honey)
	var lip := src+Vector3(1.22,.33,0)
	for i in 40:
		var a := TAU*float(i)/40.
		var b := TAU*float(i+1)/40.
		_triangle(source,lip,lip+Vector3(cos(a)*2.35,0.,sin(a)*2.25),lip+Vector3(cos(b)*2.35,0.,sin(b)*2.25),Vector2(.5,.5),Vector2(.5+.5*cos(a),.5+.5*sin(a)),Vector2(.5+.5*cos(b),.5+.5*sin(b)))
	_surface(source,"HoneySourceReservoir")
	_support(src+Vector3(.6,-.45,0),3.6,3.6)

func _triangle(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ua:Vector2,ub:Vector2,uc:Vector2)->void:
	for pair in [[a,ua],[b,ub],[c,uc]]:
		s.set_uv(pair[1])
		s.set_color(Color(1.,.72,.21,1.))
		s.add_vertex(pair[0])

func _surface(s: SurfaceTool,label: String,offset := Vector3.ZERO) -> void:
	s.generate_normals()
	var m := MeshInstance3D.new()
	m.name = label
	m.position = offset
	m.mesh = s.commit()
	add_child(m)
