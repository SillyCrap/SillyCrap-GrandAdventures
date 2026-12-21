extends Node3D
## Scenic shell around the real Bee Cave outlet. World-space shader chooses
## who sees this portion of the mountain; existing tunnel solids do not move.
const MATERIAL := preload("res://shaders/bee_latis_massif.gdshader")
const PHOTO_PATH := "res://assets/scenery/bee_latis_massif/Honeycliff-Crown.webp"
const SCAN := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const CARD_CENTER := Vector3(0.0,42.0,70.0)
const CARD_SIZE := Vector2(126.0,86.0)
# Both buttresses intentionally start beyond the usable door's half-width.
const LEFT := [Vector2(-46,13),Vector2(-41,23),Vector2(-36,23),Vector2(-30,34),
	Vector2(-24,43),Vector2(-18,48),Vector2(-13,54),Vector2(-8.4,47),Vector2(-5.65,34)]
const RIGHT := [Vector2(5.65,32),Vector2(8.4,41),Vector2(13,49),Vector2(18,43),
	Vector2(24,45),Vector2(30,36),Vector2(36,29),Vector2(41,24),Vector2(46,13)]
const LINTEL := [Vector2(-9.8,37),Vector2(-6.3,42),Vector2(-3.7,45),Vector2(-.7,42),
	Vector2(2.1,49),Vector2(5.2,44),Vector2(8.2,37),Vector2(10.4,33)]

func _ready() -> void:
	name="HoneycliffMassif"
	var parent := get_parent() as Node3D
	var picture := load(PHOTO_PATH) as Texture2D
	if not picture:
		return
	var quad:=QuadMesh.new()
	quad.size=CARD_SIZE
	var crown:=MeshInstance3D.new()
	crown.name="Photographed high crown"
	crown.mesh=quad
	crown.position=CARD_CENTER
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.material_override=_material(parent,picture,true)
	add_child(crown)
	var actual_rock:=MeshInstance3D.new()
	actual_rock.name="Solid-looking sculpted cave-rim rock"
	actual_rock.mesh=_rock()
	actual_rock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actual_rock.material_override=_material(parent,picture,false)
	add_child(actual_rock)

func _material(city: Node3D, photo: Texture2D, is_card: bool) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=MATERIAL
	mat.set_shader_parameter(&"city_origin",city.global_position)
	mat.set_shader_parameter(&"city_forward",-city.global_basis.z.normalized())
	mat.set_shader_parameter(&"photograph",is_card)
	mat.set_shader_parameter(&"crown_photo",photo)
	mat.set_shader_parameter(&"wall_rock",SCAN)
	mat.set_shader_parameter(&"card_center",CARD_CENTER)
	mat.set_shader_parameter(&"card_size",CARD_SIZE)
	return mat

func _rock() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in 3:
		var trace: Array= [LEFT,RIGHT,LINTEL][idx]
		var height_steps:=11
		var grid:=PackedVector3Array()
		var rows:int=trace.size()
		for i in rows:
			var point: Vector2=trace[i]
			for j in height_steps+1:
				var t:=float(j)/height_steps
				var lower: float=8.0+1.74*cos(point.x*.16) if idx==2 else -32.0-8.5*cos(point.x*.087)
				var y:=lerpf(lower,point.y,t)
				var z:=7.6+absf(point.x)*.26+pow(t,1.7)*32.0
				z+=sin(point.x*.54+y*.081)*2.19+sin(point.x*.24-y*.66)*.62
				var x:=point.x+.62*sin(y*.21+i*.64)*sin(t*PI)
				grid.append(Vector3(x,y,z))
		for i in rows-1:
			for j in height_steps:
				var n:=i*(height_steps+1)+j
				var e:=n+height_steps+1
				for v:int in [n,n+1,e,e,n+1,e+1]:
					st.add_vertex(grid[v])
		# Turn the exposed side back into the mountain. From the deck it
		# still reads as physical rock when the camera moves sideways.
		for i:int in [0,rows-1]:
			for j in height_steps:
				var a:=grid[i*(height_steps+1)+j]
				var b:=grid[i*(height_steps+1)+j+1]
				var tail:=Vector3(0.0,-.8,15.0)
				for v:Vector3 in [a,b,a+tail,a+tail,b,b+tail]:
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()
