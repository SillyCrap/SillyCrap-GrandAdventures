extends AnimatableBody3D
## Real hinged studded gate leaf. Collision is the wooden panel itself,
## not an invisible barrier across the opening. Origin is panel center so
## native swept roster strikes see the actual struck surface.
var director:Node
var central:=false
var hinge:=Vector3.ZERO
var side:float=1.
var width:=4.2
var height:=5.8
var angle:=0.
const THICK:=.23
func build(owner:Node,at:Vector3,side_:float,w:float,h:float,is_central:bool,wood:Material,iron:Material,brass:Material)->Node3D:
	director=owner;hinge=at;side=side_;width=w;height=h;central=is_central
	collision_layer=1;collision_mask=1;sync_to_physics=false
	var shape:=BoxShape3D.new();shape.size=Vector3(w,h-.025,THICK)
	var c:=CollisionShape3D.new();c.shape=shape;c.position.y=(h+.025)*.5;add_child(c)
	# The original building maker's studded-door design language,
	# with a solid panel, recessed planks, iron cross straps and bosses.
	_box(Vector3(w,h-.025,THICK),Vector3(0,(h+.025)*.5,0),wood)
	for i in range(1,8):
		var x:float=-w*.5+w*float(i)/8.
		for face in [-1.,1.]:
			_box(Vector3(.018,h-.17,.012),Vector3(x,h*.5,face*(THICK*.5+.005)),iron)
	for y:float in [.24,h*.25,h*.75,h-.26]:
		_box(Vector3(w+.015,.115,.30),Vector3(0,y,0),iron)
	for x:float in [-w*.5+.13,w*.5-.13]:
		_box(Vector3(.10,h-.09,.286),Vector3(x,h*.5,0),iron)
	for i in 4:
		for j in 5:
			var x:float=-w*.5+w*(float(i)+.5)/4.
			var y:float=h*(float(j)+.5)/5.
			var stud:=SphereMesh.new();stud.radius=.075;stud.height=.15;stud.radial_segments=10;stud.rings=5
			for face in [-1.,1.]:
				_mesh(stud,Vector3(x,y,face*.146),brass,Vector3(1.,1.,.6))
	# Recessed circular pull/knocker on both sides of the seam.
	for face in [-1.,1.]:
		var ring:=TorusMesh.new();ring.inner_radius=.12;ring.outer_radius=.19;ring.rings=16;ring.ring_segments=8
		var pull:=_mesh(ring,Vector3(side*(w*.5-.30),h*.46,face*.18),brass)
		pull.rotation.x=PI*.5
	set_leaf_angle(0.)
	return self
func _mesh(mesh:Mesh,at:Vector3,mat:Material,scale_:Vector3=Vector3.ONE)->MeshInstance3D:
	var m:=MeshInstance3D.new();m.mesh=mesh;m.material_override=mat;m.position=at;m.scale=scale_;add_child(m);return m
func _box(size:Vector3,at:Vector3,mat:Material)->void:
	var b:=BoxMesh.new();b.size=size;_mesh(b,at,mat)
func set_leaf_angle(value:float)->void:
	angle=value
	# +X extends inward from the left hinge, -X from the right hinge.
	# Both swing toward the actual interior (-Z).
	var b:=Basis(Vector3.UP,side*value)
	transform=Transform3D(b,hinge+b*Vector3(side*width*.5,0,0))
func get_hit(_direction:Vector3,_force:float,_source:Node3D=null)->void:
	# Compatibility marker for actual Pet slide dispatch. Passive bumps,
	# NPC hits and generic damage may not open this story door.
	pass
func accept_player_ram(source:Node3D,direction:Vector3,force:float,epoch:int)->bool:
	return central and is_instance_valid(director) and director.accept_ram(self,source,direction,force,epoch)
