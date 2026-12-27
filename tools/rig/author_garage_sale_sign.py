"""Original 3D hand-painted Garage Sale vendor sign.
blender -b --python author_garage_sale_sign.py -- /absolute/path/to/assets/models/cosmetics
Blender Z up / -Y forward -> glTF/Godot +Y up / +Z front.
The artwork is entirely author-generated. Actual wanted notice mounts separately.
"""
import bpy, math, sys
import numpy as np
from pathlib import Path
from mathutils import Vector
from math import pi,sin,cos
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv else Path.cwd()
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, col, rough=.67, metal=0):
    m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*col,1)
    b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*col,1)
    b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    return m

def packed_image(name, rgb, noncolor=False):
    n,m=rgb.shape[:2]
    if rgb.ndim==2: rgb=np.repeat(rgb[...,None],3,axis=2)
    rgba=np.concatenate((np.clip(rgb,0,1),np.ones((n,m,1),dtype=np.float32)),axis=2)
    img=bpy.data.images.new(name,width=m,height=n,alpha=True,float_buffer=False)
    if noncolor: img.colorspace_settings.name='Non-Color'
    img.pixels.foreach_set(rgba.astype(np.float32).flatten());img.update();img.pack()
    return img

def texture_node(m,image):
    node=m.node_tree.nodes.new('ShaderNodeTexImage');node.image=image
    return node

def textured_material(name, rgb, rough, height, metallic, fallback, strength=.65):
    m=mat(name,fallback,.69,metallic);p=m.node_tree.nodes.get('Principled BSDF')
    color=texture_node(m,packed_image(name+' PBR color',rgb))
    r=texture_node(m,packed_image(name+' PBR roughness',rough,True))
    m.node_tree.links.new(color.outputs['Color'],p.inputs['Base Color']);m.node_tree.links.new(r.outputs['Color'],p.inputs['Roughness'])
    # Measured stylized height gradient -> tangent-space normal; glTF keeps actual normal map.
    gy,gx=np.gradient(height)
    nx=-gx*strength;ny=-gy*strength;nz=np.ones_like(nx)
    normal=np.stack((nx,ny,nz),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    tex=texture_node(m,packed_image(name+' PBR normal',(normal+1)*.5,True))
    b=m.node_tree.nodes.new('ShaderNodeNormalMap');b.inputs['Strength'].default_value=.85
    m.node_tree.links.new(tex.outputs['Color'],b.inputs['Color']);m.node_tree.links.new(b.outputs['Normal'],p.inputs['Normal'])
    return m

def original_wood(name,paint=False):
    # Original tight cedar fiber and irregular lengthwise split pattern; knots locally bend the grain.
    # Three packed PBR maps per material. No stock photo or runtime shader.
    n=512;rng=np.random.default_rng(18317 if not paint else 79313)
    u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32))
    warp=.013*np.sin(10*u+2.1*np.sin(v*4))+.006*np.sin(26*u+v*9)+.003*np.sin(78*u+24*v)
    phase=v+warp
    for x,y,r in [(0.18,.43,.14),(.68,.76,.12),(.91,.22,.10)]:
        dx=(u-x);dy=(v-y);rr=dx*dx*.46+dy*dy*1.7
        phase+=.078*np.exp(-rr/(r*r)) * np.sin(17*dx+dy*17)
    bands=np.sin(phase*117+np.sin(20*u)*.8)
    micro=np.sin(phase*740+np.sin(u*94)*.6)
    medium=np.sin(phase*291+np.sin(u*21)*1.3)
    knots=np.zeros_like(u)
    for x,y,rx,ry in [(.18,.43,.064,.027),(.68,.76,.051,.026),(.91,.22,.037,.02)]:
        q=np.sqrt(((u-x)/rx)**2+((v-y)/ry)**2)
        knots+=np.exp(-q*q*1.3)*.64+np.exp(-((q-.88)*4.5)**2)*.22
    # Long tapering scored fibers / drying checks, non-periodic placement and broken ends.
    fissures=np.zeros_like(u)
    for x,y,length,w in [(.14,.19,.23,.0019),(.4,.53,.26,.0026),(.77,.36,.26,.0015),(.59,.11,.17,.0024),(.23,.79,.34,.0014),(.82,.91,.15,.0018),(.38,.28,.09,.0014)]:
        dx=(u-x)/length;line=y+.004*np.sin(51*u+23*y)+.002*np.sin(150*u+63*y)
        taper=np.clip(1-np.abs(dx),0,1)**.6
        fissures=np.maximum(fissures,taper*np.exp(-((v-line)/(w*(.35+.65*taper)))**2))
    broad=(np.sin(17*u+v*13)*np.cos(v*17-u*3)+np.sin(u*29+v*7)*.35)*.5
    grain=.080*bands+.032*medium+.027*micro
    tone=1+grain+.048*broad-.37*fissures-.26*knots+rng.normal(0,.009,(n,n))
    wood=np.array([.285,.139,.056],dtype=np.float32)
    raw_rgb=wood[None,None,:]*tone[...,None]*(1+.11*broad[...,None])
    height=(1.6*bands+.65*medium+.28*micro)-8.7*fissures-4.0*knots
    rough=np.clip(.77+.045*bands+.12*fissures+.15*knots+.04*broad,.61,.96)
    if paint:
        # Paint mask wear concentrates along real UV edges, and a handful of longer directional scuffs.
        # Exposed timber colors are coherent with grain rather than random dots everywhere.
        edge=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v))
        jagged=.013*np.sin(u*79+v*107)+.009*np.sin(u*177-v*133)+.007*np.sin(u*311+v*249)
        edge_loss=np.clip((.032-edge+jagged)*44,0,1)
        worn=edge_loss
        for cx,cy,rx,ry in [(.10,.10,.068,.025),(.91,.87,.055,.024),(.44,.045,.085,.017),(.85,.17,.046,.008),(.034,.59,.031,.038),(.27,.92,.042,.014)]:
            q=np.sqrt(((u-cx)/rx)**2+((v-cy)/ry)**2)
            torn=np.clip((1.0-q+.09*np.sin(228*u+183*v)+.07*np.sin(574*u-311*v))*6,0,1)
            worn=np.maximum(worn,torn)
        worn=np.maximum(worn,np.clip((fissures-.28)*1.03,0,.67))
        red=np.array([.37,.054,.027],dtype=np.float32)
        rgb=red[None,None,:]*(tone*(1-.06*knots+.085*broad))[...,None]
        exposed=raw_rgb*np.array([1.22,1.20,1.16],dtype=np.float32)
        rgb=rgb*(1-worn[...,None])+exposed*worn[...,None]
        height=height*.69-4.5*worn
        rough=np.clip(.64+.17*worn+.048*broad+.1*fissures,.55,.94)
    else:rgb=raw_rgb
    return textured_material(name,rgb,rough,height,0,(.43,.12,.065) if paint else (.285,.139,.056),.76)

def brass_patina():
    n=256;u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32))
    cloud=(np.sin(u*32+v*19)*np.cos(v*23-u*13)+.5*np.sin(u*99+v*71)+.28*np.sin(u*151-v*109))
    oxidation=np.clip((cloud-.15)*.43,0,.64)
    copper=np.array([.48,.26,.061],dtype=np.float32);patina=np.array([.065,.092,.057],dtype=np.float32)
    rgb=copper[None,None,:]*(1-oxidation[...,None])+patina[None,None,:]*oxidation[...,None]
    rough=.5+oxidation*.36
    return textured_material('Weathered brass hooks and nailheads',rgb,rough,cloud*.65,.66,(.49,.27,.073),.55)

wood=original_wood('Old honey cedar timber')
red=original_wood('Weathered dark vermilion paint',True)
cream=mat('Cream hand painted raised lettering',(.89,.77,.47),.66)
brass=brass_patina()
dark=mat('Dark timber reveal and forged iron',(.092,.049,.022),.83,.14)
gold=mat('Warm golden ornament',(.72,.40,.079),.57,.18)

def assign(o,m):o.data.materials.append(m);return o
def bevel(o,size=.005,segments=3):
    mod=o.modifiers.new('Soft worn edges','BEVEL');mod.width=size;mod.segments=segments
    mod.affect='EDGES'
    bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
    return o

def plane_uv(o,offset=0.0):
    # Proper face tangent UVs, distinct lengthwise grain direction for the two posts/notice boards.
    uv=o.data.uv_layers.new(name='TimberUV')
    vs=[o.matrix_world@v.co for v in o.data.vertices]
    mn=Vector(tuple(min(p[i] for p in vs) for i in range(3)));mx=Vector(tuple(max(p[i] for p in vs) for i in range(3)))
    painted='painted header' in o.name.lower()
    vertical='post' in o.name.lower() or 'note backing' in o.name.lower()
    for poly in o.data.polygons:
        normal=poly.normal
        for i in poly.loop_indices:
            w=vs[o.data.loops[i].vertex_index]
            if abs(normal.y)>=max(abs(normal.x),abs(normal.z)):
                if painted: val=((w.x-mn.x)/max(mx.x-mn.x,.001),(w.z-mn.z)/max(mx.z-mn.z,.001))
                elif vertical: val=((w.z+.15)*.93+offset,(w.x+.65)*1.28+offset*.77)
                else: val=((w.x+.65)*.80+offset,(w.z+.15)*.93+offset*.77)
            elif abs(normal.x)>abs(normal.z):val=((w.z+.2)*.93+offset,(w.y+.15)*2.4+offset*.77)
            else:val=((w.x+.65)*.80+offset,(w.y+.15)*2.4+offset*.77)
            uv.data[i].uv=val

def slab(name,points,front,back,m,rounded=.006,offset=0):
    # Extruded asymmetrical hand-cut plank silhouette in X/Z, front y<0.
    n=len(points);vs=[(x,front,z) for x,z in points]+[(x,back,z) for x,z in points]
    faces=[tuple(range(n)),tuple(reversed(range(n,n*2)))]+[(i+1 if i<n-1 else 0,i,i+n,(i+1 if i<n-1 else 0)+n) for i in range(n)]
    me=bpy.data.meshes.new(name+' mesh');me.from_pydata(vs,[],faces);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);assign(o,m)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    if rounded:bevel(o,rounded,2)
    plane_uv(o,offset)
    return o

def rect(name,cx,cz,width,height,front,back,m,offset=0):
    # irregular scarred but intact corners
    x0=cx-width/2;x1=cx+width/2;z0=cz-height/2;z1=cz+height/2
    return slab(name,[(x0+.008,z0+.002),(x1-.016,z0),(x1,z0+.017),(x1-.004,z1-.008),(x1-.022,z1),(x0+.013,z1-.002),(x0,z1-.025),(x0+.003,z0+.014)],front,back,m,.004,offset)

def screw(name,x,y,z,r=.010):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=5,radius=1,location=(x,y,z))
    o=bpy.context.object;o.name=name;o.scale=(r,.0045,r);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);assign(o,brass)
    for p in o.data.polygons:p.use_smooth=True
    return o

def text(name,word,z,width,col,font,front=-.082):
    cu=bpy.data.curves.new(name,'FONT');cu.body=word;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=1;cu.extrude=.009;cu.bevel_depth=.002;cu.bevel_resolution=0;cu.resolution_u=3
    cu.font=font;cu.space_character=1.08
    o=bpy.data.objects.new(name,cu);bpy.context.collection.objects.link(o)
    o.rotation_euler=(pi/2,0,0);o.location=(0,front,z)
    bpy.context.view_layer.update();s=width/o.dimensions.x;o.scale=(s,s,s)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.object.convert(target='MESH')
    return assign(bpy.context.object,col)

def diamond(name,x,z,size,front,material):
    return slab(name,[(x-size,z),(x,z-size*.72),(x+size,z),(x,z+size*.72)],front,front+.014,material,.002)

# Two wedge-cut lower posts, uneven natural top, with proper low footprint >= ground.
slab('Left tapered cedar post',[(-.359,.006),(-.264,0),(-.253,1.135),(-.274,1.157),(-.352,1.146)],-.035,.067,wood,.008,.07)
slab('Right tapered cedar post',[(.262,0),(.354,.003),(.361,1.153),(.278,1.177),(.262,1.13)],-.035,.067,wood,.008,.24)
# Small skids ground-level, not bulky stand/occluder.
rect('Left short stabilizer',-.306,.028,.150,.056,-.100,.105,dark,.1)
rect('Right short stabilizer',.307,.028,.150,.056,-.100,.105,dark,.2)
# Upper sign timber contour, subtle asymmetry, embossed perimeter.
outer=[(-.437,.662),(-.455,.690),(-.449,.724),(-.447,.773),(-.436,.779),(-.445,.787),(-.444,.919),(-.434,.927),(-.444,.938),(-.444,1.145),(-.406,1.171),(-.271,1.167),(-.233,1.196),(-.15,1.195),(-.142,1.184),(-.125,1.192),(.09,1.19),(.105,1.179),(.126,1.19),(.208,1.19),(.25,1.174),(.417,1.177),(.454,1.148),(.452,1.025),(.438,1.015),(.450,1.009),(.448,.824),(.435,.819),(.448,.814),(.448,.717),(.43,.68),(.386,.665),(-.28,.669)]
slab('Carved cedar perimeter',outer,-.052,.055,wood,.010,.0)
inner=[(-.407,.706),(-.42,.729),(-.413,.812),(-.401,.818),(-.411,.824),(-.414,1.120),(-.387,1.144),(-.240,1.146),(-.220,1.16),(.199,1.157),(.231,1.14),(.397,1.149),(.416,1.12),(.410,.973),(.398,.966),(.413,.959),(.407,.729),(.385,.704)]
slab('Weathered red painted header',inner,-.071,-.051,red,.007,.02)
# thin antique horizontal separators painted near lower margin and crown; notch at corners.
for z in (.738,1.120):
    slab('Painted decorative gold stripe',[(-.346,z),(.346,z),(.348,z+.006),(-.348,z+.006)],-.074,-.069,gold,.001)
for x in (-.391,.388):
    for z in (.724,1.133):screw('Header brass nail',x,-.077,z,.0105)
# Long shallow carved grain scores in the exposed timber perimeter. Dark recessed-looking cuts
# have nonuniform widths and tapered ends; do not cross the lettering or poster.
for i,(x0,z0,x1,z1) in enumerate([(-.397,.684,-.317,.687),(.319,.687,.398,.691),(-.415,1.153,-.299,1.158),(.245,1.158,.345,1.162),(-.428,.823,-.426,.893),(.426,.899,.425,.974),(-.343,.108,-.341,.306),(.347,.307,.345,.487)]):
    dx=x1-x0;dz=z1-z0;mag=math.hypot(dx,dz);nx=-dz/mag*.0014;nz=dx/mag*.0014
    pts=[(x0,z0),(x0+.28*dx+nx,z0+.28*dz+nz),(x0+.62*dx+nx*.76,z0+.62*dz+nz*.76),(x1,z1),(x0+.63*dx-nx*.7,z0+.63*dz-nz*.7),(x0+.24*dx-nx*.62,z0+.24*dz-nz*.62)]
    front=-.054 if z0>.66 else -.037
    slab('Tapered weather-carved grain check %02d'%i,pts,front,front+.0012,dark,.0002)
# High legibility even from mid distance. Openly licensed system DejaVu font converted to mesh.
font_path=Path('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf')
font=bpy.data.fonts.load(str(font_path)) if font_path.is_file() else bpy.data.fonts.get('Bfont')
text('Garage raised lettering','GARAGE',1.037,.682,cream,font)
text('Sale raised lettering','SALE',.865,.443,cream,font)
diamond('Left gold diamond stamp',-.316,.858,.036,-.079,gold)
diamond('Right gold diamond stamp',.316,.858,.036,-.079,gold)
# Lower unobstructed weathered wooden notice board. .335x.447 original JPEG fits.
# The board front sits +.063 Godot Z. PosterMount is just ahead and includes no duplicate image.
rect('Lower note backing',0,.402,.49,.514,-.060,-.014,wood,.39)
# Thin dark reveal lines define three hand-laid cedar slats, NOT raised obstructions.
for x in (-.083,.081):
    slab('Cedar seam',[(x-.001,.146),(x+.001,.146),(x+.001,.658),(x-.001,.658)],-.062,-.06,dark,.0005)
for x in (-.211,.211):
    for z in (.169,.633):screw('Notice backing tack',x,-.064,z,.008)
# Raised top clip at corners outside the wanted-paper footprint, decorative brass.
for x in (-.195,.195):
    rect('Small notice corner hook',x,.618,.023,.035,-.068,-.058,brass,0)

# One material-batched mesh and an explicit mounting point, no collisions.
objs=[o for o in bpy.context.scene.objects if o.type=='MESH'];bpy.ops.object.select_all(action='DESELECT')
for o in objs:o.select_set(True)
bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();root=bpy.context.object;root.name='GarageSaleSign'
bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
marker=bpy.data.objects.new('PosterMount',None);bpy.context.collection.objects.link(marker);marker.location=(0,-.071,.402);marker.parent=root;marker.empty_display_size=.04
bpy.ops.export_scene.gltf(filepath=str(OUT/'garage_sale_sign.glb'),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
print('AUTHORED garage_sale_sign.glb')
