extends RefCounted
## The Queen's court is real geometry at cave floor level. The walkable route
## does not follow the turtle animation, so two players can pass each other.

const BASIN := preload("res://scripts/bee_chamber_basin.gd")
const RADIUS := 13.0
const LAKE_SEED := 42
const SPILL_RADIUS := 2.4
const SPILLS := 5
const SIDE_SEED := 174
# Leave the route and the dry return bank alone; deeper pockets hug the side shelves.
const SIDE_POOLS := [Vector3(-17.85,4.7,4.22),Vector3(16.7,-5.0,4.1),Vector3(-4.5,-19.3,4.6)]
const WATER_SPEED := 0.45
const HALF_DECK := 1.33
const COURT_HEIGHT := 7.04

static var _phases: Dictionary = {}


# The salvaged walk goes around the head and the raised forelimb, then
# joins the belly deck from the back where the shell is below the landing.
# Y is the real walking grade: two shallow sags between taller trestles.
const REAR_FORK := Vector3(4.42,7.33,-8.75)
const WALK_KNOTS := [
	Vector3(0.0,0.012,15.8), Vector3(0.0,0.080,13.95), Vector3(0.10,0.24,11.38),
	Vector3(1.1,0.56,10.12), Vector3(3.45,0.95,10.02), Vector3(5.85,1.22,10.06),
	Vector3(7.94,0.95,9.93), Vector3(9.43,1.44,9.16),
	Vector3(10.66,2.40,7.06), Vector3(10.92,3.37,4.31), Vector3(11.36,4.06,1.58),
	Vector3(11.68,3.80,-0.78), Vector3(11.42,4.36,-3.0), Vector3(10.0,5.41,-5.77),
	Vector3(7.3,6.62,-7.84), REAR_FORK, Vector3(2.25,7.42,-8.15),
	Vector3(0.69,7.25,-6.65), Vector3(0.17,COURT_HEIGHT+0.06,-5.23),
	Vector3(0.04,COURT_HEIGHT+0.01,-4.24)
]
static var _walk: PackedVector3Array


static func spiral() -> PackedVector3Array:
	if not _walk.is_empty():
		return _walk
	for i in range(WALK_KNOTS.size()-1):
		var a: Vector3 = WALK_KNOTS[i]
		var b: Vector3 = WALK_KNOTS[i+1]
		var prev: Vector3 = WALK_KNOTS[i-1] if i>0 else a+(a-b)
		var next: Vector3 = WALK_KNOTS[i+2] if i+2<WALK_KNOTS.size() else b+(b-a)
		var pieces := maxi(2,ceili(a.distance_to(b)/0.93))
		for j in pieces:
			_walk.append(a.cubic_interpolate(b,prev,next,float(j)/pieces))
	_walk.append(WALK_KNOTS[-1])
	return _walk


static func spill_at(index: int) -> Vector2:
	var p: Vector3 = Valley.CHAMBER_LIGHTS.honey_landing(index)
	var from_lip := Vector2(p.x,p.z)
	return from_lip - from_lip.normalized()*0.84


static func mud_factor(world: Vector3, center: Vector3) -> float:
	var p := world-center
	if p.y < -0.20 or p.y > 0.67 or absf(p.x) > Valley.CAVE_R or absf(p.z) > Valley.CAVE_R:
		return 0.0
	# The low approaches are dry from the plank surface up. The lake below
	# the same coordinates still counts when a player wades underneath.
	var route := spiral()
	for i in route.size()-1:
		var a := route[i]
		var b := route[i+1]
		if minf(a.y,b.y) > 0.78:
			continue
		var from := Vector2(a.x,a.z)
		var span := Vector2(b.x,b.z)-from
		var off := Vector2(p.x,p.z)-from
		var t := clampf(off.dot(span)/span.length_squared(),0.0,1.0)
		if off.distance_squared_to(span*t) <= (HALF_DECK+0.04)**2 and p.y >= lerpf(a.y,b.y,t)-0.095:
			return 0.0
	var flat := Vector2(p.x,p.z)
	var factor := _honey_depth(flat,RADIUS,LAKE_SEED)
	for i in SPILLS:
		factor = maxf(factor,_honey_depth(flat-spill_at(i),SPILL_RADIUS,71+i)*0.82)
	for i in SIDE_POOLS.size():
		var spot: Vector3 = SIDE_POOLS[i]
		factor=maxf(factor,_honey_depth(flat-Vector2(spot.x,spot.y),spot.z,SIDE_SEED+i)*0.74)
	return factor * (1.0-smoothstep(0.31,0.67,p.y))


# Same perimeter function as the artwork, with a feathered speed transition.
static func _honey_depth(p: Vector2, radius: float, k: int) -> float:
	if k == LAKE_SEED and is_equal_approx(radius,RADIUS):
		return BASIN.depth(p,radius)
	if p.length_squared() > radius*radius*1.05:
		return 0.0
	if not _phases.has(k):
		var rng := RandomNumberGenerator.new(); rng.seed = k
		_phases[k] = rng.randf_range(0.0,TAU)
	var phase: float = _phases[k]
	var a := p.angle()
	var outer := radius * (0.91 + 0.07*sin(3.0*a+phase) + 0.035*sin(7.0*a-phase))
	return 1.0-smoothstep(outer-0.80,outer-0.085,p.length())


static func build_ramp(parent: Node3D, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "QueenCourtSpiral"
	body.position = center
	parent.add_child(body)
	var path := spiral()
	var verts := PackedVector3Array()
	preload("res://scripts/queen_bridge_skin.gd").build(body, path, HALF_DECK)
	for i in path.size()-1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i+1]
		var ax := _side(path,maxi(0,i))
		var bx := _side(path,i+1)
		var al := a-ax*HALF_DECK; var ar := a+ax*HALF_DECK
		var bl := b-bx*HALF_DECK; var br := b+bx*HALF_DECK
		# Match the curvature across several narrow strips so Jolt never has
		# a single two-and-a-half meter diagonal under a hoof at a grade change.
		for col in 6:
			var u := float(col)/6.0
			var v := float(col+1)/6.0
			var ll := al.lerp(ar,u)
			var lr := al.lerp(ar,v)
			var hl := bl.lerp(br,u)
			var hr := bl.lerp(br,v)
			if (i+col)%2==0:
				verts.append_array(PackedVector3Array([ll,hl,lr,lr,hl,hr]))
			else:
				verts.append_array(PackedVector3Array([ll,hl,hr,ll,hr,lr]))
		if i%7==2:
			_lantern(body,a+ax*1.46+Vector3.UP*1.54,0.72,3.8)
	var cs := CollisionShape3D.new()
	var ss := ConcavePolygonShape3D.new()
	ss.backface_collision = false
	ss.set_faces(verts)
	cs.shape = ss
	body.add_child(cs)


static func _side(path: PackedVector3Array, idx: int) -> Vector3:
	var d := path[mini(path.size()-1,idx+1)]-path[maxi(0,idx-1)]
	d.y = 0.0
	return d.normalized().cross(Vector3.UP)


static func _beam(parent: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	var d := b-a
	if d.length() < 0.029:
		return
	var n := Architecture._box(parent,Vector3(thick,d.length()+0.02,thick),(a+b)*0.5,mat)
	n.basis = Basis(Quaternion(Vector3.UP,d.normalized()))


static func dress(parent: Node3D, center: Vector3, nest: Vector3) -> Label3D:
	var root := Node3D.new()
	root.name = "QueenBeeCourtDetail"
	root.position = center
	parent.add_child(root)
	var bronze := Mats.gold()
	var wax := _wax(Color(0.88,0.53,0.13),0.41)
	var dark_wax := _wax(Color(0.25,0.085,0.025),0.17)
	var lit_wax := _wax(Color(0.91,0.43,0.075),0.95)
	# The final stretch is visible floor, not invisible collision inside the
	# turtle. Keep most of the shell and the moving limbs visible around it.
	for i in 19:
		var z := -4.56+float(i)*0.32
		var width := lerpf(2.85,4.12,smoothstep(0.0,5.2,z+4.56))
		Architecture._box(root,Vector3(width,0.13,0.308),
			Vector3(0.035*sin(i*2.6),COURT_HEIGHT-0.063,z),Mats.dark_wood() if i%4==0 else Mats.wood())
	for side in [-1.0,1.0]:
		_beam(root,Vector3(side*1.46,COURT_HEIGHT-0.05,-4.6),
			Vector3(side*2.06,COURT_HEIGHT-0.05,1.35),0.16,Mats.dark_wood())
	# Fan of chambers in the nest and pockets recessed between wax dividers.
	# Facing down the landing side so the Queen's silhouette isn't hidden.
	var throne := Node3D.new()
	throne.name = "HoneycombCourt"
	throne.position = nest-center+Vector3(0.23,-0.48,0.92)
	root.add_child(throne)
	for row in 3:
		for j in range(-2,3):
			if absf(j)+float(row)*0.78 > 2.68:
				continue
			var sp := Vector3((j+float(row%2)*0.5)*0.75, row*0.64,0.13+cos(j*0.84+row*0.6)*0.11)
			_hex_cell(throne,sp,0.47-0.02*row,wax,dark_wax if (row+j)%3 else lit_wax)
	var foot := nest-center-Vector3.UP*0.36
	for side in [-1.0,1.0]:
		_lantern(root,foot+Vector3(3.05*side,2.09,0.40),0.75,4.4)
		_beam(root,foot+Vector3(2.91*side,-0.05,0.40),foot+Vector3(2.91*side,2.05,0.40),0.17,Mats.dark_wood())
		_beam(root,foot+Vector3(2.85*side,1.96,0.40),foot+Vector3(3.33*side,1.96,0.4),0.11,Mats.dark_wood())
	for i in 8:
		var a := (i-3.5)*0.22
		var p := Vector3(sin(a)*5.60,COURT_HEIGHT+0.019,-cos(a)*5.0)
		var plate := CylinderMesh.new(); plate.top_radius=0.27; plate.bottom_radius=0.30; plate.height=0.10; plate.radial_segments=6
		var tile := MeshInstance3D.new()
		tile.mesh = plate; tile.material_override = bronze if i%3==1 else wax
		tile.position = p
		root.add_child(tile)
	for side in [-1.0,1.0]:
		_lantern(root,Vector3(side*2.4,2.65,14.9),0.78,5.7)
		_beam(root,Vector3(side*2.2,0,14.9),Vector3(side*2.2,2.7,14.9),0.22,Mats.dark_wood())
		_beam(root,Vector3(side*2.2,2.61,14.9),Vector3(side*2.7,2.61,14.9),0.12,Mats.dark_wood())
	# Blue edge fungi contrast with amber and are never placed across the pathway.
	var rng := RandomNumberGenerator.new(); rng.seed=31409
	var caps := _wax(Color(0.19,0.53,0.64),0.74)
	var caps2 := _wax(Color(0.49,0.32,0.62),0.53)
	var stalk := _wax(Color(0.25,0.28,0.22),0.04)
	var stone := BeeCaveFacade.stone_material()
	for group in 13:
		var a := TAU*float(group)/13.0 + 0.19
		var r := rng.randf_range(15.1,26.3)
		var anchor := Vector3(cos(a)*r,0.0,sin(a)*r)
		if anchor.z > 11.0 and absf(anchor.x) < 3.8:
			continue
		for j in range(4,9):
			var at := anchor+Vector3(rng.randf_range(-1.55,1.55),0,rng.randf_range(-1.35,1.35))
			if Vector2(at.x,at.z).length() > 28.3:
				continue
			_fungus(root,at,rng.randf_range(0.30,1.14),stalk,caps2 if group%3==0 else caps)
		_rock_cluster(root,anchor,rng,stone)
	for i in 8:
		var a := (i+0.5)*TAU/8
		var r := 23.2 + sin(i*1.81)*3.2
		var ceiling_y := Valley.chamber_roof_height(r)-0.05
		var base := Vector3(cos(a)*r,ceiling_y,sin(a)*r)
		for j in 3:
			var len := 1.2+float((i+j*3)%5)*0.52
			var at := base + Vector3(sin(i+j*1.7)*0.55,0.60-0.25*j,cos(j*1.87)*0.75)
			_pendant(root,at,len,0.27+0.08*j,stone if j>0 else wax)
	var royal := OmniLight3D.new()
	royal.name = "CourtWarmFocus"
	royal.position = nest-center+Vector3(-2.1,2.75,-2.5)
	royal.light_color = Color(1.0,0.62,0.26); royal.light_energy = 2.15; royal.omni_range = 12.0
	root.add_child(royal)
	var prompt := Label3D.new()
	prompt.name = "QueenConversationPrompt"
	prompt.position = nest-center+Vector3(0.0,2.34,-0.13)
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.font_size=59
	prompt.outline_size=15
	prompt.pixel_size=0.006
	prompt.modulate=Color(1.0,0.88,0.63)
	prompt.text="Talk to the Queen"
	prompt.hide()
	root.add_child(prompt)
	return prompt


# The turtle concept has warm traveller's lanterns and bells tied to the
# shell. Mount these to the animated model, not to the solid walking deck.
static func decorate_turtle(turtle: Node3D) -> void:
	var brass := Mats.gold()
	var frame := Mats.dark_wood()
	var flame := _wax(Color(1.0,0.64,0.22),1.6)
	var anchors := [Vector3(-0.57,0.43,0.31),Vector3(0.35,0.45,0.58),
		Vector3(-0.27,0.45,-0.50),Vector3(0.54,0.46,-0.29)]
	for i in anchors.size():
		var root := Node3D.new()
		root.name="TurtleTravellerTether_%d"%i
		root.position=anchors[i]
		turtle.add_child(root)
		var hang := 0.09 + 0.02*float(i%3)
		_beam(root,Vector3.ZERO,Vector3.DOWN * hang,0.007,frame)
		var at := Vector3.DOWN*(hang+0.035)
		if i%2==0:
			Architecture._box(root,Vector3(0.043,0.057,0.043),at,flame)
			for sx in [-1.0,1.0]:
				for sz in [-1.0,1.0]:
					Architecture._box(root,Vector3(0.006,0.066,0.006),at+Vector3(sx*0.024,0,sz*0.024),frame)
			for y in [-0.035,0.035]:
				Architecture._box(root,Vector3(0.062,0.007,0.062),at+Vector3.UP*y,brass)
			var little := OmniLight3D.new()
			little.position=at; little.omni_range=2.2
			little.light_energy=0.55; little.light_color=Color(1.0,0.64,0.25)
			root.add_child(little)
		else:
			var bell:= CylinderMesh.new()
			bell.top_radius=0.011; bell.bottom_radius=0.030; bell.height=0.038
			bell.radial_segments=10; bell.rings=2
			var m := MeshInstance3D.new()
			m.mesh=bell; m.material_override=brass; m.position=at
			root.add_child(m)
			_beam(root,at,at+Vector3.DOWN*0.028,0.005,frame)


static func _wax(tint: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=tint
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=0.49
	m.emission_enabled=glow>0.0
	m.emission=tint
	m.emission_energy_multiplier=glow
	return m


static func _hex_cell(parent: Node3D, at: Vector3, r: float, rim: Material, fill: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU*i/6.0; var b := TAU*(i+1)/6.0
		var d := Vector3(cos(a),sin(a),0); var e := Vector3(cos(b),sin(b),0)
		var outside1 := d*r; var outside2 := e*r
		var cup1 := d*r*0.76-Vector3.FORWARD*0.035
		var cup2 := e*r*0.76-Vector3.FORWARD*0.035
		var boot1 := d*r*0.64-Vector3.FORWARD*0.135
		var boot2 := e*r*0.64-Vector3.FORWARD*0.135
		for v: Vector3 in [outside1,cup1,outside2,outside2,cup1,cup2,cup1,boot1,cup2,cup2,boot1,boot2]:
			st.add_vertex(v)
	st.generate_normals()
	var face := MeshInstance3D.new(); face.mesh=st.commit()
	face.position=at; face.material_override=rim
	parent.add_child(face)
	var center := CylinderMesh.new()
	center.top_radius=r*0.65; center.bottom_radius=r*0.65; center.height=0.065; center.radial_segments=6; center.rings=1
	var well := MeshInstance3D.new(); well.mesh=center; well.rotation.x=-PI*0.5
	well.position=at+Vector3(0,0,0.144); well.material_override=fill
	parent.add_child(well)


static func _light(parent: Node3D, at: Vector3, range_: float) -> void:
	var glow := OmniLight3D.new()
	glow.position=at; glow.omni_range=range_; glow.light_color=Color(1.0,0.58,0.26); glow.light_energy=1.08
	parent.add_child(glow)


static func _lantern(parent: Node3D, at: Vector3, size: float, range_: float) -> void:
	var l := Node3D.new(); l.position=at
	parent.add_child(l)
	HangingLantern.make_lantern_mesh(l,size)
	_light(parent,at,range_)


static func _fungus(parent: Node3D, base: Vector3, h: float, stem: Material, cap: Material) -> void:
	var stalk := CylinderMesh.new()
	stalk.top_radius=h*0.064; stalk.bottom_radius=h*0.105; stalk.height=h*0.77; stalk.radial_segments=6
	var shaft := MeshInstance3D.new(); shaft.mesh=stalk
	shaft.position=base+Vector3.UP*h*0.38; shaft.material_override=stem
	parent.add_child(shaft)
	var crown := SphereMesh.new()
	crown.radius=h*0.33; crown.height=h*0.30; crown.rings=4; crown.radial_segments=9
	var head := MeshInstance3D.new(); head.mesh=crown
	head.position=base+Vector3.UP*h*0.78; head.material_override=cap
	parent.add_child(head)


static func _rock_cluster(parent: Node3D, at: Vector3, rng: RandomNumberGenerator, mat: Material) -> void:
	var rock := SphereMesh.new()
	rock.radius=0.52; rock.height=0.78; rock.radial_segments=7; rock.rings=3
	for i in 3:
		var n := MeshInstance3D.new(); n.mesh=rock
		n.position=at+Vector3(rng.randf_range(-1.10,1.10),0.014,rng.randf_range(-1.1,1.1))
		n.scale=Vector3(rng.randf_range(0.42,1.88),rng.randf_range(0.25,0.57),rng.randf_range(0.64,1.43))
		n.rotation.y=rng.randf_range(0.0,TAU); n.material_override=mat
		parent.add_child(n)


static func _pendant(parent: Node3D, roof: Vector3, length: float, width: float, mat: Material) -> void:
	var remnant := CylinderMesh.new()
	remnant.top_radius=width*1.42; remnant.bottom_radius=0.038; remnant.height=length
	remnant.radial_segments=7; remnant.rings=4
	var fall := MeshInstance3D.new(); fall.mesh=remnant
	fall.material_override=mat; fall.position=roof-Vector3.UP*length*0.5
	parent.add_child(fall)
