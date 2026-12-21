shader_type spatial;
render_mode diffuse_burley;
uniform vec4 depth_upper = vec4(0.0);
uniform vec4 depth_lower = vec4(0.0);
uniform float caustic_strength = .34;
varying vec3 local_bed;

void vertex() { local_bed=VERTEX; }

float depth_cell(int n) {
	if (n<4) return depth_upper[n];
	return depth_lower[n-4];
}

float wet_depth(float x) {
	int idx = int(clamp(floor((x+1.10)/2.20),0.0,5.0));
	float off=x-float(idx)*2.20;
	int other=clamp(idx+(off<0.0 ? -1 : 1),1,5);
	float b=idx==0 ? 0.0 : .5*smoothstep(.74,1.10,abs(off));
	return mix(depth_cell(idx),depth_cell(other),b);
}

void fragment() {
	float depth=wet_depth(local_bed.x);
	float water_line=(1.0-smoothstep(.88,1.085,abs(local_bed.z)));
	float wet=smoothstep(.012,.068,depth)*water_line;
	vec2 k=local_bed.xz*5.2;
	k += vec2(.53*sin(k.y*.83+TIME*.83),.42*sin(k.x*.67-TIME*.74));
	float a=abs(sin(k.x*.82+k.y*.79+sin(k.y*.67+TIME*.48)*.93));
	float b=abs(sin(k.x*.61-k.y+sin(k.x*.73-TIME*.56)*.82));
	float line=pow(max(0.0,1.0-min(a,b)),8.0);
	float mpp=max(length(dFdx(local_bed)),length(dFdy(local_bed)));
	float focus=wet*(1.0-smoothstep(.20,.75,depth))*
		smoothstep(.01,.09,depth)*(1.0-smoothstep(.025,.10,mpp));
	vec3 gravel=COLOR.rgb;
	vec3 underwater=gravel*vec3(.62,.78,.79);
	ALBEDO=mix(gravel,underwater,wet*.78)+vec3(.56,.86,.81)*line*focus*caustic_strength;
	ROUGHNESS=mix(.94,.71,wet);
}
