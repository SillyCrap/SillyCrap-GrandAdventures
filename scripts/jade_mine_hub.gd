extends Node3D
## Three working lines share the actual Jadeite Mine hall. Track centers
## are world-space and the stone walk and loading platforms remain usable
## with or without the shuttles.
const GALLERIES := preload("res://scripts/jade_mine_galleries.gd")
const CART := preload("res://scripts/jade_shuttle_cart.gd")
const CLIFF := preload("res://scripts/jade_cliff_line.gd")
const ASH := preload("res://scripts/jade_ash_adit.gd")
const VEIN := preload("res://scripts/jade_honeyvein_lower.gd")

const WEST_GATE_Z := -123.0
const EAST_GATE_Z := -107.0
const WEST_BAY := Vector3(-51.7,-205.0,-123.0)
const EAST_BAY := Vector3(-31.2,-205.0,-107.0)
const NORTH_BAY := Vector3(-40.0,-205.0,-134.7)
const REST_COLOR := Color(0.97,0.72,0.32)
var cliff
var ash
var lower
var mine
var routes: Array[PackedVector3Array] = []
var shuttles: Array[Node3D] = []
var cliff_inside := Vector3.ZERO
var ash_exit: Area3D
var _stone: ShaderMaterial
var _rail: StandardMaterial3D


func build(owner, high: HighMountain) -> Node3D:
	name = "JadeiteExchange"
	mine = owner
	lower = VEIN.new().build()
	add_child(lower)
	ash = ASH.new().build()
	add_child(ash)
	cliff = CLIFF.new().build(high)
	add_child(cliff)
	GALLERIES.new().build_lower(lower)
	GALLERIES.new().build_ash(ash)
	GALLERIES.new().build_cliff(cliff,cliff.middle,cliff.outer[cliff._mid],cliff.width[cliff._mid])
	add_child(preload("res://scripts/jade_cliff_vista.gd").new().build(cliff))
	add_child(preload("res://scripts/jade_cliff_squalls.gd").new().build(cliff.route,cliff.outer))
	var west_finish: Vector3 = lower.track[0]
	var ash_finish: Vector3 = ash.track[0]
	var east_finish := Vector3(8.5,-198.60,-119.4)
	var west := _route([WEST_BAY,Vector3(-60,-205.0,-123),Vector3(-65,-205.0,-123.02),Vector3(-68,-205.0,-123.05),
		Vector3(-75,-207.80,-122.45),Vector3(-89,-212.35,-123.3),Vector3(-97,-214.63,-123.0),west_finish])
	var east := _route([EAST_BAY,Vector3(-22,-205.0,-107),Vector3(-16,-205.0,-107.05),
		Vector3(-7,-203.5,-110.65),Vector3(2.1,-200.35,-116.0),Vector3(5.6,-198.6,-118.33),east_finish])
	var north := _route([NORTH_BAY,Vector3(-40,-205.0,-143.8),Vector3(-40,-205.0,-151.5),
		Vector3(-39.3,-202.7,-162.0),Vector3(-36.4,-198.92,-177.1),Vector3(-39.10,-195.54,-189.0),Vector3(-40.0,-195.0,-193.9),ash_finish-Vector3.UP*0.060])
	routes.assign([west,east,north])
	_exchange_hall()
	_frame_junctions()
	var names := ["1  HONEYVEIN LOWER WORKS","2  CLIFFWORKS","3  ASH ADIT / MOUNT GLOOM"]
	var colors := [Color(0.29,0.83,0.55),Color(0.54,0.76,0.95),Color(1.0,0.55,0.31)]
	for i in routes.size():
		var points := routes[i]
		_drift(points,i)
		_station(points[0],(points[1]-points[0]).normalized(),names[i],colors[i])
		var line := points
		if i == 0:
			line = _connect(points,lower.track,1.35,0.0)
		elif i == 2:
			line = _connect(points,ash.track,3.4,0.06)
		_shuttle(line,i)
	_station(ash_finish,(ash_finish-north[-2]).normalized(),"ASH ADIT",colors[2])
	_station(west_finish,(west_finish-west[-2]).normalized(),"HONEYVEIN",colors[0])
	_landing(east[-1],east[-2],colors[1])
	var ff := (east[-1]-east[-2])
	ff.y = 0
	ff=ff.normalized()
	var side := ff.cross(Vector3.UP)
	cliff_inside=east[-1]+side*2.25
	_station(cliff_inside,ff,"CLIFFWORKS OUTSIDE",colors[1])
	_portal(cliff_inside,Vector3(1.6,2.65,1.6),func(p):
		mine._through(p,cliff.lower_board+Vector3.UP*0.16,(cliff.lower_to_middle[1]-cliff.lower_to_middle[0]).normalized()))
	_portal(cliff.lower_portal if "lower_portal" in cliff else cliff.lower_board,
		Vector3(1.55,2.8,1.55),func(p):mine._through(p,cliff_inside-ff*2.5+Vector3.UP*0.18,-ff))
	_portal(cliff.upper_portal if "upper_portal" in cliff else cliff.upper_board,
		Vector3(1.68,2.8,1.68),func(p):mine._through(p,ash.entry+Vector3.UP*0.18,ash.arrival_facing))
	ash_exit = _portal(ash.exit,Vector3(1.95,3.0,2.0),func(p):mine._on_gloom_from_hub(p))
	_shuttle(cliff.lower_to_middle,3)
	_shuttle(cliff.middle_to_upper,4)
	return self


func _exchange_hall() -> void:
	# An actual working junction, not three arrows in an empty cube. The
	# branch ends around the central jade seam remain shared pedestrian space.
	var post := Label3D.new()
	post.position = Vector3(-41.0,-196.3,-120.8)
	post.text = "JADEITE EXCHANGE"
	post.font_size=61
	post.outline_size=17
	post.pixel_size=0.012
	post.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	post.modulate=Color(0.95,0.75,0.39)
	add_child(post)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blocks: Array[Vector3] = [Vector3(-58,-205,-132),Vector3(-57,-205,-112),
		Vector3(-22,-205,-130),Vector3(-27,-205,-105),Vector3(-33,-205,-139),Vector3(-49,-205,-140)]
	for i in blocks.size():
		var at:=blocks[i]
		var height:=10.1+float(i%3)*1.75
		var radius:=1.05+float(i%2)*0.57
		for j in 8:
			var a:=float(j)*TAU/8.0
			var b:=float(j+1)*TAU/8.0
			var p0:=Vector3(cos(a),0,sin(a))
			var p1:=Vector3(cos(b),0,sin(b))
			for k in 4:
				var t0:=float(k)/4.0
				var t1:=float(k+1)/4.0
				var ledge:=0.88+0.28*sin(i*2.1+j*1.7+k*2.0)
				var spread:=radius*(1.06-t0*0.20+t0*t0*t0*1.27)
				var next:=radius*(1.04-t1*0.20+t1*t1*t1*1.27)
				var hump:=Vector3(0.44*t1,0,0.82*t1*sin(i))
				_quad(shell,at+p0*spread*ledge+Vector3.UP*t0*height,
					at+p1*spread+Vector3.UP*t0*height,
					at+p0*next+hump+Vector3.UP*t1*height,
					at+p1*next*ledge+hump+Vector3.UP*t1*height,
					Color(0.36,0.31,0.25).lightened(0.052+0.07*sin(i+j+k)))
	_mesh(shell,_cave_stone(),"MineExchangeMineralButtresses")


func hall_material() -> Material:
	var ground_rock := _cave_stone().duplicate() as ShaderMaterial
	ground_rock.set_shader_parameter("finish_bias",Color(0.42,0.35,0.28))
	return ground_rock


func _frame_junctions() -> void:
	var seals := SurfaceTool.new()
	seals.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collars := [
		[Vector3(-61.95,-205,-123),Vector3.FORWARD,4.18,4.59],
		[Vector3(-18.05,-205,-107),Vector3.BACK,4.18,4.59],
		[Vector3(-40,-205,-143.95),Vector3.RIGHT,3.63,4.20],
	]
	for i in collars.size():
		var c:Vector3=collars[i][0]
		var side:Vector3=collars[i][1]
		var radius:float=collars[i][2]
		var limit:float=collars[i][3]
		var ring:=_ring(c,side,radius,16+i*3,i)
		var color:=Color(0.36,0.37,0.30)
		# Close the exposed box-wall corners against the irregular arch.
		# The old wall lintel and the new tunnel no longer silhouette against
		# an underground view of the sky. This frame is render-only.
		for k in ring.size()-1:
			var lo:=ring[k]
			var hi:=ring[k+1]
			var ridge_lo:=Vector3(lo.x,c.y+7.36,lo.z)
			var ridge_hi:=Vector3(hi.x,c.y+7.36,hi.z)
			_quad(seals,lo,hi,ridge_lo,ridge_hi,color.lightened(0.10+0.08*sin(k*1.84+i)))
		for d in [-1.0,1.0]:
			var signed_side:=side*float(d)
			var post:=c+signed_side*(radius-0.06)
			_detail_bar(wood,post-Vector3.UP*0.03,post+Vector3.UP*4.98,0.40,0.36,Color(0.66,0.41,0.23))
			var skirt:=c+signed_side*limit
			_quad(seals,post,post+Vector3.UP*7.35,skirt,skirt+Vector3.UP*7.35,color)
		_detail_bar(wood,c-side*(radius+0.17)+Vector3.UP*4.75,c+side*(radius+0.18)+Vector3.UP*4.86,
			0.44,0.38,Color(0.75,0.51,0.26))
	_mesh(seals,_cave_stone(),"RockJoinedDoorwayCollars")
	_mesh(wood,_tread(),"TimberedMinePortals")


func _connect(lead: PackedVector3Array, branch: PackedVector3Array, buffer: float, shoulder_y: float) -> PackedVector3Array:
	var p := lead.duplicate()
	var stop := branch.size()-1
	var distance:=0.0
	for j in range(branch.size()-1,0,-1):
		distance += branch[j].distance_to(branch[j-1])
		if distance>=buffer:
			stop=j-1
			break
	for i in range(1,stop+1):
		p.append(branch[i]-Vector3.UP*shoulder_y)
	return p


func _portal(at: Vector3, extent: Vector3, action: Callable) -> Area3D:
	var area := Area3D.new()
	var shape := BoxShape3D.new()
	shape.size=extent
	var slot := CollisionShape3D.new()
	slot.shape=shape
	area.position=at+Vector3.UP*(extent.y*0.46)
	area.add_child(slot)
	area.body_entered.connect(func(a):
		if a is Pet and not a.puppet and not a.has_meta("passing") and not a.has_meta("jade_cart_ride"):
			action.call(a))
	add_child(area)
	return area


func _shuttle(floor_points: PackedVector3Array, i: int) -> void:
	var rail_points := floor_points.duplicate()
	for j in rail_points.size():
		rail_points[j].y += 0.065 if i < 3 else 0.0
	var cart := CART.new().build(rail_points,Vector3.INF,Vector3.INF,true)
	cart.name="JadeLineCart%d"%i
	add_child(cart)
	shuttles.append(cart)


func _route(k: Array) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in k.size()-1:
		var a: Vector3=k[i]
		var b: Vector3=k[i+1]
		var prev: Vector3=k[i-1] if i>0 else a+(a-b)
		var nxt: Vector3=k[i+2] if i+2<k.size() else b+(b-a)
		var segments := maxi(1,ceili(a.distance_to(b)/0.84))
		for j in segments:
			var t := float(j)/segments
			var at := a.cubic_interpolate(b,prev,nxt,t)
			at.y = _track_height(prev,a,b,nxt,t)
			p.append(at)
	p.append(k[-1])
	return p


func _track_height(before:Vector3,a:Vector3,b:Vector3,after:Vector3,t:float)->float:
	var ds:=maxf(0.01,Vector2(b.x-a.x,b.z-a.z).length())
	var rise:=(b.y-a.y)/ds
	var prior:=(a.y-before.y)/maxf(0.01,Vector2(a.x-before.x,a.z-before.z).length())
	var next:=(after.y-b.y)/maxf(0.01,Vector2(after.x-b.x,after.z-b.z).length())
	var m0:=2.0*rise*prior/(rise+prior) if rise*prior>0.0 else 0.0
	var m1:=2.0*rise*next/(rise+next) if rise*next>0.0 else 0.0
	var t2:=t*t
	var t3:=t2*t
	return (2.0*t3-3.0*t2+1.0)*a.y+(t3-2.0*t2+t)*m0*ds 		+ (-2.0*t3+3.0*t2)*b.y+(t3-t2)*m1*ds


func _drift(path: PackedVector3Array, id: int) -> void:
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trail := SurfaceTool.new()
	trail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := SurfaceTool.new()
	iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var barriers := PackedVector3Array()
	var last_tie := 0.0
	var travel := 0.0
	var style: Color = [Color(0.31,0.36,0.27),Color(0.40,0.34,0.27),Color(0.30,0.25,0.26)][id]
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var sideways := _side(path,i)
		var next_side := _side(path,i+1)
		var d := a.distance_to(b)
		var clearance := 3.63 if id==2 else 4.18
		var l := a-sideways*clearance
		var r := a+sideways*clearance
		var nl := b-next_side*clearance
		var nr := b+next_side*clearance
		var enclosed := _outside_hall((a+b)*0.5)
		if enclosed:
			_quad(trail,l,nl,r,nr,style.darkened(0.03))
			var near_y := Vector3.UP*_portal_floor_blend(a)
			var far_y := Vector3.UP*_portal_floor_blend(b)
			# Constant parallel cross-sections keep the backing physics floor
			# planar even where the visual rail fans round a turn.
			var floor_side := Vector3.RIGHT if id==2 else (Vector3.FORWARD if id==0 else Vector3.BACK)
			var edge := floor_side*(clearance+0.015)
			_physical_quad(faces,a-edge-near_y,b-edge-far_y,a+edge-near_y,b+edge-far_y)
			var ra:=_ring(a,sideways,clearance,i,id)
			var rb:=_ring(b,next_side,clearance,i+1,id)
			for k in ra.size()-1:
				_quad(shell,ra[k],ra[k+1],rb[k],rb[k+1],style.lightened(0.04+0.15*maxf(0.0,cos(float(k)*1.33+i*0.17))))
			# Rock ribs are visual. Only the smooth wall envelope collides,
			# leaving the full clearance through the shell/corridor seams.
			for flank in [-1.0,1.0]:
				var sign_ := float(flank)
				var aa := a+sideways*(clearance+0.21)*sign_
				var bb := b+next_side*(clearance+0.21)*sign_
				_physical_quad(barriers,aa,bb,aa+Vector3.UP*3.6,bb+Vector3.UP*3.6)
		for q in [-0.60,0.60]:
			var s := float(q)
			var start := a+sideways*s+Vector3.UP*0.119
			var tail := b+next_side*s+Vector3.UP*0.119
			_detail_bar(iron,start,tail,0.079,0.079,Color(0.83,0.76,0.64))
		travel+=d
		if travel-last_tie>=0.78:
			last_tie=travel
			var rise := 0.053
			_detail_bar(wood,a-sideways*0.97+Vector3.UP*rise,a+sideways*0.97+Vector3.UP*rise,0.20,0.115,
				Color(0.60,0.39,0.24).lerp(Color(0.88,0.67,0.40),0.5+0.5*sin(i*2.11)))
		if enclosed and i % 14 == 7 and i>9 and i < path.size()-6:
			_lamp(a + sideways*2.72 + Vector3.UP*3.15,id,i)
	if id != 1:
		# Exact coplanar overlap at the authored stations: a box-shaped
		# hoof cannot catch the leading triangle edge of the next mesh.
		var tip := path[-1]
		var bridge_axis := Vector3.LEFT if id==0 else Vector3.FORWARD
		var edge := bridge_axis.cross(Vector3.UP)*(4.10 if id==0 else 3.55)
		var beyond := tip+bridge_axis*3.30
		_physical_quad(faces,tip-edge,beyond-edge,tip+edge,beyond+edge)
	var mat := _cave_stone()
	_mesh(shell,mat,"SplitOreSidewalls%d"%id)
	_mesh(trail,mat,"DryWalkAndGrade%d"%id)
	_mesh(iron,_rails_mat(),"ContinuousSteelRails%d"%id)
	_mesh(wood,_tread(),"SetInTimberTies%d"%id)
	if not faces.is_empty():
		var body := StaticBody3D.new()
		body.name="ContinuousDryMineRoute%d"%id
		var ss := ConcavePolygonShape3D.new()
		ss.set_faces(faces)
		ss.backface_collision=false
		var col := CollisionShape3D.new()
		col.shape=ss
		body.add_child(col)
		if not barriers.is_empty():
			var wall := ConcavePolygonShape3D.new()
			wall.set_faces(barriers)
			wall.backface_collision=true
			var sides := CollisionShape3D.new()
			sides.shape=wall
			body.add_child(sides)
		add_child(body)


func _outside_hall(p: Vector3) -> bool:
	return p.x < -60.75 or p.x > -19.25 or p.z < -142.70


func _portal_floor_blend(p:Vector3)->float:
	var inset := 1.0 - smoothstep(0.8,3.4,minf(absf(p.x+62.0),absf(p.x+18.0)))
	if absf(p.x+40.0) < 8.0:
		inset=maxf(inset,1.0-smoothstep(0.85,3.9,absf(p.z+144.0)))
	return inset*0.024


func _ring(at: Vector3, side: Vector3, width: float, bend: int, i: int) -> PackedVector3Array:
	var vertices := PackedVector3Array([at-side*width])
	for j in 9:
		var turn := PI*(1.0-float(j)/8.0)
		var f := sin(turn)
		var shell := width+0.24*cos(float(bend)*0.37+float(j)*0.63+i)
		var ceiling := 1.50+f*(3.33+0.39*sin(float(bend)*0.47+j*1.82+i))
		vertices.append(at+side*cos(turn)*shell+Vector3.UP*ceiling)
	vertices.append(at+side*width)
	return vertices


func _side(p: PackedVector3Array,i: int) -> Vector3:
	var d := p[mini(i+1,p.size()-1)]-p[maxi(0,i-1)]
	d.y=0
	return d.normalized().cross(Vector3.UP)


func _station(at: Vector3, along: Vector3, title: String, tone: Color) -> void:
	var side := along.cross(Vector3.UP).normalized()
	var sign_at := at+side*2.65+Vector3.UP*1.56
	var sign := Label3D.new()
	sign.text=title
	sign.modulate=tone
	sign.outline_size=13
	sign.font_size=38
	sign.pixel_size=0.008
	sign.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.position=sign_at
	add_child(sign)
	_lamp(sign_at+Vector3.UP*1.08,2,42)
	var post:=BoxMesh.new()
	post.size=Vector3(0.19,3.15,0.19)
	var m:=MeshInstance3D.new()
	m.mesh=post
	m.material_override=Mats.dark_wood()
	m.position=sign_at+Vector3.DOWN*0.02
	m.position.z+=0.26
	add_child(m)


func _landing(end: Vector3, before: Vector3, tone: Color) -> void:
	var heading := end-before
	heading.y=0
	heading=heading.normalized()
	var p := SurfaceTool.new()
	p.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := heading.cross(Vector3.UP)
	var from := end-heading*0.7
	var to := end+heading*4.05
	var half := 4.2
	var a := from-side*half
	var b := from+side*half
	var c := to-side*half
	var d := to+side*half
	_quad(p,a,c,b,d,tone.darkened(0.54))
	_mesh(p,_cave_stone(),"CliffworksTransferFloor")
	var floor := BoxShape3D.new()
	floor.size=Vector3(half*2.0,0.60,(from-to).length())
	var node:=StaticBody3D.new()
	node.name="CliffworksTransferWalk"
	node.position=(from+to)*0.5-Vector3.UP*0.30
	node.basis=Basis.looking_at(heading,Vector3.UP)
	var co := CollisionShape3D.new()
	co.shape=floor
	node.add_child(co)
	add_child(node)
	for q in [-1.0,1.0]:
		var rail := BoxShape3D.new()
		rail.size=Vector3(0.34,1.30,(from-to).length())
		var guard := CollisionShape3D.new()
		guard.shape=rail
		guard.position=Vector3(float(q)*(half-0.14),0.96,0.0)
		node.add_child(guard)
	var barrier := BoxShape3D.new()
	barrier.size=Vector3(half*2.0,2.65,0.38)
	var stop := CollisionShape3D.new()
	stop.shape=barrier
	stop.position=Vector3(0,1.50,-(from-to).length()*0.49)
	node.add_child(stop)
	var opening := _ring(end+heading*3.22,side,half,8,1)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=PackedVector3Array()
	var shift:=heading*1.0
	for j in opening.size()-1:
		var a0 := opening[j]
		var a1 := opening[j+1]
		if j>1 and j<opening.size()-3:
			a0.y=maxf(a0.y,end.y+2.8)
			a1.y=maxf(a1.y,end.y+2.8)
		_quad(shell,a0,a1,a0+shift,a1+shift,tone.darkened(0.42))
		_physical_quad(faces,a0,a1,a0+shift,a1+shift)
	_mesh(shell,_cave_stone(),"CliffworksTimberThreshold")


func _lamp(at: Vector3,id: int,i: int) -> void:
	var lantern := HangingLantern.new().build(at,0.35,i%2==0)
	add_child(lantern)
	var bulb := OmniLight3D.new()
	bulb.position=at
	bulb.light_color=[Color(1.0,0.66,0.30),Color(0.94,0.70,0.37),Color(1.0,0.49,0.20)][id]
	bulb.light_energy=1.45
	bulb.omni_range=6.8
	bulb.omni_attenuation=1.3
	bulb.light_cull_mask=Valley.CAVE_LAYER|1
	add_child(bulb)


func _physical_quad(buf: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	buf.append_array(PackedVector3Array([a,b,c,b,d,c]))


func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	if (c-a).cross(b-a).length_squared() < 0.000001:return
	for p: Vector3 in [a,b,c,b,d,c]:
		st.set_uv(Vector2(p.x+p.z*0.53,p.y+p.z*0.69)*0.46)
		st.set_color(col)
		st.add_vertex(p)


func _detail_bar(s: SurfaceTool,a: Vector3,b: Vector3,width: float,depth: float,col: Color) -> void:
	var axis := (b-a).normalized()
	var lateral := axis.cross(Vector3.UP)*width*0.5
	var rise := Vector3.UP*depth*0.5
	_quad(s,a-lateral+rise,b-lateral+rise,a+lateral+rise,b+lateral+rise,col)
	_quad(s,a-lateral-rise,b-lateral-rise,a-lateral+rise,b-lateral+rise,col.darkened(0.12))
	_quad(s,b+lateral-rise,a+lateral-rise,b+lateral+rise,a+lateral+rise,col.darkened(0.12))


func _mesh(st: SurfaceTool, mat: Material, label: String) -> void:
	st.generate_normals()
	var result := st.commit()
	if result == null or result.get_surface_count() == 0:
		return
	var visual := MeshInstance3D.new()
	visual.layers=Valley.CAVE_LAYER
	visual.name=label
	visual.mesh=result
	visual.material_override=mat
	add_child(visual)


func _cave_stone() -> ShaderMaterial:
	if _stone != null:
		return _stone
	var shader := Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying vec3 n;
uniform sampler2D shale : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 finish_bias:source_color=vec3(1.0);
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 nn=normalize(n);
	vec3 w=pow(abs(nn),vec3(4.));
	w/=max(w.x+w.y+w.z,.001);
	vec3 bed=texture(shale,p.zy*.42).rgb*w.x+texture(shale,p.xz*.48).rgb*w.y+texture(shale,p.xy*.43).rgb*w.z;
	float chips=cos(p.x*10.3+sin(p.z*3.3))*sin(p.y*17.3+p.z*9.5);
	float seam=pow(clamp(abs(sin(p.y*7.1 + sin(p.z*.39)*1.2 + sin(p.x*.40)))-.36,0.,1.)*1.6,4.0);
	float oxide=.50+.50*sin(p.y*.51+p.x*.19+sin(p.z*.31)*.92);
	ALBEDO=mix(COLOR.rgb*finish_bias*vec3(.65,.60,.52),bed*vec3(.61,.51,.38),.69)
		*(.91+.054*chips-.16*seam+.13*oxide);
	EMISSION=ALBEDO*.050;
	vec3 m=texture(grain,p.zy*.69).rgb*w.x+texture(grain,p.xz*.73).rgb*w.y+texture(grain,p.xy*.70).rgb*w.z;
	NORMAL_MAP=m;
	NORMAL_MAP_DEPTH=.61;
	ROUGHNESS=.82;
}
"""
	_stone=ShaderMaterial.new()
	_stone.shader=shader
	var stone := Mats.painted("rock")
	_stone.set_shader_parameter("shale",stone if stone else Mats.stone_texture())
	var paint:=Mats.painted("rock_n")
	if paint==null:
		paint=Mats.fiber_finish(false).normal_texture
	_stone.set_shader_parameter("grain",paint)
	return _stone


func _rails_mat() -> StandardMaterial3D:
	if _rail == null:
		_rail=StandardMaterial3D.new()
		_rail.albedo_color=Color(0.42,0.35,0.28)
		_rail.vertex_color_use_as_albedo=true
		_rail.metallic=0.69
		_rail.roughness=0.54
		_rail.cull_mode=BaseMaterial3D.CULL_DISABLED
	return _rail


func _tread() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture=Mats.wood_texture()
	m.roughness=0.86
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo=true
	return m
