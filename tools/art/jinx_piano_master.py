import bpy, math, numpy as np, os
from mathutils import Vector
from pathlib import Path
OUT=Path(os.environ.get("PIANO_OUT",bpy.path.abspath("//")))
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
# Authored photographic-style anisotropic grain, pores and varnish variation.
rng=np.random.default_rng(1968);n=512
y,x=np.mgrid[0:n,0:n]/n
warp=x+0.019*np.sin(y*8+x*13)+.01*np.sin(y*19-x*8)+.005*np.sin(y*44+x*23)
phase=2*np.pi*(warp*57+.21*np.sin(warp*170)+.46*np.sin(warp*37))
grain=.72*np.sin(phase)+.18*np.sin(phase*2.17)+.2*np.sin(warp*2*np.pi*153)
pores=rng.random((n,n));wear=np.maximum(0,np.sin(x*42+y*15)*np.sin(y*65-x*6)-.86)*4
wood=np.clip(.54+.055*grain+.11*(pores-.5)+.02*wear+.037*np.sin(warp*2*np.pi*13),.12,.95)
def tex(name,data,noncolor=False):
    data=np.asarray(data,dtype=np.float32)
    if data.ndim==2:data=np.stack([data]*3,axis=-1)
    a=np.concatenate((data,np.ones((n,n,1),np.float32)),axis=-1)
    im=bpy.data.images.new(name,n,n,alpha=True)
    im.colorspace_settings.name='Non-Color' if noncolor else 'sRGB'
    im.pixels.foreach_set(a.flatten());im.filepath_raw=str(OUT/(name+'.png'));im.file_format='PNG';im.save();im.pack()
    return im
wood_col=tex('walnut_original_base',np.clip(wood[:,:,None]*np.array([.52,.31,.17])+np.array([.018,.008,.004]),0,1))
wood_r=tex('walnut_original_roughness',np.clip(.51+.055*grain+.08*wear,.22,.7),True)
dy,dx=np.gradient(wood);norm=np.stack([-dx*.62,-dy*.62,np.ones_like(dx)],-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
wood_n=tex('walnut_original_normal',(norm+1)*.5,True)
def mat(name,color,metal=0,rough=.5,textured=False):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*color,1);bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=rough
    if textured:
        for im,sock in [(wood_col,'Base Color'),(wood_r,'Roughness'),(wood_n,'Normal')]:
            t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=im;t.interpolation='Linear'
            if sock=='Normal':
                nm=m.node_tree.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.22;m.node_tree.links.new(t.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],bs.inputs[sock])
            else:m.node_tree.links.new(t.outputs['Color'],bs.inputs[sock])
    return m
W=mat('Walnut worn varnish',(.20,.088,.032),rough=.45,textured=True)
D=mat('Dark stained end grain',(.075,.033,.012),rough=.55)
E=mat('Amber beveled moulding',(.22,.095,.027),rough=.43)
I=mat('Ivory cream keys',(.86,.79,.61),rough=.35)
K=mat('Ebony black keys',(.026,.02,.014),rough=.26)
B=mat('Aged solid brass',(.48,.30,.10),metal=.78,rough=.38)
F=mat('Felt deep claret',(.15,.025,.016),rough=.84)
S=mat('Soundboard spruce',(.52,.30,.12),rough=.58)
parts={}
def cube(g,name,loc,dim,m,bevel=.006):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object;o.name=name;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(m)
    if bevel:
        b=o.modifiers.new('soft milled edge','BEVEL');b.width=bevel;b.segments=2
        bpy.ops.object.modifier_apply(modifier=b.name)
        w=o.modifiers.new('weighted normals','WEIGHTED_NORMAL');bpy.ops.object.modifier_apply(modifier=w.name)
    parts.setdefault(g,[]).append(o);return o
def cyl(g,name,loc,r,d,m,rot=(0,0,0),verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=d,location=loc,rotation=rot);o=bpy.context.object;o.name=name;o.data.materials.append(m)
    parts.setdefault(g,[]).append(o);return o
# Local center of complete case ~ (0,-.035,0). Slots and seams are physical.
cube('Back','closed rear planks',(0,.325,.02),(1.43,.055,1.25),W)
for xx in [-.56,-.19,.19,.56]:cube('Back','rear frame upright',(xx,.28,.04),(.038,.06,1.12),D)
cube('Soundboard','spruce soundboard',(0,.22,.15),(1.33,.035,.95),S)
for k in range(26):
    xx=-.60+k*.047
    cyl('Soundboard','brass and steel string',(xx,.18,.17),.0025,.85,B)
for xx in [-.46,0,.46]:cube('Soundboard','soundboard ribs',(xx,.245,.12),(.045,.035,.94),W)
for s,label in [(-1,'LeftCheek'),(1,'RightCheek')]:
    cube(label,'upright cheek',(s*.731,.10,.015),(.054,.50,1.23),W)
    cube(label,'key cheek block',(s*.724,-.245,-.015),(.086,.194,.20),W)
    cube(label,'cheek vertical trim',(s*.752,-.158,.286),(.025,.028,.72),E)
cube('Top','top cap',(0,.10,.654),(1.552,.534,.066),W,.012)
cube('Top','lid rolled front lip',(0,-.174,.642),(1.54,.028,.04),E)
for s,label in [(-1,'UpperLeft'),(1,'UpperRight')]:
    x=s*.352
    cube(label,'upper front panel',(x,-.13,.329),(.69,.055,.558),W,.009)
    cube(label,'recessed panel insert',(x,-.162,.325),(.584,.018,.438),D)
    cube(label,'rich raised panel center',(x,-.176,.325),(.553,.012,.403),W,.004)
    for yy in [-1,1]:
        cube(label,'moulded edge',(x+yy*.298,-.176,.326),(.023,.019,.49),E,.004)
        cube(label,'moulded edge',(x,-.176,.326+yy*.239),(.61,.018,.021),E,.004)
    cyl(label,'brass handle screw',(x,-.191,.105),.012,.008,B,(math.pi/2,0,0))
cube('Fallboard','raised fallboard',(0,-.15,.059),(1.386,.055,.12),W,.009)
cube('Fallboard','brass hinge',(0,-.186,.017),(1.31,.014,.014),B,.004)
# Brass central plaque plus decorative screws (blank, no trademark).
cube('Fallboard','brass nameplate',(0,-.183,.084),(.19,.009,.045),B,.004)
for xx in [-.082,.082]:cyl('Fallboard','nameplate screws',(xx,-.19,.084),.004,.008,D,(math.pi/2,0,0))
cube('KeyboardBed','keybed slab',(0,-.235,-.124),(1.52,.307,.073),W,.01)
cube('KeyboardBed','key rail moulding',(0,-.391,-.105),(1.49,.025,.055),E)
cube('KeyboardBed','felt rail',(0,-.176,-.068),(1.36,.018,.016),F)
# 52 ivory keys, 36 sharps; split on octave boundaries into seven fractured keybank pieces.
pitch=1.355/52;start=-1.355/2+pitch/2
for k in range(52):
    group='Keys%02d'%min(k//8,6);xx=start+k*pitch
    cube(group,'ivory key %02d'%k,(xx,-.265,-.063),(pitch*.94,.225,.044),I,.002)
    if k<51 and k%7 not in (1,4):
        cube(group,'ebony sharp %02d'%k,(xx+pitch*.5,-.217,-.025),(pitch*.58,.125,.043),K,.003)
for s,label in [(-1,'LowerLeft'),(1,'LowerRight')]:
    x=s*.35
    cube(label,'lower board',(x,-.044,-.375),(.693,.06,.44),W,.009)
    cube(label,'lower panel raised inset',(x,-.081,-.375),(.61,.017,.352),W,.003)
    for yy in [-1,1]:
        cube(label,'bead',(x+yy*.31,-.087,-.375),(.016,.01,.365),E,.002)
        cube(label,'bead',(x,-.087,-.375+yy*.18),(.62,.01,.016),E,.002)
cube('Base','toe rail',(0,.079,-.627),(1.5,.488,.083),W,.012)
cube('Base','bottom trim',(0,-.174,-.636),(1.49,.026,.038),E,.006)
for s,label in [(-1,'LegLeft'),(1,'LegRight')]:
    x=s*.66
    cube(label,'leg top block',(x,-.254,-.207),(.122,.115,.12),W,.01)
    cube(label,'leg taper',(x,-.25,-.412),(.085,.086,.33),W,.015)
    cube(label,'shoe',(x,-.25,-.623),(.14,.142,.08),W,.011)
    cyl(label,'caster wheel',(x,-.25,-.666),.03,.044,B,(0,math.pi/2,0))
cube('Pedals','pedal hinge block',(0,-.051,-.582),(.25,.09,.06),D)
for xx in [-.078,0,.078]:
    cube('Pedals','pedal metal shaft',(xx,-.136,-.586),(.035,.138,.025),B,.006)
    cube('Pedals','pedal plate',(xx,-.215,-.582),(.053,.065,.018),B,.007)
# Join by actual fracture assembly, transform mesh origin to exact local AABB center.
for name,grp in parts.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in grp:o.select_set(True)
    bpy.context.view_layer.objects.active=grp[0];bpy.ops.object.join();o=bpy.context.object;o.name='Piano_'+name
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
    # Whole extents centered at world z and y.
    o.location.y+=.035
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    for p in o.data.polygons:p.use_smooth=False
    # Preserve indexed native meshes and each material surface.
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'jinx_upright_piano.blend'))
bpy.ops.export_scene.gltf(filepath=str(OUT/'jinx_upright_piano.glb'),export_format='GLB',export_apply=True,export_yup=True)
print('PIANO FRAGMENTS',len(parts))
