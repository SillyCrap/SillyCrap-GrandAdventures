const float PI_C=3.14159265358979323846;
const vec3 LOOK_C=vec3(0.0,.15,.72);
const vec3 BG_C=vec3(.12,.16,.21);
void camera_frame(vec3 cam,out vec3 f,out vec3 r,out vec3 u) {
    f=normalize(LOOK_C-cam);
    r=normalize(cross(f,vec3(0.0,0.0,1.0)));
    u=cross(r,f);
}
vec3 pixel_ray(vec3 cam,vec2 pixel,vec2 resolution) {
    vec3 f,r,u;
    camera_frame(cam,f,r,u);
    float x=((pixel.x+.5)/resolution.x-.5)*36.0/42.0;
    float y=(.5-(pixel.y+.5)/resolution.y)*36.0/42.0*resolution.y/resolution.x;
    return normalize(f+x*r+y*u);
}
vec4 screen_rect(vec3 cam,vec2 res,int k) {
    vec3 mn=box_min(k),mx=box_max(k),f,r,u;
    camera_frame(cam,f,r,u);
    vec2 lo=vec2(1e8),hi=vec2(-1e8);
    for(int i=0;i<8;i++){
        vec3 p=vec3((i&1)==0?mn.x:mx.x,(i&2)==0?mn.y:mx.y,(i&4)==0?mn.z:mx.z)-cam;
        float z=dot(p,f);
        vec2 q=vec2(res.x*(.5+dot(p,r)/z/(36.0/42.0))-.5,
            res.y*(.5-dot(p,u)/z/(36.0/42.0*res.y/res.x))-.5);
        lo=min(lo,q);hi=max(hi,q);
    }
    return vec4(lo,hi);
}
vec2 card_uv(vec3 cam,vec2 pixel,vec2 res,int k) {
    vec4 rect=screen_rect(cam,res,k);
    return (pixel-rect.xy)/max(rect.zw-rect.xy,vec2(1e-6));
}
bool inside_card(vec2 uv) {
    return all(greaterThanEqual(uv,vec2(0.0)))&&all(lessThanEqual(uv,vec2(1.0)));
}
float safe_rd(float r){return abs(r)<1e-7?(r<0.0?-1e-7:1e-7):r;}
bool box_ray(vec3 cam,vec3 ray,int k,out float en,out float ex,out vec3 ep,out vec3 xp) {
    vec3 mn=box_min(k),mx=box_max(k);
    vec3 center=(mn+mx)*.5,half_size=(mx-mn)*.5;
    vec3 orig=(cam-center)/half_size,rd=ray/half_size;
    rd=vec3(safe_rd(rd.x),safe_rd(rd.y),safe_rd(rd.z));
    vec3 a=(-vec3(1.0)-orig)/rd,b=(vec3(1.0)-orig)/rd;
    vec3 lo=min(a,b),hi=max(a,b);
    en=max(max(max(lo.x,lo.y),lo.z),0.0);
    ex=min(min(hi.x,hi.y),hi.z);
    ep=orig+rd*en;xp=orig+rd*ex;
    return ex>en;
}
vec4 card_fetch(sampler2D images,ivec2 p,int k) {
    p=clamp(p,ivec2(0),ivec2(191));
    return texelFetch(images,p+ivec2(0,k*192),0);
}
vec4 sample_card(sampler2D images,vec2 p,int k) {
    p=clamp(p,vec2(0.0),vec2(191.0));
    ivec2 i=ivec2(floor(p));vec2 f=fract(p);
    return mix(mix(card_fetch(images,i,k),card_fetch(images,i+ivec2(1,0),k),f.x),
        mix(card_fetch(images,i+ivec2(0,1),k),card_fetch(images,i+ivec2(1,1),k),f.x),f.y);
}
vec4 project_card(sampler2D images,vec3 pt,int k) {
    vec3 f=-photo_dir(k);
    vec3 r=normalize(cross(f,vec3(0.0,0.0,1.0)));
    vec3 u=cross(r,f);
    vec4 crop=photo_crop(k);
    vec2 uv=(vec2(.5+dot(pt,r)/photo_scale(k),.5-dot(pt,u)/photo_scale(k))-crop.xy)/(crop.zw-crop.xy);
    return inside_card(uv)?sample_card(images,uv*191.0,k):vec4(0.0);
}
void make_features(sampler2D images,sampler2D descriptor_tex,vec3 cam,vec3 ray,int k,vec2 uv,float en,float ex,vec3 ep,vec3 xp,bool neutral,out float f[164]) {
    float loc[9];
    loc[0]=ep.x;loc[1]=ep.y;loc[2]=ep.z;
    loc[3]=xp.x;loc[4]=xp.y;loc[5]=xp.z;
    loc[6]=ray.x;loc[7]=ray.y;loc[8]=ray.z;
    for(int j=0;j<9;j++)f[j]=loc[j];
    for(int q=0;q<3;q++){
        float omega=float(1<<q)*PI_C;
        for(int j=0;j<9;j++){
            f[9+q*18+j]=sin(loc[j]*omega);
            f[18+q*18+j]=cos(loc[j]*omega);
        }
    }
    f[63]=uv.x;f[64]=uv.y;f[65]=dot(ray,photo_dir(k));
    for(int j=66;j<164;j++)f[j]=0.0;
    if(!neutral){
        for(int j=0;j<5;j++){
            vec2 offset=vec2(0.0);
            if(j==1)offset.x=-3.0;
            if(j==2)offset.x=3.0;
            if(j==3)offset.y=-3.0;
            if(j==4)offset.y=3.0;
            vec4 col=sample_card(images,uv*191.0+offset,k);
            for(int q=0;q<4;q++)f[66+j*4+q]=col[q];
        }
        for(int j=0;j<3;j++){
            vec3 p=cam+ray*(en+(ex-en)*float(j)*.5)-photo_center(k);
            vec4 col=project_card(images,p,k);
            for(int q=0;q<4;q++)f[86+j*4+q]=col[q];
        }
        for(int j=0;j<16;j++){
            vec4 col=texelFetch(descriptor_tex,ivec2(j%4,j/4+k*4),0);
            for(int q=0;q<4;q++)f[98+j*4+q]=col[q];
        }
    }
}
