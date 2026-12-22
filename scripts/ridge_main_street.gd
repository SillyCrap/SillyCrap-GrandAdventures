extends StaticBody3D
const CLOSED_LOFT := preload("res://scripts/visual/closed_room.gd")
## A detour between two points on Lantern Pass → Spires. Stations 3–6
## lead to walk-in homes. The last bend drops back to the lower switchback.
const Art := preload("res://scripts/dock_harbor_art.gd")
const BENDS := [
	Vector2(-141.4,-527.5),Vector2(-144.7,-529.05),Vector2(-148.8,-530.13),
	Vector2(-153.5,-529.75),Vector2(-159.05,-528.70),Vector2(-164.55,-528.44),
	Vector2(-170.1,-529.12),Vector2(-174.45,-527.8),Vector2(-174.39,-524.32),
	Vector2(-169.6,-522.09),Vector2(-164.4,-522.18),Vector2(-159.6,-521.53),
	Vector2(-155.2,-520.25),Vector2(-150.7,-520.55),Vector2(-145.84,-522.08)
]
const WIDTH := 1.38
const DEPTH := [4.4,4.65,4.27,4.8]
var road := PackedVector3Array()
var doors := PackedVector3Array()
var art := Art.new()
var wood := Mats.wood()
var beam := Mats.dark_wood()
var stone := Mats.stone()
var gold := Mats.gold()
var paint := Mats.lacquer()
var plaster := Mats.plaster()
var brass := Art._finish(Color("ecac47"),.57,.29)
var slate := Art._finish(Color("464752"),.69,.28)
var cream := Art._finish(Color("f6e9b8"),.8)
var lamps: Array[OmniLight3D] = []
var lit := 0


static func planting_clear(at: Vector2) -> bool:
	if not Rect2(-177.,-539.,39.,24.).has_point(at):
		return false
	# Only the fitted patrol court and its joining spur; preserve every other seed.
	if Rect2(-156.1,-529.3,11.3,7.7).has_point(at):return true
	for i in BENDS.size()-1:
		if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,BENDS[i],BENDS[i+1]))<7.29:
			return true
	for i in 4:
		var front: Vector2 = BENDS[i+3]
		if absf(at.x-front.x)<2.95 and at.y<front.y and at.y>front.y-7.6:
			return true
	return false


static func install(post: Node3D, mountain: Node3D) -> void:
	var street = new()
	street.name = "CrookedMainStreet"
	# The road survey is in the mountain's frame. Cancel just the rotated
	# patrol hut frame, leaving the whole assembly movable with the level.
	street.transform = post.transform.affine_inverse()
	post.add_child(street)
	street._build(mountain)


func _build(high: Node3D) -> void:
	add_child(art)
	art.set_process(false)
	var rims := PackedVector3Array()
	for i in BENDS.size():
		var p: Vector2 = BENDS[i]
		var along: Vector2 = (BENDS[mini(i+1,BENDS.size()-1)]-BENDS[maxi(i-1,0)]).normalized()
		var across := Vector3(-along.y,0,along.x)
		var half := WIDTH if i>1 and i<12 else 1.03
		rims.append(across*half)
		var y: float = high.land_face_y(p.x,p.y)
		if i>0 and i<BENDS.size()-1:
			for s in [-half,half]:
				y = maxf(y,high.land_face_y(p.x+across.x*s,p.y+across.z*s))
			y += .23
		else:
			y -= .43
		road.append(Vector3(p.x,y,p.y))
	# Keep the hairpin above the exposed shoulder and spread the climb.
	for i in range(7,10):
		var turn := road[i]
		turn.y = maxf(turn.y,[94.54,94.10,94.01][i-7])
		road[i] = turn
	# Keep the walking grade below the existing town access ramp. Support
	# uphill stoops before grading so no threshold is embedded in the bank.
	for i in range(3,7):
		var v := road[i]
		var y := v.y
		for x in range(-9,10):
			for z in range(-28,-7):
				y = maxf(y,high.land_face_y(v.x+x*.25,v.z+z*.25)+.15)
		v.y = y
		road[i] = v
	for pass_index in 2:
		for step in range(1,road.size()):
			var i := step if pass_index==0 else road.size()-1-step
			var j := i-1 if pass_index==0 else i+1
			var v := road[i]
			v.y = maxf(v.y,road[j].y-.42*BENDS[i].distance_to(BENDS[j]))
			road[i] = v
	var floor_faces := PackedVector3Array()
	for i in road.size()-1:
		var a := road[i]
		var b := road[i+1]
		var left := a-rims[i]
		var right := a+rims[i]
		var next_left := b-rims[i+1]
		var next_right := b+rims[i+1]
		floor_faces.append_array(PackedVector3Array([left,right,next_left,next_left,right,next_right]))
		art.strut(a-Vector3.UP*.21,b-Vector3.UP*.21,
				Vector2(1.95 if i<2 or i>10 else 2.56,.27),beam)
		var count := ceili(a.distance_to(b)/.32)
		for j in count:
			var t := (j+.5)/count
			var side := left.lerp(next_left,t)
			var end := right.lerp(next_right,t)
			var plank := maxf(left.distance_to(next_left),right.distance_to(next_right))/count
			art.strut(side-Vector3.UP*.08,end-Vector3.UP*.08,Vector2(plank+.03,.16),beam if j%5==0 else wood)
		for s in [-1.,1.]:
			var start: Vector3 = a+rims[i]*s
			var finish: Vector3 = b+rims[i+1]*s
			art.strut(start-Vector3.UP*.19,finish-Vector3.UP*.19,Vector2(.25,.33),beam)
			var foot: float = high.land_face_y(start.x,start.z)-.38
			if start.y>foot+.32:
				art.box(Vector3(start.x,(foot+start.y)*.5-.08,start.z),Vector3(.47,start.y-foot,.47),stone)
			# Leave the house frontage, patrol stoop and snow yard approaches open.
			if (i >= 7 and i <= 12) or (s<0 and i>=2 and i<7):
				_guard(start,finish)
			elif s>0 and i>=2 and i<7:
				var near := start if i==2 else start.move_toward(finish,1.15)
				var far := finish if i==6 else finish.move_toward(start,1.15)
				if near.distance_to(far)>.5:
					_guard(near,far)
	# Match the sloping outer edge of the lane. A level box jutting into
	# this section leaves a vertical lip at the first uphill doorway.
	for i in range(3,7):
		var toe := road[i]+rims[i]
		var step: Vector3 = road[i]+Vector3.FORWARD*(DEPTH[i-3]-2.11)
		for side: int in [-1,1]:
			var next := road[i+side]+rims[i+side]
			var edge := toe.move_toward(next,.97)
			var corner: Vector3 = step+Vector3.LEFT*(side*.97)
			floor_faces.append_array(PackedVector3Array([toe,step,edge,edge,step,corner]))
			for n in 6:
				var f := (n+.5)/6.
				art.strut(toe.lerp(step,f)-Vector3.UP*.06,edge.lerp(corner,f)-Vector3.UP*.06,Vector2(.32,.12),wood)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(floor_faces)
	shape.backface_collision = true
	var deck := CollisionShape3D.new()
	deck.shape = shape
	add_child(deck)
	for i in 4:
		_house(high,road[i+3],i)
	_crossing_sign(road[4].lerp(road[5],.51)+Vector3.BACK*.78)
	art.flush("StreetTimberAndStone")


func _solid(p: Vector3, size: Vector3, finish: Material, axes := Basis.IDENTITY) -> void:
	art.box(p,size,finish,axes)
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	c.transform = Transform3D(axes,p)
	add_child(c)


func _guard(a: Vector3,b: Vector3) -> void:
	var axes := Basis.looking_at(b-a)
	var length := a.distance_to(b)
	for p in [a,a.lerp(b,.5),b]:
		art.box(p+Vector3.UP*.47,Vector3(.14,1.16,.14),paint)
		art.box(p+Vector3.UP*1.06,Vector3(.2,.06,.2),cream)
	for y in [.36,.93]:
		art.strut(a+Vector3.UP*y,b+Vector3.UP*y,Vector2(.1,.11),beam)
	var rail := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.13,1.,length+.15)
	rail.shape = box
	rail.transform = Transform3D(axes,(a+b)*.5+Vector3.UP*.49)
	add_child(rail)


func _house(high: Node3D, at: Vector3, i: int) -> void:
	var depth: float = DEPTH[i]
	var p := at+Vector3(0,0,-depth)
	doors.append(p)
	var color: Material = [paint,beam,beam,paint][i]
	var tile: String = ["green","grey","red","grey"][i]
	# A full-width apron with a narrower, flush connecting stoop. Bury
	# the foundation at the lowest sampled corner, including the back wall.
	var bottom := p.y
	for x in [-2.,0.,2.]:
		for z in [-1.8,0.,1.8]:
			bottom = minf(bottom,high.land_face_y(p.x+x,p.z+z)-.32)
	var height := maxf(.37,p.y-bottom)
	for dx in [-1.85,1.85]:
		for dz in [-1.68,1.68]:
			var corner := p+Vector3(dx,0,dz)
			var foot: float = high.land_face_y(corner.x,corner.z)-.5
			if p.y-foot > 1.2:
				art.box(corner-Vector3.UP*(p.y-foot)*.5,Vector3(.72,p.y-foot,.84),stone)
	_solid(p-Vector3.UP*(height+.17)*.5,Vector3(4.36,height-.13,4.16),stone)
	_solid(p-Vector3.UP*.08,Vector3(4.42,.16,4.24),wood)
	_solid(p+Vector3(0,1.54,-1.85),Vector3(4.12,3.12,.16),plaster)
	for s: float in [-1.,1.]:
		_solid(p+Vector3(s*2,1.54,0),Vector3(.16,3.12,3.8),plaster)
		_solid(p+Vector3(s*1.49,1.54,1.74),Vector3(1.11,3.12,.16),color)
		for x in [.94,2.]:
			art.box(p+Vector3(s*x,1.65,1.84),Vector3(.16,3.38,.2),color)
		_lattice(p+Vector3(1.47*s,1.65,1.85))
		for z in [-1.86,0.,1.78]:
			art.box(p+Vector3(2.09*s,1.56,z),Vector3(.13,3.25,.18),color)
		art.strut(p+Vector3(s*2.,2.53,1.8),p+Vector3(s*1.4,3.03,1.8),Vector2(.12,.15),color)
	_solid(p+Vector3(0,3.12,0),Vector3(4.56,.26,4.05),beam)
	art.box(p+Vector3(0,2.89,1.84),Vector3(4.12,.22,.26),color)
	var roof := Architecture.roof(4.24,3.98,1.33,.53,.41,Mats.roof(tile))
	roof.position=p+Vector3.UP*3.26
	add_child(roof)
	if i==1 or i==3:
		var loft := p+Vector3(0,4.53,-.16)
		var room:=CLOSED_LOFT.new()
		var openings:Array[Rect2]=[]
		var shell:=Vector3(3.44,2.46,2.92)
		for x in [-1.69,-.54,.54,1.69]:
			art.box(loft+Vector3(x,0,1.47),Vector3(.16,2.49,.16),color)
		for x in [-1.1,0.,1.1]:
			var aperture_at:=loft+Vector3(x,.31,1.48)
			_lattice(aperture_at,true)
			openings.append(CLOSED_LOFT.aperture(aperture_at,.94,1.15))
			room.pane(aperture_at-Vector3.BACK*.052,.94,1.15)
		for part:AABB in CLOSED_LOFT.shell(loft,shell,openings):
			art.box(part.get_center(),part.size,plaster)
		room.furnish(loft,shell,2)
		var annex:=Node3D.new()
		annex.name="ClosedRidgeLoft%d"%i
		add_child(annex)
		room.install(annex)
		art.box(loft+Vector3(0,1.23,0),Vector3(3.82,.25,3.28),beam)
		var top := Architecture.roof(3.79,3.22,1.69,.62,.48,Mats.roof(tile))
		top.position=loft+Vector3.UP*1.35
		add_child(top)
	else:
		art.box(p+Vector3(-1.38,4.5,-.62),Vector3(.54,2.07,.53),stone)
		art.box(p+Vector3(-1.38,5.41,-.62),Vector3(.73,.24,.7),beam)
		add_child(Smoke.new().build(p+Vector3(-1.38,5.6,-.62),"chimney"))
	_workbench(p,i)
	# A different note per doorstep. Visiting all four houses lights the
	# whole lane for the party. No currency, persistent collectible or NPC.
	var lamp := p+Vector3(.81,2.44,2.17)
	add_child(HangingLantern.new().build(lamp+Vector3.UP*.65,.42,false))
	var light := OmniLight3D.new()
	light.position = lamp
	light.light_color = Color("ffab57")
	light.light_energy = .12
	light.omni_range = 4.8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 18.
	add_child(light)
	lamps.append(light)
	var zone := Area3D.new()
	zone.position = p+Vector3.UP*1.2
	zone.collision_layer = 0
	zone.collision_mask = 0xffff
	var c := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(2.9,2.25,2.5)
	c.shape = volume
	zone.add_child(c)
	zone.body_entered.connect(_visit.bind(i))
	add_child(zone)


func _visit(body: Node3D, i: int) -> void:
	if not body is Pet or lit & (1<<i):
		return
	lit |= 1<<i
	Sfx.play_stream(Folk.voice("chime"),lamps[i].global_position,-9.,[.84,1.,1.26,1.5][i])
	var t := create_tween()
	t.tween_property(lamps[i],"light_energy",2.,.18)
	t.tween_property(lamps[i],"light_energy",.91,.64)
	if lit==15:
		for j in lamps.size():
			t.tween_property(lamps[j],"light_energy",2.55,.14)
			t.parallel().tween_property(lamps[j],"light_energy",1.2,.56).set_delay(.15)


func _lattice(at: Vector3, open_loft:=false) -> void:
	if not open_loft:
		art.box(at,Vector3(.94,1.15,.06),Mats.paper(.86))
	for i in 4:
		art.box(at+Vector3(.3*(i-1.5),0,.044),Vector3(.052,1.22,.05),beam)
		art.box(at+Vector3(0,.39*(i-1.5),.044),Vector3(.99,.055,.05),beam)


func _workbench(p: Vector3,i: int) -> void:
	var bench := p+Vector3(0,0,-1.32)
	_solid(bench+Vector3.UP*.41,Vector3(3.57,.82,.78),wood)
	art.box(bench+Vector3.UP*.85,Vector3(3.76,.12,.86),beam)
	for j in 3:
		var tray := bench+Vector3((j-1)*1.08,.91,0)
		match i:
			0: # Honey-milk refill counter
				art.round_piece(tray+Vector3.UP*.5,.35,1.,brass)
				for h in [.11,.91]:
					art.round_piece(tray+Vector3.UP*h,.38,.09,slate)
				art.round_piece(tray+Vector3.UP*1.10,.34,.26,cream,.43)
				art.box(tray+Vector3(0,.36,.46),Vector3(.11,.1,.32),slate)
			1: # Bakery with tiered steamer baskets
				for k in j+1:
					art.round_piece(tray+Vector3.UP*(.13+.25*k),.39,.235,wood,.96)
					art.round_piece(tray+Vector3.UP*(.22+.25*k),.4,.046,brass)
				for k in 3:
					art.round_piece(tray+Vector3((k-1)*.22,.32+j*.25,0),.121,.15,cream,.6)
			2: # Red tassels below the bell maker's rack
				art.box(tray+Vector3.UP*1.47,Vector3(1.13,.09,.1),beam)
				art.box(tray+Vector3.UP*1.12,Vector3(.04,.65,.04),paint)
				art.round_piece(tray+Vector3.UP*.82,.24+j*.047,.43,brass,.52)
				art.round_piece(tray+Vector3.UP*.4,.062,.4,paint,.7)
			3: # Ceramic tea jars
				art.round_piece(tray+Vector3.UP*.36,.33,.72,paint,.88)
				art.round_piece(tray+Vector3.UP*.78,.3,.14,cream,.46)
				art.round_piece(tray+Vector3.UP*.91,.16,.12,beam)


func _crossing_sign(p: Vector3) -> void:
	# A very official sign for an entirely absent crossing. No trigger.
	art.box(p+Vector3.UP*1.22,Vector3(.071,2.46,.071),slate)
	var center := p+Vector3.UP*2.32
	var axes := Basis(Vector3.UP,.98)
	art.box(center,Vector3(.88,.88,.066),slate,axes*Basis(Vector3.BACK,PI*.25))
	art.box(center,Vector3(.803,.803,.078),brass,axes*Basis(Vector3.BACK,PI*.25))
	for side in [-1.,1.]:
		var origin: Vector3 = center+axes.z*.05*side
		art.round_piece(origin+Vector3.UP*.245,.068,.035,slate,1.,axes*Basis(Vector3.RIGHT,PI*.5))
		for pair in [[Vector2(0,.16),Vector2(-.035,-.055)],[Vector2(-.035,-.055),Vector2(.117,-.267)],
				[Vector2(-.035,-.055),Vector2(-.18,-.21)],[Vector2(-.2,.014),Vector2(0,.14)],
				[Vector2(0,.14),Vector2(.19,.035)]]:
			art.strut(origin+axes*Vector3(pair[0].x,pair[0].y,0),origin+axes*Vector3(pair[1].x,pair[1].y,0),Vector2(.055,.049),slate)
