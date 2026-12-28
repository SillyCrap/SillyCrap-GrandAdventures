shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
uniform vec4 tint : source_color=vec4(.61,.83,.79,.24);
uniform float phase=0.;
uniform float breath : hint_range(0.0,1.0)=0.;
uniform float exhaling : hint_range(0.0,1.0)=0.;
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void vertex(){VERTEX.xy*=1.+.075*breath;VERTEX.z+=.12*breath*(1.-2.*exhaling);VERTEX.x+=.05*sin(TIME*.43+phase+UV.y*4.);}
void fragment(){
 vec2 q=(UV-.5)*2.;float shape=pow(max(0.,1.-dot(q,q)),2.5);
 vec2 p=UV*vec2(4.,3.)+vec2(TIME*.045+phase,-TIME*.023);
 float cloud=texture(billow,p*.17).r*.61+texture(billow,p*.39+vec2(.63,phase*.09)).r*.39;
 ALBEDO=tint.rgb; ALPHA=shape*smoothstep(.10,.70,cloud)*tint.a*(.87+.20*breath);
}
