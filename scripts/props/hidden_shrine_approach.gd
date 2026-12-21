extends Node3D
## Outside the abandoned temple, not Medusa’s inhabited hollow. These
## turf-seated remains keep the approach unmarked and change no physics.
const RUBBLE:=[
	Vector3(71.8,-53.10,.61),Vector3(72.3,-53.48,.36),Vector3(76.1,-55.91,.82),
	Vector3(77.3,-56.60,.45),Vector3(76.86,-51.27,.57),Vector3(78.42,-51.84,.38),
	Vector3(82.74,-60.08,.92),Vector3(83.07,-60.77,.54),Vector3(84.4,-60.5,.42),
	Vector3(84.23,-54.09,.61),Vector3(86.15,-54.98,.45),Vector3(88.1,-60.57,.76),
	Vector3(89.52,-60.55,.60),Vector3(89.63,-59.87,.41),Vector3(91.28,-58.56,.62),
	Vector3(91.98,-58.16,.38),Vector3(92.56,-51.92,.73),Vector3(93.34,-51.34,.36),
	Vector3(93.95,-51.59,.32),Vector3(94.76,-57.38,.68),Vector3(95.53,-57.55,.48)
]
const REMNANTS:=[Vector2(85.55,-53.22),Vector2(87.12,-53.26),Vector2(90.77,-60.80)]
const SHALE:=Color("#687366")
const MOSS:=Color("#5d6632")
var safe_sites:=PackedVector3Array()
var buried:=0
var _rock:SurfaceTool
var _fur:SurfaceTool
var _land:=PackedVector3Array()
var _preview_sampler: Callable

func build(terrain:Terrain)->Node3D:
	name="HiddenShrineApproach"
	_rock=_batch()
	_fur=_batch()
	_land=terrain.visual_surface_vertices()
	for i in RUBBLE.size():
		var p:Vector3=RUBBLE[i]
		var center:=_ground(terrain,Vector2(p.x,p.y))
		var radius:=p.z
		if not _can_place(center,radius*.92):continue
		_stone(center,radius,i)
	for i in REMNANTS.size():
		var center:=_ground(terrain,REMNANTS[i])
		if not _can_place(center,.72):continue
		_courses(center,i)
	_finish(_rock,"Fractured footing and worn stone",true)
	_finish(_fur,"Moss tucked into old joints",false)
	_land=PackedVector3Array()
	return self

func _ground(terrain:Terrain,p:Vector2)->Vector3:
	if _preview_sampler.is_valid():return Vector3(p.x,_preview_sampler.call(p.x,p.y)-.20,p.y)
	return Vector3(p.x,terrain.visual_surface_y(p.x,p.y,_land)-.20,p.y)

func _can_place(p:Vector3,sweep:float)->bool:
	var gap:=MedusaShrine.trail_at(Vector2(p.x,p.z)).x-sweep
	if gap<1.40:return false
	safe_sites.append(Vector3(p.x,p.y,p.z))
	buried+=1
	return true

func _batch()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	s.set_color(col)
	for p in [a,b,c]:s.add_vertex(p)

func _quad(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	_tri(s,a,b,c,col)
	_tri(s,a,c,d,col)

func _finish(s:SurfaceTool,label:String,rock:bool)->void:
	s.generate_normals()
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=s.commit()
	if rock:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/bee_city_surface.gdshader")
		mat.set_shader_parameter("detail_map",preload("res://assets/textures/painted/rock.png"))
		mat.set_shader_parameter("meters_to_uv",.73)
		mat.set_shader_parameter("texture_strength",.87)
		part.material_override=mat
	else:
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.98
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		part.material_override=mat
	add_child(part)

func _stone(at:Vector3,r:float,seed:int)->void:
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	var c:=PackedVector3Array()
	for i in 7:
		var angle:=TAU*i/7.+seed*.57
		var edge:=Vector3(cos(angle),0,sin(angle)*.67)*r
		var wobble:=.82+.19*sin(i*2.29+seed*2.)
		a.append(at+edge*wobble+Vector3.DOWN*(.11+r*.13))
		b.append(at+edge*wobble+Vector3.UP*(.15+r*.33+.15*r*sin(i*1.3+seed)))
		c.append(at+edge*wobble*.59+Vector3(.035,r*.63+.14,.02))
	for i in 7:
		var next:=(i+1)%7
		var hue:=SHALE.lerp(Color("#414b4a"),.43+.26*sin(seed*1.37+i))
		_quad(_rock,a[i],b[i],b[next],a[next],hue.darkened(.13))
		_quad(_rock,b[i],c[i],c[next],b[next],hue)
		var peak:=at+Vector3(.05,r*.73+.12,.08)
		_tri(_rock,c[i],peak,c[next],hue.lightened(.13))
		if (seed+i)%3==0:
			var q:=c[i].lerp(c[next],.55)+Vector3.UP*.014
			_tri(_fur,c[i].lerp(peak,.18)+Vector3.UP*.018,q,c[next].lerp(peak,.31)+Vector3.UP*.015,MOSS.lightened(.07*sin(seed+i)))

func _courses(at:Vector3,seed:int)->void:
	# Remnants of a low stone curb, with a gap where the former course broke.
	for i in 4:
		if i==2 and seed!=1:continue
		var at_:=at+Vector3((i-1.5)*.29,0,.13*sin(float(i)+seed))
		_stone(at_,.30+.052*sin(i*2.9+seed),seed*7+i)
		if i==0 or i==3:_stone(at_+Vector3(.026,.21,-.017),.23,seed*9+i+3)
