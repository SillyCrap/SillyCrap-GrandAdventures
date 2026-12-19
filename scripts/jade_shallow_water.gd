extends Node3D
## Material-only experiment: keep the existing 5 rock wakes and shape, provide
## a shallow gravel bed and localized caustics without a camera capture.
var water: MeshInstance3D
var production: ShaderMaterial
var clearwater: ShaderMaterial
var underbed: MeshInstance3D

func install(market: Node3D, terrain: Terrain) -> void:
	water = market.get_node("MarketMeltwater")
	production = water.material_override
	clearwater = production.duplicate()
	var shader := Shader.new()
	var text := production.shader.code
	if not text.contains("ALBEDO=mix(mix(base,reflected,0.14+0.50*grazing)"):
		return
	text = text.replace("render_mode cull_disabled;", "render_mode cull_disabled,blend_mix,depth_draw_never;")
	text = text.replace("float foam=clamp(wakes.y*1.14+edgeFoam,0.0,0.66);", """// Small bank eddies at the actual two seaward landing pilings.
		if (p.x > -135.0 && p.x < -128.0) {
			wakes += wake(p,vec3(-132.25,-34.02,.18),fleck)*.48;
			wakes += wake(p,vec3(-129.39,-34.06,.17),fleck)*.43;
			slope += vec2(wakes.x*.055,wakes.x*.078);
		}
		float foam=clamp(wakes.y*1.12+edgeFoam,0.0,0.68);""")
	text = text.replace("ALBEDO=mix(mix(base,reflected,0.14+0.50*grazing),vec3(0.64,0.82,0.83),foam);", """vec3 blue=mix(vec3(.039,.30,.38),vec3(.099,.43,.51),bank*.56+broad*.17);
		float crest=clamp(length(slope)*.95-.095,0.,.47);
		ALBEDO=mix(mix(blue,reflected,.11+grazing*.54+crest*.2),vec3(.77,.88,.87),foam);
		// Preserve visible stones at steep viewing angles, show primarily sky
		// near the horizon. Water fades into the built banks, not over them.
		float bank_dist=min(UV.y,1.0-UV.y);
		// Silt pockets soften the shore end of the reflection. Vary the
		// feather with the existing bank noise instead of a straight stripe.
		float coverage=smoothstep(0.012,.085+fleck*.082,bank_dist);
		ALPHA=coverage*mix(clamp(.30+grazing*.64+crest*.16,.30,.89),.89,foam);""")
	text = text.replace("ROUGHNESS=0.38+bank*0.18+foam*0.22+fleck*0.060;", "ROUGHNESS=.26+bank*.15+foam*.30+fleck*.058;")
	shader.code = text
	# Duplicating a ShaderMaterial doesn't carry old uniforms when swapping
	# the shader; copy source anchors explicitly to retain existing wakes.
	clearwater.shader = shader
	for i in 5:
		clearwater.set_shader_parameter("bow%d"%i,production.get_shader_parameter("bow%d"%i))
	underbed = MeshInstance3D.new()
	underbed.name = "JadeShallowPebbles"
	underbed.mesh = _bed(terrain)
	underbed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish := ShaderMaterial.new()
	var stone := Shader.new()
	stone.code = BED_SHADER
	finish.shader = stone
	underbed.material_override = finish
	add_child(underbed)
	active(true)

func active(enable: bool) -> void:
	water.material_override = clearwater if enable else production
	underbed.visible=enable

static func _bed(terrain: Terrain) -> ArrayMesh:
	# Reuse the existing rendered terrain cells. No second terrain build, and
	# the bed follows the exact slope even if its collision grid is coarser.
	var cells := terrain.get_node_or_null("TerrainSurfaceCells")
	var candidates := cells.get_children() if cells else terrain.get_children()
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	for candidate in candidates:
		if not candidate is MeshInstance3D or not candidate.mesh is ArrayMesh:
			continue
		var bounds: AABB = candidate.mesh.get_aabb()
		if bounds.position.x > -96.0 or bounds.end.x < -142.0 or bounds.position.z > -30.0 or bounds.end.z < -40.0:
			continue
		var src: Array = candidate.mesh.surface_get_arrays(0)
		var vert: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var norm: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var tris: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(0, tris.size(), 3):
			var point := vert[tris[i]]
			if point.x < -142.0 or point.x > -96.0 or point.z < -40.0 or point.z > -30.0:
				continue
			for j in 3:
				var k := tris[i+j]
				out.set_normal(norm[k])
				out.add_vertex(vert[k] + Vector3.UP * 0.034)
	return out.commit()


const BED_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
float h(vec2 q) {
	vec3 r=fract(vec3(q.xyx)*vec3(.1031,.1030,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}
float stone_cells(vec2 x,out float shade,out vec2 direction) {
	vec2 g=floor(x);
	float near=9., second=9.;
	shade=0.; direction=vec2(0);
	for(int j=-1;j<=1;j++) {
		for(int i=-1;i<=1;i++) {
			vec2 q=g+vec2(float(i),float(j));
			vec2 v=q+vec2(h(q),h(q+vec2(9.1,18.7)))*.74+.13-x;
			float d=dot(v,v);
			if(d<near) {second=near;near=d; shade=h(q+4.63);direction=v;}
			else second=min(d,second);
		}
	}
	return sqrt(near);
}
void vertex() { p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	float course=clamp((p.x+140.)/42.,0.,1.);
	float row=course*85.;
	float center=-33.55+.56*sin((p.x+119.)*.12)-.28*sin((p.x+119.)*.23);
	float width=1.88+.19*sin(row*.205)+.17*sin(row*.071+.7);
	float offset=p.z-center;
	if(offset<0.0) width+=2.52*smoothstep(-139.5,-134.4,p.x)*(1.-smoothstep(-132.2,-126.7,p.x));
	float depth=mix(-33.48,-32.89,course)-p.y;
	if(abs(offset)>width*.993 || depth<.042 || p.x<-139.97 || p.x>-98.04) discard;
	vec2 at=p.xz;
	float px=max(length(dFdx(at)),length(dFdy(at)));
	float shade=.5;
	vec2 bump=vec2(0.0);
	float dist=1.0;
	float detail=1.-smoothstep(.062,.22,px);
	// Avoid a continuous Voronoi pavement. Rounded pebbles sit in patches
	// of fine sand and silt; nothing forces every cell to become a stone.
	vec2 warped=vec2(at.x+at.y*.27,at.y)+vec2(.062*sin(at.y*4.56),.087*cos(at.x*4.33));
	if (detail>.01) dist=stone_cells(warped*vec2(3.7,5.45),shade,bump);
	float dapple=.48+.24*sin(at.x*.51+at.y*.37)+.22*cos(at.x*1.17-at.y*.89);
	// Long gravel tongues alternate with quiet silt. Shoreline stones
	// dissolve into the weathered bank rather than forming a crisp carpet.
	float gravel_patch=smoothstep(.31,.63,dapple + .19*sin(at.x*.34+at.y*1.12));
	float shore_taper=1.-smoothstep(width*.69,width*.99,abs(offset));
	float grain=smoothstep(.12,.28,shade);
	float rock_size=mix(.15,.39,pow(shade,.81))*mix(.68,1.11,gravel_patch);
	float contour=dist*(1.+.22*sin(atan(bump.y,bump.x)*3.+shade*8.));
	float pebble=(1.-smoothstep(rock_size-px*.58,rock_size+.046+px*.65,contour))*detail*gravel_patch*shore_taper*grain;
	float face=clamp((rock_size-contour)/max(rock_size,.12),0.,1.);
	float gravel=.5+.5*sin(at.x*96.0+sin(at.y*111.0))*cos(at.y*93.0+at.x*55.0);
	gravel=mix(.48,gravel,detail);
	vec3 clay=mix(vec3(.119,.149,.133),vec3(.275,.268,.200),clamp(dapple*.79+gravel*.15,0.,1.));
	vec3 granite=mix(vec3(.18,.22,.20),vec3(.43,.41,.32),shade);
	granite=mix(granite,vec3(.29,.40,.36),smoothstep(.82,1.,shade)*.58);
	granite*=.82+.16*face+.16*clamp((bump.x-bump.y)*.94+.5,0.,1.);
	vec3 bed=mix(clay,granite,pebble);

	// Crossing warped wavelets refract light onto the bed, not the surface.
	vec2 q=at*vec2(4.7,5.8)+vec2(TIME*.60,-TIME*.18);
	float f1=sin(q.x+.7*sin(q.y*.91)+.43*sin(q.x*.53+q.y*.74));
	float f2=sin(q.y+.85*sin(q.x*1.07)+.43*cos(q.x*.53-q.y*.79)+TIME*.26);
	float beam=max(1.-abs(f1*.65+f2*.51)*3.6,0.);
	beam=pow(beam,3.0)*(.55+.45*sin(dot(at,vec2(1.6,-1.2))+TIME*.48));
	float volume=smoothstep(.07,.29,depth)*(1.-smoothstep(1.00,1.67,depth));
	float pool=volume*(1.-smoothstep(.048,.24,px))*shore_taper;
	ALBEDO=bed;
	EMISSION=vec3(.31,.50,.42)*beam*.57*pool;
	ROUGHNESS=.81;
	SPECULAR=.16;
}
"""
