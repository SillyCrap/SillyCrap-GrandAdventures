extends Node3D
## Reversible layout study, not loaded by the live game.
const Site := Vector2(-162,-530)
const SnowYard := preload("./snow_outpost_yard.gd")
var ground: Callable
var yard: Node3D
var support_count:=0
var max_open_gap:=0.0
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
		[Vector2(2.45,-4.30), "cliff_house", 3.12,-0.08],
		[Vector2(5.9,-4.92), "house_sunny", 3.38,-0.18],
	]
	for d in plans:
		var at:Vector2=d[0]
		var y:=_h(at.x,at.y)+0.09
		var w:float=d[2]
		_foundation(at,y,w)
		var home:Node3D=kit.place(self,d[1],Vector3(at.x,y,at.y),d[3],w)
		if home != null: home.name="TimberHome%d"%get_child_count()
		_stoop(at,y,w)
		_box(Vector3(at.x+w*0.29,y+1.22,at.y+1.36),Vector3(0.20,0.31,0.20),Color("#ffc16c"),"PorchLantern")
	var bends := [Vector2(-8.2,-0.25),Vector2(-4.3,-0.67),Vector2(0.0,-0.52),Vector2(4.2,0.11),Vector2(6.75,0.68)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:=PackedVector3Array()
	for i in bends.size()-1:
		var a:Vector2=bends[i]
		var b:Vector2=bends[i+1]
		for j in 12:
			var mid:=a.lerp(b,float(j)/11.0)
			var taper:=minf(smoothstep(-8.3,-6.6,mid.x),1.0-smoothstep(5.3,6.8,mid.x))
			var width:=lerpf(0.28,0.88,taper)+0.045*sin(mid.x*1.8)
			var left:=Vector3(mid.x,_h(mid.x,mid.y-width)+0.042,mid.y-width)
			var right:=Vector3(mid.x,_h(mid.x,mid.y+width)+0.042,mid.y+width)
			if not last.is_empty() and j>0:
				for v in [last[0],left,right,last[0],right,last[1]]: st.add_vertex(v)
			last=PackedVector3Array([left,right])
	st.generate_normals()
	var street:=MeshInstance3D.new()
	street.name="CrookedMainStreet"
	street.mesh=st.commit()
	var rough:=StandardMaterial3D.new()
	rough.albedo_color=Color("#62676c")
	rough.roughness=0.97
	rough.cull_mode=BaseMaterial3D.CULL_DISABLED
	street.material_override=rough
	add_child(street)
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

func _foundation(at:Vector2, sill:float, width:float)->void:
	# Three low dry-stone piers beneath the door and downslope corners, never a full-width cube.
	for k in range(3):
		var x:=at.x+(k-1.0)*width*0.375
		for z_offset in [-0.77,0.73]:
			var z:float=at.y+z_offset
			var natural:=_lowest(x,z,0.42,0.34)
			var base:=minf(natural-0.13,sill-0.24)
			var height:=sill-base
			var courses:=maxi(1,ceili(height/0.24))
			for level in courses:
				var y:=base+(level+0.5)*height/courses
				var w:=0.63+0.06*cos(float(level*2+k))+(0.18 if level==0 else 0.0)
				var stone:=_box(Vector3(x,y,z),Vector3(w,height/courses+0.025,0.64),Color("#63696b").lightened(float((level+k)%3)*0.035),"BedrockPierCourse")
				stone.rotation.y=0.16*sin(float(level*11+k))
			support_count+=1
			max_open_gap=maxf(max_open_gap,base-natural)

func _stoop(at:Vector2, sill:float, width:float)->void:
	# Treads descend toward the lane, with individually cut backs seating into the sampled slope.
	for k in range(3):
		var z:=at.y+1.19+float(k)*0.26
		var top:=sill-0.035-float(k)*0.13
		var natural:=_h(at.x,z)
		if top<natural+0.028: continue
		var footing:=_lowest(at.x,z,minf(0.60,width*0.22),0.16)
		var base:=footing-0.09
		var height:=top-base
		var tread:=_box(Vector3(at.x,(top+base)*0.5,z),Vector3(minf(1.17,width*0.40),height,0.28),Color("#77706a"),"TerrainSeatedStoop")
		tread.rotation.y=0.022*sin(float(k))
		support_count+=1
		max_open_gap=maxf(max_open_gap,base-natural)

func _lowest(x:float,z:float,rx:float,rz:float)->float:
	var low:=INF
	for dx:float in [-rx,0.0,rx]:
		for dz:float in [-rz,0.0,rz]: low=minf(low,_h(x+dx,z+dz))
	return low
