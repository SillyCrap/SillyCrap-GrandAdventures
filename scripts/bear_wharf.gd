extends Node3D
class_name BearWharf
## The cold end of the Gloom crossing. The western end is a trestle, the eastern end
## bites into the north shoulder of Bear's Peak. Riders arrive here, not in the arena.
const HARBOR_ART := preload("res://scripts/dock_harbor_art.gd")
# Re-seat only the landing and working wharf toward the gorge. The old inland
# trailhead is a stable anchor for both the existing summit path and save data.
const ROCK_LEDGE_SHIFT := Vector3(-8.5, 0.0, -2.0)
const SADDLE := Vector3(-41.0, 192.82, -950.05) + ROCK_LEDGE_SHIFT
const LAND := Vector3(-39.3, 192.67, -943.8) + ROCK_LEDGE_SHIFT
const EXIT := Vector3(-17.5, 192.06, -943.8)
const DECK_Y := 192.67
const AISLE_Z := -943.8

var wood: Material
var beam: Material
var copper: Material
var snow: Material


func build(high: HighMountain) -> BearWharf:
	name = "BearWharf"
	wood = Mats.wood()
	beam = Mats.dark_wood()
	copper = Mats.lacquer()
	var frost := StandardMaterial3D.new()
	frost.albedo_color = Color(0.76, 0.84, 0.89)
	frost.roughness = 0.92
	snow = frost
	var frame := StaticBody3D.new()
	frame.name = "BearLanding"
	frame.position = ROCK_LEDGE_SHIFT
	add_child(frame)
	var batch := HARBOR_ART.new()
	frame.add_child(batch)
	_slab(frame, Vector3(16.6, 0.34, 7.0), Vector3(-35.0, DECK_Y - 0.17, AISLE_Z))
	for i in 33:
		var x := -43.08 + i * 0.506
		batch.box(Vector3(x, DECK_Y-0.045, AISLE_Z),Vector3(0.482,0.09,7.04),wood if i%4!=2 else beam)
		if i % 7 == 3:
			for side in [-1, 1]:
				batch.box(Vector3(x,DECK_Y+0.013,AISLE_Z+side*2.94),Vector3(0.40,0.045,0.5),snow)
	batch.flush("SnowyApronPlanks")
	# Use the surveyed mountain itself for the outer bents. A half-buried
	# masonry shoe signals where the timber really enters the shelf.
	var under := HARBOR_ART.new()
	frame.add_child(under)
	for i in 4:
		var x := -41.6 + i * 3.75
		for side: float in [-1, 1]:
			var z := AISLE_Z + side * 2.83
			var head := Vector3(x,DECK_Y-0.25,z)
			var foot := _rock_seat(high,head,2.1 if side>0 else -0.54)
			under.strut(head,foot,Vector2(0.41,0.48),beam)
			_bear_socket(under,high,head,foot,0.43)
		if i < 3:
			var a := Vector3(x,DECK_Y-0.5,AISLE_Z-2.9)
			var b := _rock_seat(high,a,3.4)
			under.strut(a,b,Vector2(0.28,0.32),beam)
	under.flush("BearRockSeatedOriginalBents")
	var near_z := AISLE_Z + 3.3
	var berth_z := AISLE_Z - 3.3
	# The lee side is a real staging platform/covered shelter, with a clear
	# twelve-metre connection into the arrival deck, not a scenery-only block.
	_rail(frame, Vector3(-32.42, DECK_Y, near_z), Vector3(-27.0, DECK_Y, near_z))
	_lee_apron(frame, high)
	_rail(frame, Vector3(-43.12, DECK_Y, near_z), Vector3(-43.12, DECK_Y, berth_z))
	# Narrow cut in the north rails aligns with the saddle's open end as it arrives.
	_rail(frame, Vector3(-43.12, DECK_Y, berth_z), Vector3(-42.11, DECK_Y, berth_z))
	_rail(frame, Vector3(-38.57, DECK_Y, berth_z), Vector3(-27.0, DECK_Y, berth_z))
	_box(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30), beam)
	_slab(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30))
	# The new path turns into the old snow trail at the same ground seam.
	_rebuild_summit_link(frame, high)
	_shelter(frame, Vector3(-37.0, DECK_Y, -937.85))
	for i in 4:
		var at := Vector3(-16.9 + i * 2.05, 0, AISLE_Z + 1.0 + i * 2.1)
		at.y = high.ground_y(at.x, at.z) if high else EXIT.y
		Paths.cairn(self, at, 90 + i)
	return self


func _lee_apron(frame: StaticBody3D, high: HighMountain) -> void:
	var art := HARBOR_ART.new()
	art.position = Vector3(-37.88,DECK_Y,-937.68)
	frame.add_child(art)
	var size := Vector3(11.42,0.34,5.35)
	_slab(frame, size, art.position - Vector3.UP*0.17)
	for i in 24:
		var x := lerpf(-5.49,5.49,float(i)/23.0)
		art.box(Vector3(x,-0.048,0),Vector3(0.46,0.095,5.35), wood if i%5!=3 else beam)
		if i%5==0:
			art.box(Vector3(x,0.015,2.18),Vector3(0.36,0.027,0.70),snow)
	for x: float in [-5.38,-2.08,2.12,5.35]:
		var n := Vector3(art.position.x + x,DECK_Y-0.27,art.position.z+2.31)
		var z := n.z - 1.85
		var bed := _bed_y(high, Vector3(n.x + 0.60,0,z), DECK_Y-11.0)
		var foot := Vector3(n.x+0.60,minf(bed-1.1,DECK_Y-3.34),z)
		art.strut(n-art.position,foot-art.position,Vector2(0.42,0.46),beam)
		_bear_socket(art,high,n,foot,0.46)
		art.strut(n-art.position,Vector3(n.x,DECK_Y-1.27,art.position.z-2.43)-art.position,Vector2(0.27,0.33),beam)
	art.box(Vector3(0,-0.23,2.5),Vector3(11.46,0.32,0.28),beam)
	for z: float in [-2.49,2.51]:
		art.box(Vector3(0,-0.38,z),Vector3(11.43,0.21,0.24),beam)
	_rail(frame,Vector3(-43.28,DECK_Y,-940.33),Vector3(-43.28,DECK_Y,-935.19))
	_rail(frame,Vector3(-43.28,DECK_Y,-935.19),Vector3(-32.32,DECK_Y,-935.19))
	_rail(frame,Vector3(-32.32,DECK_Y,-935.19),Vector3(-32.32,DECK_Y,-940.33))
	art.mast(Vector3(4.31,0,1.54),Color(0.29,0.57,0.61),4.7)
	art.mooring(Vector3(-3.95,0,-2.17))
	art.crate(Vector3(3.63,0,-1.46),1.14,"honey")
	art.flush()
	_loading_derrick(frame)


func _bed_y(high: HighMountain, frame_point: Vector3, fallback: float) -> float:
	var world := frame_point + ROCK_LEDGE_SHIFT
	return high.ground_y(world.x,world.z) if high else fallback


func _rock_seat(high: HighMountain, head: Vector3, along_x: float) -> Vector3:
	var p := head + Vector3(along_x,0,0)
	var bed := _bed_y(high,p,DECK_Y-10.0)
	p.y = minf(bed-1.13, head.y-1.55)
	return p


func _bear_socket(art, high: HighMountain, head: Vector3, foot: Vector3, width: float) -> void:
	if not high:
		return
	for j in range(1,25):
		var p := head.lerp(foot,float(j)/24.0)
		if p.y <= _bed_y(high,p,DECK_Y-10.0):
			if p.y < DECK_Y-1.14:
				art.foot_socket(p-art.position,(head-foot).normalized(),width)
			return


func _loading_derrick(frame: StaticBody3D) -> void:
	var art := HARBOR_ART.new()
	art.position = Vector3(-42.0,DECK_Y,-937.76)
	frame.add_child(art)
	var rig := Vector3(-2.6,4.97,0.13)
	art.box(Vector3(0,0.11,0),Vector3(1.28,0.23,1.72),Mats.stone())
	_slab(frame,Vector3(1.08,1.65,1.42),art.position+Vector3.UP*0.83)
	for z:float in [-0.43,0.43]:
		var head := Vector3(0.16,4.24,z)
		art.strut(Vector3(0,0.20,z),head,Vector2(0.30,0.30),beam)
		art.strut(Vector3(0.75,0.23,z),head*0.53,Vector2(0.22,0.27),wood)
		art.strut(Vector3(0.13,1.88,z),rig+Vector3(0,0,z),Vector2(0.28,0.38),wood)
		art.strut(head,rig+Vector3(0,0,z),Vector2(0.05,0.046),Mats.dark_wood())
	art.box(rig,Vector3(0.32,0.27,1.14),Mats.dark_wood())
	# Gear sling is parked down near the loading ledge, safely off the ferry approach.
	art.strut(rig,Vector3(rig.x,1.30,rig.z),Vector2(0.062,0.058),beam)
	art.crate(Vector3(rig.x,0.76,rig.z),0.92,"")
	for x: float in [-0.33,0.33]:
		for z: float in [-0.32,0.32]:
			art.strut(Vector3(rig.x,1.32,rig.z),Vector3(rig.x+x,0.91,rig.z+z),Vector2(0.035,0.035),beam)
	art.flush("BearWharfDerrick")


func _shelter(frame: StaticBody3D, at: Vector3) -> void:
	var art := HARBOR_ART.new()
	art.position = at
	frame.add_child(art)
	var col := Vector3(0.26,2.84,0.26)
	for x: float in [-2.41,0.0,2.41]:
		for z: float in [-1.64,1.64]:
			if x == 0.0 and z < 0.0:
				continue
			art.box(Vector3(x,1.42,z),col,copper)
			art.box(Vector3(x,0.10,z),Vector3(0.41,0.20,0.42),Mats.stone())
			_slab(frame,col,at+Vector3(x,1.42,z))
	for z: float in [-1.64,1.64]:
		art.box(Vector3(0,2.64,z),Vector3(5.17,0.24,0.28),beam)
		art.box(Vector3(0,2.80,z),Vector3(5.26,0.09,0.30),copper)
	for x: float in [-1.68,1.68]:
		art.box(Vector3(x,1.16,1.58),Vector3(1.49,2.18,0.11),beam)
		art.box(Vector3(x,1.72,1.50),Vector3(1.28,0.85,0.05),Mats.paper(0.56))
		for i in 4:
			art.box(Vector3(x+0.36-float(i)*0.24,1.72,1.465),Vector3(0.037,0.9,0.055),copper)
	for x: float in [-1.62,1.62]:
		art.box(Vector3(x,0.42,1.08),Vector3(1.28,0.10,0.64),wood)
		for z: float in [-0.84,0.84]:
			frame.add_child(HangingLantern.new().build(at+Vector3(x,2.78,z*1.9),0.29,false))
	# Cold-weather ridge refuge: one steep wind-shedding roof over a stone
	# windbreak. The low overhang protects the old passenger entrance.
	var roof_art := HARBOR_ART.new()
	roof_art.position=Vector3(0,2.82,0)
	roof_art.rotation.y=PI*0.5
	art.add_child(roof_art)
	roof_art.working_roof(Vector3.ZERO,
		[Vector2(-2.19,-0.11),Vector2(-1.53,0.25),Vector2(0.12,2.11),
			Vector2(1.59,0.27),Vector2(2.15,-0.12)],
		2.84,_roof_finish("green",0.55),beam,4)
	roof_art.flush("FrostShelterRoof")
	for i in 5:
		var x := -2.18+float(i)*1.04
		art.box(Vector3(x,0.26,1.66),Vector3(1.02,0.52,0.24),Mats.stone())
		art.box(Vector3(x+0.08,0.57,1.65),Vector3(0.98,0.14,0.21),snow)
	for x: float in [-2.43,2.43]:
		art.strut(Vector3(x,2.45,-1.66),Vector3(x*0.79,2.87,-1.66),Vector2(0.18,0.22),beam)
	art.box(Vector3(1.65,3.82,0.37),Vector3(0.44,1.42,0.44),Mats.stone())
	art.box(Vector3(1.65,4.51,0.37),Vector3(0.54,0.11,0.56),beam)
	var screen := Kit.place(frame,"wall_red_window",at+Vector3(0,0.50,1.54),PI,1.49,"",1.16)
	if screen:
		screen.name = "RefugeReusedLatticeScreen"
	art.cloth_panel(Vector3(-2.26,2.68,-1.72),Vector3(-1.05,2.68,-1.72),0.28,Color(0.74,0.19,0.13))
	art.cloth_panel(Vector3(1.05,2.68,-1.72),Vector3(2.26,2.68,-1.72),0.28,Color(0.74,0.19,0.13))
	art.box(Vector3(0,2.20,-1.80),Vector3(3.73,0.43,0.18),beam)
	art.flush("BearRefugeDetails")
	var sign := Label3D.new()
	sign.text = "BEAR'S PEAK  ›"
	sign.font_size = 52
	sign.pixel_size = 0.0065
	sign.outline_size = 7
	sign.modulate = Color(1.0,0.81,0.54)
	sign.position = at + Vector3(0,2.20,-1.91)
	sign.rotation.y = PI
	frame.add_child(sign)


func _roof_finish(kind: String, snow_coverage: float) -> ShaderMaterial:
	var source := Mats.roof(kind)
	var tex: Texture2D = source.get_shader_parameter("tex")
	var tint: Color = source.get_shader_parameter("tint")
	return Mats.snowy(tex,float(source.get_shader_parameter("scale")),snow_coverage,tint,true,0.65,1.02)


func _rebuild_summit_link(frame: StaticBody3D, high: HighMountain) -> void:
	# A single continuous road surface prevents the nearly invisible step a
	# pair of tilted collision boxes can create for players walking uphill.
	const WIDTH := 1.68
	var a := Vector3(-28.38,DECK_Y,AISLE_Z)
	var first := Vector3(-26.19,DECK_Y,AISLE_Z)
	var bend := Vector3(-21.45,DECK_Y-0.21,AISLE_Z+1.72)
	var last := EXIT - ROCK_LEDGE_SHIFT + Vector3(0.53,-0.20,0.0)
	var points: Array[Vector3] = [a,first,bend,last]
	var rims: Array[Vector3] = []
	for i in points.size():
		var before := points[maxi(0,i-1)]
		var after := points[mini(points.size()-1,i+1)]
		var normal := Vector3.UP.cross((after-before).slide(Vector3.UP).normalized())
		rims.append(normal * WIDTH)
	var link := HARBOR_ART.new()
	link.name = "RockFootedSummitApproach"
	frame.add_child(link)
	var face := PackedVector3Array()
	for i in points.size()-1:
		var start := points[i]
		var end := points[i+1]
		var left := rims[i]
		var next_left := rims[i+1]
		var start_l := start + left
		var start_r := start - left
		var end_l := end + next_left
		var end_r := end - next_left
		face.append_array(PackedVector3Array([start_l,start_r,end_r,start_l,end_r,end_l]))
		for side: float in [-1.0,1.0]:
			var edge_a := start + left*side
			var edge_b := end + next_left*side
			link.strut(edge_a-Vector3.UP*0.12,edge_b-Vector3.UP*0.12,Vector2(0.18,0.20),beam)
			if i>0:
				_rail(frame,edge_a,edge_b.lerp(edge_a,0.055 if i==points.size()-2 else 0.0))
		var count := ceili(start.distance_to(end)/0.38)
		for k in count:
			var t := (k+0.5)/float(count)
			var mid := start.lerp(end,t)-Vector3.UP*0.052
			# Cross planks and the two continuous outer beams make the jog readable.
			if i>0 or mid.x>-26.72:
				var cross := left.lerp(next_left,t)*0.988
				link.strut(mid-cross,mid+cross,Vector2(0.342,0.098),wood if k%6!=3 else beam)
		if i==0:
			continue
		for t: float in [0.33,0.73]:
			var center := start.lerp(end,t)
			var right := left.lerp(next_left,t)*0.87
			for side: float in [-1.0,1.0]:
				var head := center + right*side - Vector3.UP*0.18
				var foot := _rock_seat(high,head,side*0.32)
				link.strut(head,foot,Vector2(0.31,0.36),beam)
				_bear_socket(link,high,head,foot,0.33)
			link.strut(center+right-Vector3.UP*0.26,center-right-Vector3.UP*0.26,Vector2(0.26,0.38),beam)
	link.flush()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(face)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	frame.add_child(collision)


func _rail(frame: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var span := a.distance_to(b)
	_timber(frame, a + Vector3.UP * 1.0, b + Vector3.UP * 1.0, 0.127, beam)
	_timber(frame, a + Vector3.UP * 0.46, b + Vector3.UP * 0.46, 0.081, wood)
	var posts := maxi(1, int(ceilf(span / 2.1)))
	for i in posts + 1:
		var at := a.lerp(b, float(i) / float(posts))
		_box(frame, Vector3(0.18, 1.11, 0.18), at + Vector3.UP * 0.55, beam)
	var slab := _slab(frame, Vector3(0.15, 1.13, span), (a + b) * 0.5 + Vector3.UP * 0.565)
	var d := b - a
	slab.rotation.y = atan2(d.x, d.z)


func _timber(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var d := b - a
	var m := _box(parent, Vector3(width, d.length(), width), (a + b) * 0.5, mat)
	m.basis = Basis(Quaternion(Vector3.UP, d.normalized()))


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	parent.add_child(n)
	return n


func _slab(parent: StaticBody3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var n := CollisionShape3D.new()
	n.shape = shape
	n.position = at
	parent.add_child(n)
	return n
