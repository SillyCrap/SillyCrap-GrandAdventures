"""Original compact Honey Bog driftwood shop signs.
blender -b --python author_bog_shop_signs.py -- /absolute/path/to/assets/models/cosmetics
Blender Z up / -Y forward -> glTF/Godot +Y up / +Z front.
The artwork is entirely author-generated. Small authentic wanted notice can attach separately.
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


def bog_wood():
    n=512;rng=np.random.default_rng(22813)
    u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32))
    broad=.45*np.sin(u*17+v*9)*np.cos(v*23-u*7)+.23*np.sin(u*39-v*8)+.11*np.cos(v*71+u*49)
    phase=v+.017*np.sin(u*11+np.sin(v*6)*2)+.006*np.sin(u*34+v*12)
    knots=np.zeros_like(u)
    for x,y,rx,ry in [(.17,.36,.079,.034),(.69,.73,.06,.022),(.92,.22,.04,.03)]:
        q=np.sqrt(((u-x)/rx)**2+((v-y)/ry)**2)
        knots+=np.exp(-q*q*1.1)*.6+np.exp(-((q-.84)*4)**2)*.35
        phase+=.063*np.exp(-q*q*.25)*np.sin((u-x)*20+(v-y)*13)
    grain=np.sin(phase*115+np.sin(u*18))*.65+np.sin(phase*319+u*3)*.25+np.sin(phase*779+u*73)*.11
    grooves=np.zeros_like(u)
    for x,y,l,w in [(.19,.18,.32,.0023),(.54,.91,.34,.0022),(.79,.50,.16,.002),(.23,.48,.2,.0019),(.72,.12,.15,.002),(.38,.74,.29,.0013),(.88,.79,.11,.0018)]:
        t=np.clip(1-abs((u-x)/l),0,1)**.75
        line=y+.006*np.sin(u*49+y*24)+.0018*np.sin(u*162-y*36)
        grooves=np.maximum(grooves,t*np.exp(-((v-line)/(w*(.3+.7*t)))**2))
    raw=np.array([.21,.145,.087])[None,None,:]*(1+.22*grain+.24*broad-.32*knots-.49*grooves)[...,None]
    # Moist shaded islands and clumped organic growth following large-scale wood ridges.
    patch=.5*np.sin(u*22+v*9)*np.cos(v*28-u*11)+.25*np.sin(u*53-v*31)+.13*np.sin(v*149+u*117)
    flecks=np.sin(u*333+v*177)*np.cos(v*298-u*167)*.12
    moss=np.clip((patch+flecks+.20*broad-.18+.15*grain)*2.6,0,.82)
    lichen=np.clip((np.sin(u*57-v*35)*np.cos(u*29+v*65)+.4*np.sin(v*133+u*180)-.81)*2.0,0,.52)*(1-moss)
    dark_green=np.array([.095,.15,.051]);sage=np.array([.26,.29,.13])
    rgb=raw*(1-moss[...,None])+dark_green[None,None,:]*moss[...,None]
    rgb=rgb*(1-lichen[...,None])+sage[None,None,:]*lichen[...,None]
    rgb*=1+rng.normal(0,.014,(n,n))[...,None]
    height=grain*2.1-grooves*11-knots*3.2+moss*(3.0+flecks*10)+lichen*1.4
    rough=np.clip(.78+.10*moss+.1*grooves+.03*grain-.05*broad,.66,.97)
    return textured_material('Damp grained driftwood with moss and lichen',rgb,rough,height,0,(.21,.145,.087),.95)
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
    cu=bpy.data.curves.new(name,'FONT');cu.body=word;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=1;cu.extrude=.0025;cu.bevel_depth=.001;cu.bevel_resolution=0;cu.resolution_u=3
    cu.font=font;cu.space_character=1.08
    o=bpy.data.objects.new(name,cu);bpy.context.collection.objects.link(o)
    o.rotation_euler=(pi/2,0,0);o.location=(0,front,z)
    bpy.context.view_layer.update();s=width/o.dimensions.x;o.scale=(s,s,s)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.object.convert(target='MESH')
    return assign(bpy.context.object,col)


def build(label,file):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    global wood,brass
    wood=bog_wood()
    brass=mat('Darkened iron nailheads',(.16,.12,.060),.73,.38)
    dark=mat('Deep recessed wet wood fissures',(.075,.044,.021),.91)
    gold=mat('Faded honey ochre gouge pigment',(.49,.345,.145),.85)
    moss=mat('Moss clump forest green',(.09,.15,.034),.96)
    stem=[(-.076,0),(-.117,.043),(-.062,.106),(-.067,.228),(-.047,.327),(-.075,.475),(-.033,.619),(-.072,.804),(-.049,.865),(.016,.847),(.042,.897),(.057,.849),(.037,.753),(.069,.632),(.04,.495),(.073,.37),(.050,.245),(.074,.095),(.1,.024),(.062,0)]
    slab('Natural crooked driftwood post',stem,-.021,.063,wood,.011,.23)
    # Jagged horizontal shape; small, no polished frame or bright coloured sales billboard.
    board=[(-.328,.548),(-.339,.581),(-.321,.624),(-.333,.683),(-.314,.703),(-.332,.763),(-.288,.801),(-.212,.806),(-.194,.792),(-.161,.807),(-.035,.792),(.081,.809),(.096,.795),(.131,.811),(.221,.798),(.293,.805),(.335,.785),(.326,.723),(.339,.694),(.322,.651),(.329,.603),(.293,.554),(.209,.543),(.198,.555),(.159,.541),(.008,.557),(-.144,.543),(-.194,.554),(-.28,.543)]
    slab('Uneven carved label driftwood',board,-.054,.038,wood,.006,.03)
    for x,z in [(-.284,.579),(.282,.758)]:screw('Old square-head nail',x,-.058,z,.009)
    # Small unobtrusive lower clipping plank for an occasional original wanted notice.
    note=[(-.132,.168),(-.145,.189),(-.134,.46),(-.119,.48),(-.018,.47),(.02,.484),(.121,.472),(.142,.455),(.136,.192),(.129,.173),(.038,.18),(.024,.167)]
    slab('Lower driftwood note plank',note,-.040,.015,wood,.004,.49)
    for x in [-.101,.101]:screw('Rusty notice securing tack',x,-.045,.459,.006)
    # A few deep drying checks and split gouges; no synthetic random dotted pattern.
    for x,z,dx,dz in [(-.291,.565,.119,.004),(.19,.566,.105,.006),(-.3,.781,.123,.013),(.08,.79,.16,-.006),(-.05,.103,.012,.116),(-.037,.235,.01,.074),(-.119,.182,.013,.122),(.101,.383,.008,.068)]:
        k=.002
        pp=[(x,z),(x+dx*.25-k,z+dz*.25+k),(x+dx*.65-k,z+dz*.65+k),(x+dx,z+dz),(x+dx*.55+k,z+dz*.55-k)]
        f=-.055 if z>.53 else (-.041 if abs(x)>.09 else -.022)
        slab('Tapered split groove',pp,f,f+.001,dark,.0004)
    font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf')
    # Shallow dark cut silhouette under weathered ochre lettering, readable without being emissive.
    for word,z,w in label:
        text('Carved shadow '+word,word,z,w*1.012,dark,font,-.055)
        text('Faded gouge pigment '+word,word,z,w,gold,font,-.058)
    # Mossy raised silhouette patches: three small intentional branch-edge clusters.
    rng=np.random.default_rng(51)
    for cx,cy,cz,spread in [(-.24,-.012,.795,.048),(.29,-.012,.787,.028),(-.071,.034,.095,.034)]:
        for i in range(5):
            q=rng.uniform(-1,1,3)
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=(cx+q[0]*spread,cy+q[1]*.014,cz+q[2]*.008))
            o=bpy.context.object;o.name='Tiny raised moss tuft';o.scale=(rng.uniform(.009,.023),rng.uniform(.007,.017),rng.uniform(.004,.009));assign(o,moss)
            for f in o.data.polygons:f.use_smooth=True
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH'];bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();root=bpy.context.object;root.name='BogShopSign'
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    marker=bpy.data.objects.new('PosterMount',None);bpy.context.collection.objects.link(marker);marker.location=(0,-.057,.325);marker.parent=root;marker.empty_display_size=.03
    bpy.ops.export_scene.gltf(filepath=str(OUT/file),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
    print('AUTHORED',file)
build([('HONEY',.730,.378),('TEA',.620,.204)],'bog_honey_tea_sign.glb')
build([('HONEY',.735,.342),('EXCHANGE',.625,.52)],'bog_honey_exchange_sign.glb')
