extends RefCounted
## Shared connector: track and cart stay under the unshifted Exchange; the
## existing Chasm/Survey rooms stay in their original saved world positions.
const Plan:=preload("res://scripts/jade_secret_plan.gd")
const Line:=preload("res://scripts/jade_long_line.gd")
const GOLD:=Color("#f4c273")
const RED:=Color("#f19c66")

static func build(owner: Node3D, hub: Node3D, cliff: Vector3,gloom: Vector3,survey: Vector3,chasm: Vector3,chasm_back: Vector3,wharf: Vector3) -> Array[Node3D]:
	var routes: Array[Node3D]=[]
	for i in 2:
		var west:=i==0
		var knots: Array=Plan.WEST if west else Plan.EAST
		var tint:=GOLD if west else RED
		var label: String="OLD SURVEY WALK" if west else "GOLDEN CHASM"
		var track:=Line.new().build(knots,tint,0,not west,true)
		track.name="SurveySecretRail" if west else "CalderaSecretRail"
		hub.add_child(track)
		hub._shuttle(track.track,hub.shuttles.size())
		var wagon:Node3D=hub.shuttles[-1]
		var path: PackedVector3Array=track.track
		var at: Vector3=cliff if west else gloom
		var end: Vector3=survey if west else chasm.lerp(chasm_back,.26)-Vector3.UP*.025
		var fwd_a:Vector3=(path[mini(5,path.size()-1)]-path[0]).slide(Vector3.UP).normalized()
		var fwd_b:Vector3=(path[-6]-path[-1]).slide(Vector3.UP).normalized()
		var side_a:=fwd_a.cross(Vector3.UP)
		var side_b:=fwd_b.cross(Vector3.UP)
		if side_a.dot(at-path[0])<0.:side_a=-side_a
		if side_b.dot(end-path[-1])<0.:side_b=-side_b
		var platform_a:=path[0]+side_a*2.1+Vector3.UP*(0. if west else .34)
		var platform_b:=path[-1]+side_b*2.1
		_deck(owner,platform_a-fwd_a*2.12,platform_a+fwd_a*2.85,2.20,false)
		_deck(owner,platform_b-fwd_b*2.12,platform_b+fwd_b*2.85,2.20,false)
		if not west:
			_wharf_ramp(owner,wharf,platform_a)
		if west and at.distance_to(platform_a)>1.15:
			_deck(owner,at,platform_a,2.64,false)
		if end.distance_to(platform_b)>1.15:
			_deck(owner,end,platform_b,2.64,false)
		_title(owner,platform_a-fwd_a*1.9,label,tint)
		_title(owner,platform_b-fwd_b*1.9,"CLIFFWORKS" if west else "MOUNT GLOOM",tint)
		track.set_meta("boarding_a",platform_a)
		track.set_meta("boarding_b",platform_b)
		track.set_meta("wagon",wagon)
		routes.append(track)
	return routes


## One ground surface for a walk across the wharf notch; no overlapping
## vertical box faces that can catch the front of a wide actor collider.
static func _wharf_ramp(owner: Node3D,from: Vector3,to: Vector3)->void:
	var along:=(to-from).slide(Vector3.UP).normalized()
	var across:=along.cross(Vector3.UP)*1.37
	var deck:=StaticBody3D.new()
	deck.name="SecretWharfWalkup"
	owner.add_child(deck)
	var pts:=PackedVector3Array()
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=from-along*.66
	var b:=to+along*.33
	for i in 10:
		var u:=float(i)/10.
		var v:=float(i+1)/10.
		var left:=a.lerp(b,u)+Vector3.UP*.045
		var right:=a.lerp(b,v)+Vector3.UP*.045
		left.y=lerpf(a.y,b.y,smoothstep(.04,.94,u))+.045
		right.y=lerpf(a.y,b.y,smoothstep(.04,.94,v))+.045
		for world: Vector3 in [left-across,right-across,left+across,left+across,right-across,right+across]:
			var p:=deck.to_local(world)
			pts.append(p)
			mesh.add_vertex(p)
	mesh.generate_normals()
	var view:=MeshInstance3D.new()
	view.mesh=mesh.commit()
	view.material_override=Mats.dark_wood()
	deck.add_child(view)
	var shape:=CollisionShape3D.new()
	var surface:=ConcavePolygonShape3D.new()
	surface.backface_collision=true
	surface.set_faces(pts)
	shape.shape=surface
	deck.add_child(shape)


static func _deck(owner: Node3D,a: Vector3,b: Vector3,width: float,edge: bool) -> void:
	var delta:=b-a
	if delta.length()<.05:return
	var basis:=Basis.looking_at(delta.normalized())
	var deck:=StaticBody3D.new()
	deck.name="SecretRailPlatform"
	owner.add_child(deck)
	deck.global_transform=Transform3D(basis,(a+b)*.5-Vector3.UP*.12)
	_box(deck,Vector3.ZERO,Vector3(width,.24,delta.length()+.48),Mats.dark_wood(),true)
	if edge:
		for side: float in [-1.,1.]:
			_box(deck,Vector3(side*(width*.5-.03),.64,0),Vector3(.14,.20,delta.length()+.28),Mats.dark_wood(),true)


static func _box(parent: Node3D,at: Vector3,size: Vector3,mat: Material,collide: bool) -> void:
	var visual:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=mat
	visual.mesh=mesh
	visual.position=at
	parent.add_child(visual)
	if collide:
		var shape:=CollisionShape3D.new()
		var hull:=BoxShape3D.new()
		hull.size=size
		shape.shape=hull
		shape.position=at
		parent.add_child(shape)


static func _title(owner: Node3D,at: Vector3,label: String,tint: Color)->void:
	var sign:=Label3D.new()
	sign.text=label+"\nCALL CART"
	sign.font_size=32
	sign.outline_size=8
	sign.pixel_size=.008
	sign.modulate=tint
	sign.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	owner.add_child(sign)
	sign.global_position=at+Vector3.UP*1.5
