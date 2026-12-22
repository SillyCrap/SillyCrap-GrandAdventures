extends RefCounted
## Three marked berths at Cloud Dock: one existing passenger ferry and two
## non-boardable, moored freight animals. Stretch the existing east loop over
## the gorge; the playable vessel never moves berth or changes its route.
const ART := preload("res://scripts/dock_harbor_art.gd")
const CHIMES := preload("res://scripts/cloud_berth_chimes.gd")
const HEIGHT := 33.333
const PATH := [
	Vector2(76.14,-69.79), Vector2(78.9,-69.89), Vector2(83.1,-70.34),
	Vector2(88.4,-71.30), Vector2(94.1,-71.89), Vector2(101.2,-72.25),
	Vector2(109.3,-72.66), Vector2(116.1,-73.41), Vector2(123.8,-73.59),
	Vector2(132.1,-73.28), Vector2(138.5,-72.77), Vector2(144.4,-72.26),
	Vector2(147.1,-72.12)
]
const NORTH_WIDTH := [1.51,1.52,1.76,2.87,3.63,3.12,2.41,2.23,2.81,3.59,3.57,2.93,1.90]
const SOUTH_WIDTH := [1.51,1.63,2.04,2.42,2.69,2.44,2.22,2.36,2.48,2.55,2.45,2.14,1.90]
const FREIGHT := [
	Vector3(101.7,33.44,-96.50),
	Vector3(138.5,33.44,-96.50)
]


static func build(dock: Node3D, island_connection := false) -> StaticBody3D:
	var wharf := StaticBody3D.new()
	wharf.name = "CloudDockLongPier"
	dock.add_child(wharf)
	var art := ART.new()
	art.name = "BatchQuayPlanksBracesAndRails"
	wharf.add_child(art)
	var floor_mesh := SurfaceTool.new()
	floor_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plank := SurfaceTool.new()
	plank.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patch := SurfaceTool.new()
	patch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var wood := Mats.dark_wood()
	var rope := ART._finish(Color("#8c633b"),0.96)
	var iron := ART._finish(Color("#434650"),0.55,0.30)
	for i in PATH.size()-1:
		var a := _edge(i, true)
		var b := _edge(i, false)
		var c := _edge(i+1, true)
		var d := _edge(i+1, false)
		for q:Vector3 in [a,b,c,b,d,c]:
			faces.append(q)
		_quad(floor_mesh,a,b,c,d)
		var steps:=ceili(PATH[i].distance_to(PATH[i+1])/.39)
		for j in steps:
			var x0:=float(j)/steps
			var x1:=float(j+1)/steps
			var gap:float=0.009/PATH[i].distance_to(PATH[i+1])
			_quad(patch if (i*3+j)%11==0 else plank,a.lerp(c,x0+gap),b.lerp(d,x0+gap),a.lerp(c,x1-gap),b.lerp(d,x1-gap))
		for p in [[a,c],[b,d]]:
			var p0:Vector3=p[0]
			var p1:Vector3=p[1]
			art.strut(p0-Vector3.UP*.20,p1-Vector3.UP*.20,Vector2(.27,.35),wood)
			_rail(wharf,art,p0,p1,iron,wood)
		if i in [1,3,5,7,9,11,12]:
			_bent(dock,art,a.lerp(c,.41),b.lerp(d,.41),wood,iron)
	if not island_connection:
		_rail(wharf,art,_edge(PATH.size()-1,true),_edge(PATH.size()-1,false),iron,wood)
	var floor := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision=true
	floor.shape=shape
	floor.name="ContinuousQuayTread"
	wharf.add_child(floor)
	_surface(wharf,floor_mesh,wood,"DeckUnderlay",-0.052)
	_surface(wharf,plank,Mats.wood(),"WalkableFittedPlanks",0.006)
	_surface(wharf,patch,wood,"ScarredReplacementPlanks",0.006)
	for w in [Vector3(77.9,HEIGHT,-68.72),Vector3(99.1,HEIGHT,-74.12),
		Vector3(112.7,HEIGHT,-72.20),Vector3(136.2,HEIGHT,-74.97)]:
		var mount:Node3D=CHIMES.attach(wharf,w,roundi(w.x))
		mount.rotation.y=0.17 if w.x<80.0 else -0.14
	preload("res://scripts/cloud_quay_roofcraft.gd").supply_canopy(wharf,Vector3(130.8,HEIGHT,-71.24))
	_badges_and_moorings(wharf,art,rope,wood)
	if island_connection:
		for x in [88.,121.,144.2]:
			var at:=Vector3(x,HEIGHT,_north_rim_z(x)+.32)
			art.box(at+Vector3.UP*.93,Vector3(.16,1.86,.16),wood)
			art.box(at+Vector3.UP*1.64,Vector3(.12,.46,1.88),wood)
			var sign:=Label3D.new()
			sign.text="ISLAND FERRY  →"
			sign.font_size=48;sign.pixel_size=.0035;sign.outline_size=5
			sign.modulate=Color("#efcc88");sign.rotation.y=-PI*.5
			sign.position=at+Vector3(-.07,1.64,0.)
			wharf.add_child(sign)
	art.flush("PinnedTrestlesAndMooringLines")
	for i in FREIGHT.size():
		_moored_dolphin(wharf,FREIGHT[i],i)
	wharf.set_meta("new_pier_length",_length())
	return wharf


static func _edge(i:int,north:bool)->Vector3:
	var p:Vector2=PATH[i]
	return Vector3(p.x,HEIGHT,p.y+(-float(NORTH_WIDTH[i]) if north else float(SOUTH_WIDTH[i])))


static func _north_rim_z(x:float)->float:
	for i in PATH.size()-1:
		if x<=PATH[i+1].x:
			return lerpf(_edge(i,true).z,_edge(i+1,true).z,
				clampf(inverse_lerp(PATH[i].x,PATH[i+1].x,x),0.0,1.0))
	return _edge(PATH.size()-1,true).z


static func _length()->float:
	var result:=0.0
	for i in PATH.size()-1:
		result+=PATH[i].distance_to(PATH[i+1])
	return result


static func _solid(parent:StaticBody3D,at:Vector3,size:Vector3,basis:=Basis.IDENTITY)->void:
	var n:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	n.shape=box
	n.transform=Transform3D(basis,at)
	parent.add_child(n)


static func _rail(parent:StaticBody3D,art,a:Vector3,b:Vector3,iron:Material,wood:Material)->void:
	var count:=maxi(1,ceili(a.distance_to(b)/1.76))
	for i in count:
		var p:=a.lerp(b,float(i)/count)
		var q:=a.lerp(b,float(i+1)/count)
		art.round_piece(p+Vector3.UP*.47,.114,.96,wood,.84)
		art.round_piece(p+Vector3.UP*.10,.134,.15,iron)
		for h:float in [.48,.85]:
			var from:=p+Vector3.UP*h
			var to:=q+Vector3.UP*h
			art.laid_rope(from,to,.022,.14,ART.laid_rope_finish())
	_solid(parent,(a+b)*.5+Vector3.UP*.48,Vector3(.16,.91,a.distance_to(b)+.035),Basis.looking_at(b-a,Vector3.UP))


static func _bent(dock:Node3D,art,north:Vector3,south:Vector3,wood:Material,iron:Material)->void:
	art.strut(north-Vector3.UP*.31,south-Vector3.UP*.31,Vector2(.44,.53),wood)
	for p:Vector3 in [north,south,north.lerp(south,.46)]:
		var start:=p-Vector3.UP*.46
		var foot:Vector3=dock._east_rock_seat(start,Vector3(0.05,0,1.0).normalized())
		art.strut(start,foot,Vector2(.46,.52),wood)
		var seat:Vector3=dock._exposed_rock_contact(start,foot)
		if seat.y<start.y-1.35:
			art.foot_socket(seat,(start-foot).normalized(),.52)
		art.box(start,Vector3(.61,.18,.66),iron)
		if p.distance_to(north)<.10:
			art.strut(south-Vector3.UP*.35,start.lerp(foot,.42),Vector2(.26,.30),wood)


static func _badges_and_moorings(parent:Node3D,art,rope:Material,wood:Material)->void:
	var labels:=["02 / FREIGHT","03 / SUPPLY"]
	for i in FREIGHT.size():
		var ship:Vector3=FREIGHT[i]
		var label:=Vector3(ship.x+1.0,HEIGHT,_north_rim_z(ship.x+1.0)+1.47)
		var stand:=Node3D.new()
		stand.name="FreightBerth%d"%(i+2)
		stand.position=label
		stand.rotation.y=-PI*0.31
		parent.add_child(stand)
		var ax:=Basis(Vector3.UP,stand.rotation.y)
		art.box(label+Vector3.UP*.68,Vector3(.17,1.36,.17),wood,ax)
		art.box(label+Vector3.UP*1.27,Vector3(1.96,.43,.12),wood,ax)
		var board:=Label3D.new()
		board.text=labels[i]
		board.font_size=48
		board.pixel_size=.0035
		board.outline_size=2
		board.modulate=Color("#edc483")
		board.position=Vector3(0,1.27,.065)
		stand.add_child(board)
		var accent:=Color("#b34429") if i==0 else Color("#348477")
		art.cloth_panel(label+ax*Vector3(-.92,1.08,.05),label+ax*Vector3(.91,1.08,.05),.24,accent)
		for k:float in [-1.0,1.0]:
			var bank_x:=ship.x+4.25*k
			var bank:=Vector3(bank_x,HEIGHT,_north_rim_z(bank_x)+.38)
			art.mooring(bank)
			var start:=bank+Vector3.UP*.61
			# Two catenaries trace to the illustrated saddle sockets; deck
			# remains guarded, with no misleading walkable freight bridge.
			var end:=ship+Vector3(2.24*k,.48,2.26)
			for j in 11:
				var a:=float(j)/11
				var b:=float(j+1)/11
				art.strut(start.lerp(end,a)-Vector3.UP*(sin(a*PI)*1.86),
					start.lerp(end,b)-Vector3.UP*(sin(b*PI)*1.86),Vector2(.081,.088),rope)
		art.crate(label+Vector3(2.72,.02,1.01),.96,"honey")
		art.crate(label+Vector3(3.55,.02,1.41),.81,"honey")
	# A lower edge inlay at the original passenger end reads as berth one
	# without adding anything to the walkable gangway itself.


static func _moored_dolphin(parent:Node3D,at:Vector3,index:int)->void:
	var visual:=DolphinFerry.new().build(null,at,at,at,at)
	visual.name="MooredFreightDolphin%d"%(index+2)
	visual.rotation.y=PI*.5
	var saddle:=visual.get_node("Saddle")
	visual.remove_child(saddle)
	saddle.free()
	parent.add_child(visual)
	visual.set_physics_process(false)
	if visual.anim:
		# Folded wings still breathe a little at rest, always inside the bay.
		visual.anim.seek(.12+float(index)*.16,true)
		visual.anim.speed_scale=.16
	for part:GeometryInstance3D in visual.find_children("*","GeometryInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trim := ART.new()
	visual.add_child(trim)
	var color:=ART._finish(Color("#a6442e") if index==0 else Color("#307477"),.86)
	trim.box(Vector3(-.1,.48,2.48),Vector3(2.2,.65,.09),color)
	trim.box(Vector3(-.1,.48,-2.48),Vector3(2.2,.65,.09),color)
	trim.flush("FreightColors")


static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	# Clockwise in Godot when seen from above.
	for p:Vector3 in [a,b,c,b,d,c] if (b-a).cross(c-a).y<0.0 else [a,c,b,b,c,d]:
		st.set_uv(Vector2(p.x*.31,p.z*.57))
		st.add_vertex(p)


static func _surface(parent:Node3D,st:SurfaceTool,mat:Material,label:String,y:float)->void:
	st.generate_normals()
	var m:=MeshInstance3D.new()
	m.name=label
	m.mesh=st.commit()
	m.material_override=mat
	m.position.y=y
	parent.add_child(m)
