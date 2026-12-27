vec3 read_opt(sampler2D tex, ivec2 p, ivec2 dim) {
    p=clamp(p,ivec2(0),dim-1);
    vec2 a=unpack_pair(texelFetch(tex,p,0).rgb,vec2(1.0));
    float z=unpack_pair(texelFetch(tex,p+ivec2(0,dim.y),0).rgb,vec2(1.0)).x*2.0-1.0;
    return vec3(a,z);
}
vec3 coarse_at(sampler2D tex, ivec2 p){
    vec2 q=vec2(clamp(p,ivec2(0),ivec2(119,179)))*vec2(29.0/119.0,44.0/179.0);
    ivec2 ij=ivec2(floor(q)); vec2 f=fract(q);
    return mix(mix(read_opt(tex,ij,ivec2(30,45)),read_opt(tex,ij+ivec2(1,0),ivec2(30,45)),f.x),
       mix(read_opt(tex,ij+ivec2(0,1),ivec2(30,45)),read_opt(tex,ij+ivec2(1,1),ivec2(30,45)),f.x),f.y);
}
int reflect_idx(int i,int n){return i<0?-i-1:(i>=n?2*n-i-1:i);}
float gauss_weight(int i){
    // scipy gaussian_filter sigma 1.2 truncate 4 = radius 5; normalized explicitly.
    return exp(-float(i*i)/(2.0*1.2*1.2))/3.007946;
}
float kernel_weight(sampler2D tex,int i){
    return texelFetch(tex,ivec2(i%128,i/128),0).r;
}
vec2 infer_opt(sampler2D weights,float f[23],vec2 b) {
    float h1[48]; float h2[32];
    for(int k=0;k<48;k++){
        float v=kernel_weight(weights,1104+k);
        for(int j=0;j<23;j++)v+=f[j]*kernel_weight(weights,k*23+j);
        h1[k]=max(v,0.0);
    }
    for(int k=0;k<32;k++){
        float v=kernel_weight(weights,2688+k);
        for(int j=0;j<48;j++)v+=h1[j]*kernel_weight(weights,1152+k*48+j);
        h2[k]=max(v,0.0);
    }
    vec2 r=vec2(kernel_weight(weights,2784),kernel_weight(weights,2785));
    for(int j=0;j<32;j++){
        r.x+=h2[j]*kernel_weight(weights,2720+j);
        r.y+=h2[j]*kernel_weight(weights,2752+j);
    }
    vec2 p=clamp(b+r*smoothstep(.001,.025,max(b.x,f[0])),vec2(0.0),vec2(1.0));
    p.y=min(p.x,p.y);
    return p;
}
vec3 smoke_rgb(vec2 v,vec2 pixel,bool honey) {
    float x=pixel.x/119.0*2.0-1.0, y=1.0-pixel.y/179.0;
    float halo=exp(-4.0*(x*x+.48*(y-.48)*(y-.48)));
    vec3 bg=vec3(.012,.019,.028)+halo*vec3(.023,.030,.041);
    vec3 amb=honey?vec3(.28,.13,.045):vec3(.15,.18,.24);
    vec3 sun=honey?vec3(1.02,.73,.28):vec3(.78,.86,.92);
    return pow(clamp(bg*(1.0-v.x)+v.x*amb+v.y*sun,vec3(0.0),vec3(1.0)),vec3(1.0/2.2));
}
