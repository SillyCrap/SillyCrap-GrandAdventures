"""Original Stiffles Trail Marshal puttees. Run Blender -b --python thisfile -- OUTPUT_DIR.
Coordinates in source Stiffles rest axes; paired origins align with actual FL_upper/FR_upper.
No rig or existing garment edits. Open-ended shaped sleeves, independent buckles and stitched trim.
"""
import bpy, math, sys
from mathutils import Vector
from pathlib import Path
from math import pi, sin, cos
import numpy as np
out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
NAME='stiffles_jade_trail_puttee'

def image(name, rgb, kind):
    n=192
    Y,X=np.mgrid[:n,:n].astype('float32')/n
    weave=(np.sin(2*pi*48*X)+np.sin(2*pi*48*Y))*.5
    mottled=np.sin(2*pi*(3*X+2*Y))*np.cos(2*pi*(5*Y-2*X))
    rng=np.random.default_rng(971)
    noise=rng.uniform(-1,1,(n,n)).astype('float32')
    a=np.ones((n,n,4),dtype='float32')
    if kind=='color':
        a[:,:,:3]=np.clip(np.array(rgb)[None,None,:]*(1+.075*weave[:,:,None]+.035*mottled[:,:,None]+.012*noise[:,:,None]),0,1)
    elif kind=='rough':
        a[:,:,:3]=np.clip(.84+.06*weave[:,:,None]+.015*noise[:,:,None],0,1)
    else:
        a[:,:,0]=.5+.09*np.cos(2*pi*48*X);a[:,:,1]=.5+.09*np.cos(2*pi*48*Y);a[:,:,2]=.99
    im=bpy.data.images.new(name,width=n,height=n,alpha=True)
    if kind!='color': im.colorspace_settings.name='Non-Color'
    im.pixels.foreach_set(a.flatten());im.pack();return im

def fabric(name,rgb):
    m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
    nodes=m.node_tree.nodes; p=nodes.get('Principled BSDF')
    for k in ['color','rough','normal']:
        tex=nodes.new('ShaderNodeTexImage');tex.image=image(name+' '+k,rgb,k)
        if k=='normal':
            norm=nodes.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.55;m.node_tree.links.new(tex.outputs['Color'],norm.inputs['Color']);m.node_tree.links.new(norm.outputs['Normal'],p.inputs['Normal'])
        else:m.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color' if k=='color' else 'Roughness'])
    return m

def material(name,rgb,roughness,metal=0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb,1);p.inputs['Roughness'].default_value=roughness;p.inputs['Metallic'].default_value=metal
    return m

def mesh(name,pts,faces,mat,uvs=None):
    d=bpy.data.meshes.new(name);d.from_pydata(pts,[],faces);d.update()
    o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
    for p in d.polygons:p.use_smooth=True
    if uvs:
        layer=d.uv_layers.new(name='UVMap')
        for p in d.polygons:
            for j,k in enumerate(p.loop_indices):layer.data[k].uv=uvs[p.index][j]
    return o

def tube(name,pts,r,mat,res=6):
    pts=[Vector(v) for v in pts];verts=[];faces=[]
    for i,p in enumerate(pts):
        tang=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        ref=Vector((0,0,1)) if abs(tang.z)<.93 else Vector((1,0,0))
        u=tang.cross(ref).normalized();v=tang.cross(u).normalized()
        verts.extend(tuple(p+r*(cos(2*pi*j/res)*u+sin(2*pi*j/res)*v)) for j in range(res))
    for i in range(len(pts)-1):
        for j in range(res):faces.append((i*res+j,i*res+(j+1)%res,(i+1)*res+(j+1)%res,(i+1)*res+j))
    return mesh(name,verts,faces,mat)

# Origin = actual rest leg section centre. Source front is +Z in Godot, -Y in Blender.
# Clip only the short upper shank; deliberately no material across elbow, lower leg or hoof.
for side,label in [(1,'left'),(-1,'right')]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    teal=fabric('Deep pine quilted trail cloth',(.08,.31,.28))
    red=fabric('Rust-red twill binding',(.52,.12,.055))
    lining=material('Dark warm folded wool lining',(.145,.072,.04),.91)
    gold=material('Antique brass buckle',(.57,.33,.10),.35,.82)
    thread=material('Gold linen running stitch',(.88,.61,.23),.72)
    ivory=material('Warm ivory route chevron',(.85,.77,.52),.72)
    # Puttee runs y=-.511..-.447 in Godot. Actual paws above padded slippers.
    # Slight taper and nonuniform cross-section follow the measured original leg.
    N=48
    def point(a,h,offset=0):
        u=(h+.046)/.1
        rx=.060+.011*u+offset;ry=.058+.014*u+offset
        cx=side*(.001+.003*u); cy=.004+.004*u
        return (cx+rx*cos(a),cy+ry*sin(a),h*.70)
    def band(name,h0,h1,mat,offset=0,slant=0):
        # Closed-thickness fabric wrapper with inner face left open at each end.
        rings=[(h0,offset-.003),(h0,offset),(h0+.004,offset+.003),(h1-.004,offset+.003),(h1,offset),(h1,offset-.003)]
        verts=[];faces=[];uv=[]
        for h,r in rings:
            for j in range(N):
                a=j*2*pi/N; verts.append(point(a,h+slant*sin(a),r))
        for i in range(len(rings)-1):
            for j in range(N):
                k=(j+1)%N
                faces.append((i*N+j,i*N+k,(i+1)*N+k,(i+1)*N+j));uv.append([(j/N,i/(len(rings)-1)),((j+1)/N,i/(len(rings)-1)),((j+1)/N,(i+1)/(len(rings)-1)),(j/N,(i+1)/(len(rings)-1))])
        return mesh(name,verts,faces,mat,uv)
    band('Open tapered lower sleeve',-.047,.043,teal)
    band('Bottom bound lip',-.046,-.035,red,.003)
    band('Upper bound lip',.033,.044,red,.003)
    # Fabric overlapping diagonal wind: raised genuine layered sash strip, not painted lines.
    band('Diagonal folded wrap',-.023,.007,red,.003,.008)
    for h,sl in [(-.033,0),(-.02,.008),(.005,.008),(.031,0)]:
        for j in range(18):
            a=j*2*pi/18
            tube('Running stitch', [point(a,h+sl*sin(a),.008),point(a+.14,h+sl*sin(a+.14),.008)],.00165,thread)
    # Small double-chevron route patches on outer leg, one on each gaiter.
    a=0 if side==1 else pi
    for h in [-.011,.007]:
        p0=point(a-.25,h-.005,.010);p1=point(a,h+.006,.011);p2=point(a+.25,h-.005,.010)
        tube('Ivory trail chevron',[p0,p1,p2],.0029,ivory,8)
    # Brass rectangular frame buckle, small flat oval at side-front, tied to a textile loop.
    a=-.65 if side==1 else pi+.65
    c=Vector(point(a,.020,.007));d=Vector((-sin(a),cos(a),0));z=Vector((0,0,1))
    pts=[c-d*.012-z*.010,c+d*.012-z*.010,c+d*.012+z*.010,c-d*.012+z*.010,c-d*.012-z*.010]
    tube('Rounded antique brass loop',[tuple(p) for p in pts],.0027,gold,8)
    tube('Buckle bridge',[tuple(c-d*.013),tuple(c+d*.013)],.0017,gold,8)
    # Keep source separate editable in blend; render one mesh per asset to avoid draw call inflation.
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(NAME+'_'+label+'_master.blend')))
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.scene.objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object;o.name=NAME+'_'+label
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=str(out/(NAME+'_'+label+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
    print('AUTHORED',label)
