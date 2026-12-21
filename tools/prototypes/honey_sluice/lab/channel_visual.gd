extends Node3D
## Draws the lab's sampled water as a surface separate from the conserved solver.
const SOLVER := preload("meltwater_solver.gd")
const WATER_SHADER := preload("moving_water.gdshader")
const SUBMERGED_GRAVEL := preload("submerged_gravel.gdshader")
const GATE := SOLVER.DX*.5
const X_MIN := -1.1
const X_MAX := 12.10
const ROWS := 5
const LONG := 72
var held_surface: MeshInstance3D
var reach_surface: MeshInstance3D
var crossing_surface: MeshInstance3D
var water_mat: ShaderMaterial
var bed_mat: ShaderMaterial
var water_clock := 0.0
var flows_colored := 0
var wet_reach := 0.0
var gate_sheet := false
var impact_origin:=Vector2.ZERO
var impact_age:=10.0
var impact_gain:=0.0
var update_period:=1.0/24.0
var bank_inner_extent:=1.89
var bank_outer_extent:=1.89


func build() -> void:
	water_mat=ShaderMaterial.new()
	water_mat.shader=WATER_SHADER
	held_surface=_make_surface("HeldSnowmelt")
	reach_surface=_make_surface("ContinuousDownstreamReach")
	crossing_surface=_make_surface("GateSurge")
	_build_riverbed()
	_build_bank_stones()


func _make_surface(label: String) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=ArrayMesh.new()
	node.material_override=water_mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func splash_at(hit: Vector3, strength: float) -> void:
	impact_origin=Vector2(hit.x/scale.x,hit.z)
	impact_age=0.0
	impact_gain=clampf(strength,.15,1.0)

func update(model, dt: float) -> void:
	impact_age+=dt
	water_mat.set_shader_parameter("impact_origin",impact_origin)
	water_mat.set_shader_parameter("impact_age",impact_age)
	water_mat.set_shader_parameter("impact_gain",impact_gain)
	water_clock+=dt
	if water_clock<update_period and reach_surface.mesh.get_surface_count()>0:
		return
	water_clock=0.0
	var depth_a := Vector4(model.sample(0.).y,model.sample(model.cell_span).y,
			model.sample(2.0*model.cell_span).y,model.sample(3.0*model.cell_span).y)
	var depth_b := Vector4(model.sample(4.0*model.cell_span).y,model.sample(5.0*model.cell_span).y,0.0,0.0)
	bed_mat.set_shader_parameter("depth_upper",depth_a)
	bed_mat.set_shader_parameter("depth_lower",depth_b)
	var gate_flow: float=absf(model.flow[0])
	held_surface.visible=model.volume[0]>.03
	gate_sheet=model.gate>.13 and gate_flow>.045 and model.volume[0]>.045
	crossing_surface.visible=gate_sheet
	flows_colored=0
	wet_reach=0.0
	_strip(held_surface,model,X_MIN+.02,GATE-.025,12,0,gate_flow)
	_strip(reach_surface,model,GATE+.025,X_MAX-.01,LONG,1,gate_flow)
	if gate_sheet:
		_strip(crossing_surface,model,GATE-.06,GATE+.25,8,2,gate_flow)


func _strip(node: MeshInstance3D, model, left: float, right: float, columns: int, mode: int, q: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in columns+1:
		var x:=lerpf(left,right,float(i)/columns)
		var hydraulic:=_state(model,x,mode)
		var surface_y:=hydraulic.x
		var depth:=hydraulic.y
		var current:=hydraulic.z
		if mode==1 and depth>.025:
			wet_reach=maxf(wet_reach,(x-GATE)*scale.x)
		for j in ROWS+1:
			var t:=lerpf(-1.,1.,float(j)/ROWS)
			var width:=_half_width(x,t)
			var gate_weight:=clampf(q*.68,0.,1.)*(1.0-smoothstep(.10,1.12,absf(x-GATE)))
			var edge:=absf(t)
			var taper:=smoothstep(.50,.99,edge)
			# Thin water hugs the gravel bank softly instead of exposing the
			# square cross-section. The hydraulic cell depths are not modified.
			var skim:=depth*(1.0-.28*taper)
			st.set_color(Color(skim/1.65,.5+current/5.20,edge,gate_weight))
			st.add_vertex(Vector3(x,surface_y-.009-.014*taper,t*width))
			if depth>.025 and mode==1:
				flows_colored+=1
	_index_strip(st,columns,ROWS)
	st.generate_normals()
	var mesh:=node.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays())


static func _index_strip(st: SurfaceTool, columns: int, rows: int) -> void:
	var stride:=rows+1
	for i in columns:
		for j in rows:
			var a:=i*stride+j
			st.add_index(a);st.add_index(a+stride);st.add_index(a+1)
			st.add_index(a+1);st.add_index(a+stride);st.add_index(a+stride+1)


func _state(model, x: float, mode: int) -> Vector3:
	if mode==0:
		return model.sample(0.0)
	if mode==2:
		var high: Vector3=model.sample(0.0)
		var low: Vector3=model.sample(model.cell_span)
		var t:=smoothstep(GATE-.048,GATE+.25,x)
		var head:=lerpf(high.x,low.x,t)
		return Vector3(head,lerpf(maxf(high.y,.03),maxf(low.y,.026),t),maxf(low.z,.5))
	var i:=clampi(floori((x+.5*SOLVER.DX)/SOLVER.DX),1,SOLVER.N-1)
	var a: Vector3=model.sample(i*model.cell_span)
	var offset:=x-i*SOLVER.DX
	var j:=clampi(i+(-1 if offset<0. else 1),1,SOLVER.N-1)
	var b: Vector3=model.sample(j*model.cell_span)
	# Preserve measured heads across the center of every cell. Blend the
	# narrow boundary strips to hide the computational steps.
	var buffer := .66 if minf(a.y,b.y)>.033 else .39
	var k:=.5*smoothstep(.5*SOLVER.DX-buffer,.5*SOLVER.DX,absf(offset))
	return a.lerp(b,k)


static func _half_width(x: float, side: float) -> float:
	var natural:=.047*sin(x*1.31)+.039*sin(x*.59+side*.8)+.037*sin(x*3.7+side)
	var keep_gate:=smoothstep(.24,.79,absf(x-GATE))
	return .990+natural*keep_gate


func _build_riverbed() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 10
	const LENGTH := 90
	for i in LENGTH+1:
		var x:=lerpf(X_MIN-.68,X_MAX+.68,float(i)/LENGTH)
		var at:=clampf(x/SOLVER.DX,0.,float(SOLVER.N-1))
		var k:=floori(at)
		var h:=lerpf(SOLVER.BEDS[k],SOLVER.BEDS[mini(k+1,SOLVER.N-1)],at-k)
		for j in ACROSS+1:
			var z:=lerpf(-bank_inner_extent,bank_outer_extent,float(j)/ACROSS)
			var edge:=absf(z)
			var alpine:=smoothstep(.78,1.5,edge)
			var front_gorge:=.78 if x<GATE else .46
			var y:=h-.055+front_gorge*alpine+.039*sin(x*3.41+z*2.4)*alpine
			var s:=.5+.5*sin(x*8.2+z*14.4)*cos(x*3.3-z*8.1)
			var crust:=Color("#49555a").lerp(Color("#77837c"),s*.57)
			var snow:=Color("#948f7f").lerp(Color("#dce3df"),s*.68)
			st.set_color(crust.lerp(snow,alpine*.81))
			st.add_vertex(Vector3(x,y,z))
	_index_strip(st,LENGTH,ACROSS)
	st.generate_normals()
	bed_mat=ShaderMaterial.new()
	bed_mat.shader=SUBMERGED_GRAVEL
	var land:=MeshInstance3D.new()
	land.name="UnbrokenMeltwaterGravelBed"
	land.mesh=st.commit()
	land.material_override=bed_mat
	add_child(land)


func _build_bank_stones() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=470121
	var mesh:=SphereMesh.new()
	mesh.radial_segments=6
	mesh.rings=3
	var rock:=StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo=true
	rock.roughness=.94
	mesh.material=rock
	var all:=MultiMesh.new()
	all.transform_format=MultiMesh.TRANSFORM_3D
	all.use_colors=true
	all.mesh=mesh
	all.instance_count=66
	for index in all.instance_count:
		var side:float=-1.0 if index%2==0 else 1.0
		var x:=lerpf(-1.44,12.43,float(index/2)/32.)+rng.randf_range(-.20,.20)
		var i:=clampi(roundi(x/SOLVER.DX),0,SOLVER.N-1)
		var y:float=SOLVER.BEDS[i]+(.41 if x<GATE else .22)+rng.randf_range(-.035,.10)
		var z:float=side*(1.19+rng.randf_range(-.065,.28))
		var shape:=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3(rng.randf_range(.32,.88),rng.randf_range(.32,.75),rng.randf_range(.28,.60)))
		all.set_instance_transform(index,Transform3D(shape,Vector3(x,y,z)))
		var tint:=Color("#586873").lerp(Color("#a7b1a2"),rng.randf_range(.0,.73))
		all.set_instance_color(index,tint)
	var stones:=MultiMeshInstance3D.new()
	stones.name="WeatheredBankStones"
	stones.multimesh=all
	add_child(stones)
