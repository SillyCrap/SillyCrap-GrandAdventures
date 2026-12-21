extends StaticBody3D
## Lantern Town's west shoulder. Local +X faces the street. The entry
## threads the existing 1.75 m gap between the two masonry terraces.
const WINDOW_ROOMS := preload("res://scripts/visual/window_rooms.gd")
const SPILL := preload("res://scripts/visual/dusk_spill.gd")
const ENTRY := Vector3(-19.4,5.28,35.52)
const TOE := Vector3(11.25,-5.28,0)
const DOOR := Vector3(-3.38,0,-4.08)
const DRILL := Vector3(-3.3,0,4.7)
var frame := preload("res://scripts/visual/timber_batch.gd").new(32.0)
var beam := Mats.dark_wood()
var boards := Mats.wood()
var paint := Mats.lacquer()
var glow := Mats.paper(0.82)
var straw := Mats.gold()
var powder := StandardMaterial3D.new()


func build(land: Terrain, boss: Npc) -> Node3D:
	name = "CheeksChickCamp"
	position = ENTRY
	powder.albedo_color = Color("#edf3ff")
	powder.roughness = .95
	_walk()
	_yard(land)
	_roost()
	frame.install(self,"Palisade")
	# Insert a there-and-back detour between his existing drill stops.
	# Use the same Cheeks and ten followers, even in five-seat play.
	var schedule := boss.routine.duplicate()
	# Line up on the street side of the drill crate. Starting all ten
	# on its footprint traps the rear rank between the crate and lamp.
	schedule[1] = [Vector3(-.45,.28,26.8),"drill",6.0,-PI*.5]
	var visit := [
		[Vector3(-1.6,.28,ENTRY.z),"walk",.2], [ENTRY+TOE,"walk",.15],
		[ENTRY+Vector3(-3.3,0,0),"walk",.2], [ENTRY+DRILL,"drill",12.0],
		[ENTRY+Vector3(-3.3,0,0),"walk",.2], [ENTRY+DOOR+Vector3.FORWARD*1.6,"drill",7.0],
		[ENTRY+Vector3(-3.3,0,0),"walk",.2], [ENTRY+TOE,"walk",.15],
		[Vector3(-1.6,.28,ENTRY.z),"walk",.2]]
	schedule = schedule.slice(0,2) + visit + schedule.slice(2)
	boss.routine = schedule
	boss.squad_formation = _formation
	boss.extra["chick_drill_origin"] = ENTRY
	_sign("CHEEKS: ACTION TO RALLY",Vector3(-5.85,1.15,6.55),.0042)
	return self


## Narrow to two files on the ramp. A late follower still aims for
## the landing before cutting around the gate toward the drill yard.
func _formation(chick: Npc, boss: Npc, normal: Vector3) -> Vector3:
	var p := chick.global_position - ENTRY
	var lead := boss.global_position - ENTRY
	if boss.routine_i == 11 and p.z < 7.6:
		# Stay on the street until the rear rank passes the west
		# frontage near (-4.7, 41.5), then fan out at the drill stop.
		return Vector3(maxf(normal.x,-3.15),0,normal.z)
	if boss.routine_i < 2 or boss.routine_i > 10:
		return normal
	if absf(lead.z)>9.0 or lead.x>18.5 or lead.x< -7.0:
		return normal
	var slot: int = chick.extra.get("drill_slot",0)
	# Steer down the raised street first. Turn across the road only
	# after clearing the crate, lantern and market steps.
	if boss.routine_i == 2 or (boss.routine_i <= 5 and p.x > TOE.x and p.z < -1.):
		var x_lane := -.95 if slot<5 else .25
		var advance := boss.global_position.z + 1.6 - .58*(slot%5)
		return Vector3(x_lane,0,minf(ENTRY.z,advance) if boss.routine_i == 2 else ENTRY.z)
	if boss.routine_i == 5 and p.x < -1.7:
		return ENTRY + Vector3(-5.15+.85*(slot%5),0,4.12+floorf(slot*.2)*1.2)
	if lead.x < -1.9 and p.x < -1.8:
		return normal
	if lead.x > TOE.x+1.0 and p.x > TOE.x+.85:
		return normal
	var row := float(slot%5)-2.
	var lane := .22 if slot<5 else -.22
	var x := lead.x + row*.49
	if lead.x < -1.9:
		x = -2.8
	elif lead.x > TOE.x+1.:
		x = TOE.x+1.65
	return ENTRY + Vector3(x,0,lane)


func _hit(at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(axes,at)
	add_child(collider)


func _solid(at: Vector3, size: Vector3, mat: Material) -> void:
	frame.box(at,size,mat)
	_hit(at,size)


func _walk() -> void:
	var length := TOE.length()
	var basis_ := Basis(Vector3.BACK,atan2(TOE.y,TOE.x))
	var up := basis_.y
	_hit(TOE*.5-up*.10,Vector3(length,.20,1.68),basis_)
	for i in 36:
		frame.box(TOE*((i+.5)/36.)-up*.08,Vector3(length/36.-.009,.16,1.68),boards,basis_)
	for side: float in [-1.,1.]:
		# Rail centres leave 1.58 m of clear width. Keep feet away
		# from the adjacent masonry after a bump on the street.
		var rim := Vector3(0,0,side*.825)
		_hit(TOE*.5+rim+Vector3.UP*.48,Vector3(length,.94,.07),basis_)
		for i in 8:
			frame.box(TOE*(i/7.)+rim+Vector3.UP*.38,Vector3(.11,1.30,.11),beam)
		for h: float in [.44,.93]:
			frame.beam(rim+Vector3.UP*h,TOE+rim+Vector3.UP*h,.09,beam)
		frame.beam(rim-Vector3.UP*.21,TOE+rim-Vector3.UP*.21,.18,beam)
	_sign("CHICK CAMP",Vector3(10.75,-3.03,-.85),.006)
	frame.box(Vector3(10.75,-4.14,-.85),Vector3(.11,2.15,.11),beam)


func _yard(land: Terrain) -> void:
	_hit(Vector3(-3.35,-.17,0),Vector3(6.70,.34,18))
	for i in 36:
		frame.box(Vector3(-3.35,-.15,i*.5-8.75),Vector3(6.70,.30,.491),boards)
	for x: float in [-6.46,-3.38,-.28]:
		for z: float in [-8.65,-4.4,0.,4.4,8.65]:
			var floor_y := land.ground_y(ENTRY.x+x,ENTRY.z+z)-ENTRY.y-.68
			frame.box(Vector3(x,floor_y*.5,z),Vector3(.45,-floor_y,.45),beam)
			if floor_y < -1.6:
				frame.beam(Vector3(x,floor_y*.67,z),Vector3(x,-.35,z-signf(z+1.)*1.58),.27,beam)
		frame.box(Vector3(x,-.43,0),Vector3(.33,.31,18.),beam)
	_fence(Vector3(-6.6,0,-8.91),Vector3(-6.6,0,8.91))
	for s: float in [-1.,1.]:
		_fence(Vector3(-6.6,0,8.91*s),Vector3(-.12,0,8.91*s))
		_fence(Vector3(-.12,0,8.91*s),Vector3(-.12,0,1.1*s))
		_tower(Vector3(-.74,0,2.05*s))
	frame.box(Vector3(-.46,3.13,0),Vector3(.40,.55,3.5),paint)
	frame.box(Vector3(-.46,3.49,0),Vector3(.44,.17,3.4),powder)
	_sign("CHEEKS",Vector3(-.24,3.14,0),.008)
	# Formation marks and a raised practice podium at the far end.
	for row in 2:
		for i in 5:
			frame.box(Vector3(-5.15+i*.85,.012,4.12+row*1.2),Vector3(.46,.024,.12),straw)
	_solid(Vector3(-3.35,.25,7.5),Vector3(2.3,.5,1.2),paint)
	frame.box(Vector3(-3.35,.54,7.5),Vector3(2.45,.11,1.32),boards)
	for x: float in [-5.8,-.9]:
		frame.box(Vector3(x,1.65,7.9),Vector3(.13,3.3,.13),beam)
		frame.box(Vector3(x,2.58,7.9),Vector3(.66,1.36,.13),paint)
		frame.box(Vector3(x,2.55,7.9),Vector3(.35,.33,.17),straw,Basis(Vector3.BACK,.78))


func _fence(a: Vector3, b: Vector3) -> void:
	var count := ceili(a.distance_to(b)/.32)
	var span := (b-a).abs()
	_hit((a+b)*.5+Vector3.UP*.60,span+Vector3(.18,1.2,.18))
	for i in count:
		var h := 1.26+.10*sin(i*2.7)+(.29 if i%6==0 else 0.)
		var p := a.lerp(b,(i+.5)/count)
		frame.box(p+Vector3.UP*(h*.5),Vector3(.27,h,.27),beam)
		frame.box(p+Vector3.UP*h,Vector3(.29,.09,.29),powder)
	frame.beam(a+Vector3.UP*.48,b+Vector3.UP*.48,.21,boards)


func _tower(p: Vector3) -> void:
	_hit(p+Vector3.UP*1.57,Vector3(1.32,3.14,1.42))
	for side: float in [-1.,1.]:
		for edge: float in [-1.,1.]:
			frame.box(p+Vector3(side*.61,2.25,edge*.66),Vector3(.16,4.87,.16),beam)
		frame.beam(p+Vector3(.63,.28,side*.65),p+Vector3(.63,2.76,-side*.65),.11,boards)
		frame.box(p+Vector3(0,3.36,side*.77),Vector3(1.79,.57,.12),paint)
	frame.box(p+Vector3(0,2.98,0),Vector3(1.96,.22,1.97),boards)
	frame.box(p+Vector3(.07,3.93,0),Vector3(.68,.9,.70),glow)
	frame.box(p+Vector3(.81,3.37,0),Vector3(.14,.54,1.62),paint)
	_roof(p+Vector3.UP*4.48,1.31,2.74)
	frame.box(p+Vector3.UP*5.86,Vector3(.10,1.47,.1),beam)
	frame.box(p+Vector3(-.44,6.23,0),Vector3(.88,.48,.07),paint,Basis(Vector3.UP,.42))


func _roof(p: Vector3, radius: float, depth: float) -> void:
	for side: float in [-1.,1.]:
		var axes := Basis(Vector3.BACK,-side*.44)
		var at := p+Vector3(side*radius*.5,radius*.235,0)
		frame.box(at,Vector3(radius*1.13,.19,depth),beam,axes)
		frame.box(at+axes.y*.157,Vector3(radius*1.15,.16,depth+.08),powder,axes)
		frame.box(at+Vector3(side*radius*.48,-radius*.22,0),Vector3(.13,.19,depth+.04),paint)
	frame.box(p+Vector3.UP*(radius*.47+.22),Vector3(.26,.21,depth+.27),powder)


func _roost() -> void:
	var center := Vector3(DOOR.x,0,-6.31)
	var panes := SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solid(center+Vector3(0,1.43,-2.19),Vector3(5.70,2.86,.18),beam)
	for s: float in [-1.,1.]:
		_solid(center+Vector3(s*2.74,1.43,0),Vector3(.18,2.86,4.45),boards)
		_solid(DOOR+Vector3(s*1.96,1.43,0),Vector3(1.73,2.86,.20),boards)
		frame.box(DOOR+Vector3(s*1.11,1.28,0),Vector3(.19,2.56,.34),paint)
		# These front wall panels are solid; only the central doorway
		# looks into the actual six-nest room.
		var glass := DOOR+Vector3(s*1.96,1.48,.112)
		WINDOW_ROOMS.surround(frame,glass,1.00,.81,Basis.IDENTITY,paint,.075,.084)
		WINDOW_ROOMS.add_pane(panes,glass,1.00,.81,Basis.IDENTITY,false,.52,false,WINDOW_ROOMS.ROOST,s*1.96)
		for y: float in [1.05,1.45,1.91]:
			frame.box(DOOR+Vector3(s*1.96,y,.19),Vector3(1.12,.065,.065),beam)
		# Raised straw nests along both sides leave a full-height central aisle.
		for row in 3:
			var nest := center+Vector3(s*2.0,.24,row*1.1-1.12)
			_solid(nest,Vector3(1.15,.48,1.05),beam)
			frame.box(nest+Vector3.UP*.28,Vector3(1.11,.15,.95),straw)
			frame.box(nest+Vector3(s*.28,.42,0),Vector3(.35,.16,.75),powder)
	_solid(DOOR+Vector3.UP*2.74,Vector3(5.73,.43,.27),paint)
	_solid(center+Vector3.UP*2.98,Vector3(5.68,.18,4.55),beam)
	WINDOW_ROOMS.install(self,panes)
	frame.box(center+Vector3.UP*2.61,Vector3(.53,.51,.53),glow)
	var lamp := OmniLight3D.new()
	lamp.name = "RoostLamplight"
	lamp.position = center+Vector3.UP*2.35
	lamp.light_color = Color("#ffca8d")
	lamp.omni_range = 2.5
	SPILL.tag(lamp,.14,.96,3.25)
	add_child(lamp)
	_roof(center+Vector3.UP*3.08,3.27,5.26)


func _sign(words: String, at: Vector3, scale_: float) -> void:
	var letters := Label3D.new()
	letters.position = at
	letters.rotation.y = PI*.5
	letters.font_size = 43
	letters.pixel_size = scale_
	letters.text = words
	letters.modulate = Color("#ffdc82")
	letters.outline_size = 9
	add_child(letters)
