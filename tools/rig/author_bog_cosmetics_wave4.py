"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave4.py -- /absolute/output/cosmetics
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



def spectacles():
 reset()
 brass=material('Warm tarnished gold spectacles chain',(.58,.34,.10),.43,.62);jade=material('Translucent-look mint glass beads',(.13,.43,.26),.29,.10,.24);pearl=material('Cream honey bead',(.87,.67,.32),.31,.08,.18);dark=material('Aged brown leather rubber tip',(.14,.072,.029),.83)
 # Two miniature side chains use actual spectacles bbox x[-.129,.084], y[-.317,-.151], z[.78,.857].
 c=(-.025,-.237,.815)
 for side,pts in [(-1,[(-.124,-.252,.825),(-.143,-.222,.801),(-.161,-.216,.754),(-.147,-.183,.712),(-.126,-.14,.73)]),(1,[(.081,-.246,.825),(.121,-.252,.804),(.143,-.252,.755),(.134,-.223,.712),(.114,-.159,.73)])]:
  vals=[Vector(p) for p in pts]
  # smooth Catmull Rom traversal for a gentle droop
  samples=[]
  for k in range(len(vals)-1):
   a=vals[max(0,k-1)];b=vals[k];cc=vals[k+1];d=vals[min(len(vals)-1,k+2)]
   for j in range(7):
    t=j/7;samples.append(.5*((2*b)+(-a+cc)*t+(2*a-5*b+4*cc-d)*t*t+(-a+3*b-3*cc+d)*t*t*t))
  samples.append(vals[-1])
  mesh_tube('Thin dangling spectacle bead cord',samples,.003,brass,8)
  for i in range(2,len(samples)-1,3):
   p=samples[i];r=.0068 if i%2 else .0079;smooth_sphere('Small jade and honey bead',p,(r,r,r),jade if i%2 else pearl,12,8)
  smooth_sphere('Small leather end holder',pts[0],(.008,.008,.008),dark,12,8)
  # Small teardrop ornament at natural bottom rather than covering face.
  p=vals[3]+Vector((0,-.005,-.014))
  smooth_sphere('Tiny honey teardrop chain charm',p,(.010,.009,.015),pearl,20,12)
 export('ram_bog_spectacle_chain',c)
def crocheted():
 reset();wool=woven_wool();stripe=material('Soft mauve wool crochet edge',(.32,.10,.13),.91);cream=material('Old golden cream chunky crochet yarn',(.74,.55,.24),.87);leafcol=material('Olive leaf embroidery',(.24,.34,.085),.93)
 c=(.073,.22,.67)
 # Granny's hunched back rises toward existing hood: small crochet capelet hugs jacket shoulders, no forearms/cane/chime.
 vs=[];faces=[];ns=18;nt=32
 for j in range(ns+1):
  t=j/ns
  for i in range(nt+1):
   a=(i/nt-.5)*pi*.91
   width=.119+.153*sin(t*pi*.60)
   x=.073+width*sin(a)
   y=.213+.14*t-.045*sin(a)**2 + .010*cos(16*a)*t**4
   z=.803-.260*t-.061*sin(a)**2+.009*sin(7*a)*t**4
   vs.append((x,y,z))
 for j in range(ns):
  for i in range(nt):
   k=j*(nt+1)+i;faces.append((k,k+1,k+nt+2,k+nt+1))
 o=mesh('Curved woven wool capelet',vs,faces,wool);uv=o.data.uv_layers.new(name='CrochetUV')
 for f in o.data.polygons:
  for l in f.loop_indices:
   k=o.data.loops[l].vertex_index;uv.data[l].uv=(k%(nt+1)/nt,k//(nt+1)/ns)
 mod=o.modifiers.new('Soft fabric thickness','SOLIDIFY');mod.thickness=.006;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 for j in [ns-2,ns]:
  start=j*(nt+1);mesh_tube('Mauve hand crocheted stripe',vs[start:start+nt+1],.007,stripe,8)
 # Lace edging loops have genuine open fingers/scallops rather than flat painted dots.
 for j in range(0,nt-1,2):
  a=Vector(vs[ns*(nt+1)+j]);b=Vector(vs[ns*(nt+1)+j+2]);mid=(a+b)*.5
  coords=[a,a.lerp(mid,.55)+Vector((0,.008,-.017)),mid+Vector((0,.012,-.025)),b.lerp(mid,.55)+Vector((0,.008,-.017)),b]
  mesh_tube('Open crochet lace scallop',coords,.004,cream,7)
 for side in [0,nt]:
  mesh_tube('Bound crochet side',[vs[j*(nt+1)+side] for j in range(ns+1)],.005,stripe,8)
 # Back wool embroidery is a little leaf/vine with upper strands protruding.
 for x in [-.035,.04,.115,.19]:
  leaf('Hand embroidered marsh leaf',(x,.343,.608),(x+.028,.325,.656),.014,leafcol,cream)
 export('ram_bog_crochet_shawl',c)
def basket():
 reset();wicker=material('Old warm ochre willow strips',(.40,.23,.070),.89);dark=material('Deep bark-brown alternating wicker',(.22,.107,.032),.91);light=material('Light straw woven top rim',(.62,.39,.12),.84);wool=material('Mauve knitting yarn',(.44,.096,.19),.94);green=material('Moss-green knitting yarn',(.13,.29,.065),.94);leather=material('Weathered brown leather basket strap',(.22,.075,.022),.81);wood=material('Smooth ash knitting needles',(.68,.46,.21),.63)
 c=(.292,.22,.467)
 # Open basket at back hip; not on cane side in front.
 x,y,z=c
 loft('Curved willow basket body',[(x,y,z-.084,.055,.053,0),(x,y,z-.066,.079,.075,0),(x,y,z-.007,.093,.087,0),(x,y,z+.035,.093,.086,0)],dark,n=32,cap=False)
 # woven alternation: vertical strips and horizontal rings around the true shell
 for j in range(7):
  t=j/6;zz=z-.063+t*.096;rx=.079+t*.014;ry=.075+t*.011
  pts=[]
  for i in range(49):
   a=2*pi*i/48;d=.0025*cos(a*14+j*pi)
   pts.append((x+(rx+d)*cos(a),y+(ry+d)*sin(a),zz))
  mesh_tube('Handwoven willow weft',pts,.004,wicker,6)
 for i in range(14):
  a=2*pi*i/14
  mesh_tube('Vertical wicker ribs',[(x+.059*cos(a),y+.057*sin(a),z-.079),(x+.079*cos(a),y+.076*sin(a),z-.058),(x+.094*cos(a),y+.088*sin(a),z+.035)],.0045,light,6)
 oval_tube('Heavy rolled wicker opening',x,y,z+.036,.093,.087,.009,light,n=36)
 smooth_sphere('Visible mauve yarn ball',(x-.024,y+.011,z+.036),(.038,.038,.033),wool,24,12)
 smooth_sphere('Visible moss yarn ball',(x+.035,y-.022,z+.038),(.034,.034,.031),green,24,12)
 for bx,by,bz,r,m in [(x-.024,y+.011,z+.036,.037,light),(x+.035,y-.022,z+.038,.033,light)]:
  for a in range(5):
   coords=[]
   for k in range(26):
    t=k/25;angle=t*pi*2
    coords.append((bx+r*cos(angle)*cos(a*.53),by+r*cos(angle)*sin(a*.53),bz+r*sin(angle)*.75))
   mesh_tube('Visible wool thread windings',coords,.0015,m,5)
 for x1 in [x-.015,x+.032]:
  mesh_tube('Slanted wooden knitting needle',[(x1,y,z+.026),(x1+.060,y-.021,z+.12)],.004,wood,8)
  smooth_sphere('Wooden needle cap',(x1+.060,y-.021,z+.12),(.007,.007,.007),wood,12,8)
 mesh_tube('Leather basket attachment loop',[(x-.05,y,z+.045),(x-.073,y,z+.104),(x-.085,y-.055,z+.115),(x-.10,y-.063,z+.04)],.012,leather,8)
 for o in bpy.context.scene.objects:
  if o.type=='MESH':o.location.z-=.02
 export('ram_bog_knitting_basket',Vector(c)+Vector((0,0,-.02)))
def ear_lotus():
 reset();brass=material('Antique honey brass hoop',(.63,.38,.085),.35,.68);pink=material('Glazed rose lotus petals',(.77,.11,.32),.30,.05,.25);cream=material('Golden stamen honey bead',(.91,.54,.07),.33,.12);jade=material('Deep jade-green dangling leaf',(.06,.31,.10),.4,.08)
 c=(.127,-.215,.956)
 torus('Tiny pierced brass ear hoop',c,.017,.0035,brass,rot=(pi/2,0,0))
 mesh_tube('Small hanging clasp',[(.127,-.215,.939),(.138,-.226,.923),(.141,-.230,.914)],.0034,brass,8)
 b=Vector((.141,-.232,.906))
 for i in range(7):
  a=2*pi*i/7
  leaf('Molded glazed lotus petal',b,b+Vector((.019*cos(a),-.003,.021*sin(a))),.009,pink)
 smooth_sphere('Gold honey beaded lotus center',b+Vector((0,-.008,0)),(.008,.005,.008),cream,16,8)
 leaf('Little jade charm leaf',(b.x,b.y,b.z-.008),(b.x+.012,b.y,b.z-.026),.006,jade)
 export('alf_bog_lotus_earring',c)
def anklets():
 for side,c,rx,ry in [('left',(-.066,-.118,.146),.038,.038),('right',(.065,-.074,.146),.042,.044)]:
  reset();leather=material('Braided dark leather ankle tie',(.21,.095,.035),.83);red=material('Warm coral festival beads',(.64,.055,.032),.38,.03,.20);green=material('Moss jade beads',(.04,.31,.115),.33,.1,.18);gold=material('Ochre festival brass',(.71,.43,.075),.39,.62);violet=material('Lilac glass trade bead',(.30,.12,.41),.38,0,.2)
  x,y,z=c
  for i in [0,1]:oval_tube('Double braided ankle tie',x,y,z+(i-.5)*.014,rx,ry,.0038,leather,n=32)
  for i in range(12):
   a=2*pi*i/12;p=(x+rx*cos(a),y+ry*sin(a),z)
   smooth_sphere('Rounded multicolor festival bead',p,(.007,.007,.008),[red,green,gold,violet][i%4],12,8)
  for i in [-1,1]:
   p=(x+i*.015,y-ry,z-.014)
   mesh_tube('Short decorative gold thread',[(p[0],p[1],z-.004),p],.002,gold,6)
   smooth_sphere('Tiny decorative ankle bell',p,(.008,.008,.010),gold,16,8)
  export('alf_bog_festival_anklet_'+side,c)
def tail_charm():
 reset();silk=material('Tie-dyed moss silk tail ribbon',(.20,.38,.09),.81);gold=material('Warm braided gold cord',(.64,.43,.10),.83);red=material('Glazed russet mushroom painted cap',(.55,.075,.040),.36,.05,.20);white=material('Cream painted mushroom flecks',(.91,.76,.48),.65);wood=material('Warm carved pale timber stalk',(.67,.42,.18),.73)
 c=(-.17,.353,.492)
 # Tied on native tuft, not hand-held guitar props. Small underside charm follows existing tail tuft bone.
 x,y,z=c
 oval_tube('Tail tuft ribbon ring',x,y,z,.035,.033,.006,silk,n=32)
 for s in [-1,1]:
  mesh_tube('Little woven bow',[(x,y+.031,z),(x+s*.047,y+.042,z+.022),(x+s*.066,y+.045,z-.005),(x+s*.016,y+.042,z-.018),(x,y+.031,z)],.007,silk,7)
 mesh_tube('Tiny dangling cord',[(x,y+.033,z),(x-.015,y+.052,z-.036),(x-.012,y+.051,z-.072)],.0035,gold,8)
 cx=x-.012;cy=y+.051;cz=z-.078
 loft('Carved smooth mushroom cap',[(cx,cy,cz-.014,.029,.027,0),(cx,cy,cz-.003,.034,.032,0),(cx,cy,cz+.011,.028,.026,0),(cx,cy,cz+.017,.013,.012,0)],red,n=30,cap=True)
 smooth_sphere('Mushroom little timber stem',(cx,cy,cz-.028),(.011,.011,.020),wood,20,12)
 for a in [0,2*pi/3,4*pi/3]:
  smooth_sphere('Cream polka dot mushroom cap',(cx+.023*cos(a),cy+.022*sin(a),cz+.009),(.006,.006,.003),white,12,8)
 export('alf_bog_mushroom_tassel',c)
spectacles();crocheted();basket();ear_lotus();anklets();tail_charm()
