"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics.py -- /absolute/output/cosmetics
Blender Z-up / -Y forward; glTF exporter converts to Godot Y-up / +Z forward.
All item origins are rest-model attachment locations, not bone-local axes.
No existing hero model, rig, import cache or source is modified.
"""
import bpy, math, sys, os
import numpy as np
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path

OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv else Path.cwd()/'cosmetics'
OUT.mkdir(parents=True,exist_ok=True)
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def material(name,color,rough=.4,metal=0,coat=0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 m.diffuse_color=(*color,1)
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*color,1); p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if 'Coat Weight' in p.inputs: p.inputs['Coat Weight'].default_value=coat
 return m
def addmat(o,m):
 o.data.materials.append(m)
 for p in o.data.polygons: p.use_smooth=True
 return o
def mesh(name,vs,faces,m):
 d=bpy.data.meshes.new(name+' Mesh'); d.from_pydata(vs,[],faces);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o)
 return addmat(o,m)
def smooth_sphere(name,loc,scale,m,segments=24,rings=12):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,location=loc);o=bpy.context.object;o.name=name;o.scale=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return addmat(o,m)
def mesh_tube(name,coords,radius,m,res=8):
 # Swept circular polyline, stable frame across axis changes, caps.
 pts=[Vector(v) for v in coords];vs=[]; faces=[]
 for i,p in enumerate(pts):
  tangent=(pts[min(len(pts)-1,i+1)]-pts[max(0,i-1)]).normalized()
  ref=Vector((0,0,1)) if abs(tangent.z)<.92 else Vector((1,0,0))
  u=tangent.cross(ref).normalized();v=tangent.cross(u).normalized()
  for j in range(res):
   a=2*pi*j/res;vs.append(tuple(p+radius*(cos(a)*u+sin(a)*v)))
 for i in range(len(pts)-1):
  for j in range(res): a=i*res+j;b=i*res+(j+1)%res;faces.append((a,b,b+res,a+res))
 faces+=[tuple(reversed(range(res))),tuple(range((len(pts)-1)*res,len(pts)*res))]
 return mesh(name,vs,faces,m)
def loft(name,profile,m,n=64,cap=True):
 # (cx,cy,z,rx,ry,angle); ellipse per ring. Last ring can deliberately open.
 vs=[];faces=[]
 for cx,cy,z,rx,ry,angle in profile:
  ca,sa=cos(angle),sin(angle)
  for j in range(n):
   a=j*2*pi/n;x=rx*cos(a);y=ry*sin(a);vs.append((cx+x*ca-y*sa,cy+x*sa+y*ca,z))
 for i in range(len(profile)-1):
  for j in range(n): a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
 if cap:faces+=[tuple(reversed(range(n))),tuple(range((len(profile)-1)*n,len(profile)*n))]
 return mesh(name,vs,faces,m)
def oval_tube(name,cx,cy,z,rx,ry,r,m,angle=0,n=40):
 ca,sa=cos(angle),sin(angle); coords=[]
 for i in range(n+1):
  a=2*pi*i/n;x=rx*cos(a);y=ry*sin(a);coords.append((cx+x*ca-y*sa,cy+x*sa+y*ca,z))
 return mesh_tube(name,coords,r,m,10)
def torus(name,loc,major,minor,mat,rot=(0,0,0),scale=(1,1,1)):
 bpy.ops.mesh.primitive_torus_add(major_segments=28,minor_segments=8,location=loc,rotation=rot,major_radius=major,minor_radius=minor)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return addmat(o,mat)
def cylinder(name,loc,radius,depth,mat,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=radius,depth=depth,location=loc,rotation=rot)
 o=bpy.context.object;o.name=name;return addmat(o,mat)
def export(name,origin=(0,0,0),rotor_pivot=None):
 # Batch visual pieces into one mesh per logical independently animated part.
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 rotor=[o for o in objs if rotor_pivot is not None and o.name.startswith(('Ivory hub','Comical ivory rotor blade','Jade propeller tip','Propeller button'))]
 body=[o for o in objs if o not in rotor]
 for o in objs: o.location-=Vector(origin)
 def join(parts,label,pivot):
  bpy.ops.object.select_all(action='DESELECT')
  for o in parts:o.select_set(True)
  bpy.context.view_layer.objects.active=parts[0]
  bpy.ops.object.join();o=bpy.context.object;o.name=label
  bpy.context.scene.cursor.location=pivot;bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
  return o
 shell=join(body,name,(0,0,0))
 if rotor:
  spinning=join(rotor,'Rotor',Vector(rotor_pivot)-Vector(origin));mat=spinning.matrix_world.copy()
  spinning.parent=shell;spinning.matrix_world=mat
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
 print("AUTHORED",name)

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
    m=material(name,fallback,.69,metallic);p=m.node_tree.nodes.get('Principled BSDF')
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



def woven_wool():
 n=512;u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32))
 warp=np.sin(u*2*pi*57+np.sin(v*31)*.26);weft=np.sin(v*2*pi*49+np.sin(u*45)*.17)
 weave=(warp*weft*.32+.3*warp+.3*weft)
 cloud=np.cos(u*19+v*11)*np.sin(v*15-u*5)*.07
 base=np.array([.11,.19,.055])
 rgb=base[None,None,:]*(1+.13*weave+cloud)[...,None]
 rough=np.clip(.93+.03*weave,.85,.97)
 return textured_material('Brushed olive wool woven threads',rgb,rough,weave*.74,0,(.105,.18,.053),.65)
def leaf(name,base,tip,width,m,vein=None):
 b=Vector(base);t=Vector(tip);d=t-b;h=d.cross(Vector((0,1,0))).normalized()
 if h.length<.01:h=Vector((1,0,0))
 vs=[];faces=[]
 n=12
 for i in range(n+1):
  u=i/n;p=b+d*u+Vector((0,-.022*sin(pi*u),.018*sin(pi*u)))
  w=width*sin(pi*u)**.8
  vs+=[tuple(p-h*w),tuple(p+Vector((0,-.008,0))),tuple(p+h*w)]
 for i in range(n):
  k=i*3;faces+=[(k,k+1,k+4,k+3),(k+1,k+2,k+5,k+4)]
 o=mesh(name,vs,faces,m);sol=o.modifiers.new('Leaf thickness','SOLIDIFY');sol.thickness=.002;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=sol.name)
 if vein:mesh_tube(name+' raised midrib',[vs[i*3+1] for i in range(1,n)],.0015,vein,6)
def mantle():
 reset()
 moss=woven_wool();binding=material('Gold ochre linen blanket edging',(.48,.29,.075),.83);seam=material('Dark green stitched piping',(.032,.075,.022),.9)
 leafgreen=material('Hand-sewn leaf patch',(.25,.35,.08),.89);vein=material('Leaf embroidery gold',(.66,.46,.13),.76)
 # Fitted upper-rear mantle. Shaped separately from all animation skin, keeping front legs, rear lower legs and tail uncovered.
 vs=[];faces=[];ns=24;nt=36
 for i in range(ns+1):
  t=i/ns;y=.105+t*.48
  ztop=.174-.074*t+.014*cos(t*2*pi);width=.245+.052*sin(pi*t*.8);drop=.292+.012*cos(t*3.2)
  for j in range(nt+1):
   a=(j/nt-.5)*pi*1.02
   xx=width*sin(a);yy=y + .023*sin(a)**2*sin(pi*t)
   z=ztop-drop*(1-cos(a)) - .012*sin(12*a+3*t)*sin(a)**4
   vs.append((xx,yy,z))
 for i in range(ns):
  for j in range(nt):
   a=i*(nt+1)+j;faces.append((a,a+1,a+nt+2,a+nt+1))
 o=mesh('Shaped wool saddle mantle',vs,faces,moss)
 uv=o.data.uv_layers.new(name='WoolUV')
 for f in o.data.polygons:
  for l in f.loop_indices:
   k=o.data.loops[l].vertex_index;uv.data[l].uv=(k%(nt+1)/nt,k//(nt+1)/ns)
 sol=o.modifiers.new('Double faced cloth','SOLIDIFY');sol.thickness=.007;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=sol.name)
 for idxs in [[i*(nt+1) for i in range(ns+1)],[i*(nt+1)+nt for i in range(ns+1)],list(range(nt+1)),list(range(ns*(nt+1),(ns+1)*(nt+1)))]:mesh_tube('Rolled sewn ochre hem',[vs[k] for k in idxs],.009,binding,8)
 # visible little stitch marks alternating small thread segments along sides
 for side in [0,nt]:
  for i in range(1,ns-1,2):
   a=Vector(vs[i*(nt+1)+side]);b=Vector(vs[(i+1)*(nt+1)+side]);mesh_tube('Hand-sewn loop',[a+Vector((0,0,.005)),(a+b)*.5+Vector((0,0,.01)),b+Vector((0,0,.005))],.0025,seam,6)
 # small embroidery applique on dorsal surface
 leaf('Central lotus left',(-.006,.33,.150),(-.10,.28,.164),.035,leafgreen,vein)
 leaf('Central lotus right',(.006,.33,.150),(.105,.28,.164),.035,leafgreen,vein)
 smooth_sphere('Honey drop embroidered stud',(0,.328,.167),(.023,.025,.008),binding,16,8)
 export('stiffles_bog_moss_mantle',(0,.35,.075))
def medallion():
 reset();leather=material('Tea-stained wrapped leather',(.215,.09,.033),.87);brass=material('Aged honey brass',(.55,.285,.055),.48,.65);amber=material('Glossy honey amber resin',(.82,.26,.021),.27,.05,.35);green=material('Glazed moss jade bead',(.065,.28,.09),.38,.15)
 # Collar wraps just outside the neck behind the jaw and shoulders.
 pts=[]
 for i in range(49):
  a=2*pi*i/48;pts.append((.238*cos(a),-.205-.017*cos(a),.033+.23*sin(a)))
 mesh_tube('Rounded leather collar cord',pts,.012,leather,10)
 # Small medallion on one side of neck remains readable three-quarter and avoids jaw.
 mesh_tube('Short leather pendant loop',[(.237,-.207,.034),(.265,-.222,-.018),(.265,-.23,-.085)],.009,leather,8)
 smooth_sphere('Bronze pressed honey seal',(.267,-.233,-.114),(.025,.069,.067),brass,32,16)
 smooth_sphere('Amber glazed centre',(.288,-.233,-.114),(.012,.052,.051),amber,32,16)
 for i in range(6):
  a=i*pi/3;smooth_sphere('Jade pressed rivet',(.29,-.233+cos(a)*.057,-.114+sin(a)*.057),(.009,.009,.009),green,12,8)
 # Honey-cell linework on the oval cabochon.
 coords=[]
 for i in range(7):
  a=i*pi/3;coords.append((.300,-.233+cos(a)*.033,-.114+sin(a)*.036))
 mesh_tube('Raised hexagonal seal',coords,.003,brass,6)
 export('stiffles_bog_honey_medallion',(0,-.205,.033))
def fascinator():
 reset();reed=material('Damp olive reed blades',(.152,.25,.046),.82);stalk=material('Dried ochre swamp grass',(.43,.29,.078),.87);seed=material('Velvety brown cattail head',(.20,.087,.028),.93);pin=material('Aged bronze pin',(.42,.25,.083),.52,.67);silk=material('Deep honey gold ribbon',(.66,.33,.057),.65)
 # An asymmetric hat decoration; clips onto the outside of the existing cap, not through the horns.
 b=(-.16,-.646,.59)
 smooth_sphere('Curved hat brooch base',b,(.028,.033,.035),pin,24,12)
 for i,(x,y,z) in enumerate([(-.26,-.655,.87),(-.32,-.62,.78),(-.205,-.70,.80)]):
  mid=(b[0]+(x-b[0])*.63,b[1]+(y-b[1])*.59,b[2]+(z-b[2])*.59)
  mesh_tube('Gentle bent reed stalk',[b,mid,(x,y,z)],.006,stalk,8)
  o=smooth_sphere('Soft cattail seed pod',(x,y,z),(.020,.022,.052),seed,24,12);o.rotation_euler=(.15,-.23-i*.15,0)
 leaf('Wide reed blade',b,(-.32,-.67,.705),.028,reed,stalk)
 leaf('Fine reed blade',b,(-.14,-.735,.72),.018,reed,stalk)
 for side in [-1,1]:
  mesh_tube('Silk bow loop',[b,(b[0]+side*.045,b[1]-.019,b[2]+.025),(b[0]+side*.070,b[1]-.023,b[2]+.006),(b[0]+side*.03,b[1]-.028,b[2]-.012),b],.009,silk,7)
 export('stiffles_bog_cattail_hatpin',b)

def larry_canteen():
 reset()
 brass=material('Antique brass canteen frame',(.57,.29,.055),.42,.62);jade=material('Rich glazed frog-green ceramic',(.045,.26,.081),.27,.05,.40);cream=material('Honey cream enamel eyes',(.87,.81,.49),.36,.05);ink=material('Black green glass pupils',(.012,.025,.018),.25,.0);leather=material('Supple weathered chestnut leather',(.23,.085,.022),.79);honey=material('Warm glaze highlights',(.67,.32,.063),.35)
 # A comically frog-shaped kettle lashed outside Larry's existing saddle. Right side, not a new floating device.
 c=(.36,.23,-.10)
 smooth_sphere('Glazed hollow round frog kettle',c,(.105,.148,.113),jade,36,20)
 torus('Antique circular lid rim',(.36,.23,.018),.062,.009,brass,scale=(.88,1.05,1))
 smooth_sphere('Rounded sealed lid',(.36,.23,.016),(.055,.066,.020),jade,24,12)
 smooth_sphere('Honey bead lid finial',(.36,.23,.041),(.023,.024,.014),honey,20,10)
 # Frog eyes sit on forward face; protruding glazed spout at opposite end.
 for y in [.152,.303]:
  smooth_sphere('Frog cheek glazed eye bump',(.411,y,-.023),(.060,.044,.045),jade,24,12)
  smooth_sphere('Enamel eye',(.462,y,-.015),(.013,.025,.024),cream,20,12)
  smooth_sphere('Dark green pupils',(.473,y-.005,-.012),(.006,.010,.014),ink,16,8)
 mesh_tube('Little kettle smile',[(.466,.18,-.104),(.472,.205,-.12),(.475,.23,-.126),(.472,.255,-.12),(.466,.28,-.104)],.004,ink,8)
 mesh_tube('Gooseneck pouring spout',[(.35,.345,-.12),(.35,.397,-.095),(.35,.419,-.045),(.35,.409,.002)],.026,jade,12)
 torus('Ceramic spout lip',(.35,.409,.002),.021,.005,brass,rot=(.15,0,0))
 mesh_tube('Kettle carrying bronze loop',[(.341,.137,-.006),(.341,.10,.052),(.341,.17,.079),(.341,.29,.079),(.341,.36,.052),(.341,.327,-.006)],.009,brass,9)
 for y in [.158,.30]:
  mesh_tube('Canteen saddle leather fastening',[(.24,y,.05),(.29,y,.09),(.34,y,.058),(.36,y,.019)],.018,leather,8)
 export('larry_bog_frog_kettle',(.24,.23,.05))
def ralph_umbrella():
 reset()
 green=material('Glossy bog lily leaf',(.08,.31,.07),.38,0,.14);gold=material('Golden leaf vein',(.38,.48,.10),.55);stem=material('Dark russet bamboo stem',(.26,.14,.055),.77);leather=material('Dark soft strap',(.10,.059,.025),.83);flower=material('Faint rose lily flower petals',(.87,.37,.47),.45,0,.12);pink=material('Warm honey stamens',(.93,.6,.07),.48)
 # Never attach to the moving gesture hand. A small whimsical shade mounted to a backpack-style shoulder clip.
 origin=(.10,.244,.58)
 mesh_tube('Woven shoulder clip mount',[(.02,.246,.53),(.103,.274,.56),(.145,.275,.64),(.1,.239,.681)],.021,leather,8)
 mesh_tube('Curved long lily parasol stem',[origin,(.14,.30,.78),(.19,.35,1.02),(.165,.21,1.19),(0,.035,1.28)],.016,stem,12)
 # Lilypad canopy has characteristic slit and rolled lobe. Leaves remain above the real 1m frog head.
 vs=[];faces=[];ns=11;nt=56
 for j in range(ns+1):
  r=.025+(.38-.025)*j/ns
  for i in range(nt+1):
   a=.15+2*pi*.952*i/nt
   x=r*cos(a);y=.92*r*sin(a)
   z=1.30-.07*(r/.38)**1.8+.019*sin(3*a)*(r/.38)**3+.009*cos(10*a)*(r/.38)**6
   vs.append((x,y+.035,z))
 for j in range(ns):
  for i in range(nt):
   k=j*(nt+1)+i;faces.append((k,k+1,k+nt+2,k+nt+1))
 o=mesh('Lily pad parasol with natural notch',vs,faces,green);sol=o.modifiers.new('Organic canopy thickness','SOLIDIFY');sol.thickness=.006;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=sol.name)
 for i in range(0,nt+1,6):mesh_tube('Radiating leaf veins',[(vs[j*(nt+1)+i][0],vs[j*(nt+1)+i][1],vs[j*(nt+1)+i][2]+.004) for j in range(ns+1)],.003,gold,6)
 mesh_tube('Curled leaf rim',vs[-(nt+1):],.005,green,8)
 for i in range(8):
  a=i*pi/4
  leaf('Small water-lily petal',(0,.035,1.305),(.089*cos(a),.035+.089*sin(a),1.35),.021,flower)
 smooth_sphere('Golden lily pollen dome',(0,.035,1.332),(.025,.025,.016),pink,20,10)
 export('ralph_bog_lilypad_parasol',origin)
mantle();medallion();fascinator();larry_canteen();ralph_umbrella()

