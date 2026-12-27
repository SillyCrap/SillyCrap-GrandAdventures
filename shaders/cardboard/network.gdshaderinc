// Weight arrays are exact original float32 coefficients, packed by destination
// row and groups of four input components; each row ends with its bias.
void predict_card(float features[164],vec3 ray,vec3 light,
    sampler2D g0,sampler2D g1,sampler2D g2,sampler2D g3,
    sampler2D c0,sampler2D c1,sampler2D c2,out float alpha,out float depth,out vec3 color) {
    vec4 in0[41];vec4 h0[32];vec4 h1[32];vec4 h2[24];
    for(int j=0;j<41;j++)in0[j]=vec4(features[j*4],features[j*4+1],features[j*4+2],features[j*4+3]);
    for(int o=0;o<32;o++){
        vec4 a=vec4(texelFetch(g0,ivec2(41,o*4),0).r,texelFetch(g0,ivec2(41,o*4+1),0).r,
          texelFetch(g0,ivec2(41,o*4+2),0).r,texelFetch(g0,ivec2(41,o*4+3),0).r);
        for(int j=0;j<41;j++){
            vec4 v=in0[j];
            a+=vec4(dot(v,texelFetch(g0,ivec2(j,o*4),0)),dot(v,texelFetch(g0,ivec2(j,o*4+1),0)),
            dot(v,texelFetch(g0,ivec2(j,o*4+2),0)),dot(v,texelFetch(g0,ivec2(j,o*4+3),0)));
        }
        h0[o]=max(a,vec4(0.0));
    }
    for(int o=0;o<32;o++){
        vec4 a=vec4(texelFetch(g1,ivec2(32,o*4),0).r,texelFetch(g1,ivec2(32,o*4+1),0).r,
            texelFetch(g1,ivec2(32,o*4+2),0).r,texelFetch(g1,ivec2(32,o*4+3),0).r);
        for(int j=0;j<32;j++){
            vec4 v=h0[j];
            a+=vec4(dot(v,texelFetch(g1,ivec2(j,o*4),0)),dot(v,texelFetch(g1,ivec2(j,o*4+1),0)),
            dot(v,texelFetch(g1,ivec2(j,o*4+2),0)),dot(v,texelFetch(g1,ivec2(j,o*4+3),0)));
        }
        h1[o]=max(a,vec4(0.0));
    }
    for(int o=0;o<24;o++){
        vec4 a=vec4(texelFetch(g2,ivec2(32,o*4),0).r,texelFetch(g2,ivec2(32,o*4+1),0).r,
            texelFetch(g2,ivec2(32,o*4+2),0).r,texelFetch(g2,ivec2(32,o*4+3),0).r);
        for(int j=0;j<32;j++){
            vec4 v=h1[j];
            a+=vec4(dot(v,texelFetch(g2,ivec2(j,o*4),0)),dot(v,texelFetch(g2,ivec2(j,o*4+1),0)),
            dot(v,texelFetch(g2,ivec2(j,o*4+2),0)),dot(v,texelFetch(g2,ivec2(j,o*4+3),0)));
        }
        h2[o]=max(a,vec4(0.0));
    }
    float latent[34];
    for(int o=0;o<34;o++){
        float a=texelFetch(g3,ivec2(24,o),0).r;
        for(int j=0;j<24;j++)a+=dot(h2[j],texelFetch(g3,ivec2(j,o),0));
        latent[o]=a;
    }
    alpha=1.0/(1.0+exp(-clamp(latent[0],-20.0,20.0)));
    depth=clamp(latent[1],0.0,1.0);
    vec4 in1[11];vec4 hc0[24];vec4 hc1[24];
    for(int j=0;j<8;j++)in1[j]=vec4(latent[j*4+2],latent[j*4+3],latent[j*4+4],latent[j*4+5]);
    in1[8]=vec4(light,ray.x);
    in1[9]=vec4(ray.y,ray.z,light.x*ray.x,light.y*ray.y);
    in1[10]=vec4(light.z*ray.z,0.0,0.0,0.0);
    for(int o=0;o<24;o++){
        vec4 a=vec4(texelFetch(c0,ivec2(11,o*4),0).r,texelFetch(c0,ivec2(11,o*4+1),0).r,
            texelFetch(c0,ivec2(11,o*4+2),0).r,texelFetch(c0,ivec2(11,o*4+3),0).r);
        for(int j=0;j<11;j++){
            vec4 v=in1[j];
            a+=vec4(dot(v,texelFetch(c0,ivec2(j,o*4),0)),dot(v,texelFetch(c0,ivec2(j,o*4+1),0)),
            dot(v,texelFetch(c0,ivec2(j,o*4+2),0)),dot(v,texelFetch(c0,ivec2(j,o*4+3),0)));
        }
        hc0[o]=max(a,vec4(0.0));
    }
    for(int o=0;o<24;o++){
        vec4 a=vec4(texelFetch(c1,ivec2(24,o*4),0).r,texelFetch(c1,ivec2(24,o*4+1),0).r,
            texelFetch(c1,ivec2(24,o*4+2),0).r,texelFetch(c1,ivec2(24,o*4+3),0).r);
        for(int j=0;j<24;j++){
            vec4 v=hc0[j];
            a+=vec4(dot(v,texelFetch(c1,ivec2(j,o*4),0)),dot(v,texelFetch(c1,ivec2(j,o*4+1),0)),
            dot(v,texelFetch(c1,ivec2(j,o*4+2),0)),dot(v,texelFetch(c1,ivec2(j,o*4+3),0)));
        }
        hc1[o]=max(a,vec4(0.0));
    }
    vec3 outc=vec3(texelFetch(c2,ivec2(24,0),0).r,texelFetch(c2,ivec2(24,1),0).r,texelFetch(c2,ivec2(24,2),0).r);
    for(int j=0;j<24;j++){
        vec4 v=hc1[j];
        outc+=vec3(dot(v,texelFetch(c2,ivec2(j,0),0)),dot(v,texelFetch(c2,ivec2(j,1),0)),dot(v,texelFetch(c2,ivec2(j,2),0)));
    }
    color=clamp(outc,vec3(0.0),vec3(1.0));
}
