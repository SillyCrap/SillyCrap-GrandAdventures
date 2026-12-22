extends Node3D
## Stepping on a landing's call tile summons the lift; boarding and waiting on
## the marked centre travels to the other landing. No position edits to riders.
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const LANTERN := preload("res://scripts/props/lantern.gd")
const PLAN := preload("res://scripts/high_lake_lift_plan.gd")
const MARKET := preload("res://scripts/high_lake_market_plan.gd")
const LAND := preload("res://scripts/high_lake_landform.gd")
const STROKE_SECONDS := 5.0
const BOARD_SECONDS := 1.15
const DEPARTURE_DELAY := .36
const BOTTOM_EXIT := Vector3(-32.67, PLAN.LOWER, -788.63)
const TOP_EXIT := Vector3(-45.2, PLAN.UPPER, -791.5)
const CALL_X := 3.15
var deck: AnimatableBody3D
var door: Array[StaticBody3D] = []
var lanterns: Array[OmniLight3D] = []
var labels: Array[Label3D] = []
var pads: Array[Vector3] = []
var floors := [PLAN.LOWER, PLAN.UPPER]
var dock := 0
var destination := 0
var moving := false
var travel_time := 0.0
var board_time := 0.0
var gate_wait := 0.0
var queue: Array[int] = []
var arrived_with_rider := false
var on_pad: Array[Dictionary] = [{}, {}]
var stone: Material
var wood: Material
var band: Material
var iron: Material
var brass: Material
var trim: Material
var _turnout: MeshInstance3D

func build(terrain = null) -> Node3D:
	name = "FallsArcadeMarketLift"
	# Match the shuttle's ordering: platform motion is settled before Pet.
	process_physics_priority = -40
	position = Vector3(PLAN.CENTER.x, 0., PLAN.CENTER.y)
	stone = Mats.jade_watergate_stone("arch")
	wood = Mats.dark_wood()
	band = Mats.snowy(Mats.wood_texture(), .62, .075, Color("#815241"), false, .84, .80)
	trim = Mats.snowy(Mats.wood_texture(), .70, .05, Color("#3e5144"), false, .84, .72)
	iron = _mat(Color("#363839"))
	brass = _mat(Color("#bc9052"))

	_landing_paths()
	_shaft()
	if terrain != null:
		_mountain_pocket(terrain)
	deck = AnimatableBody3D.new()
	deck.name = "CableLiftDeck"
	deck.sync_to_physics = true
	deck.position.y = PLAN.LOWER
	add_child(deck)
	_box(deck, Vector3(0., -.18, 0.), Vector3(3.33,.36,3.33), wood, true)
	for z: float in [-1.49,1.49]:
		for x: float in [-1.4,1.4]:
			_box(deck, Vector3(x,1.12,z), Vector3(.14,2.24,.14), band)
		_box(deck,Vector3(0.,.56,z),Vector3(3.27,1.12,.12),wood,true)
		_box(deck,Vector3(0.,2.26,z),Vector3(3.27,.15,.20),band)
	_box(deck,Vector3(0.,2.27,0.),Vector3(.22,.15,3.27),band)
	_box(deck,Vector3(0.,.007,0.),Vector3(1.12,.014,1.12),band)
	_floor_badge(deck, Vector3(0.,.019,0.),false)
	_cage_joinery()
	_turnout = _box(self, Vector3(0.,PLAN.UPPER+1.5,0.),Vector3(.075,1.,.075),band)
	_refresh()
	return self

func _mat(tint: Color, emitting := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = .83
	m.emission_enabled = emitting
	if emitting:
		m.emission = tint
		m.emission_energy_multiplier = 1.12
	return m

func _box(parent: Node3D, at: Vector3, size_: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	parent.add_child(view)
	if solid:
		var body := parent as PhysicsBody3D
		if body == null:
			body = StaticBody3D.new()
			body.position = at
			parent.add_child(body)
		var hit := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size_
		hit.shape = box
		if body == parent:
			hit.position = at
		body.add_child(hit)
	return view

func _label(parent: Node3D, at: Vector3, title: String, px: int) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font_size = px
	label.modulate = Color("#ffe3ad")
	label.outline_size = 9
	label.pixel_size = .005
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = at
	parent.add_child(label)
	return label

func _landing_paths() -> void:
	# Both short paths run outward from their respective dock. The lower
	# path turns back into the west side of the existing boarding platform.
	_box(self, Vector3(3.50, PLAN.LOWER-.16, .0), Vector3(3.56,.32,3.34), wood,true)
	_box(self, Vector3(5.45, PLAN.LOWER-.16,1.88), Vector3(2.28,.32,4.26), wood,true)
	_box(self, Vector3(-4.12, PLAN.UPPER-.18,0.), Vector3(4.84,.36,3.18), stone,true)
	_box(self, Vector3(3.37,PLAN.LOWER+1.39,-1.76),Vector3(3.85,3.10,.23),stone,true)
	# The transfer opens directly into the station; the remaining dogleg is dark.
	_box(self, Vector3(3.53,PLAN.LOWER+3.03,0.),Vector3(3.75,.25,3.43),stone,true)

func _shaft() -> void:
	var h := PLAN.UPPER-PLAN.LOWER
	var middle := lerpf(PLAN.LOWER, PLAN.UPPER, .5) + .88
	# Closed north and south walls anchor the headframe all the way to rock.
	for s:float in [-1.,1.]:
		_box(self,Vector3(0.,middle,s*1.86),Vector3(4.02,h+2.25,.28),stone,true)
		for x:float in [-1.62,1.62]:
			_box(self,Vector3(x,middle,s*1.69),Vector3(.16,h+2.1,.11),band)
	# End walls above/under the openings; behind the car there's never a second gap.
	_box(self,Vector3(-1.88,PLAN.LOWER+(h-.36)*.5,0.),Vector3(.22,h+.36,3.48),stone,true)
	_box(self,Vector3(1.88,PLAN.LOWER+2.60+(h-.32)*.5,0.),Vector3(.23,h-.32,3.48),stone,true)
	for stop in 2:
		var sign_: float = 1. if stop == 0 else -1.
		var y: float = floors[stop]
		var gate := StaticBody3D.new()
		gate.name = "LowerSafetyGate" if stop == 0 else "UpperSafetyGate"
		gate.position = Vector3(sign_*PLAN.HALF,y,0.)
		add_child(gate)
		# This decorative screen follows the gate, but Barrier is the only collider.
		_gate_screen(gate)
		var barrier := CollisionShape3D.new()
		barrier.name = "Barrier"
		var shape := BoxShape3D.new()
		shape.size = Vector3(.16,2.16,3.40)
		barrier.shape = shape
		barrier.position.y = 1.08
		gate.add_child(barrier)
		door.append(gate)
		var pad_at := Vector3(sign_*CALL_X,y,0.)
		pads.append(pad_at)
		_box(self,pad_at+Vector3.UP*.012,Vector3(1.06,.023,1.25),trim)
		_floor_badge(self,pad_at+Vector3.UP*.028,true)
		var lamp := OmniLight3D.new()
		lamp.position=Vector3(sign_*2.45,y+2.36,-1.10)
		lamp.omni_range=4.6
		lamp.light_color=Color("#ffc991")
		add_child(lamp)
		lanterns.append(lamp)
		_landing_sign(stop,sign_,y)
	_headframe()

func _floor_badge(parent: Node3D, at: Vector3, is_call: bool) -> void:
	var edge := PAINT.new()
	for sign_: float in [-1.,1.]:
		edge.box(at+Vector3(sign_*.43,0.,0.),Vector3(.04,.012,.98),Color("#cf9d55"))
		edge.box(at+Vector3(0.,0.,sign_*.47),Vector3(.84,.012,.04),Color("#cf9d55"))
	# A stroke and double arrow read clearly even before the label can be read.
	var icon_y := at+Vector3.UP*.006
	for sign_: float in [-1.,1.]:
		edge.beam(icon_y+Vector3(-.13,0.,sign_*.12),icon_y+Vector3(0.,0.,sign_*.25),.035,.01,Color("#f6d492"))
		edge.beam(icon_y+Vector3(.13,0.,sign_*.12),icon_y+Vector3(0.,0.,sign_*.25),.035,.01,Color("#f6d492"))
	edge.box(icon_y,Vector3(.035,.013,.35),Color("#f6d492"))
	edge.install(parent,"InlaidLiftPictogram")
	if is_call:
		var label := _label(parent,at+Vector3(.0,.015,.33),"CALL",22)
		label.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		label.rotation.x=-PI*.5
		label.pixel_size=.0043
		label.outline_size=4

func _gate_screen(gate: Node3D) -> void:
	var hardware := PAINT.new()
	for z: float in [-1.60, 0., 1.60]:
		_box(gate,Vector3(0.,1.02,z),Vector3(.13,2.04,.10),band)
	for y: float in [.15,1.19,1.99]:
		_box(gate,Vector3(0.,y,0.),Vector3(.13,.095,3.37),band)
	for i in range(-7,8):
		var z := float(i)*.205
		hardware.beam(Vector3(-.015,.20,z-.105),Vector3(-.015,1.92,z+.105),.039,.044,Color("#3c3c3c"))
		if i%3 == 0:
			hardware.box(Vector3(0.,1.20,z),Vector3(.155,.09,.085),Color("#aa8453"))
	hardware.install(gate,"WroughtIronSafetyLattice")

func _cage_joinery() -> void:
	var work := PAINT.new()
	for z: float in [-1.53,1.53]:
		for x: float in [-1.38,1.38]:
			for y: float in [.31,1.14,2.18]:
				work.box(Vector3(x,y,z),Vector3(.20,.125,.12),Color("#4e504b"))
				work.box(Vector3(x,y,z+signf(z)*.068),Vector3(.047,.046,.023),Color("#be965a"))
		work.beam(Vector3(-1.34,.21,z),Vector3(1.34,1.12,z),.08,.098,Color("#94694a"))
		work.beam(Vector3(1.34,.21,z),Vector3(-1.34,1.12,z),.08,.098,Color("#94694a"))
		for x: float in [-.91,-.45,0.,.45,.91]:
			work.beam(Vector3(x,1.22,z),Vector3(x,2.23,z),.046,.048,Color("#555851"))
	work.install(deck,"RivetedCageBraces",null,true)

func _landing_sign(stop: int, sign_: float, y: float) -> void:
	var line_y := y+2.52
	# Both labels sit against real carved boards, not camera-facing text.
	_box(self,Vector3(sign_*2.23,line_y,0.),Vector3(.19,.51,1.88),band)
	_box(self,Vector3(sign_*2.335,line_y,0.),Vector3(.026,.37,1.74),trim)
	for z: float in [-.79,.79]:
		_box(self,Vector3(sign_*2.361,line_y,z),Vector3(.034,.11,.053),brass)
	var marker := _label(self,Vector3(sign_*2.364,line_y,0.),"MARKET LIFT" if stop==0 else "FALLS ARCADE",32)
	_sign_face(marker,sign_)
	var post_z := 1.37
	_box(self,Vector3(sign_*3.00,y+.65,post_z),Vector3(.14,1.30,.14),band)
	_box(self,Vector3(sign_*3.04,y+1.23,post_z),Vector3(.15,.38,.88),band)
	_box(self,Vector3(sign_*3.128,y+1.23,post_z),Vector3(.025,.29,.79),trim)
	var status := _label(self,Vector3(sign_*3.145,y+1.23,post_z),"CALL",27)
	_sign_face(status,sign_)
	labels.append(status)
	for z: float in [-1.34,1.27]:
		var lamp = LANTERN.new().build(Vector3(sign_*2.27,y+2.61,z),.22,false)
		lamp.scale=Vector3.ONE*.61
		lamp.name="PaperLiftLantern%dSide%d" % [stop,int(z>0.)]
		add_child(lamp)

func _sign_face(label: Label3D, direction: float) -> void:
	label.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	label.rotation.y=direction*PI*.5
	label.pixel_size=.0048
	label.outline_size=4

func _headframe() -> void:
	var y := PLAN.UPPER
	var timber := PAINT.new()
	for side:float in [-1.,1.]:
		for x:float in [-2.06,2.06]:
			_box(self,Vector3(x,y+1.55,side*1.91),Vector3(.25,3.10,.25),band)
			_box(self,Vector3(x,y+.12,side*1.91),Vector3(.39,.24,.39),stone)
			for level:float in [2.34,2.82]:
				_box(self,Vector3(x,y+level,side*1.91),Vector3(.30,.095,.30),iron)
			timber.beam(Vector3(x,y+2.39,side*1.9),Vector3(x-signf(x)*.63,y+3.04,side*1.9),.16,.18,Color("#735340"))
			timber.beam(Vector3(x,y+2.46,side*1.91),Vector3(x,y+3.07,side*1.18),.13,.18,Color("#9e7051"))
		_box(self,Vector3(0.,y+3.045,side*1.92),Vector3(4.51,.25,.24),band)
		_box(self,Vector3(side*2.08,y+2.97,0.),Vector3(.25,.25,4.17),band)
		for z:float in [-1.74,-1.44,1.44,1.74]:
			timber.beam(Vector3(side*2.08,y+2.84,z),Vector3(side*2.42,y+3.16,z),.115,.12,Color("#735340"))
	timber.install(self,"BracketedLiftJoinery",null,true)
	_curved_roof(y+3.19)

func _roof_vertex(corners: Array, anchors: Array, u: float, v: float, y: float) -> Vector3:
	var edge: Vector3 = corners[0].lerp(corners[1],u)
	var ridge: Vector3 = anchors[0].lerp(anchors[1],u)
	var p := edge.lerp(ridge,v)
	p.y=y+.91*pow(v,1.72)+.38*pow(absf(2.*u-1.),5.)*pow(1.-v,2.)
	return p

func _curved_roof(y: float) -> void:
	# The western approach sees a sweeping full-width eave, the ridge
	# follows the cable house, and hipped ends curl into four turned corners.
	var sw := Vector3(-2.65,0.,2.57)
	var nw := Vector3(-2.65,0.,-2.57)
	var ne := Vector3(2.65,0.,-2.57)
	var se := Vector3(2.65,0.,2.57)
	var r0 := Vector3(0.,0.,-.93)
	var r1 := Vector3(0.,0.,.93)
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := PAINT.new()
	for face: Array in [[nw,sw,r0,r1],[se,ne,r1,r0],[ne,nw,r0,r0],[sw,se,r1,r1]]:
		var corners := face.slice(0,2)
		var anchors := face.slice(2)
		var rows := 9
		var cols := 14
		for i in cols:
			for j in rows:
				var a := _roof_vertex(corners,anchors,float(i)/cols,float(j)/rows,y)
				var b := _roof_vertex(corners,anchors,float(i+1)/cols,float(j)/rows,y)
				var c := _roof_vertex(corners,anchors,float(i+1)/cols,float(j+1)/rows,y)
				var d := _roof_vertex(corners,anchors,float(i)/cols,float(j+1)/rows,y)
				for tri: Array in [[a,b,c],[a,c,d]]:
					var n: Vector3=(tri[2]-tri[0]).cross(tri[1]-tri[0])
					if n.length_squared()<.000001: continue
					if n.y<0.: tri.reverse()
					for p: Vector3 in tri:
						roof.set_uv(Vector2(p.x,p.z)*.63)
						roof.add_vertex(p)
		for i in cols:
			var crest0 := _roof_vertex(corners,anchors,float(i)/cols,.015,y)
			var crest1 := _roof_vertex(corners,anchors,float(i+1)/cols,.015,y)
			cap.beam(crest0,crest1,.09,.115,Color("#465f58"))
			var t := (float(i)+.5)/cols
			var tip := _roof_vertex(corners,anchors,t,.025,y)
			var inboard := _roof_vertex(corners,anchors,t,.18,y)
			cap.beam(tip+Vector3.UP*.036,inboard+Vector3.UP*.053,.10,.087,Color("#647d6d"))
	roof.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name="SnowyLiftHipRoof"
	shell.mesh=roof.commit()
	shell.material_override=Mats.roof("green")
	add_child(shell)
	# The weathered roof has a real timber soffit as well as its tiled
	# upper surface. Backface culling must not turn the eaves into a
	# transparent frame from someone waiting at the market landing.
	var arr:=shell.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var uvs:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
	var underside:=SurfaceTool.new()
	underside.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,verts.size(),3):
		for k:int in [i,i+2,i+1]:
			underside.set_uv(uvs[k])
			underside.add_vertex(verts[k]-Vector3.UP*.085)
	underside.generate_normals()
	var soffit:=MeshInstance3D.new()
	soffit.name="LiftTimberSoffit"
	soffit.mesh=underside.commit()
	soffit.material_override=Mats.dark_wood()
	add_child(soffit)
	cap.beam(Vector3(0.,y+.96,-1.05),Vector3(0.,y+.96,1.05),.21,.17,Color("#435f53"))
	for sign_:float in [-1.,1.]:
		cap.beam(Vector3(0.,y+.97,sign_*1.0),Vector3(0.,y+1.12,sign_*1.23),.14,.14,Color("#ae8655"))
	cap.install(self,"HandLaidLiftEaveTiles",null,true)

# A continuous half-cirque sits over the existing market bench. It is a
# closed hill shoulder, not loose boulders stacked above the actual slope.
# The west approach and lift shaft are intentionally outside the rock volume.
func _mountain_pocket(terrain) -> void:
	const SLICES := 35
	const ROWS := 8
	var rows: Array[PackedVector3Array] = []
	var protected_routes: Array = [MARKET.sidewalk(0), MARKET.SOUTH_JOIN[0], MARKET.SOUTH_JOIN[1]]
	for i in SLICES + 1:
		var u := float(i)/SLICES
		var turn := lerpf(-2.28,2.24,u)
		var d := Vector2(cos(turn),sin(turn))
		var end_taper := smoothstep(0.,.17,minf(u,1.-u))
		# Factor the radius against the shaft/roof footprint instead of
		# allowing corner chords to cut through its clear box.
		var clearance := minf(3.06/maxf(absf(d.x),.001),3.02/maxf(absf(d.y),.001))
		var rift := .14*sin(i*1.21)+.10*cos(i*2.43)
		var row := PackedVector3Array()
		for j in ROWS:
			var span: float = [0.,.03,.19,.38,.91,2.42,4.38,6.67][j]
			var height_: float = [0.,.15,.39,.68,1.,.82,.42,0.][j]
			# A broad back slope carries the mountain but the side returns
			# stop short of the actual shop lane.
			var breadth := lerpf(.48,1.,smoothstep(.12,.83,d.x))
			var r := clearance+.48+span*lerpf(.36,1.,end_taper)*breadth+rift*float(j!=0 and j!=7)
			var bend := Vector2(.14*sin(float(j)*1.16+turn*3.1),.10*cos(float(j)*1.71+turn*2.3))
			var p := d*r+bend*float(j!=0 and j!=7)
			var ground: float = terrain.land_face_y(PLAN.CENTER.x+p.x,PLAN.CENTER.y+p.y)
			var peak := (6.12+3.06*pow(maxf(d.x,.0),2.)+.80*sin(turn*3.4)+.37*sin(i*.92))*end_taper
			var dy := peak*height_
			if j==0 or j==ROWS-1:
				dy=-.58
			elif j<ROWS-1:
				dy+=.17*sin(float(j)*2.1+turn*9.)*end_taper
			# Keep the collision-backed rock below the surveyed sidewalk
			# and both approach connectors. Their native walk QA found an
			# infringement from the original southeast shoulder return.
			var world_xz:=PLAN.CENTER+p
			var nearest:=Vector3(INF,0.,0.)
			for route:Array in protected_routes:
				var path_hit:=LAND.sample(world_xz,route)
				if path_hit.x<nearest.x:nearest=path_hit
			var clear:=smoothstep(3.05,5.20,nearest.x)
			var y:=lerpf(minf(ground-.70,nearest.y-.40),ground+dy,clear)
			row.append(Vector3(p.x,y,p.y))
		rows.append(row)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in SLICES:
		for j in ROWS-1:
			var a := rows[i][j]
			var b := rows[i+1][j]
			var c := rows[i+1][j+1]
			var d := rows[i][j+1]
			# Alternate diagonals so ledges break like strata rather than
			# reading as a repeated fan of sharp triangles.
			var pair := [a,c,b,a,d,c] if (i+j)%2==0 else [a,d,b,d,c,b]
			for p: Vector3 in pair:
				surface.set_uv(Vector2(p.x+p.z,p.y)*.54)
				surface.add_vertex(p)
				faces.append(p)
	surface.generate_normals()
	var finish := Mats.snowy(Mats.stone_texture(),.83,.61,Color("#83898e"),true,.91,1.28)
	var rock := MeshInstance3D.new()
	rock.name = "BeddedFallsLiftRockShoulder"
	rock.mesh = surface.commit()
	rock.material_override = finish
	add_child(rock)
	var body := StaticBody3D.new()
	body.name = "FallsLiftMountainRock"
	var hit := CollisionShape3D.new()
	var collider := ConcavePolygonShape3D.new()
	collider.backface_collision = true
	collider.set_faces(faces)
	hit.shape = collider
	body.add_child(hit)
	add_child(body)

func _local_pets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("pet"):
		if n is Pet and n.controlled and not n.puppet and not n.fainted and not n.frozen:
			out.append(n)
	return out

func _physics_process(delta: float) -> void:
	var nearby := _local_pets()
	for stop in 2:
		var now := {}
		for actor in nearby:
			var p := to_local(actor.global_position)
			if absf(p.y-floors[stop])<.65 and absf(p.x-pads[stop].x)<.58 and absf(p.z)<.68:
				var id := actor.get_instance_id()
				now[id] = true
				if not on_pad[stop].has(id) and (moving or stop != dock) and not queue.has(stop):
					queue.append(stop)
		on_pad[stop] = now
	if moving:
		if gate_wait > 0.:
			gate_wait -= delta
			return
		travel_time += delta
		var portion := clampf(travel_time/STROKE_SECONDS,0.,1.)
		deck.position.y = lerpf(floors[dock],floors[destination],smoothstep(0.,1.,portion))
		var rise: float = PLAN.UPPER+3.10-deck.position.y-2.28
		_turnout.scale.y = maxf(.08,rise)
		_turnout.position.y=PLAN.UPPER+3.10-rise*.5
		if portion >= 1.:
			dock = destination
			moving = false
			arrived_with_rider = false
			for actor in nearby:
				var at := to_local(actor.global_position)
				if absf(at.x)<1.65 and absf(at.z)<1.67 and absf(at.y-floors[dock])<.78:
					arrived_with_rider = true
			_refresh()
		return
	var occupied := false
	var centred := false
	for actor in nearby:
		var at := to_local(actor.global_position)
		if absf(at.y-floors[dock])>.78:continue
		if absf(at.z)<1.67:
			if absf(absf(at.x)-PLAN.HALF)<.31:
				# Nobody can be in the closing doorway.
				board_time = 0.
				return
			if absf(at.x)<1.65:occupied = true
			if absf(at.x)<.72 and absf(at.z)<.75:centred = true
	if not centred:
		arrived_with_rider = false
	board_time = board_time + delta if centred and not arrived_with_rider else 0.
	if board_time >= BOARD_SECONDS or (not occupied and not queue.is_empty()):
		destination = 1-dock if occupied else queue[0]
		queue.erase(destination)
		if destination == dock:return
		board_time = 0.
		travel_time = 0.
		gate_wait = DEPARTURE_DELAY
		moving = true
		_refresh()

func _refresh() -> void:
	for stop in 2:
		var opened := not moving and stop == dock
		door[stop].visible = not opened
		door[stop].get_node("Barrier").set_deferred("disabled",opened)
		lanterns[stop].light_energy = 1.28 if opened else .63
		labels[stop].text = "BOARD" if opened else "CALL"
