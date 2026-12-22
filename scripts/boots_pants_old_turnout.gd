extends Node3D
## Old saved club checkpoint remains safely walkable. This is only a
## lookout/rest shelter, not a duplicate of the relocated Spires club.
const ANCHOR:=Vector3(103.,54.65,-382.)
static func install(level:Node3D,terrain:Node)->void:
	var old:=new();old.name="FormerClubTurnout";old.position=ANCHOR;level.add_child(old)
	old._build(terrain)
func _build(terrain:Node)->void:
	var start:=Vector3(95.2,terrain.land_face_y(95.2,-372.35)-.05,-372.35)-ANCHOR
	var end:=Vector3(-1.1,0,3.75)
	var mid:=Vector3(-5.1,start.y*.45,6.15)
	for pair:Array in [[start,mid],[mid,end]]:
		var a:Vector3=pair[0];var b:Vector3=pair[1]
		var basis:=Basis.looking_at(b-a)
		_box((a+b)*.5-basis.y*.10,Vector3(2.8,.20,a.distance_to(b)+.06),basis,Mats.wood())
		for side:float in [-1.,1.]:
			var rail_start:=a.lerp(b,.65) if a==start else a
			_box((rail_start+b)*.5+basis.x*side*1.33+basis.y*.55,Vector3(.13,1.10,rail_start.distance_to(b)),basis,Mats.dark_wood())
	_box(Vector3(1.5,-.13,0.75),Vector3(7.,.26,9.),Basis.IDENTITY,Mats.wood())
	for p:Array in [[Vector3(5.,0.,.75),Vector3(.14,1.1,9.)],[Vector3(1.5,0.,-3.75),Vector3(7.,1.1,.14)],[Vector3(1.5,0.,5.25),Vector3(7.,1.1,.14)],[Vector3(-2.,0.,-.8),Vector3(.14,1.1,5.9)]]:
		_box(p[0]+Vector3.UP*.55,p[1],Basis.IDENTITY,Mats.dark_wood())
	for x:float in [-1.5,4.4]:
		for z:float in [-3.2,4.7]:
			var w:=ANCHOR+Vector3(x,0,z)
			var y:float=terrain.land_face_y(w.x,w.z)-ANCHOR.y-.4
			if y<-.3:_box(Vector3(x,y*.5,z),Vector3(.35,-y,.35),Basis.IDENTITY,Mats.dark_wood(),false)
	var sign_=Label3D.new();sign_.text="FORMER CLUB LOOKOUT\nBOOTS & PANTS NOW AT THE SPIRES ↑";sign_.font_size=38;sign_.pixel_size=.007;sign_.outline_size=6;sign_.position=Vector3(1.9,2.2,-3.1);sign_.modulate=Color("#ffe3ae");add_child(sign_)
func _box(at:Vector3,size:Vector3,basis:Basis,material:Material,solid:=true)->void:
	var node:=StaticBody3D.new();node.position=at;node.basis=basis
	var mesh:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;b.material=material;mesh.mesh=b;node.add_child(mesh)
	if solid:
		var col:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=size;col.shape=s;node.add_child(col)
	add_child(node)
