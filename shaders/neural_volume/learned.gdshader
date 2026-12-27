shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
#include "res://shaders/neural_volume/reconstruct.gdshaderinc"
uniform sampler2D coarse_tex : filter_nearest, repeat_disable;
uniform sampler2D sparse_tex : filter_nearest, repeat_disable;
uniform sampler2D gaussian_tex : filter_nearest, repeat_disable;
uniform sampler2D weights : filter_nearest, repeat_disable;
uniform sampler3D noise_tex : filter_linear, repeat_enable;
uniform float t;
uniform float wind;
uniform float angle;
uniform float seed;
uniform int light_side;
uniform bool honey;
uniform int debug_component = -1;
void fragment(){
    ivec2 p=ivec2(UV*vec2(120.0,180.0));
    vec3 c=coarse_at(coarse_tex,p),s=read_opt(sparse_tex,p,ivec2(120,180));
    vec3 dy=(coarse_at(coarse_tex,p+ivec2(0,1))-coarse_at(coarse_tex,p-ivec2(0,1)))*(p.y==0||p.y==179?1.0:.5);
    vec3 dx=(coarse_at(coarse_tex,p+ivec2(1,0))-coarse_at(coarse_tex,p-ivec2(1,0)))*(p.x==0||p.x==119?1.0:.5);
    float blur=unpack_pair(texelFetch(gaussian_tex,p,0).rgb,vec2(1.0)).x;
    float x=-1.22+2.44*float(p.x)/119.0,y=3.65-3.625*float(p.y)/179.0,z=c.z*1.18;
    float cx=cos(angle)*x+sin(angle)*z,cz=-sin(angle)*x+cos(angle)*z;
    vec3 pt=vec3(cx-wind*t*.13,y-.53*t,cz);
    float n2=field_noise(noise_tex,pt,5.7,seed+6.0);
    float n3=field_noise(noise_tex,pt,11.5,seed+7.0);
    float n4=field_noise(noise_tex,pt,22.7,seed+5.0);
    float f[23];
    f[0]=c.x;f[1]=c.y;f[2]=c.z;f[3]=s.x;f[4]=s.y;f[5]=s.z;f[6]=s.x-c.x;f[7]=s.y-c.y;
    f[8]=dy.x*8.0;f[9]=dx.x*8.0;f[10]=dy.y*8.0;f[11]=dx.y*8.0;f[12]=blur-c.x;
    f[13]=y/3.65;f[14]=x/1.22;f[15]=float(light_side);f[16]=wind;f[17]=honey?1.0:0.0;
    f[18]=n2;f[19]=n3;f[20]=n4;f[21]=c.x*n3;f[22]=c.x*n4;
    if(debug_component>=0){
        // Diagnostic only: encode individual feature to range [-2,2].
        COLOR=vec4(pack_pair(vec2((f[debug_component]+2.0)/4.0,0.0),vec2(1.0)),1.0);
    }else{
        vec2 pred=infer_opt(weights,f,s.xy);
        COLOR=vec4(pack_pair(pred,vec2(1.0)),1.0);
    }
}
