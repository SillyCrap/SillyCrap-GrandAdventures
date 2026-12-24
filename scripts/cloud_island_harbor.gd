extends Node3D
## Standalone floating-stone extension. The native Cloud Dock and active
## passenger saddle stay exactly as they are. Open only the far east quay's
## existing terminal cross-rail before connecting; retain its side rails.
const ART := preload("res://scripts/dock_harbor_art.gd")
const ROCK := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const ROCK_DETAIL := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const TIE := Vector3(147.10,33.333,-72.12)
const A := Vector3(206.,34.62,-55.4)
const B := Vector3(297.,37.31,-49.3)
const MAIN_A_HALF := 25.5
const MAIN_B_HALF := 28.5
const ACTIVE_SADDLE := Vector3(297.,37.31,-108.4)
const ACTIVE_LAND := Vector3(297.,37.31,-102.4)
const ACTIVE_YAW := PI
const ACTIVE_FLOOR_FRONT := -106.01
const MARKS := [Vector3(206.,34.62,-99.4),Vector3(352.,37.31,-49.3)]
# Bob the linked islands together: the long bridge balances their motion.
const BOB_AMPLITUDE := 2.2
const BOB_PERIOD := 24.0
const ACTIVE_SHIFT := Vector3(45.,0.,-12.)
const ACTIVE_ARCH_BASE := [
	AABB(Vector3(249.0,37.17,-94.01),Vector3(6.,.16,4.33)),
	AABB(Vector3(248.50,36.95,-89.72),Vector3(7.,.39,4.24)),
	AABB(Vector3(246.22,36.95,-85.54),Vector3(11.56,.39,18.94)),
	AABB(Vector3(246.17,37.20,-85.50),Vector3(.21,1.20,18.88)),
	AABB(Vector3(257.62,37.20,-85.50),Vector3(.21,1.20,18.88)),
	AABB(Vector3(248.15,34.98,-82.47),Vector3(7.70,1.98,15.82)),
	AABB(Vector3(248.39,37.20,-87.20),Vector3(.24,1.20,1.73)),
	AABB(Vector3(255.37,37.20,-87.20),Vector3(.24,1.20,1.73)),
	AABB(Vector3(246.18,37.20,-85.65),Vector3(2.34,1.20,.43)),
	AABB(Vector3(255.48,37.20,-85.65),Vector3(2.34,1.20,.43)),
]
const APPROACH_FLOOR := [
	Vector3(147.10,33.333,-72.12),Vector3(149.6,33.333,-72.04),Vector3(153.0,33.38,-75.69),Vector3(160.5,33.66,-80.14),
	Vector3(167.2,34.06,-73.14),Vector3(173.2,34.51,-64.06),Vector3(181.1,34.62,-60.66)
]
const LINK_FLOOR := [
	Vector3(231.15,34.62,-54.1),Vector3(236.3,34.62,-53.18),Vector3(245.,35.28,-51.62),Vector3(256.,36.20,-51.19),
	Vector3(264.1,37.31,-53.05),Vector3(269.10,37.31,-53.36)
]

var _terrain: Node
var _visual_ground := PackedVector3Array()
var _body: AnimatableBody3D
var _island_body: AnimatableBody3D
var _bridge_body: AnimatableBody3D
var _bob_clock := 0.0
var _bob := 0.0
var _art: Node3D
var _rock: Material
var _edge_rock: Material
var _cedar: Material
var _rail_cedar: Material
var _ink: Material
var _gold: Material
var _jade: Material
var _roof: Material
var _snow: Material
var _paper: StandardMaterial3D
var _hoop: TorusMesh
var _mesh_rock_surfaces: Array[MeshInstance3D] = []
var service_floors: Array[Vector3] = []
var bridges: Array[PackedVector3Array] = []
var bridge_seats: Array[Vector3] = []
var solid_bounds: Array[AABB] = [
	AABB(Vector3(146.5,-12.,-84.5),Vector3(36.4,58.,28.0)),
	AABB(Vector3(168.,-18.,-90.0),Vector3(77.0,66.,69.5)),
	AABB(Vector3(229.,20.,-60.5),Vector3(41.,28.,16.5)),
	AABB(Vector3(251.,-22.,-86.0),Vector3(94.0,82.,78.)),
	AABB(Vector3(190.,14.0,-115.4),Vector3(32.,24.,32.)),
	AABB(Vector3(336.,16.0,-65.3),Vector3(32.,25.,32.))
]

func build(terrain: Node = null) -> Node3D:
	name = "CloudIslandHarbor"
	process_physics_priority=-45
	_terrain = terrain
	if is_instance_valid(terrain) and terrain.has_method("visual_surface_vertices") and terrain.has_method("visual_surface_y"):
		_visual_ground = terrain.call("visual_surface_vertices")
	_materials()
	_island_body=AnimatableBody3D.new()
	_island_body.name="FloatingLandAndPassages"
	_island_body.sync_to_physics=false
	add_child(_island_body)
	_body=_island_body
	_art=ART.new()
	_art.timber=_cedar
	_art.dark_timber=_rail_cedar
	_body.add_child(_art)
	_island(A,Vector2(31.8,27.6),43.,.69,false)
	_island(B,Vector2(39.,31.2),51.,1.84,true)
	_active_apron()
	_east_service_quay()
	_bridge(PackedVector3Array(LINK_FLOOR),5.65,false)
	_art.flush("PavilionsPiersAndStakedWalkways")
	# Give the mainland bridge its own physical hinge so its far end rises
	# with the islands and its near end never pulls out of the original quay.
	_bridge_body=AnimatableBody3D.new()
	_bridge_body.name="MainlandHingedWindbridge"
	_bridge_body.sync_to_physics=false
	add_child(_bridge_body)
	_body=_bridge_body
	_art=ART.new()
	_art.timber=_cedar
	_art.dark_timber=_rail_cedar
	_body.add_child(_art)
	_bridge(PackedVector3Array(APPROACH_FLOOR),5.45,true)
	_art.flush("GroundedHingedWindbridge")
	_body=_island_body

	_visual_ground = PackedVector3Array()
	_cloud_bank()
	return self


func entrance_anchor() -> Vector3: return TIE
func active_saddle() -> Vector3: return ACTIVE_SADDLE
func arrival() -> Vector3: return ACTIVE_LAND
func berth_yaw() -> float: return ACTIVE_YAW
func active_structure() -> Array:
	var out:Array[AABB]=[]
	for box:AABB in ACTIVE_ARCH_BASE:out.append(AABB(box.position+ACTIVE_SHIFT,box.size))
	return out
func bob_offset()->Vector3:return Vector3.UP*_bob

func _physics_process(delta:float)->void:
	if not is_instance_valid(_island_body) or not is_instance_valid(_bridge_body):return
	_bob_clock=fposmod(_bob_clock+delta,BOB_PERIOD)
	set_bob_phase(_bob_clock/BOB_PERIOD)

func set_bob_phase(phase:float)->void:
	_bob=sin(phase*TAU)*BOB_AMPLITUDE
	_island_body.position=Vector3.UP*_bob
	var finish:Vector3=APPROACH_FLOOR[-1]
	var dx:float=finish.x-TIE.x
	var dy:float=finish.y-TIE.y
	var angle:=atan2(dy+_bob,dx)-atan2(dy,dx)
	var axes:=Basis(Vector3.BACK,angle)
	_bridge_body.transform=Transform3D(axes,TIE-axes*TIE)

func service_berths() -> PackedVector3Array: return PackedVector3Array(MARKS)
func land_bodies() -> Array[MeshInstance3D]: return _mesh_rock_surfaces


func _materials() -> void:
	var cliff := Mats.snowy(ROCK,.49,.29,Color("#9da2a1"),true,.94,1.24).duplicate() as ShaderMaterial
	cliff.set_shader_parameter("detail_normal",ROCK_DETAIL)
	cliff.set_shader_parameter("has_normal_map",true)
	cliff.set_shader_parameter("organic",true)
	_rock = cliff
	_edge_rock = Mats.snowy(ROCK,.71,.23,Color("#a9aaa0"),true,.90,.84)
	_cedar = Mats.snowy(Mats.wood_texture(),.91,.035,Color("#b68f65"),false,.93,.72)
	_rail_cedar = Mats.snowy(Mats.wood_texture(),.86,.02,Color("#4c5251"),false,.95,.76)
	_ink = ART._finish(Color("#39494a"),.63,.39)
	_gold = ART._finish(Color("#cfa367"),.49,.44)
	_jade = ART._finish(Color("#426b61"),.67,.24)
	_roof = Mats.roof("green")
	_snow = Mats.world_powder_shell()
	_paper = ART._finish(Color("#ffd39a"),.66)
	_paper.emission_enabled = true
	_paper.emission = Color("#ffd09d")
	_paper.emission_energy_multiplier = 1.4


func _rock_ring(center: Vector3,radii: Vector2,depth: float,ring: int,theta: float,seed: float) -> Vector3:
	var t := float(ring)/20.
	var profile := [1.0,1.045,1.025,.96,.86,.75,.60,.48,.34,.23,.097]
	var at:=t*10.
	var idx:=mini(10,floori(at))
	var fat:float=lerpf(profile[idx],profile[mini(idx+1,10)],at-idx)
	var noise := .066*sin(theta*3.-seed)+.052*sin(theta*5.+t*2.2)+.028*cos(theta*9.+seed+t*1.7)
	var bedding := (.031*sin(t*23.2+theta*1.35)+.029*cos(t*38.9+theta*2.277))*sin(PI*t)
	var ridges := (.126*sin(theta*12.+seed+.5*t)+.036*sin(theta*27.+t*7.3+seed)+.022*cos(theta*49.-t*9.))*sin(PI*t)+bedding
	var dx := (cos(theta)*(fat+noise+ridges)-.22*t*t)*radii.x
	var dz := (sin(theta)*(fat+noise+ridges)+.11*t*t)*radii.y
	var layer := (sin(theta*3.+seed)*.68+cos(theta*7.+t*.45)*.36)*sin(t*PI)
	return center+Vector3(dx,-1.15-depth*t+layer,dz)


func _massive_rock(center: Vector3,radii: Vector2,depth: float,seed: float,label_: String) -> void:
	# Closed, sculpted topology under the whole island. A larger rim lip
	# overhangs uneven ledges; alternating erosion ribs narrow into several
	# jagged ends rather than a simple cone or a flat billboard.
	const AROUND := 116
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 20:
		for i in AROUND:
			var x0 := float(i)*TAU/AROUND
			var x1 := float(i+1)*TAU/AROUND
			var a := _rock_ring(center,radii,depth,r,x0,seed)
			var b := _rock_ring(center,radii,depth,r,x1,seed)
			var c := _rock_ring(center,radii,depth,r+1,x0,seed)
			var d := _rock_ring(center,radii,depth,r+1,x1,seed)
			_rock_tri(st,a,c,b)
			_rock_tri(st,b,c,d)
	for i in AROUND:
		var a := float(i)*TAU/AROUND
		var b := float(i+1)*TAU/AROUND
		_rock_tri(st,center+Vector3.DOWN*.91,_rock_ring(center,radii,depth,0,a,seed),
			_rock_ring(center,radii,depth,0,b,seed))
		var taper := center+Vector3(-radii.x*.19,-depth-2.7,radii.y*.109)
		_rock_tri(st,taper,_rock_ring(center,radii,depth,20,b,seed),_rock_ring(center,radii,depth,20,a,seed))
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = label_
	m.mesh = st.commit()
	m.material_override = _rock
	_body.add_child(m)
	_mesh_rock_surfaces.append(m)


func _rock_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	for q in [a,b,c]:
		st.set_uv(Vector2(q.x+q.z*.38,q.y+q.z*.23)*.22)
		st.add_vertex(q)


func _solid(center: Vector3,size: Vector3,label_: String,axes := Basis.IDENTITY) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.name = label_
	col.shape = shape
	col.transform = Transform3D(axes,center)
	_body.add_child(col)


func _island(c: Vector3,radii: Vector2,depth: float,seed: float,observatory: bool) -> void:
	_massive_rock(c,radii,depth,seed,"ClosedSuspendedStone_" + ("Gale" if observatory else "Lantern"))
	for i in 4:
		var a := float(i)*1.76+seed
		var fragment := c+Vector3(cos(a)*radii.x*.82,-10.1-1.21*float(i),radii.y*.69*sin(a))
		_massive_rock(fragment,Vector2(4.85-i*.41,3.70-i*.45),9.3-float(i)*.46,seed+i*.86,"HangingTalus")
	var deck_half := 14.45 if observatory else 13.45
	var deck_width:=MAIN_B_HALF if observatory else MAIN_A_HALF
	_terrace(c,deck_width,deck_half,observatory)
	service_floors.append(c)
	for i in 17:
		var p := c+Vector3(-deck_width+3.5+float(i)*(deck_width*2.-7.)/16.,-.46,deck_half+.32)
		_art.round_piece(p,1.03+.25*sin(i*1.7),2.18+.63*sin(i*1.3),_edge_rock,.70)
		if i%2==0: _art.round_piece(p+Vector3(0.,.63,1.32),1.63,.24,_snow,.68)
	var fore := c+Vector3(0.,0.,-deck_half+.15)
	var service := c+Vector3(0.,0.,-25.)
	_walk_deck(fore,service,7.2,"BroadServiceCauseway")
	_guard(fore+Vector3(3.42,0.,0.),service+Vector3(3.42,0.,0.),false)
	_guard(fore-Vector3(3.42,0.,0.),service-Vector3(3.42,0.,0.),false)
	_terrace(service,12.4,5.5,observatory,true)
	if observatory:
		_observatory(c+Vector3(7.62,0.,3.28))
		_hall(c+Vector3(-7.04,0.,3.76),true)
	else:
		_hall(c+Vector3(-6.72,0.,3.04),false)
		_weather_tower(c+Vector3(9.41,0.,3.34))
	_market_tackle(c,observatory)
	_island_gardens(c,observatory)
	# The additional area is a small district, not an oversized empty slab.
	_hall(c+Vector3(18.1,0.,7.9),true)
	_hall(c+Vector3(-18.5,0.,7.1),true)
	for x in [-21.,-10.,10.,21.]:
		for i in 3:
			var patch:=c+Vector3(x+sin(i*1.7)*1.4,0.03,11.2+i*.64)
			_art.round_piece(patch,1.34+.27*sin(i*2.),.12,_snow,.77)
			_note(patch+Vector3(1.4,0.,-1.2),1.72)
	for s: float in [-1.,1.]:
		_note(service+Vector3(s*3.62,0.,-2.15),1.72)
		_art.mooring(service+Vector3(s*5.77,0.,-2.53),3)
	if observatory:
		_caption(service+Vector3(-5.24,1.27,1.23),"GALE WATCH  /  PASSENGER")
	else:
		_caption(service+Vector3(0.,1.27,-2.3),"LANTERN ISLE  /  SERVICE ONLY")


func _island_gardens(c:Vector3,observatory:bool)->void:
	# Natural snow-filled raised pockets tucked beside the lodging district;
	# no tree or decorative snow mound is placed through a boarding lane.
	var kit:=Terrain.pine_kit()
	if kit.is_empty():return
	var mesh:Mesh=kit[0]
	var unit:float=kit[1]
	var pine_positions: Array[Transform3D]=[]
	var seed:=4.1 if observatory else 1.8
	for k in 4:
		var x:float=(-1. if k<2 else 1.)*(2.7+float(k%2)*8.6)
		var at:=c+Vector3(x,0.,11.9+sin(k*1.8+seed)*.45)
		_art.round_piece(at+Vector3.UP*.22,2.0,.46,_edge_rock,.91,Basis.from_scale(Vector3(1.65,1.,.66)))
		_art.round_piece(at+Vector3.UP*.51,1.8,.22,_snow,.93,Basis.from_scale(Vector3(1.65,1.,.58)))
		for i in 2:
			var height:=4.2+float((k+i)%3)*1.2
			var scale_:float=unit*height
			var frame:=Basis(Vector3.UP,seed+k*.89+i*.55).scaled(Vector3(scale_*.85,scale_,scale_*.85))
			var root:=at+Vector3((i*2.-1.)*1.2,.57,-.03)-frame.y*mesh.get_aabb().position.y
			pine_positions.append(Transform3D(frame,root))
			for j in 3:
				var rock:=at+Vector3(cos(j*2.2)*2.1,.48,sin(j*2.2)*.72)
				_art.round_piece(rock,.24+.09*sin(j*1.4),.35,_edge_rock,.56)
	var grove:=preload("res://scripts/pine_render_chunks.gd").add_to(_body,mesh,pine_positions,"WindtrainedIslandGardens")
	for chunk in grove.get_children():
		if chunk is MultiMeshInstance3D:chunk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _terrace(c: Vector3, hw: float, hd: float,observatory: bool,service := false) -> void:
	var depth := .55 if service else .68
	_art.box(c-Vector3.UP*depth*.5,Vector3(hw*2.,depth,hd*2.),_rail_cedar if service else _edge_rock)
	# Closed stacked stone sill penetrates the rock dome instead of floating
	# above its top cap. On service aprons the lower ring acts as a hanging
	# terrace corbel and ties back to the main stone ledge.
	_art.box(c+Vector3.DOWN*1.05,Vector3(hw*1.94,1.42,hd*1.90),_edge_rock)
	_art.box(c+Vector3.DOWN*1.89,Vector3(hw*1.73,.53,hd*1.74),_rock)
	if service:
		for x:float in [-5.16,0.,5.16]:
			_art.strut(c+Vector3(x,-.92,-2.15),c+Vector3(x*.55,-4.36,4.85),Vector2(1.28,1.24),_rock)
	_solid(c-Vector3.UP*depth*.5,Vector3(hw*2.,depth,hd*2.),"WalkableIslandStone")
	for i in range(12 if service else 32):
		var n := 12. if service else 32.
		var center := c+Vector3(((float(i)+.5)/n*2.-1.)*hw,-.044,0.)
		_art.box(center,Vector3(hw*2./n-.025,.095,hd*2.-.05),_cedar if not observatory else _rail_cedar)
	for s:float in [-1.,1.]:
		var far := c+Vector3(s*(hw-.17),0.,hd-.17)
		var near := c+Vector3(s*(hw-.17),0.,-hd+.17)
		# The mainland/inter-island links connect through the side edges;
		# leave the western/eastern recess open only on the main terrace.
		if not service:
			if observatory and s>0.:
				_guard(near,c+Vector3(s*(hw-.17),0.,-4.65),true)
				_guard(c+Vector3(s*(hw-.17),0.,4.65),far,true)
			else:
				var gate_n := -7.84 if s<0. and not observatory else (-7.43 if s<0. else -1.48)
				var gate_s := -2.31 if s<0. and not observatory else (1.22 if s<0. else 5.46)
				_guard(near,c+Vector3(s*(hw-.17),0.,gate_n),true)
				_guard(c+Vector3(s*(hw-.17),0.,gate_s),far,true)
		else:
			_guard(near,far,true)
			_guard(far,c+Vector3(s*2.77,0.,hd-.17),true)
		if not service or not observatory:
			_guard(near,c+Vector3(s*(1.64 if service else 3.12),0.,-hd+.17),not service)
		elif service and observatory:
			_guard(near,c+Vector3(s*5.77,0.,-hd+.17),false)
		if not service:
			_guard(far,c+Vector3(s*.08,0.,hd-.17),true)
			for k in 8:
				var at := c+Vector3(s*(hw-.61),.052,-hd+.56+float(k)*(hd*2.-1.02)/8.)
				if at.z>c.z-4.2 and at.z<c.z+4.8: continue
				_art.round_piece(at,.41+.15*sin(k*1.7),.13,_snow,.65)
	# The original bottom cap remains fully solid along the inhabited top.


func _walk_deck(a: Vector3,b: Vector3,width: float,label_: String,collide := true) -> void:
	var basis_ := Basis.looking_at(b-a,Vector3.UP)
	var mid := (a+b)*.5-basis_.y*.20
	var run := a.distance_to(b)
	if collide: _solid(mid,Vector3(width,.40,run+.073),label_,basis_)
	_art.box(mid,Vector3(width,.40,run+.073),_rail_cedar,basis_)
	var boards := maxi(2,ceili(run/.48))
	for i in boards:
		var p := a.lerp(b,(float(i)+.5)/float(boards))-basis_.y*.012
		_art.box(p,Vector3(width-.08,.062,run/float(boards)-.013),_cedar,basis_)


func _active_apron() -> void:
	# Open berth lip, a low center walking throat and wide waiting platform
	# behind it. All detail stays outside the saddle's plus/minus X span;
	# no vertical outer piling extends into the rearward tail corridor.
	var y := ACTIVE_SADDLE.y
	_apron_strip(Vector3(B.x,y,ACTIVE_FLOOR_FRONT),Vector3(B.x,y,-101.7),6.,.16)
	_apron_strip(Vector3(B.x,y,-101.73),Vector3(B.x,y,-97.49),7.,.34)
	_apron_strip(Vector3(B.x,y,-97.51),Vector3(B.x,y,-78.62),11.56,.35)
	for s: float in [-1.,1.]:
		var bank := s*5.70
		_guard(Vector3(B.x+bank,y,-97.32),Vector3(B.x+bank,y,-78.67),true)
		_guard(Vector3(B.x+bank,y,-97.32),Vector3(B.x+s*3.59,y,-97.52),true)
		# Stop thin guard and structure before the swallow-tail saddle.
		_guard(Vector3(B.x+s*3.49,y,-99.18),Vector3(B.x+s*3.49,y,-97.49),false)
		_note(Vector3(B.x+s*5.51,y,-86.67),1.31)
		_art.strut(Vector3(B.x+s*3.76,y-.42,-94.4),Vector3(B.x+s*3.71,y-2.01,-78.56),
			Vector2(.28,.34),_rail_cedar)
		for z:float in [-92.64,-90.35,-88.05,-85.72,-83.42,-81.03]:
			_art.strut(Vector3(B.x+s*3.78,y-.42,z-.80),Vector3(B.x+s*3.73,y-1.71,z+.79),
				Vector2(.20,.21),_jade)
		# Both deep seats are inland relative to the animated belly.
		_art.strut(Vector3(B.x+s*4.81,y-.46,-83.17),
			Vector3(B.x+s*3.60,y-4.3,-75.42),Vector2(.69,.62),_rock)


func _east_service_quay()->void:
	var y:=B.y
	var a:=B+Vector3(MAIN_B_HALF-.13,0.,0.)
	var b:=B+Vector3(41.,0.,0.)
	_walk_deck(a,b,8.6,"EastServiceFreightGangway")
	for sign_ in [-1.,1.]:_guard(a+Vector3(0,0,sign_*4.19),b+Vector3(0,0,sign_*4.19),true)
	var c:=B+Vector3(43.,0.,0.)
	_solid(c+Vector3.DOWN*.35,Vector3(8.2,.7,15.2),"EastFreightMooringDeck")
	_art.box(c+Vector3.DOWN*.35,Vector3(8.2,.7,15.2),_edge_rock)
	for j in 16:
		_art.box(c+Vector3(0,-.055,-7.1+j*.95),Vector3(8.13,.12,.90),_cedar)
	_guard(c+Vector3(4.02,0,-7.4),c+Vector3(4.02,0,7.4),true)
	for z in [-7.4,7.4]:
		_guard(c+Vector3(-4.02,0,z),c+Vector3(4.02,0,z),true)
		_art.mooring(c+Vector3(2.9,0,z*.77))
		_note(c+Vector3(-2.8,0,z*.76),2.2)
	_caption(c+Vector3(2.0,1.56,5.),"GALE WATCH / FREIGHT")
	_moored_freight(MARKS[0],PI,0)
	_moored_freight(MARKS[1],PI*.5,1)

func _moored_freight(at:Vector3,yaw:float,index:int)->void:
	var visual:=DolphinFerry.new().build(null,at,at,at,at)
	visual.name="IslandServiceDolphin%d"%index
	_body.add_child(visual)
	visual.rotation.y=yaw
	var saddle=visual.get_node_or_null("Saddle")
	if saddle:saddle.free()
	visual.set_physics_process(false)
	if visual.anim:
		visual.anim.seek(.12+index*.16,true)
		visual.anim.pause()
	for part:GeometryInstance3D in visual.find_children("*","GeometryInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _apron_strip(a: Vector3,b: Vector3,w: float,depth: float) -> void:
	var ln := a.distance_to(b)
	var mid := (a+b)*.5
	_art.box(mid-Vector3.UP*depth*.53,Vector3(w,depth,ln+.035),_rail_cedar)
	_solid(mid-Vector3.UP*depth*.5,Vector3(w,depth,ln+.035),"FlushLivePassengerTread")
	var planks := ceili(ln/.46)
	for i in planks:
		var p := a.lerp(b,(float(i)+.5)/float(planks))
		_art.box(p+Vector3.DOWN*.020,Vector3(w-.08,.062,ln/float(planks)-.018),_cedar)


func _guard(a: Vector3,b: Vector3,stone := false) -> void:
	var length_ := a.distance_to(b)
	if length_<.07: return
	var basis_ := Basis.looking_at(b-a,Vector3.UP)
	_solid((a+b)*.5+Vector3.UP*.49,Vector3(.135,1.0,length_+.071),"SolidCloudGuard",basis_)
	_art.strut(a+Vector3.UP*.98,b+Vector3.UP*.98,Vector2(.12,.15),_rail_cedar)
	_art.strut(a+Vector3.UP*.32,b+Vector3.UP*.32,Vector2(.088,.11),_jade)
	var sections := maxi(1,ceili(length_/1.75))
	for i in sections:
		var p := a.lerp(b,float(i)/sections)
		_art.box(p+Vector3.UP*.48,Vector3(.17,.96,.18),_edge_rock if stone else _rail_cedar,basis_)
		_art.box(p+Vector3.UP*1.04,Vector3(.23,.085,.23),_gold if stone else _jade,basis_)


func _bridge(authored: PackedVector3Array,width: float,from_native: bool) -> void:
	var samples := PackedVector3Array()
	for i in authored.size()-1:
		var a := authored[maxi(0,i-1)]
		var b := authored[i]
		var c := authored[i+1]
		var d := authored[mini(authored.size()-1,i+2)]
		var sections := ceili(b.distance_to(c)/1.84)
		for j in sections:
			var u := float(j)/float(sections)
			var p := b.cubic_interpolate(c,a,d,u)
			p.y = lerpf(b.y,c.y,u)
			samples.append(p)
	samples.append(authored[-1])
	bridges.append(samples)
	# Join the curved deck with a shared cross section at every sample.
	# A series of tilted boxes intersects at each curve and creates tiny
	# vertical lips on the inside corners. A box-shaped pet can catch such
	# a lip even though a floor ray or a thin capsule says it's clear.
	# One closed triangle mesh gives Jolt a continuous walking surface
	# with shared internal edges; the same miter points carry both guards.
	var left_edges := PackedVector3Array()
	var right_edges := PackedVector3Array()
	for i in samples.size():
		var here := samples[i]
		var prev := samples[maxi(0,i-1)]
		var next := samples[mini(samples.size()-1,i+1)]
		var incoming := here-prev if i>0 else next-here
		var outgoing := next-here if i<samples.size()-1 else here-prev
		var side_before := incoming.cross(Vector3.UP).normalized()
		var side_after := outgoing.cross(Vector3.UP).normalized()
		var miter := (side_before+side_after).normalized()
		var half_width := .5*(lerpf(3.65,width,smoothstep(147.10,153.6,here.x)) if from_native else width)
		var extent := half_width/maxf(.78,miter.dot(side_after))
		left_edges.append(here-miter*extent)
		right_edges.append(here+miter*extent)
	_bridge_skin(left_edges,right_edges)
	for i in samples.size()-1:
		var a := samples[i]
		var b := samples[i+1]
		var mid := (a+b)*.5
		var w := lerpf(3.65,width,smoothstep(147.10,153.6,mid.x)) if from_native else width
		_walk_deck(a,b,w,"AnchoredWindbridge",false)
		var right := (b-a).cross(Vector3.UP).normalized()
		for edge in [left_edges,right_edges]:
			var ga:Vector3 = edge[i].move_toward(a,.10)
			var gb:Vector3 = edge[i+1].move_toward(b,.10)
			_guard(ga,gb,false)
			if mid.x>153.2 or not from_native:
				_art.strut(ga+Vector3.DOWN*.30,gb+Vector3.DOWN*.30,Vector2(.21,.23),_jade)
		if i%4==1 and (mid.x>153.2 or not from_native):
			_art.strut(mid+right*w*.56+Vector3.DOWN*.29,mid-right*w*.56+Vector3.DOWN*.29,Vector2(.23,.28),_rail_cedar)
	var left := 2 if from_native else 1
	var right_idx := samples.size()-3
	var start := samples[left]
	var end := samples[right_idx]
	var r0 := (samples[left+1]-samples[left-1]).cross(Vector3.UP).normalized()
	var r1 := (samples[right_idx+1]-samples[right_idx-1]).cross(Vector3.UP).normalized()
	var support_a := samples[1] if from_native else samples[0]
	var support_b := samples[-1]
	# Move the native end portal to a real founded point before the land
	# boundary; the central bridge is suspended, not on imaginary poles.
	_bridge_tower(start,r0,width,from_native,support_a)
	_bridge_tower(end,r1,width,false,support_b)
	for s:float in [-1.,1.]:
		var one := start+r0*s*(width*.5+.36)+Vector3.UP*5.14
		var two := end+r1*s*(width*.5+.36)+Vector3.UP*5.14
		_art.laid_rope(one,two,.114,3.38,ART.laid_rope_finish())
		for i in range(left+1,right_idx):
			var t := inverse_lerp(float(left),float(right_idx),float(i))
			var p := one.lerp(two,t) + Vector3.DOWN*(3.38*4.*t*(1.-t))
			var feet := samples[i]+r0.lerp(r1,t).normalized()*s*(width*.5-.09)+Vector3.DOWN*.12
			_art.strut(p,feet,Vector2(.054,.058),_ink)


func _skin_quad(faces: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	# Both triangle pairs use exactly the same shared vertices.
	faces.append_array(PackedVector3Array([a,b,c,a,c,d]))


func _bridge_skin(left: PackedVector3Array,right: PackedVector3Array) -> void:
	var faces := PackedVector3Array()
	var drop := Vector3.DOWN*.40
	for i in left.size()-1:
		var a := left[i]
		var b := left[i+1]
		var c := right[i+1]
		var d := right[i]
		_skin_quad(faces,a,b,c,d)
		_skin_quad(faces,a+drop,d+drop,c+drop,b+drop)
		_skin_quad(faces,a,a+drop,b+drop,b)
		_skin_quad(faces,d,c,c+drop,d+drop)
	_skin_quad(faces,left[0],right[0],right[0]+drop,left[0]+drop)
	_skin_quad(faces,left[-1]+drop,right[-1]+drop,right[-1],left[-1])
	var collision := CollisionShape3D.new()
	collision.name = "ContinuousMiteredWindbridgeDeck"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	_body.add_child(collision)
	# Fill corners between the authored boards with the same dark cedar
	# foundation. The visible top stays flush with the planks.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p:Vector3 in faces:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)
	st.generate_normals()
	var skin := MeshInstance3D.new()
	skin.name = "SeamlessMiteredWindbridgeCedar"
	skin.mesh = st.commit()
	skin.material_override = _rail_cedar
	skin.position.y = -.012
	_body.add_child(skin)


func _bridge_tower(center: Vector3,r: Vector3,width: float,native: bool,founded: Vector3) -> void:
	var lateral := width*.5+.47
	var up := Vector3.UP
	_art.strut(center-r*lateral+up*5.14,center+r*lateral+up*5.14,Vector2(.27,.29),_rail_cedar)
	for s:float in [-1.,1.]:
		var p := center+r*s*lateral
		_art.box(p+up*2.61,Vector3(.37,5.20,.43),_rail_cedar)
		_art.box(p+up*4.85,Vector3(.59,.25,.65),_gold)
		_note(p,3.36)
		var foot := founded+r*s*(lateral-.22)
		foot.y = _ground_foot(foot,p.y) if native else founded.y-5.72
		bridge_seats.append(foot)
		var steel_to := p-Vector3.UP*.34
		_art.strut(steel_to,foot,Vector2(.55,.63),_rail_cedar)
		_art.box(foot+Vector3.UP*.29,Vector3(1.05,.86,1.22),_edge_rock)
		_art.strut(steel_to-Vector3.UP*1.12,foot+r*-s*.47,Vector2(.18,.22),_ink)


func _ground_foot(p: Vector3,fallback: float) -> float:
	if is_instance_valid(_terrain) and _terrain.has_method("ground_y"):
		var y := float(_terrain.call("ground_y",p.x,p.z))
		if not _visual_ground.is_empty():
			y = minf(y,float(_terrain.call("visual_surface_y",p.x,p.z,_visual_ground)))
		return minf(fallback-1.03,y-.85)
	if is_instance_valid(_terrain) and _terrain.has_method("land_face_y"):
		return minf(fallback-1.03,float(_terrain.call("land_face_y",p.x,p.z))-.85)
	return fallback-17.12


func _note(p: Vector3,h: float) -> void:
	_art.box(p+Vector3.UP*h*.43,Vector3(.125,h*.86,.135),_rail_cedar)
	_art.round_piece(p+Vector3.UP*(h-.11),.162,.285,_paper,.90)
	_art.round_piece(p+Vector3.UP*(h+.083),.220,.074,_jade,.67)
	_art.round_piece(p+Vector3.UP*(h+.144),.138,.046,_snow,.72)
	for side:float in [-1.,1.]:
		_art.box(p+Vector3(side*.134,h-.10,0.),Vector3(.045,.28,.025),_gold)


func _hall(c: Vector3,small: bool) -> void:
	var hw := 4.79 if small else 6.03
	var hd := 3.89 if small else 4.41
	_art.box(c+Vector3.DOWN*.03,Vector3(hw*2.,.19,hd*2.),_edge_rock)
	for x:float in [-hw+.27,0.,hw-.27]:
		for z:float in [-hd+.22,hd-.22]:
			_art.box(c+Vector3(x,1.65,z),Vector3(.25,3.29,.28),_rail_cedar)
			_art.box(c+Vector3(x,.20,z),Vector3(.54,.39,.54),_edge_rock)
			_solid(c+Vector3(x,1.65,z),Vector3(.25,3.29,.28),"PavilionPost")
	_art.box(c+Vector3(0.,1.20,hd-.21),Vector3(hw*2.,2.39,.20),_rail_cedar)
	_solid(c+Vector3(0.,1.20,hd-.21),Vector3(hw*2.,2.39,.20),"SnowWindbreakWall")
	for s:float in [-1.,1.]:
		_art.box(c+Vector3(0.,3.18,s*hd),Vector3(hw*2.0,.28,.30),_jade)
		_art.box(c+Vector3(s*hw,3.25,0.),Vector3(.28,.31,hd*2.04),_rail_cedar)
		_art.box(c+Vector3(s*hw,1.27,hd*.27),Vector3(.17,2.48,hd*1.31),_cedar)
		_solid(c+Vector3(s*hw,1.27,hd*.27),Vector3(.17,2.48,hd*1.31),"PartialPavilionWindWall")
		for i in 4:
			var p := c+Vector3(s*(.96+float(i)*1.09),1.74,hd-.329)
			_art.box(p,Vector3(.76,.81,.107),_paper)
			_art.box(p+Vector3(0.,0.,-.087),Vector3(.088,.84,.082),_rail_cedar)
			_art.box(p+Vector3(0.,0.,-.089),Vector3(.74,.075,.081),_rail_cedar)
		_note(c+Vector3(s*(hw-.54),0.,-hd-.20),2.43)
	var shoulder := hw+.78
	var height := 1.41 if small else 2.04
	var profile: Array[Vector2] = [Vector2(-shoulder,.27),Vector2(-shoulder+.62,0.),Vector2(-hw*.51,height*.53),
		Vector2(0.,height),Vector2(hw*.51,height*.53),Vector2(shoulder-.62,0.),Vector2(shoulder,.27)]
	_art.working_roof(c+Vector3.UP*3.47,profile,hd+.73,_roof,_rail_cedar,11,true)
	var snowline: Array[Vector2] = [profile[1].lerp(profile[2],.27)+Vector2(0,.049),profile[2]+Vector2(0,.051),
		profile[3]+Vector2(0,.058),profile[4]+Vector2(0,.051),profile[5].lerp(profile[4],.45)+Vector2(0,.054)]
	_art.working_roof(c+Vector3.UP*3.47,snowline,hd*.965,_snow,_rail_cedar,0,false)
	for i in 3:
		_art.box(c+Vector3((float(i)-1.)*3.3,.56,hd-1.16),Vector3(2.58,.17,.59),_cedar)
		_art.box(c+Vector3((float(i)-1.)*3.3,.28,hd-1.16),Vector3(1.82,.53,.16),_rail_cedar)


func _market_tackle(c: Vector3,observatory: bool) -> void:
	var s := 1. if observatory else -1.
	for i in 6:
		var p := c+Vector3(s*(14.15-float(i%2)*1.08),0.,-2.67+floorf(float(i)*.5)*1.47)
		_art.crate(p,.93+.17*sin(i*1.7),"jade" if observatory else "honey")
	for i in 3:
		var p := c+Vector3(-s*5.42+float(i)*.91,0.,-2.94)
		_art.round_piece(p+Vector3.UP*.36,.31,.71,_cedar,.91)
		_art.round_piece(p+Vector3.UP*.49,.324,.072,_ink)
		_art.round_piece(p+Vector3.UP*.19,.322,.057,_ink)


func _weather_tower(c: Vector3) -> void:
	_art.box(c+Vector3.UP*.19,Vector3(4.17,.38,3.16),_edge_rock)
	for x:float in [-1.56,1.56]:
		for z:float in [-1.11,1.11]:
			_art.strut(c+Vector3(x,.29,z),c+Vector3(x*.68,6.46,z*.75),Vector2(.23,.29),_rail_cedar)
	for y:float in [2.85,5.45,6.21]:
		_art.box(c+Vector3.UP*y,Vector3(3.38,.28,2.91),_jade)
	_art.strut(c+Vector3(-1.56,1.11,-1.11),c+Vector3(1.16,5.48,-.88),Vector2(.18,.22),_rail_cedar)
	_art.mast(c+Vector3.UP*6.47,Color("#496b62"),.72)
	_note(c+Vector3(1.8,0.,-1.32),2.20)


func _observatory(c: Vector3) -> void:
	_art.round_piece(c+Vector3.UP*.22,2.38,.43,_edge_rock,.94)
	_art.round_piece(c+Vector3.UP*.56,1.39,.72,_jade,.91)
	_art.round_piece(c+Vector3.UP*1.30,.43,1.70,_ink,.88)
	_art.round_piece(c+Vector3.UP*2.04,.84,.23,_gold,.90)
	_hoop = TorusMesh.new()
	_hoop.inner_radius = 1.39
	_hoop.outer_radius = 1.50
	_hoop.rings = 44
	_hoop.ring_segments = 13
	for i in 3:
		var h := MeshInstance3D.new()
		h.mesh = _hoop
		h.material_override = _gold if i<2 else _jade
		h.position = c+Vector3.UP*2.44
		h.rotation_degrees = [Vector3(14.,6.,8.),Vector3(72.,25.,-26.),Vector3(38.,50.,67.)][i]
		_body.add_child(h)
	_art.round_piece(c+Vector3.UP*2.44,.32,.57,_paper,.64)
	for i in 8:
		var a := float(i)*TAU/8.
		_art.box(c+Vector3(cos(a)*1.80,.477,sin(a)*1.80),Vector3(.17,.034,.38),_gold,Basis(Vector3.UP,-a))
	for s:float in [-1.,1.]:
		_note(c+Vector3(s*2.36,0.,1.34),1.98)


func _caption(p: Vector3,caption: String) -> void:
	_art.box(p,Vector3(3.72,.52,.16),_rail_cedar)
	for x:float in [-1.58,1.58]:
		_art.box(p+Vector3(x,-.62,0.),Vector3(.17,1.33,.18),_rail_cedar)
	var title := Label3D.new()
	title.text = caption
	title.position = p+Vector3(0.,0.,.096)
	title.font_size = 47
	title.pixel_size = .0056
	title.outline_size = 7
	title.modulate = Color("#ffe6bf")
	title.outline_modulate = Color("#252d28")
	_body.add_child(title)


func _cloud_bank() -> void:
	var shader := Shader.new()
	shader.code = CLOUD_SHELL
	var model := SphereMesh.new()
	model.radius = 1.
	model.height = 2.
	model.radial_segments = 27
	model.rings = 16
	# Long, thin banks overlap in depth instead of posing a line of
	# perfectly round spheres. A secondary, ragged veil sweeps underneath
	# the rock points with no collision and stays below the foot bridges.
	for i in 18:
		var p := MeshInstance3D.new()
		p.name = "LongCloudBank"
		p.add_to_group(&"cloud_bank")      # (the land needn't make room for it: tools/land/survey_lower.gd)
		p.mesh = model
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = Vector3(150.0+float(i%9)*23.2,10.6+3.3*sin(i*1.89),-72.+floorf(float(i)/9.)*14.6+sin(i*1.38)*10.8)
		p.scale = Vector3(20.8+5.9*cos(i*2.24),4.2+1.45*sin(i*.87),9.2+3.6*cos(i*1.63))
		p.rotation.y = -.27+.19*sin(i*2.18)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("vary",float(i)*3.71)
		mat.set_shader_parameter("density",.48)
		p.material_override = mat
		add_child(p)
	for i in 13:
		var thin := MeshInstance3D.new()
		thin.name = "WindCombCloudVeil"
		thin.add_to_group(&"cloud_bank")
		thin.mesh = model
		thin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thin.position = Vector3(154.+i*16.4,14.3+sin(i*1.9)*3.5,-65.+10.8*cos(i*2.2))
		thin.scale = Vector3(17.8+float(i%3)*3.1,2.2+sin(i)*.6,8.5+2.4*sin(i*1.3))
		thin.rotation.y=.29-.215*sin(i*2.1)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("vary",float(i)*4.58+29.)
		mat.set_shader_parameter("density",.28)
		thin.material_override = mat
		add_child(thin)


const CLOUD_SHELL := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float vary = 0.0;
uniform float density = 0.56;
varying vec3 q;
varying vec3 n;
float hash(vec3 a){return fract(sin(dot(a,vec3(113.9,57.6,80.4)))*43758.5453);}
float noise(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	q=VERTEX;
	n=NORMAL;
	vec3 curl=q*vec3(3.2,2.4,3.6)+vec3(vary);
	float rolls=noise(curl)*.68+noise(curl*2.1+13.7)*.32;
	VERTEX += NORMAL*((rolls-.48)*.31);
	VERTEX.x += sin(TIME*.15+vary)*.072;
	VERTEX.y += cos(TIME*.09+vary)*.091;
}
void fragment(){
	float edge=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	vec3 p=q*vec3(5.65,3.35,3.5)+vec3(TIME*.031,vary*.46,vary);
	float fleck=noise(p)*.61+noise(p*2.17+4.325)*.31+noise(p*4.2+6.6)*.08;
	float scallop=pow(edge,.87)*smoothstep(.21,.89,edge*.65+fleck*.54);
	float body=smoothstep(.21,.72,edge*.22+fleck*.82);
	vec3 cool=vec3(.56,.71,.81);
	vec3 warm=vec3(.988,.987,.958);
	ALBEDO=mix(cool,warm,clamp(.52+n.y*.35+fleck*.48,0.,1.));
	ALPHA=body*scallop*density;
}
"""
