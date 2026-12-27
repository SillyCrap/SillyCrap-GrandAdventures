shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/cardboard/metadata.gdshaderinc"
#include "res://shaders/cardboard/geometry.gdshaderinc"
#include "res://shaders/cardboard/network.gdshaderinc"
uniform sampler2D images : filter_nearest, repeat_disable;
uniform sampler2D descriptor_tex : filter_nearest, repeat_disable;
uniform sampler2D g0 : filter_nearest, repeat_disable;
uniform sampler2D g1 : filter_nearest, repeat_disable;
uniform sampler2D g2 : filter_nearest, repeat_disable;
uniform sampler2D g3 : filter_nearest, repeat_disable;
uniform sampler2D c0 : filter_nearest, repeat_disable;
uniform sampler2D c1 : filter_nearest, repeat_disable;
uniform sampler2D c2 : filter_nearest, repeat_disable;
uniform vec3 camera;
uniform vec3 light;
uniform vec2 resolution=vec2(192.0,120.0);
uniform int mode=0; // Original raw source picture cards, 1 learned, 2 neutralized photo.
uniform int debug_feature_group=-1;
uniform int debug_asset=0;
void fragment(){
    vec2 p=floor(UV*resolution);
    vec3 ray=pixel_ray(camera,p,resolution);
    vec3 outc=BG_C;float closest=1e20;
    if(debug_feature_group>=0){
        vec2 q=card_uv(camera,p,resolution,debug_asset);
        float en,ex;vec3 ep,xp;
        bool hit=box_ray(camera,ray,debug_asset,en,ex,ep,xp)&&inside_card(q);
        vec4 value=vec4(0.0);
        if(hit){
            float features[164];
            make_features(images,descriptor_tex,camera,ray,debug_asset,q,en,ex,ep,xp,mode==2,features);
            int j=debug_feature_group*4;
            value=vec4(features[j],features[j+1],features[j+2],features[j+3]);
        }
        COLOR=value;
    }else{
        for(int k=0;k<3;k++){
            vec2 q=card_uv(camera,p,resolution,k);
            if(!inside_card(q))continue;
            if(mode==0){
                vec4 photo=sample_card(images,q*191.0,k);
                float d=length((box_min(k)+box_max(k))*.5-camera);
                if(photo.a>.35&&d<closest){outc=photo.rgb;closest=d;}
            }else{
                float en,ex;vec3 ep,xp;
                if(!box_ray(camera,ray,k,en,ex,ep,xp))continue;
                float features[164];
                make_features(images,descriptor_tex,camera,ray,k,q,en,ex,ep,xp,mode==2,features);
                float alpha,depth;vec3 col;
                predict_card(features,ray,light,g0,g1,g2,g3,c0,c1,c2,alpha,depth,col);
                float d=en+depth*(ex-en);
                if(alpha>.5&&d<closest){outc=col;closest=d;}
            }
        }
        COLOR=vec4(outc,1.0);
    }
}
