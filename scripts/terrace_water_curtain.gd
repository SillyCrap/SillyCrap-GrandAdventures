extends RefCounted
## One suspended meltwater finish for the four pool falls and lower drain.
var curtains: Array[MeshInstance3D] = []
var previous: Array[Material] = []
var finish: ShaderMaterial

func install(terraces: Terraces) -> void:
	var shader:=Shader.new()
	shader.code=FINISH
	finish=ShaderMaterial.new()
	finish.shader=shader
	for fall in terraces.falls:
		var curtain:=fall.get_child(0) as MeshInstance3D
		if not curtain or curtain.material_override != terraces._fall_material(): continue
		var receiver:Vector3=fall.get_meta("water_receiver")
		curtain.set_instance_shader_parameter("uv_span", maxf(.2,(fall.position.y-receiver.y+.053)*.25))
		curtain.set_instance_shader_parameter("fall_phase",fall.position.x*.173)
		curtain.set_instance_shader_parameter("pool_impact",fall.has_node("CascadeCatchpool"))
		curtains.append(curtain)
		previous.append(curtain.material_override)

func active(on:bool)->void:
	for i in curtains.size():
		curtains[i].material_override=finish if on else previous[i]

const FINISH := """
shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never;
instance uniform float uv_span = .88;
instance uniform float fall_phase = 0.;
instance uniform bool pool_impact = true;
float hash(vec2 p) {
	vec3 r=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}
float n(vec2 p) {
	vec2 i=floor(p),a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),a.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),a.x),a.y);
}
void fragment() {
	float y=clamp(UV.y/max(uv_span,.2),0.,1.);
	// Approximate ballistic travel time from lip: the same pulse moves
	// through more vertical distance each frame as it falls.
	float adv=sqrt(y+.045)*4.2-TIME*3.12+fall_phase;
	float w=.68*sin(6.7*y+UV.x*9.+fall_phase)+.28*sin(TIME*1.9+UV.x*14.+y*3.0);
	// A slow neck curves the width of ribbons without moving the fall mesh.
	float band = UV.x*7.5 + fall_phase*.24;
	float meander = (n(vec2(band, adv*.35))-.5);
	float sweep = sin(UV.x*12.1+fall_phase+y*3.5+TIME*.49);
	float lane=UV.x*28.+w*smoothstep(.04,.51,y)+meander*2.4+sweep*.55;
	float rate = .87 + .28*n(vec2(band,9.7+fall_phase));
	float run=adv*rate + n(vec2(band*1.7,24.3))*1.8;
	float strand=n(vec2(lane,run));
	float beads=n(vec2(UV.x*67.+w,adv*2.7));
	float thick=n(vec2(UV.x*11.+fall_phase,adv*.88));
	float split=smoothstep(.28,.88,y);
	float streak=mix(strand,strand*.58+beads*.42,split);
	float detail=1.-smoothstep(.18,.72,max(fwidth(lane),fwidth(run)));
	float gap=smoothstep(.28,.67,mix(thick,streak,detail)+thick*.13);
	// Retain the upper lip and foot. In between, sheeting coalesces into
	// broad shoulders, thinner strips and short irregular see-through breaks.
	float segmented = smoothstep(.12,.31,y)*(1.-smoothstep(.72,.94,y));
	float cluster = n(vec2(UV.x*9.4+sweep*.28+fall_phase,run*.54));
	float break_pulse = smoothstep(.44,.78,n(vec2(lane*.48+31.3,run*.96)));
	float cut = segmented*break_pulse*(1.-smoothstep(.28,.49,cluster));
	float shoulder = segmented*smoothstep(.46,.75,cluster);
	float foam=smoothstep(.32,.96,y)*smoothstep(.35,.77,streak*.79+beads*.33);
	float spray=smoothstep(.71,.99,y)*(.19+.35*thick)*(pool_impact?1.:.67);
	float lip_crest=pow(beads,6.)*(1.-smoothstep(0.,.29,y));
	float froth=clamp(foam*.86+spray+shoulder*.12,0.,1.);
	vec3 core=mix(vec3(.047,.263,.301),vec3(.42,.64,.69),streak*.62+lip_crest*.32);
	vec3 air=mix(vec3(.53,.72,.77),vec3(.89,.95,.97),.33+.59*beads*detail);
	ALBEDO=mix(core,air,froth);
	EMISSION=ALBEDO*(.14+.22*froth);
	ROUGHNESS=mix(.27,.64,froth);
	SPECULAR=mix(.53,.26,froth);
	float edge=smoothstep(0.,.106+y*.046,min(UV.x,1.-UV.x)+w*.025*y);
	ALPHA=edge*clamp(.37+.39*gap-.16*split+spray*.41+shoulder*.126-cut*.30,.17,.94);
}
"""
