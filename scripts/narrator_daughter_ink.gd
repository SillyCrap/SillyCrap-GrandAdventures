extends Node3D
## Local, depth-tested shadow pool and animated tapered ink ribbons.
## Only shown during the subsecond shadow transition; no screen capture/physics.
const POOL=preload("res://shaders/narrator_daughter_pool.gdshader")
const WISP=preload("res://shaders/narrator_daughter_wisp.gdshader")
const BILLOW=preload("res://shaders/narrator_daughter_billow.gdshader")
var pool:MeshInstance3D
var ribbons:MeshInstance3D
var pool_mat:ShaderMaterial
var wisp_mat:ShaderMaterial
var ink:=ImmediateMesh.new()
var smoke:=ImmediateMesh.new()
var smoke_mesh:MeshInstance3D
var smoke_mat:ShaderMaterial
func _ready()->void:
	pool=MeshInstance3D.new();pool.name="GroundInk"
	var flat:=PlaneMesh.new();flat.size=Vector2(2.0,2.0);pool.mesh=flat
	pool.position.y=.025;pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool_mat=ShaderMaterial.new();pool_mat.shader=POOL;pool_mat.render_priority=-2;pool.material_override=pool_mat;add_child(pool)
	ribbons=MeshInstance3D.new();ribbons.name="ShadowWisps";ribbons.mesh=ink
	wisp_mat=ShaderMaterial.new();wisp_mat.shader=WISP;wisp_mat.render_priority=1;ribbons.material_override=wisp_mat
	ribbons.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(ribbons)
	smoke_mesh=MeshInstance3D.new();smoke_mesh.name="ShadowBillows";smoke_mesh.mesh=smoke;smoke_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke_mat=ShaderMaterial.new();smoke_mat.shader=BILLOW;smoke_mat.render_priority=0;smoke_mesh.material_override=smoke_mat;add_child(smoke_mesh)
	hide()

func update_shadow(amount:float,yaw:=0.)->void:
	if amount<=.001 or amount>=.999:
		hide();return
	show()
	var strength:=smoothstep(0.,.16,amount)*(1.-smoothstep(.88,1.,amount))
	pool_mat.set_shader_parameter("strength",strength);pool_mat.set_shader_parameter("progress",amount)
	_pool_on_floor(amount,yaw,strength)
	var airy:=strength*(1.-smoothstep(.69,.86,amount))
	wisp_mat.set_shader_parameter("strength",airy);wisp_mat.set_shader_parameter("progress",amount)
	smoke_mat.set_shader_parameter("strength",airy);smoke_mat.set_shader_parameter("phase",amount)
	_update_billows(amount,airy)
	ink.clear_surfaces()
	ink.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 7:
		for i in 24:
			var a:=float(i)/24.;var b:=float(i+1)/24.
			var v0:=_ribbon(strand,a,-1.,amount,strength);var v1:=_ribbon(strand,a,1.,amount,strength)
			var v2:=_ribbon(strand,b,-1.,amount,strength);var v3:=_ribbon(strand,b,1.,amount,strength)
			for row in [[v0,Vector2(a,0.)],[v1,Vector2(a,1.)],[v2,Vector2(b,0.)],[v1,Vector2(a,1.)],[v3,Vector2(b,1.)],[v2,Vector2(b,0.)]]:
				ink.surface_set_uv(row[1]);ink.surface_add_vertex(row[0])
	ink.surface_end()

func _ribbon(index:int,u:float,side:float,amount:float,strength:float)->Vector3:
	var a:=TAU*float(index)/7.+u*(1.55+float(index)*.19)+amount*2.7
	var curl:=sin(u*PI)*strength
	var r:=.22+.50*curl+.13*u*sin(a*2.0+amount*8.)
	var ribbon_strength:=strength*(1.-smoothstep(.72,.98,amount))
	var high:float=(1.38 if index==0 or index==3 else .60+.16*float(index%3))*u*ribbon_strength*(1.-.40*amount)
	var center:=Vector3(cos(a)*r,.055+high,sin(a)*r)
	var across:=Vector3(cos(a)*.73,.68,sin(a)*.73)
	var widths:=[.19,.095,.23,.12,.16,.085,.14]
	var width:float=widths[index]*curl*(.75+.25*sin(u*8.+float(index)))
	return center+across*side*width

func _pool_on_floor(amount:float,yaw:float,strength:float)->void:
	var tail:=smoothstep(.76,1.,amount)
	var dir:Vector3=-Vector3(sin(yaw),0.,cos(yaw))
	var sample:=global_position+dir*.72*tail
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(sample+Vector3.UP*.65,sample-Vector3.UP*.65,1))
	if hit.is_empty() or hit.normal.y<=.84:
		hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.65,global_position-Vector3.UP*.65,1))
	if hit.is_empty() or hit.normal.y<=.84:
		pool.hide();return
	pool.show()
	var base:Vector3=hit.position+hit.normal*.025
	var normal:Vector3=hit.normal
	var z:=dir.slide(normal).normalized()
	if z.length_squared()<.1:z=Vector3.FORWARD
	var x:=normal.cross(z).normalized()
	var spread:=.54+.47*pow(maxf(0.,sin(PI*amount)),.7)
	var across:=spread*(1.-.68*tail)
	var along:=spread*(1.+.65*sin(PI*tail))*(1.-.36*tail)
	pool.global_transform=Transform3D(Basis(x*across,normal,z*along),base)

func _update_billows(amount:float,strength:float)->void:
	smoke.clear_surfaces()
	if strength<.005:return
	smoke.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a:=float(i)*TAU/7.+amount*4.5
		var sink:=1.-smoothstep(.35,.82,amount)
		var radius:=.29+.26*sin(float(i)*1.77+amount*4.)
		var high:=.13+(.24+.22*float(i%4))*sink*strength
		var center:=Vector3(cos(a)*radius,high,sin(a)*radius)
		var size:=.22+.12*float(i%3)+.16*strength
		# Two crossed soft cards remain spatial from every local player camera.
		for plane in 2:
			var x:=Vector3(cos(a+float(plane)*PI*.5),.10,sin(a+float(plane)*PI*.5))*size
			var y:=Vector3(0.,size*.82,0.)
			var bl:=center-x-y;var br:=center+x-y;var tl:=center-x+y;var tr:=center+x+y
			for row in [[bl,Vector2(0.,1.)],[br,Vector2(1.,1.)],[tl,Vector2(0.,0.)],[br,Vector2(1.,1.)],[tr,Vector2(1.,0.)],[tl,Vector2(0.,0.)]]:
				smoke.surface_set_uv(row[1]);smoke.surface_add_vertex(row[0])
	smoke.surface_end()
