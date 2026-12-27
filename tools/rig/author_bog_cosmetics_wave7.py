"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave7.py -- /absolute/output/cosmetics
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






def ladybug():
 reset();red=material('Glazed honey-gold ladybird orange',(.82,.28,.025),.27,0,.32);dark=material('Glossy dark ladybird spots',(.029,.021,.016),.35);cream=material('Gold cream little eye highlights',(.92,.78,.46),.4);green=material('Soft moss green horn clip',(.08,.23,.06),.7);brass=material('Tiny antique brass clip',(.52,.27,.055),.53,.57)
 c=(.196,-.405,.908)
 # Tiny original ladybug toy clips to right horn's outer shoulder, avoiding existing blue bird and both ear tags.
 x,y,z=c
 smooth_sphere('Burnished little horn clip',(x,y,z),(.027,.020,.010),brass,24,12)
 smooth_sphere('Tiny leaf under ladybug',(x+.014,y,z+.010),(.04,.024,.010),green,24,12)
 smooth_sphere('Glossy rounded ladybug wing case',(x+.017,y-.003,z+.027),(.034,.026,.023),red,32,16)
 smooth_sphere('Rounded ladybug dark little head',(x+.017,y-.027,z+.025),(.016,.017,.013),dark,24,12)
 mesh_tube('Thin dark division in wing case',[(x+.017,y-.028,z+.034),(x+.017,y-.008,z+.051),(x+.017,y+.018,z+.038)],.0023,dark,7)
 for ox,oy,oz in [(-.017,-.011,.045),(.017,-.011,.045),(-.024,.010,.036),(.024,.010,.036),(-.010,.017,.043),(.010,.017,.043)]:
  smooth_sphere('Hand placed ladybug spot',(x+.017+ox,y+oy,z+oz),(.0055,.0055,.0028),dark,12,8)
 for side in [-1,1]:
  smooth_sphere('Little ladybug eyes',(x+.017+side*.009,y-.039,z+.030),(.005,.004,.005),cream,12,8)
  mesh_tube('Tiny bent antenna',[(x+.017+side*.008,y-.039,z+.033),(x+.017+side*.014,y-.052,z+.044)],.002,dark,6)
 export('carl_bog_ladybug_horn_clip',c)
def pinwheel():
 reset();wood=material('Warm wooden toy pinwheel shaft',(.43,.23,.07),.79);blue=material('Soft cornflower blue glossy toy blades',(.09,.36,.66),.42,.0,.15);yellow=material('Honey yellow curved toy blades',(.87,.6,.075),.40,.05,.18);red=material('Soft coral pink toy blades',(.73,.14,.12),.43,.0,.18);green=material('Moss green saddle-strap miniature mount',(.10,.22,.048),.85);gold=material('Little golden axle pin',(.67,.36,.06),.42,.55)
 c=(-.08,.35,.696)
 x,y,z=c
 # Playful short picnic pinwheel mounted to current cow back, not an ability, no collision.
 smooth_sphere('Little green felt mount pad',(x,y,z+.003),(.051,.04,.009),green,24,12)
 mesh_tube('Short slightly bent wooden stem',[(x,y,z),(x+.008,y,z+.056),(x+.010,y-.012,z+.13)],.007,wood,10)
 p=Vector((x+.010,y-.022,z+.135))
 for i in range(5):
  a=i*2*pi/5;d=Vector((cos(a),0,sin(a)));q=Vector((-sin(a),0,cos(a)))
  # Each curved petal is shaped like folded paper, with rounded diagonal flap and small thickness.
  base=p+d*.007;tip=p+d*.076
  vs=[base,p+d*.021-q*.019+Vector((0,.012,0)),p+d*.069-q*.021+Vector((0,.016,0)),tip+q*.010+Vector((0,.001,0)),p+d*.043+q*.022+Vector((0,-.008,0)),p+d*.016+q*.012+Vector((0,-.004,0))]
  o=mesh('Curved colorful pinwheel blade',[tuple(v) for v in vs],[(0,1,2,3,4,5)],[blue,yellow,red,blue,yellow][i])
  mod=o.modifiers.new('Rounded thick toy sheet','SOLIDIFY');mod.thickness=.003;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
  mod=o.modifiers.new('Rounded toy edge','BEVEL');mod.width=.001;mod.segments=2;bpy.ops.object.modifier_apply(modifier=mod.name)
 smooth_sphere('Baked decorative golden toy axle',p,(.017,.008,.017),gold,24,12)
 export('carl_bog_picnic_pinwheel',c)
def tailbow():
 reset();blue=material('Woven teal blue lily ribbon',(.08,.27,.39),.73);cream=material('Light cream sewn ribbon edges',(.76,.66,.36),.78);pink=material('Soft satin lotus blossom',(.78,.17,.36),.56,0,.10);gold=material('Honey gold tiny bead clasp',(.71,.43,.08),.52,.12)
 c=(-.20,.566,.378)
 x,y,z=c
 # Miniature bow placed on actual long tail below mid-joint, follows tail rather than hip.
 torus('Soft bent bow strap',(x,y,z),.021,.005,blue,rot=(pi/2,0,0),scale=(1.05,.8,1))
 for side in [-1,1]:
  a=Vector((x,y+.022,z));pts=[a,a+Vector((side*.037,.010,.027)),a+Vector((side*.057,.012,.014)),a+Vector((side*.048,.006,-.012)),a+Vector((side*.016,-.003,-.015)),a]
  mesh_tube('Rounded folded tail ribbon loop',pts,.008,blue,8)
  pts2=[a,a+Vector((side*.038,.006,-.027)),a+Vector((side*.057,.012,-.065))]
  mesh_tube('Short soft ribbon end',pts2,.009,blue,8)
  mesh_tube('Pale stitched ribbon edge',[pts2[0]+Vector((0,.007,0)),pts2[1]+Vector((0,.007,0)),pts2[2]+Vector((0,.007,0))],.0025,cream,6)
 p=Vector((x,y+.034,z))
 for i in range(6):
  a=2*pi*i/6;leaf('Small lotus blossom petal',p,p+Vector((.022*cos(a),.003,.022*sin(a))),.010,pink)
 smooth_sphere('Honey center lotus bead',p+Vector((0,.008,0)),(.008,.007,.008),gold,20,10)
 export('carl_bog_lily_tail_bow',c)
def crown():
 reset();green=material('Moss green soft crown felt',(.08,.26,.055),.82);gold=material('Warm antique gold crown rim',(.62,.33,.057),.44,.62);jade=material('Shiny deep green jade royal gems',(.035,.30,.105),.26,.10,.25);amber=material('Amber honey drop royal crest',(.9,.39,.025),.28,.05,.22);cream=material('Warm pale embroidered rim thread',(.79,.60,.20),.8)
 c=(-.058,-.104,.843)
 x,y,z=c
 # Small royal crown centered between actual eye stalk roots. Not a helmet; no eye obstructions.
 loft('Soft tapered moss crown body',[(x,y,z-.003,.040,.045,0),(x,y,z+.010,.048,.048,0),(x,y,z+.037,.046,.043,0)],green,n=32,cap=False)
 oval_tube('Antique gold lower crown edge',x,y,z+.006,.048,.047,.005,gold,n=32)
 oval_tube('Antique gold upper crown edge',x,y,z+.036,.046,.043,.004,gold,n=32)
 for i in range(5):
  a=2*pi*i/5;xx=x+.046*cos(a);yy=y+.043*sin(a)
  # Curved leaf-shaped crown points rather than hard broad ring hiding stalks.
  leaf('Five upward crown moss leaves',(xx,yy,z+.025),(x+.037*cos(a),y+.035*sin(a),z+.076),.014,green,cream)
  smooth_sphere('Small royal jade stone',(x+.047*cos(a),y+.044*sin(a),z+.027),(.010,.009,.011),jade,16,10)
 smooth_sphere('Miniature honey amber crest',(x,y-.043,z+.037),(.012,.006,.017),amber,24,12)
 export('slug_bog_royal_moss_crown',c)
def pennant():
 reset();green=woven_wool();gold=material('Gold honey edging and pole',(.65,.37,.06),.52,.4);cream=material('Warm cream shell parade emblem',(.88,.66,.24),.76);wood=material('Old moss-brown carved pole',(.32,.16,.044),.80);dark=material('Dark moss shell harness clip',(.045,.13,.025),.78)
 c=(.217,.135,.888)
 x,y,z=c
 # Narrow royal shell parade standard clamped to actual shell, no cape/eye/bottle interference.
 smooth_sphere('Small mossy shell mount',(x,y,z),(.035,.027,.010),dark,24,12)
 mesh_tube('Short carved banner shaft',[(x,y,z),(x+.008,y+.006,z+.070),(x+.011,y+.009,z+.133)],.006,wood,8)
 smooth_sphere('Honey gold finial',(x+.011,y+.009,z+.136),(.011,.011,.011),gold,18,10)
 # Flag flies toward rear (+Y Blender), elliptical ends. Narrow enough not to conceal shell.
 ns=10;nt=20;vs=[];faces=[]
 for j in range(ns+1):
  t=j/ns
  for i in range(nt+1):
   u=i/nt
   xx=x+.010+.012*sin(2*pi*u+2*t)*u
   yy=y+.013+.117*u
   zz=z+.114-(.078-.023*u)*t + .010*sin(u*pi)*u
   vs.append((xx,yy,zz))
 for j in range(ns):
  for i in range(nt):
   k=j*(nt+1)+i;faces.append((k,k+1,k+nt+2,k+nt+1))
 o=mesh('Curved small shell pennant cloth',vs,faces,green);uv=o.data.uv_layers.new(name='PennantUV')
 for f in o.data.polygons:
  for l in f.loop_indices:
   k=o.data.loops[l].vertex_index;uv.data[l].uv=(k%(nt+1)/nt,k//(nt+1)/ns)
 mod=o.modifiers.new('Thin doubled waving cloth','SOLIDIFY');mod.thickness=.003;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 for idx in [list(range(nt+1)),list(range(ns*(nt+1),(ns+1)*(nt+1))),[j*(nt+1)+nt for j in range(ns+1)]]:mesh_tube('Gold flag hem',[vs[k] for k in idx],.0038,gold,7)
 for zz in [z+.067,z+.087]:
  mesh_tube('Royal honey parade water lines',[(x+.023,y+.042+i*.006,zz+.004*sin(i*.8)) for i in range(10)],.0025,cream,6)
 export('slug_bog_shell_pennant',c)
def charm():
 reset();brass=material('Weathered golden charm ring',(.66,.36,.06),.41,.66);jade=material('Rich shiny pale jade gemstone',(.075,.40,.18),.25,.12,.34);amber=material('Glazed honey drop inlay',(.85,.29,.026),.24,.05,.3);dark=material('Weathered brown little belt clip',(.15,.067,.024),.78);cream=material('Pale gold incised ornament',(.86,.62,.18),.5,.12)
 c=(-.090,-.290,.363)
 x,y,z=c
 # Small jade honey droplet hanging below left-central belt: avoids both hands and existing golden waistband.
 smooth_sphere('Leather back belt clip',(x,y+.010,z),(.022,.009,.016),dark,24,12)
 torus('Little golden belt ring',(x,y-.012,z-.011),.013,.0037,brass,rot=(pi/2,0,0))
 mesh_tube('Short charm clasp',[(x,y-.017,z-.020),(x,y-.021,z-.031)],.004,brass,7)
 # Sculpted diamond/teardrop jade charm shape with faceted bevel, simple solid geometry not any floating effect.
 loft('Smooth elongated jade droplet',[(x,y-.023,z-.077,.015,.009,0),(x,y-.023,z-.067,.028,.014,0),(x,y-.023,z-.046,.026,.012,0),(x,y-.023,z-.033,.013,.008,0)],jade,n=28,cap=True)
 smooth_sphere('Inset warm amber honey drop',(x,y-.037,z-.052),(.011,.005,.017),amber,24,12)
 mesh_tube('Gold engraved drop outline',[(x+.020*cos(a),y-.038,z-.053+.024*sin(a)) for a in [i*2*pi/32 for i in range(33)]],.0027,cream,6)
 export('slug_bog_jade_honey_charm',c)
ladybug();pinwheel();tailbow();crown();pennant();charm()
