extends Node3D
## Visual-only readability: restore the existing cascade basins and
## spillways from under the rendered snow. No snow collision is modified.
var sheets: Array[MeshInstance3D] = []
var originals: Array[Material] = []
var masks: Array[ShaderMaterial] = []
var stone_beds: MeshInstance3D

const CONNECTORS := [
	Vector4(46.8,33.0,41.92,33.0), Vector4(54.3,33.0,49.0,33.0),
	Vector4(61.8,33.0,56.5,33.0), Vector4(69.3,33.0,64.0,33.0),
	Vector4(77.2,34.4,71.5,33.0),
]
const BASIN := [1.63,1.77,1.77,1.90,0.77]
const LIP := [0.75,1.20,1.30,1.30,1.40]

func install(level: Node3D) -> void:
	name = "VisibleTerraceMeltwater"
	for i in Terraces.TIERS.size():
		var tier:Array=Terraces.TIERS[i]
		var at:=Vector3((tier[0]+tier[2])*.5,tier[4],(tier[1]+tier[3])*.5)
		var span:=Vector2(tier[2]-tier[0],tier[3]-tier[1])
		for child in level.get_children():
			var sheet:=child as MeshInstance3D
			if not is_instance_valid(sheet) or not sheet.mesh is PlaneMesh:
				continue
			if not sheet.position.is_equal_approx(at) or not (sheet.mesh as PlaneMesh).size.is_equal_approx(span):
				continue
			var source:=sheet.mesh.surface_get_material(0) as ShaderMaterial
			if not source or not source.shader.code.contains("float height_at(vec2 xz, vec3 t)"):
				continue
			var variant := ShaderMaterial.new()
			var shader := Shader.new()
			var code:=source.shader.code.replace("varying vec3 world_pos;", "varying vec3 world_pos;\n"+MASK)
			code=code.replace("highp vec2 xz = world_pos.xz;", "highp vec2 xz = world_pos.xz;\n\tif (terrace_water_gap(xz)) discard;")
			code=code.replace("ALBEDO = mix(flag, snow_col, dust);", SURFACE_POWDER+"\n\tALBEDO = mix(flag, snow_col, dust);")
			shader.code=code
			variant.shader=shader
			for u in source.shader.get_shader_uniform_list():
				var key:StringName=u["name"]
				var value=source.get_shader_parameter(key)
				if value != null: variant.set_shader_parameter(key,value)
			variant.set_shader_parameter("shelf_snow_photo",preload("res://assets/shared/world_detail/snow_02_color.webp"))
			variant.set_shader_parameter("powder_normal",preload("res://assets/shared/world_detail/snow_02_normal.webp"))
			variant.set_shader_parameter("has_powder_normal",true)
			variant.set_shader_parameter("stream_axis",CONNECTORS[i])
			variant.set_shader_parameter("stream_edges", Vector2(BASIN[i],LIP[i]))
			sheets.append(sheet)
			originals.append(sheet.material_override)
			masks.append(variant)
			break
	var beds:=SurfaceTool.new();beds.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Terraces.TIERS.size():
		_bed(beds,CONNECTORS[i],float(Terraces.TIERS[i][4]),BASIN[i],LIP[i],i)
	beds.generate_normals()
	stone_beds=MeshInstance3D.new()
	stone_beds.name="WetStoneSpillwaysAndBasins"
	stone_beds.mesh=beds.commit()
	stone_beds.material_override=Mats.jade_river_slate()
	stone_beds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone_beds)
	var head:=Vector3(77.62,17.10,34.54)
	# The existing snowmelt spring is now legible as a shaded stone mouth.
	River.CULVERT.place(self,head,Vector3.LEFT,.44,"UpperSpringSeep")
	active(false)

func active(on:bool) -> void:
	for i in sheets.size(): sheets[i].material_override=masks[i] if on else originals[i]
	visible=on

static func _bed(st:SurfaceTool,line:Vector4,y:float,pool:float,lip:float,key:int)->void:
	var a:=Vector2(line.x,line.y)
	var b:=Vector2(line.z,line.w)
	var along:=(b-a).normalized()
	var across:=along.orthogonal()
	var length:=a.distance_to(b)
	const SEG:=24
	var rows:Array[PackedVector3Array]=[]
	for i in SEG+1:
		var x:=lerpf(-1.58,length,i/float(SEG))
		var p:=a+along*x
		var basin:=exp(-pow(x/1.24,2.0))
		var width:=lerpf(.65,pool,basin)
		width=lerpf(width,lip,smoothstep(length-1.1,length,x))
		width*=maxf(.12,smoothstep(-1.57,-.54,x))
		var row:=PackedVector3Array()
		for offset in [-1.,1.]:
			var j:=p+across*float(offset)*(width+.14)
			row.append(Vector3(j.x,y+.022,j.y))
		rows.append(row)
	for i in SEG:
		var a0:=rows[i]
		var b0:=rows[i+1]
		for p in [a0[0],a0[1],b0[0],a0[1],b0[1],b0[0]]:
			st.add_vertex(p)

const MASK := """
uniform sampler2D shelf_snow_photo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 stream_axis;
uniform vec2 stream_edges;
bool terrace_water_gap(vec2 p) {
	vec2 a=stream_axis.xy, b=stream_axis.zw;
	vec2 d=b-a;
	float len=length(d);
	vec2 u=d/len;
	vec2 rel=p-a;
	float x=dot(rel,u);
	float y=dot(rel,vec2(-u.y,u.x));
	float basin=exp(-pow(x/1.24,2.0));
	float width=mix(.65,stream_edges.x,basin);
	width=mix(width,stream_edges.y,smoothstep(len-1.1,len,x));
	width*=max(.12,smoothstep(-1.57,-.54,x));
	float chip=.044*sin(p.x*13.5+p.y*6.3)+.060*sin(p.y*10.2);
	return x > -1.58 && x < len+.15 && abs(y)<width+chip;
}
"""

const SURFACE_POWDER := """
	// Only installed on the five East Terrace snow sheets. Same stamps,
	// mesh heights, and meltwater discard; the surface pigment is new.
	vec2 powder_pos=vec2(.89*xz.x+.456*xz.y,.89*xz.y-.456*xz.x);
	float drift_crest=smoothstep(.24,.76,.63*vnoise(powder_pos*vec2(.26,.51))+.37*vnoise(powder_pos*.91));
	vec2 grain_uv=powder_pos*vec2(.70,.81)+vec2(drift_crest*.18,.23);
	float photo=dot(texture(shelf_snow_photo,grain_uv).rgb,vec3(.2126,.7152,.0722));
	vec2 axis_delta=stream_axis.zw-stream_axis.xy;
	vec2 axis_point=stream_axis.xy+axis_delta*clamp(dot(xz-stream_axis.xy,axis_delta)/dot(axis_delta,axis_delta),0.,1.);
	float side=length(xz-axis_point);
	float moist=(1.0-smoothstep(1.43,3.08,side+(vnoise(xz*.88)-.50)*.68))*.82;
	vec3 granular=mix(vec3(.68,.73,.80),vec3(.86,.896,.92),drift_crest)*clamp(.51+photo*.95,.65,1.04);
	granular=mix(granular,granular*vec3(.72,.78,.82),moist*.57);
	snow_col=mix(snow_col,granular*(1.0-.18*compressed)+vec3(.033)*lip,
		.86*(.82+.18*loose));
"""
