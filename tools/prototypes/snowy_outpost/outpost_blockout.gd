extends Node3D
## Reversible layout study, not loaded by the live game.
const Site := Vector2(-162,-530)
const SnowYard := preload("./snow_outpost_yard.gd")
var ground: Callable
var yard: Node3D
var lantern: StandardMaterial3D
func _box(p: Vector3, size:Vector3, c:Color, label:String, parent:Node3D=self)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	var m:=BoxMesh.new()
	m.size=size
	node.mesh=m
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.roughness=0.88
	node.material_override=mat
	node.position=p
	parent.add_child(node)
	return node
func _h(x:float,z:float)->float:
	return float(ground.call(Site.x+x,Site.y+z))-global_position.y
func build(p: Callable)->void:
	ground=p
	var kit = load("res://scripts/kit.gd")
	var plans := [
		[Vector2(-5.5,-4.45), "cliff_house", 3.15,0.21],
		[Vector2(-1.7,-4.75), "house_sunny_tall", 3.04,0.08],
		[Vector2(2.9,-4.3), "cliff_house", 3.12,-0.08],
		[Vector2(6.8,-3.7), "house_sunny", 3.38,-0.18],
	]
	for d in plans:
		var at:Vector2=d[0]
		var y:=_h(at.x,at.y)+0.14
		var w:float=d[2]
		_box(Vector3(at.x,y-0.83,at.y),Vector3(w+0.42,1.60,3.45),Color("#555e64"),"SteppedStoneFooting")
		var home:Node3D=kit.place(self,d[1],Vector3(at.x,y,at.y),d[3],w)
		if home != null: home.name="TimberHome%d"%get_child_count()
		_box(Vector3(at.x,y-0.035,at.y+1.65),Vector3(w*0.66,0.24,0.78),Color("#755540"),"FrontStoop")
		_box(Vector3(at.x+w*0.29,y+1.22,at.y+1.36),Vector3(0.20,0.31,0.20),Color("#ffc16c"),"PorchLantern")
	var bends := [Vector2(-8.2,-0.25),Vector2(-4.3,-0.67),Vector2(0.0,-0.52),Vector2(4.2,0.11),Vector2(7.4,0.76)]
	for i in bends.size()-1:
		var a:Vector2=bends[i]
		var b:Vector2=bends[i+1]
		var mid:Vector2=(a+b)*0.5
		var v:=_box(Vector3(mid.x,_h(mid.x,mid.y)+0.027,mid.y),Vector3(a.distance_to(b)+0.28,0.10,1.74),Color("#787f80"),"CrookedMainStreet")
		v.rotation.y=-(b-a).angle()
	# No crosswalk stripes, route node, trigger, or intersection: only a misplaced sign.
	var post_y:=_h(0.36,0.81)
	_crossing_sign(Vector3(0.36,post_y,0.81))
	var sx:float=-2.25
	var sz:float=4.43
	var y:=_h(sx,sz)
	var apron:=_box(Vector3(sx,y-0.16,sz),Vector3(10.0,0.35,3.85),Color("#d8e6ed"),"OffStreetPowderYard")
	yard=SnowYard.new()
	yard.name="SnowPlay"
	yard.floor_height=func(_x:float,_z:float) -> float: return apron.global_position.y+0.175
	add_child(yard)
	yard.position=Vector3(sx,y,sz)
func _crossing_sign(at:Vector3) -> void:
	var post:=Node3D.new()
	post.name="CrossingSign_NoCrosswalk"
	post.position=at
	add_child(post)
	_box(Vector3(0,0.84,0),Vector3(0.076,1.68,0.076),Color("#596564"),"GalvanizedPost",post)
	var border:=_box(Vector3(0,1.70,0.035),Vector3(0.58,0.58,0.049),Color("#272524"),"DiamondBorder",post)
	border.rotation.z=PI/4
	var face:=_box(Vector3(0,1.70,0.067),Vector3(0.53,0.53,0.018),Color("#e7b43e"),"YellowDiamond",post)
	face.rotation.z=PI/4
	var ink:=Color("#2b2926")
	_box(Vector3(-0.008,1.87,0.087),Vector3(0.071,0.073,0.012),ink,"Head",post)
	var body:=_box(Vector3(-0.022,1.737,0.087),Vector3(0.048,0.162,0.012),ink,"Body",post)
	body.rotation.z=-0.12
	for i in [-1.,1.]:
		var arm:=_box(Vector3(i*0.049,1.726,0.087),Vector3(0.124,0.032,0.012),ink,"Arm",post)
		arm.rotation.z=i*0.54
		var leg:=_box(Vector3(i*0.046,1.614,0.087),Vector3(0.031,0.141,0.012),ink,"Leg",post)
		leg.rotation.z=i*0.62
