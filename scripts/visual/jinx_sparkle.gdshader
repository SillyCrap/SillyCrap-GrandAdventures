shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
varying flat vec4 state;
void vertex(){
    state=INSTANCE_CUSTOM;
    // Quad faces the actual camera independently, including split-screen.
    float sx=length(MODEL_MATRIX[0].xyz);
    float sy=length(MODEL_MATRIX[1].xyz);
    float sz=length(MODEL_MATRIX[2].xyz);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*sx,0.),vec4(INV_VIEW_MATRIX[1].xyz*sy,0.),vec4(INV_VIEW_MATRIX[2].xyz*sz,0.),MODEL_MATRIX[3]);
}
void fragment(){
    vec2 p=UV*2.-1.;
    float a=state.z*TAU;
    p=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
    float r=length(p);
    float cross_=max(exp(-abs(p.x)*21.)*pow(max(0.,1.-abs(p.y)),2.),
                     exp(-abs(p.y)*21.)*pow(max(0.,1.-abs(p.x)),2.));
    float core=1.-smoothstep(.06,.28,r);
    float halo=(1.-smoothstep(.12,.92,r))*.27;
    float shape=max(core,cross_)+halo;
    float poof=(1.-smoothstep(.14,1.,r))*.5;
    vec3 warm=vec3(1.0,.78,.22);
    vec3 cool=vec3(.71,1.,.84);
    vec3 tint=mix(warm,cool,state.y);
    ALBEDO=mix(tint,vec3(1.,.99,.86),clamp(core+cross_*.5,0.,1.));
    EMISSION=tint*shape*.7;
    ALPHA=state.x*clamp(mix(shape,poof,state.w),0.,1.);
}
