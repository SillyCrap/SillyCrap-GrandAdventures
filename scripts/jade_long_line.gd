extends StaticBody3D
## One load-bearing shell, split into short render sections. The ore wagon
## crosses trestles and open cuts between full-width boarding platforms.
const Plan := preload("res://scripts/jade_bores.gd")
const Paint := preload("res://scripts/visual/painted_mesh.gd")
const Stone := preload("res://scripts/cave_rock_finish.gd")
const OAK := Color("805339")
const IRON := Color("51505b")
const BRASS := Color("d99b50")
var path := PackedVector3Array()
var faces := PackedVector3Array()
var accent: Color
var track := PackedVector3Array()
var lamps: StandardMaterial3D


func build(knots: Array, tint: Color, trim := 0, ash := false, open_stations := false) -> StaticBody3D:
	path = Plan.line(knots)
	accent = tint
	lamps = StandardMaterial3D.new()
	lamps.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamps.albedo_color = tint
	lamps.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wall_count := 0
	var walls := Paint.new()
	var detail := Paint.new()
	var glow := Paint.new()
	var deck := Paint.new()
	var ring := PackedVector3Array()
	var edge := PackedVector3Array()
	var side := Vector3.ZERO
	var distance := 0.
	var next_frame := 2.2
	var next_tie := .35
	var frame := 0
	for i in path.size():
		var p := path[i]
		var forward := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).slide(Vector3.UP).normalized()
		var right := forward.cross(Vector3.UP)
		# Secret routes meet existing walkways from the side. Keep those
		# level stations open; the enclosed profile resumes beyond the siding.
		var station := open_stations and (distance<10.0 or p.distance_to(path[-1])<9.0)
		var in_air := station or (knots==Plan.CLIFF and p.z< -714.) or (knots==Plan.GLOOM and p.x< -213. and p.z> -897.)
		var span_depth := 0.
		if p.y < 115. and i>12 and i<path.size()-12:
			span_depth = smoothstep(-.6,.8,sin(distance*.043))*5.6
		var profile := _profile(p,right,i,distance)
		if in_air:
			var boarding := station or i>path.size()-9
			var width := 3.28 if boarding else 1.18
			profile[0] = p-right*width
			profile[-1] = p+right*width
			if i%2==0:
				_viaduct(detail,p,right,forward)
		var rim := (profile[-1]-p).length()
		var width := lerpf(rim,1.12,smoothstep(.0,.84,span_depth))
		var bed := PackedVector3Array([p-right*width,p+right*width])
		if span_depth>.015:
			profile[0] -= Vector3.UP*span_depth
			profile[-1] -= Vector3.UP*span_depth
			detail.beam(p-right*1.04-Vector3.UP*span_depth,p-right*1.04,.18,.24,OAK)
			detail.beam(p+right*1.04-Vector3.UP*span_depth,p+right*1.04,.18,.24,OAK)
		if i:
			var prev := path[i-1]
			var span := p.distance_to(prev)
			_strip(deck,edge[0],edge[1],bed[0],bed[1])
			if ring[0]!=edge[0] or profile[0]!=bed[0]:
				_strip(walls,ring[0],edge[0],profile[0],bed[0])
				_strip(walls,edge[1],ring[-1],bed[1],profile[-1])
				for s in [-1.,1.]:
					detail.beam(prev+side*s*.96-Vector3.UP*.21,p+right*s*.96-Vector3.UP*.21,.22,.38,OAK)
			for j in (0 if in_air else profile.size()-1):
				wall_count += 1
				_strip(walls,ring[j+1],ring[j],profile[j+1],profile[j])
			for sign_ in [-1.,1.]:
				var delta := Vector3.UP*.078
				detail.beam(prev+side*sign_*.69+delta,p+right*sign_*.69+delta,.087,.089,IRON)
			while next_tie < distance+span:
				var at := prev.lerp(p,(next_tie-distance)/span)+Vector3.UP*.023
				detail.beam(at-right*.96,at+right*.96,.17,.065,OAK)
				next_tie += .87
			if distance+span >= next_frame:
				if in_air:
					for s in [-1.,1.]:
						var mark: Vector3 = p+right*1.11*s
						detail.beam(mark-Vector3.UP*.3,mark+Vector3.UP*.47,.13,.16,IRON)
						glow.box(mark+Vector3.UP*.5,Vector3(.13,.14,.17),accent)
				else:
					# The steep Cliffworks funicular uses a raised, level cabin.
					# Move only the affected overhead yoke and signal, fitting
					# the original rock profile and leaving the railway intact.
					var lift_yoke := .98 if knots==Plan.CLIFF and p.x< -176. and p.z> -714. else 0.0
					_bent(detail,glow,p,right,forward,frame,lift_yoke)
				frame += 1
				next_frame += 8.3
			distance += span
			if i%32==0 or i==path.size()-1:
				if wall_count>0:
					walls.install(self,"CutStone",Stone.profile("ash" if ash else "jade"))
				wall_count = 0
				deck.install(self,"TrackBed",Stone.profile("ash_floor" if ash else "jade_floor"))
				detail.install(self,"Trestle")
				glow.install(self,"SignalGlass",lamps)
				walls = Paint.new()
				detail = Paint.new()
				deck = Paint.new()
				glow = Paint.new()
		ring = profile
		edge = bed
		side = right
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var hit := CollisionShape3D.new()
	hit.shape = shape
	add_child(hit)
	faces.clear()
	track = path.slice(trim,path.size()-trim)
	return self


func _profile(p: Vector3,right: Vector3,i: int,distance: float) -> PackedVector3Array:
	var near_gate := p.y>118.
	var bay := 0. if near_gate else smoothstep(.41,.97,sin(distance*.043))
	var width := Plan.HALF + bay*2.64
	var h := 5.+bay*3.22
	var ring := PackedVector3Array()
	for v: Vector2 in [Vector2(-width,0),Vector2(-width-.25,2.86),Vector2(-width*.74,h-.65),
			Vector2(-.76,h),Vector2(width*.68,h-.38),Vector2(width+.22,2.78),Vector2(width,0)]:
		var noise := sin(i*1.23+v.x*2.1)
		if v.y>0.:
			v += Vector2(noise*.25,cos(i*.61+v.x)*.29)
		ring.append(p+right*v.x+Vector3.UP*v.y)
	return ring


func _strip(paint: RefCounted,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	paint.tri(a,c,b,Color.WHITE)
	paint.tri(b,c,d,Color.WHITE)
	faces.append_array(PackedVector3Array([a,c,b,b,c,d]))


func _bent(timber: RefCounted,glass: RefCounted,p: Vector3,right: Vector3,forward: Vector3,i: int,raise_yoke := 0.0) -> void:
	var up := Vector3.UP
	var basis := Basis.looking_at(forward)
	for sign_ in [-1.,1.]:
		var side: Vector3 = right*sign_
		var base := p+side*2.99
		timber.box(base+up*(1.98+raise_yoke*.5),Vector3(.25,4.28+raise_yoke,.33),OAK,basis)
		timber.beam(base+up*2.75,base-side*1.16+up*(4.02+raise_yoke),.19,.19,OAK)
		for h in [.38,2.92,3.88+raise_yoke]:
			timber.box(base+up*h,Vector3(.29,.16,.37),IRON,basis)
		if sign_ == (1. if i%2 else -1.):
			var lamp := base-side*.4+up*2.54
			timber.beam(lamp+up*.31,base+up*.31+up*2.54,.12,.12,BRASS)
			glass_box(glass,lamp,basis)
		elif i%3==1:
			for j in 5:
				var foot := base+forward*(j*.39+1.3)+side*.27
				var tip := foot-side*(.31+j*.115)+up*(.74+sin(j*1.74)*.48+j*.26)
				timber.beam(foot,tip,.35,.38,accent.darkened(.34))
				glass.beam(tip.lerp(foot,.19),tip,.29,.33,accent)
	timber.beam(p-right*3.4+up*(3.94+raise_yoke),p+right*3.4+up*(3.94+raise_yoke),.32,.26,OAK)
	for s in [-1.,1.]:
		var tip: Vector3 = p+up*(3.92+raise_yoke)+forward*.21*s
		glass.beam(tip-right*.26+up*.11,tip,.06,.06,accent)
		glass.beam(tip,tip-right*.26-up*.11,.06,.06,accent)


func glass_box(glass: RefCounted,lamp: Vector3,basis: Basis) -> void:
	glass.box(lamp,Vector3(.19,.44,.21),accent,basis)

func _viaduct(detail: RefCounted,p: Vector3,right: Vector3,forward: Vector3) -> void:
	detail.beam(p-right*1.8-Vector3.UP*.28,p+right*1.8-Vector3.UP*.28,.46,.49,OAK)
	for s in [-1.,1.]:
		var foot: Vector3 = p+right*s*1.27-Vector3.UP*.45
		detail.beam(foot,foot-Vector3.UP*4.6,.34,.34,OAK)
		detail.beam(foot,foot-Vector3.UP*3.9-right*s*2.54,.23,.23,OAK)
		detail.beam(foot-Vector3.UP*3.7,foot+forward*2.49,.24,.24,OAK)
