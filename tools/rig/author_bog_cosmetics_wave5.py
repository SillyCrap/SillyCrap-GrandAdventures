"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave5.py -- /absolute/output/cosmetics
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




def duck():
 reset();yellow=material('Honey yellow rubber duck enamel',(.91,.53,.025),.28,0,.30);orange=material('Orange duck squishy bill',(.88,.24,.022),.40,0,.12);black=material('Glossy jet black bead eyes',(.012,.008,.004),.22);cream=material('Tiny cream eye highlights',(.92,.86,.58),.3);green=material('Mossy green hat clip',(.08,.25,.095),.60,.1)
 c=(.025,-.38,.997)
 # Tiny rubber duck riding high on actual detached cowboy hat, no replacement or physics.
 x,y,z=c
 smooth_sphere('Rounded duck floating body',(x,y,z+.025),(.051,.069,.032),yellow,32,16)
 smooth_sphere('Rounded duck upright head',(x,y-.042,z+.063),(.035,.036,.036),yellow,28,16)
 smooth_sphere('Sculpted orange bill',(x,y-.076,z+.056),(.022,.029,.012),orange,24,12)
 for s in [-1,1]:
  smooth_sphere('Little black eyes',(x+s*.027,y-.062,z+.071),(.008,.006,.009),black,16,10)
  smooth_sphere('Cheery eye gleam',(x+s*.029,y-.065,z+.075),(.003,.003,.003),cream,12,8)
  smooth_sphere('Little molded duck wing',(x+s*.039,y+.006,z+.032),(.018,.041,.017),yellow,24,12)
 leaf('Upturned short rubber duck tail',(x,y+.052,z+.026),(x,y+.081,z+.05),.025,yellow)
 smooth_sphere('Tiny green saddle-style hat clip',(x,y,z+.002),(.036,.035,.009),green,20,12)
 export('casey_bog_rubber_duck_hat',c)
def pennant():
 reset();green=woven_wool();gold=material('Golden saddle braid',(.65,.39,.075),.84);cream=material('Cream stylized derby duck embroidery',(.94,.74,.20),.76);dark=material('Dark waxed leather clasp',(.20,.085,.032),.8);brass=material('Brass saddle clips',(.61,.36,.08),.42,.62)
 c=(.205,.218,.593)
 # Right-side racing swallowtail pennant, leaves left saddle jug and chest rope entirely intact.
 vs=[];faces=[];ns=12;nt=30
 for j in range(ns+1):
  t=j/ns
  for i in range(nt+1):
   a=(i/nt-.5)*2
   y=.218+a*(.083-.007*t)
   z=.660-.163*t+(.036*(1-abs(a))*t**4)
   x=.208+.015*sin(pi*t)+.012*sin(3*a+4*t)*t*t
   vs.append((x,y,z))
 for j in range(ns):
  for i in range(nt):
   k=j*(nt+1)+i;faces.append((k,k+1,k+nt+2,k+nt+1))
 o=mesh('Swallowtail green racing pennant',vs,faces,green);uv=o.data.uv_layers.new(name='PennantUV')
 for f in o.data.polygons:
  for l in f.loop_indices:
   k=o.data.loops[l].vertex_index;uv.data[l].uv=(k%(nt+1)/nt,k//(nt+1)/ns)
 mod=o.modifiers.new('Double-sided cloth','SOLIDIFY');mod.thickness=.004;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 for k in [[j*(nt+1) for j in range(ns+1)],[j*(nt+1)+nt for j in range(ns+1)],list(range(ns*(nt+1),(ns+1)*(nt+1)))]:mesh_tube('Gold derby pennant piping',[vs[i] for i in k],.005,gold,7)
 for y in [.156,.28]:
  mesh_tube('Saddle leather attachment loop',[(.17,y,.676),(.206,y,.689),(.223,y,.665),(.215,y,.647)],.009,dark,8)
  smooth_sphere('Little bronze saddle clip',(.224,y,.659),(.008,.010,.010),brass,16,8)
 # Stylized embroidered race-wave logo rather than a duplicated prop.
 for zj in [.595,.575,.555]:
  coords=[(.229,.172+i*.009,zj+.006*sin(i*pi*.46)) for i in range(11)]
  mesh_tube('Raised honey-colored derby wave stitch',coords,.003,cream,6)
 export('casey_bog_derby_pennant',c)
def gaiters():
 for side,c,rx,ry in [('left',(-.091,.329,.103),.036,.036),('right',(.105,.318,.103),.039,.040)]:
  reset();wax=material('Pond-dark green waxed boot canvas',(.067,.17,.105),.50,0,.12);brown=material('Soft earth-brown leather lower rim',(.20,.085,.026),.71);cream=material('Warm pale seam stitching',(.71,.51,.22),.82);brass=material('Weathered brass buckles',(.50,.25,.044),.51,.64);mud=material('Dark drying mud spots',(.095,.05,.024),.87)
  x,y,z=c
  loft('Fitted calf gaiter shell',[(x,y,z-.039,rx*1.05,ry*1.12,0),(x,y,z-.016,rx*.92,ry*.98,0),(x,y+.003,z+.016,rx,ry,0),(x,y+.003,z+.038,rx*.98,ry*.94,0)],wax,n=36,cap=False)
  for zz in [z-.039,z+.038]:
   oval_tube('Rolled soft leather rim',x,y,zz,rx*(1.06 if zz<z else 1.0),ry*(1.11 if zz<z else .98),.0045,brown,n=36)
  mesh_tube('Visible vertical gaiter seam',[(x+.021,y-ry*.88,z-.034),(x+.018,y-ry*.95,z),(x+.018,y-ry*.94,z+.034)],.0029,cream,6)
  for zz in [z+.005,z+.026]:
   mesh_tube('Small horizontal leather fastening',[(x-.028,y-ry*.75,zz),(x,y-ry*1.04,zz),(x+.031,y-ry*.75,zz)],.0045,brown,7)
   smooth_sphere('Tiny bronze buckle',(x+.018,y-ry*.96,zz),(.011,.004,.008),brass,16,8)
  for a,r in [(-1.5,.010),(-.8,.006),(-2.2,.007)]:
   smooth_sphere('Drying mud fleck',(x+rx*cos(a),y+ry*sin(a),z-.02),(r,r*.4,r*.6),mud,12,8)
  export('casey_bog_mud_gaiter_'+side,c)
def hatlamp():
 reset();brass=material('Warm worn bronze firefly jar hardware',(.51,.26,.055),.45,.65);glass=material('Amber glazed jar glass',(.91,.46,.05),.22,.15,.33);jade=material('Dark pine green band',(.035,.15,.05),.65);cream=material('Bright honey-colored firefly shapes',(.99,.75,.19),.21,.03,.35);dark=material('Dark tiny insect details',(.11,.045,.013),.75)
 c=(.187,-.17,.894)
 # Small novelty firefly hatlamp sits at the brim edge. It is a visual resin jar, no scene light.
 x,y,z=c
 smooth_sphere('Low curved clip on fedora edge',(x,y,z),(.034,.032,.010),jade,24,12)
 loft('Tiny amber firefly jar',[(x,y,z+.009,.026,.027,0),(x,y,z+.02,.037,.039,0),(x,y,z+.058,.037,.039,0),(x,y,z+.069,.026,.027,0)],glass,n=32,cap=True)
 for zz,r in [(z+.010,.028),(z+.068,.027)]:
  oval_tube('Bronze jar rim',x,y,zz,r,r,.0048,brass,n=28)
 for a in [0,pi/2,pi,3*pi/2]:
  mesh_tube('Miniature bronze jar ribs',[(x+.027*cos(a),y+.027*sin(a),z+.011),(x+.039*cos(a),y+.039*sin(a),z+.038),(x+.027*cos(a),y+.027*sin(a),z+.068)],.0025,brass,6)
 smooth_sphere('Bronze cap',(x,y,z+.073),(.030,.029,.008),brass,24,12)
 mesh_tube('Tiny curved jar handle',[(x-.015,y,z+.073),(x-.022,y,z+.095),(x,y,z+.105),(x+.022,y,z+.095),(x+.015,y,z+.073)],.0035,brass,8)
 for dx,dz in [(-.013,.029),(.015,.050),(.008,.021)]:
  b=(x+dx,y-.038,z+dz)
  smooth_sphere('Stylized trapped firefly bead',b,(.008,.003,.009),cream,16,8)
  for s in [-1,1]:
   smooth_sphere('Tiny clasp firefly wing',(b[0]+s*.007,b[1]-.002,b[2]+.002),(.004,.003,.006),cream,12,8)
 export('gomez_bog_firefly_hatlamp',c)
def magnifier():
 reset();brass=material('Worn golden optical frame',(.55,.33,.071),.43,.69);glass=material('Pale celadon optical resin',(.13,.36,.29),.24,.15,.37);leather=material('Dark brown leather lapel clip',(.14,.059,.024),.82);gold=material('Polished small clasp',(.73,.46,.13),.36,.61)
 c=(-.133,-.140,.592)
 # Small actual ring with resin lens and handle, clip to coat lapel not face or moving wrists.
 x,y,z=c
 smooth_sphere('Leather optical lapel back clip',(x,y+.008,z),(.024,.012,.028),leather,24,12)
 torus('Round magnifier gold rim',(x,y-.022,z-.015),.035,.006,brass,rot=(pi/2,0,0))
 smooth_sphere('Green curved thick optical lens',(x,y-.024,z-.015),(.030,.011,.030),glass,32,16)
 mesh_tube('Decorative curved magnifier handle',[(x+.021,y-.022,z-.044),(x+.039,y-.027,z-.068),(x+.048,y-.029,z-.085)],.008,brass,10)
 smooth_sphere('Polished walnut handle end',(x+.048,y-.029,z-.085),(.009,.007,.013),leather,20,10)
 mesh_tube('Tiny hooked lapel chain',[(x-.012,y+.006,z+.025),(x-.026,y-.008,z+.048),(x-.012,y-.019,z+.055)],.004,gold,7)
 export('gomez_bog_detective_magnifier',c)
def pouch():
 reset();wax=material('Worn waterproof ochre tackle canvas',(.32,.24,.08),.78);green=material('Forest green pouch flap',(.052,.17,.067),.67);leather=material('Supple leather tackle straps',(.16,.075,.025),.81);brass=material('Dull bronze clasp',(.48,.24,.048),.53,.58);cream=material('Worn cream seam twine',(.73,.55,.23),.82);red=material('Glazed reed fishing bobber red tip',(.71,.063,.037),.38)
 c=(.224,.105,.355)
 # Small slim asymmetrical marsh tackle envelope worn on side of Gomez's coat behind hands.
 x,y,z=c
 smooth_sphere('Rounded waxed canvas tackle body',(x+.020,y,z),(.06,.075,.088),wax,28,16)
 smooth_sphere('Rounded overlapping green waterproof flap',(x+.042,y,z+.041),(.027,.074,.041),green,24,12)
 mesh_tube('Rounded flap piping',[(x+.065,y+.069*cos(a),z+.04+.035*sin(a)) for a in [i*pi/18 for i in range(37)]],.0036,cream,6)
 for y1 in [y-.039,y+.039]:
  mesh_tube('Brown tackle closure thread',( (x+.055,y1,z+.06),(x+.069,y1,z+.01),(x+.057,y1,z-.034)),.007,leather,8)
  smooth_sphere('Bronze pouch little buckle',(x+.073,y1,z+.013),(.006,.011,.012),brass,16,8)
 mesh_tube('Small stitched belt loop',[(x-.020,y-.028,z+.06),(x-.024,y-.028,z+.125),(x+.024,y-.028,z+.107),(x+.031,y-.028,z+.058)],.010,leather,8)
 # A jaunty miniature red and cream float attached to the outer side.
 smooth_sphere('Cream fishing bobber lower body',(x+.077,y+.061,z-.026),(.018,.013,.022),cream,20,10)
 smooth_sphere('Red bobber tip',(x+.077,y+.061,z-.012),(.018,.013,.011),red,20,10)
 mesh_tube('Thin securing bobber cord',[(x+.064,y+.05,z+.018),(x+.077,y+.064,z-.002)],.003,brass,6)
 export('gomez_bog_tackle_pouch',c)
duck();pennant();gaiters();hatlamp();magnifier();pouch()
