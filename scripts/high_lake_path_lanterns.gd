extends Node3D
const LAND:=preload("res://scripts/high_lake_landform.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const SOUTH_WET:=preload("res://scripts/high_lake_south_wet_plan.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const LANTERN:=preload("res://scripts/props/lantern.gd")
const DUSK:=preload("res://scripts/visual/dusk_spill.gd")

func build(terrain) -> Node3D:
	name="SnowyBridgePathLanterns"
	var frame:=PAINT.new()
	var random:=RandomNumberGenerator.new()
	random.seed=77813
	var drift:=SurfaceTool.new()
	drift.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sites:Array[Vector3]=[]
	_lighting_sites(sites,LAND.SOUTH_PATH.slice(0,2),[-1.0],4.32)
	_lighting_sites(sites,MARKET.SOUTH_JOIN[0],[-1.,1.,-1.,-1.,1.],3.35)
	_lighting_sites(sites,LAND.NORTH_PATH.slice(4,8),[1.,-1.,1.],4.10)
	var first_market:=sites.size()
	for i in range(0,8):
		var row:Array=MARKET.MARKET_ROWS[i]
		var near:Vector3=MARKET.front(i)
		var tangent:=Basis(Vector3.UP,float(row[1])).x
		var ac:=near+tangent*(2.24 if i%2==0 else -2.18)
		sites.append(ac+Basis(Vector3.UP,float(row[1])).z*.85)
	var built:=0
	for i in sites.size():
		var at:=sites[i]
		var p:=Vector2(at.x,at.z)
		var wet_entry:=SOUTH_WET.profile(p)
		# The tunnel carries its own sheltered warm lamps. Do not leave
		# open-air posts buried inside the new mountain above it.
		if i<first_market and SOUTH_WET.BOUNDS.has_point(p) and wet_entry.x<8.0 and wet_entry.z>.05 and wet_entry.z<.95:continue
		if LAND.lake_r(p)<1.0 or LAND.sample(p,LAND.FLOW).x<4.8:continue
		at.y=terrain.land_face_y(at.x,at.z)
		var toward:=_facing_path(p)
		if i>=first_market:
			var row:Array=MARKET.MARKET_ROWS[i-first_market]
			toward=Basis(Vector3.UP,float(row[1])).z
		var y:=2.55+random.randf_range(-.19,.15)
		_post(frame,at,toward,y)
		var lamp:=LANTERN.new().build(at+toward*.74+Vector3.UP*(y-.13),.41,i%2==0)
		lamp.name="MarketTrailLantern%02d"%i
		add_child(lamp)
		if lamp.lamp:
			lamp.lamp.shadow_enabled=false
			lamp.lamp.omni_range=4.45
			lamp.lamp.omni_attenuation=1.55
			DUSK.tag(lamp.lamp,.115,.96,4.45)
		for n in 3:
			var pos:=p-Vector2(toward.x,toward.z)*(1.08+n*.81)+Vector2(toward.z,-toward.x)*random.randf_range(-1.55,1.55)
			if LAND.footway(pos).x<2.8 or LAND.lake_r(pos)<1.02:continue
			if LAND.sample(pos,LAND.FLOW).x<5.2:continue
			_drift(drift,terrain,pos,Vector2(random.randf_range(.78,1.31),random.randf_range(.43,.84)),
				random.randf_range(.21,.53),float(i+n))
		built+=1
	frame.install(self,"SnowCappedLanternPosts",_post_finish(),true)
	var powder:=MeshInstance3D.new()
	powder.name="DriftedSnowAtThePathEdges"
	drift.generate_normals()
	powder.mesh=drift.commit()
	powder.material_override=Mats.world_powder_shell()
	powder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(powder)
	set_meta("path_lantern_count",built)
	return self

# Keep the hand-painted palette, but give the timber and stone visible
# grain and weathering instead of flat blocks. Existing native textures
# are shared with the market and rail, with no extra overlay meshes.
func _post_finish()->ShaderMaterial:
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code=POST_FINISH
	material.shader=shader
	material.set_shader_parameter("timber",Mats.wood_texture())
	material.set_shader_parameter("stone",Mats.stone_texture())
	return material

const POST_FINISH:="""
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 weights=pow(abs(wn),vec3(3.0));
	weights/=max(.001,dot(weights,vec3(1.0)));
	vec3 palette=COLOR.rgb;
	float wood=smoothstep(.035,.12,palette.r-palette.b)*smoothstep(.24,.44,palette.r);
	float capped=smoothstep(.62,.88,min(palette.r,min(palette.g,palette.b)));
	vec3 scan=texture(timber,vec2(wp.z*2.7,wp.y*.72)).rgb*weights.x+
		texture(timber,wp.xz*1.8).rgb*weights.y+
		texture(timber,vec2(wp.x*2.7,wp.y*.72)).rgb*weights.z;
	vec3 masonry=texture(stone,wp.zy*1.4).rgb*weights.x+
		texture(stone,wp.xz*1.4).rgb*weights.y+
		texture(stone,wp.xy*1.4).rgb*weights.z;
	vec3 texture_color=mix(masonry,scan,wood);
	ALBEDO=mix(palette,mix(palette*.58,texture_color*.94,.58),.68*(1.0-capped));
	ROUGHNESS=.87;
	SPECULAR=.21;
}
"""

func _lighting_sites(sites:Array[Vector3],path:Array,signs:Array,side_offset:float) -> void:
	for i in path.size()-1:
		var a:Vector3=path[i];var b:Vector3=path[i+1]
		var direction:=(b-a).slide(Vector3.UP).normalized()
		sites.append(a.lerp(b,.5)+Vector3.UP.cross(direction)*side_offset*float(signs[i%signs.size()]))

func _facing_path(at:Vector2) -> Vector3:
	var best:=INF
	var goal:=at+Vector2.RIGHT
	for path:Array in [LAND.SOUTH_PATH.slice(0,2),MARKET.SOUTH_JOIN[0],LAND.NORTH_PATH.slice(4,8)]:
		for i in path.size()-1:
			var a:Vector3=path[i];var b:Vector3=path[i+1]
			var found:=Geometry2D.get_closest_point_to_segment(at,Vector2(a.x,a.z),Vector2(b.x,b.z))
			if at.distance_squared_to(found)<best:
				best=at.distance_squared_to(found);goal=found
	return Vector3(goal.x-at.x,0.,goal.y-at.y).normalized()

func _post(frame,at:Vector3,toward:Vector3,h:float) -> void:
	var timber:=Color("#574031");var dark:=Color("#382b26");var rim:=Color("#dedfe2")
	var base:=at-Vector3.UP*.12
	var up:=at+Vector3.UP*h
	frame.box(at+Vector3.UP*.13,Vector3(.51,.47,.51),Color("#625d57"))
	frame.box(at+Vector3.UP*.36,Vector3(.45,.055,.42),rim)
	frame.beam(base,up,.18,.19,timber)
	frame.beam(up+toward*-.14,up+toward*.91,.17,.21,timber)
	frame.beam(up-Vector3.UP*.71,up+toward*.51,.118,.14,dark)
	frame.beam(up+Vector3.UP*.10-toward*.13,up+Vector3.UP*.10+toward*.90,.13,.062,rim)
	# Recessed bronze plates, timber pegs and a curved hanging hook make
	# the post read as joinery; all detail remains batched and non-solid.
	var side:=toward.cross(Vector3.UP).normalized()
	for wall:float in [-1.,1.]:
		var plate:=up-Vector3.UP*.28+toward*.022+side*.103*wall
		frame.box(plate,Vector3(.115,.34,.08),Color("#846441"),Basis.looking_at(toward))
		for peg:float in [-.09,.09]:
			frame.box(plate+Vector3.UP*peg+side*.02*wall,Vector3(.043,.054,.046),Color("#5b4736"))
	var hook:=up+toward*.74
	frame.beam(hook+Vector3.UP*.10,hook-Vector3.UP*.14,.055,.052,Color("#534535"))
	frame.box(up+Vector3.UP*.16,Vector3(.21,.067,.20),rim)

func _drift(st:SurfaceTool,terrain,center:Vector2,radii:Vector2,height:float,phase:float) -> void:
	const EDGE:=11
	const RINGS:=4
	var q:=PackedVector3Array()
	for j in RINGS+1:
		var r:=float(j)/RINGS
		for i in EDGE:
			var a:=TAU*float(i)/EDGE
			var outline:=1.+.13*sin(a*3.+phase)+.055*cos(a*5.-phase)
			var p:=center+Vector2(cos(a),sin(a))*radii*r*outline
			var extra:=height*(1.-smoothstep(.06,1.,r))*(.85+.16*sin(a+phase)*r)
			q.append(Vector3(p.x,terrain.land_face_y(p.x,p.y)+extra-.028,p.y))
	for j in RINGS:
		for i in EDGE:
			var lo:=j*EDGE+i
			var hi:=j*EDGE+(i+1)%EDGE
			for k in [lo,lo+EDGE,hi,hi,lo+EDGE,hi+EDGE]:
				var p:=q[k]
				st.set_uv(Vector2(p.x,p.z)*.51)
				st.add_vertex(p)
