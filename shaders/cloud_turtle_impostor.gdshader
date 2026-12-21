shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled, fog_disabled;

uniform sampler2D frame_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fog_air : source_color = vec3(.60,.69,.80);
uniform vec3 sunlight = vec3(-.53,.72,-.44);
uniform float bank_y = 53.5;
uniform vec3 vista_origin;
uniform float body_lean = 0.0;
uniform float breathing = 1.0;

varying vec3 p_world;
varying float frame_angle;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 bearing = normalize((CAMERA_POSITION_WORLD-center).xz+vec2(.00001,0.0));
	vec3 face = vec3(bearing.x,0.0,bearing.y);
	vec3 right = vec3(bearing.y,0.0,-bearing.x);
	vec3 body_x = normalize(MODEL_MATRIX[0].xyz);
	vec3 body_z = normalize(MODEL_MATRIX[2].xyz);
	// Baked source faces -Z; the actor's path-facing axis remains +Z.
	frame_angle = (atan(dot(face,body_x),dot(face,body_z)) + PI) * (8.0/TAU);
	float c=cos(body_lean);
	float s=sin(body_lean);
	vec2 pose=vec2(c*VERTEX.x-s*VERTEX.y,s*VERTEX.x+c*VERTEX.y*breathing);
	p_world=center+right*pose.x*length(MODEL_MATRIX[0].xyz)+vec3(0.0,1.0,0.0)*pose.y*length(MODEL_MATRIX[1].xyz);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p_world,1.0);
}

vec4 angle_frame(vec2 uv,float index) {
	float wrapped=mod(index,8.0);
	vec2 cell=vec2(mod(wrapped,4.0),floor(wrapped*.25));
	return texture(frame_atlas,(uv+cell)*vec2(.25,.5));
}

void fragment() {
	float approach=distance(CAMERA_POSITION_WORLD.xz,vista_origin.xz);
	float view_gate=(1.0-smoothstep(25.0,30.0,approach)) *
		smoothstep(109.0,113.0,CAMERA_POSITION_WORLD.y) *
		(1.0-smoothstep(130.0,140.0,CAMERA_POSITION_WORLD.y));
	if (view_gate<.005) { discard; }
	// Select a full-opacity contour rather than stacking transparent
	// silhouettes. Blend pigment only where both neighboring views have
	// a solid shell, so a yaw change never thins or doubles the turtle.
	float frame=floor(frame_angle);
	float between=fract(frame_angle);
	vec4 first=angle_frame(UV,frame);
	vec4 second=angle_frame(UV,frame+1.0);
	float side=step(.5,between);
	vec4 art=mix(first,second,side);
	float crossing=smoothstep(.38,.62,between);
	float same_silhouette=smoothstep(.72,.96,min(first.a,second.a));
	art.rgb=mix(art.rgb,mix(first.rgb,second.rgb,crossing),same_silhouette);
	if (art.a<.015) { discard; }
	// Cloud veil occludes the belly and feet, never the opaque shell.
	float fringe=sin(dot(p_world.xz,vec2(.127,.091))+TIME*.18)*.85+
		sin(dot(p_world.xz,vec2(-.061,.150))-TIME*.13)*.70;
	float skirt=smoothstep(-1.9,3.5,p_world.y-bank_y+fringe);
	float range=distance(p_world,CAMERA_POSITION_WORLD);
	float mist=clamp(.10+(1.0-exp(-range*.00087))*.71,0.0,.64);
	float dusk=1.0-smoothstep(.025,.24,sunlight.y);
	vec3 pigment=art.rgb*mix(vec3(.92,.95,.98),vec3(.61,.43,.50),dusk);
	ALBEDO=mix(pigment,fog_air,mist);
	ALPHA=art.a*skirt*view_gate;
	if (ALPHA<.018) { discard; }
}
