extends RefCounted
## Eligible Mats.SNOWY material families, with authored albedo + actual height + normal.
## Only explicit closed decorative rock may receive silhouette clipping; all other
## material families use ray-traced texture relief, never cut geometry or snow.
## CC0 technique reference:
## https://godotshaders.com/shader/improved-spom-with-outline-detection-and-self-shadowing/
const DEPTHS := {
    "cobbles":0.025, "planks":0.022, "rock":0.14,
    "snow":0.016, "tiles":0.044, "timber":0.022
}
# Stronger Ultra depth, in world metres; very different physical scale for
# snow grain, timber joints, cobbled paving, roof channels and rocky fissures.
const ULTRA_DEPTHS := {
    "cobbles":0.057, "planks":0.037, "rock":0.22,
    "snow":0.023, "tiles":0.072, "timber":0.037
}
const TRAVEL_LIMITS := {
    "cobbles":0.22, "planks":0.13, "rock":0.60,
    "snow":0.055, "tiles":0.21, "timber":0.13
}
const RELIEF := """
uniform int spom_quality=0;
uniform bool spom_edge_clip=false;
uniform float spom_depth_m: hint_range(0.0,0.18)=0.025;
uniform float spom_ultra_depth_m: hint_range(0.0,0.30)=0.057;
uniform float spom_ultra_travel_limit: hint_range(0.0,0.8)=0.22;
uniform float spom_edge_limit: hint_range(0.0,0.6)=0.36;
float spom_plane(highp vec2 uv,highp vec2 dx,highp vec2 dy){
    if(masonry_surface){return textureGrad(hmap,masonry_uv(uv),dx,dy).r;}
    float k=smoothstep(0.3,0.7,vn_s(uv*0.23));
    highp vec2 uv2=uv+vec2(.5,.37);
    highp vec2 dx2=dx,dy2=dy;
    if(organic){
        mat2 turn=mat2(vec2(.8,.6),vec2(-.6,.8));
        uv2=turn*uv*.71+vec2(.37,.71); dx2=turn*dx*.71;dy2=turn*dy*.71;
    }
    return mix(textureGrad(hmap,uv,dx,dy).r,textureGrad(hmap,uv2,dx2,dy2).r,k);
}
float spom_height(highp vec3 p,vec3 n,highp vec3 dx,highp vec3 dy){
    if(along_slope){
        vec3 down=roof_surface?roof_down(n):normalize(vec3(n.x,0.,n.z)+vec3(.0001));
        vec3 across=normalize(cross(vec3(0.,1.,0.),down));
        vec2 uv=vec2(dot(p,across),dot(p,down)+p.y)*scale;
        vec2 ux=vec2(dot(dx,across),dot(dx,down)+dx.y)*scale;
        vec2 uy=vec2(dot(dy,across),dot(dy,down)+dy.y)*scale;
        return textureGrad(hmap,uv,ux,uy).r;
    }
    vec3 w=pow(abs(n),vec3(4.)); w/=max(w.x+w.y+w.z,.0001);
    return spom_plane(p.zy*scale,dx.zy*scale,dy.zy*scale)*w.x+
        spom_plane(p.xz*scale,dx.xz*scale,dy.xz*scale)*w.y+
        spom_plane(p.xy*scale,dx.xy*scale,dy.xy*scale)*w.z;
}
highp vec3 spom_ray(highp vec3 p,vec3 n,vec3 v,float facing,float strength,
                  highp vec3 dx,highp vec3 dy,float height0){
    int cap=spom_quality==2?18:8;
    int steps_count=int(mix(float(cap),4.,facing));
    bool stronger=spom_quality==2;
    float depth=stronger?spom_ultra_depth_m:spom_depth_m;
    vec3 travel=(v-n*facing)*(depth/max(facing,stronger?.22:.28));
    if(stronger){
        // Cap displacement in world metres per physical material and retain
        // at most .35 texture-repeat shift on very densely tiled surfaces.
        float limit=min(spom_ultra_travel_limit,.35/max(scale,.05));
        travel*=min(1.0,limit/max(length(travel),.0001));
        travel*=mix(.73,1.,smoothstep(.025,.12,facing));
    }
    float inc=1./float(steps_count);
    float prev=1.-height0;
    float hit=0.;
    for(int i=1;i<=18;i++){
        if(i>steps_count||prev<=0.){break;}
        float d=float(i)*inc;
        float next=1.-spom_height(p-travel*d,n,dx,dy)-d;
        hit=d;
        if(next<=0.){
            hit=d-inc+inc*clamp(prev/max(prev-next,.0001),0.,1.);
            break;
        }
        prev=next;
    }
    return p-travel*hit*strength;
}
"""
const COLOR_ANCHOR := "vec3 col = col_at(sp, nrm);"
const EDGE_ANCHOR := "cover *= 1.0-water_wear;"
const RAY_INJECT := """
    // For Standard/unsupported rendering the old baseline sp remains exact;
    // blend from it at the edge of the distance/footprint gate.
    highp vec3 spom_p=organic?wr_warp(wpos*.82)/.82:wpos;
    highp vec3 spom_dx=dFdx(spom_p),spom_dy=dFdy(spom_p);
    float spom_footprint=max(length(dFdx(wpos)),length(dFdy(wpos)));
    vec3 spom_view=normalize(CAMERA_POSITION_WORLD-wpos);
    float spom_facing=clamp(dot(nrm,spom_view),0.,1.);
    float spom_curvature=length(fwidth(normalize(wnorm)))/max(length(fwidth(wpos)),.001);
    float spom_strength=(1.-smoothstep(9.,24.,distance(CAMERA_POSITION_WORLD,wpos)))*
        (1.-smoothstep(.035,.125,spom_footprint));
    bool spom_active=spom_quality>0&&has_hmap&&has_normal_map&&!handheld_materials&&
        spom_strength>.005;
    float spom_height0=1.;
    if(spom_active){
        spom_height0=spom_height(spom_p,nrm,spom_dx,spom_dy);
        highp vec3 relief_sp=spom_ray(spom_p,nrm,spom_view,spom_facing,1.,spom_dx,spom_dy,spom_height0);
        sp=mix(sp,relief_sp,spom_strength);
    }
"""
const EDGE_INJECT := """
    if(spom_active&&spom_edge_clip&&organic&&cover<.025){
        float grazing=1.-smoothstep(.025,.17,spom_facing);
        float curved=smoothstep(.12,.90,spom_curvature);
        float edge_limit=spom_quality==2?min(spom_edge_limit*1.30,0.48):spom_edge_limit;
        float threshold=edge_limit*grazing*curved*spom_strength;
        if(spom_height0<threshold){discard;}
    }
"""

static func family(material: ShaderMaterial) -> String:
    if material==null or material.shader==null:
        return ""
    var texture=material.get_shader_parameter("tex")
    if not texture is Texture2D or material.get_shader_parameter("has_hmap") != true or material.get_shader_parameter("has_normal_map") != true:
        return ""
    var path:String=texture.resource_path
    if not path.begins_with("res://assets/textures/painted/"):
        return ""
    var name=path.get_file().get_basename()
    return name if DEPTHS.has(name) else ""

static func capable_renderer()->bool:
    # Same hardware classification used by GameGraphics, without circular class dependency.
    return RenderingServer.get_current_rendering_method()==&"forward_plus" and not (OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web") or OS.get_environment("SteamDeck")=="1")

static func quality_policy(quality:int,renderer:String,handheld:bool,light_materials:bool=false) -> int:
    return clampi(quality,0,2) if renderer=="forward_plus" and not handheld and not light_materials else 0

static func build_shader(base:Shader,silhouette:bool=false,global_quality:bool=false) -> Shader:
    if base==null:
        return null
    var src=base.code
    if src.count("void fragment() {")!=1 or src.count(COLOR_ANCHOR)!=1 or src.count(EDGE_ANCHOR)!=1:
        return null
    var shader=Shader.new()
    var variant=src.replace("void fragment() {",RELIEF+"\nvoid fragment() {").replace(COLOR_ANCHOR,RAY_INJECT+COLOR_ANCHOR)
    if silhouette:
        variant=variant.replace(EDGE_ANCHOR,EDGE_ANCHOR+EDGE_INJECT)
    if global_quality:
        variant=variant.replace("spom_quality","stiffles_spom_quality").replace("uniform int stiffles_spom_quality=0;","global uniform int stiffles_spom_quality;")
    shader.code=variant
    shader.set_meta("spom_silhouette",silhouette)
    shader.set_meta("spom_global",global_quality)
    return shader

## Cache shared_shader once per original shader (e.g. Mats._cached on its
## existing locked resource cache); no shader allocation per mesh instance.
## Call on a material that already has all original parameter values.
static func make_variant(base:ShaderMaterial,quality:int,closed_decorative_rock:bool=false,shared_shader:Shader=null,global_quality:bool=false)->ShaderMaterial:
    var name=family(base)
    if quality<=0 or name.is_empty():
        return base
    var silhouette=name=="rock" and closed_decorative_rock
    if shared_shader==null or bool(shared_shader.get_meta("spom_silhouette",false))!=silhouette or bool(shared_shader.get_meta("spom_global",false))!=global_quality:
        shared_shader=build_shader(base.shader,silhouette,global_quality)
    if shared_shader==null:
        return base
    var mat:=base.duplicate() as ShaderMaterial
    mat.shader=shared_shader
    for property in base.shader.get_shader_uniform_list():
        mat.set_shader_parameter(property.name,base.get_shader_parameter(property.name))
    if not global_quality: mat.set_shader_parameter("spom_quality",clampi(quality,1,2))
    mat.set_shader_parameter("spom_depth_m",DEPTHS[name])
    mat.set_shader_parameter("spom_ultra_depth_m",ULTRA_DEPTHS[name])
    mat.set_shader_parameter("spom_ultra_travel_limit",TRAVEL_LIMITS[name])
    mat.set_shader_parameter("spom_edge_clip",name=="rock" and closed_decorative_rock)
    return mat
