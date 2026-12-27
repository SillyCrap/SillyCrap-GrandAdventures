"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave2.py -- /absolute/output/cosmetics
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

def crown():
 reset()
 reed=material('Reed green weathered woven crown',(.19,.28,.06),.82);gold=material('Golden woven straw',(.57,.36,.10),.82);silk=material('Deep cranberry ribbon',(.38,.025,.03),.69);bronze=material('Weathered tiny brass fittings',(.51,.27,.06),.50,.62);fly=material('Pond mosquito aubergine shell',(.06,.024,.033),.57);wing=material('Pale mint enamel mosquito wings',(.65,.77,.49),.36,.06,.24)
 # Fitted asymmetric small crown on Larry's actual head behind the pilot goggles, between ears.
 c=(-.066,-.51,.793)
 # braided reed circular band subtends only the central head patch; left/right ear roots deliberately clear
 for k in range(2):
  coords=[]
  for i in range(65):
   a=2*pi*i/64
   rad=1+.035*sin(a*9+k*pi)
   coords.append((c[0]+.119*rad*cos(a),c[1]+.094*rad*sin(a),c[2]+.012*sin(a*9+k*pi)))
  mesh_tube('Double woven reed band',coords,.009,gold if k==0 else reed,8)
 # Three distinct leaf uprights frame a small goofy mosquito figurine; not the same cattail piece.
 for tip in [(-.14,-.57,.905),(-.066,-.574,.917),(.016,-.57,.90)]:
  leaf('Upturned pointed marsh reed',(-.066+(tip[0]+.066)*.62,-.578,.798),tip,.017,reed,gold)
 # Mini royal mosquito perched across the crown's front edge.
 b=(-.065,-.596,.895)
 smooth_sphere('Miniature ceramic mosquito abdomen',b,(.022,.039,.021),fly,24,12)
 smooth_sphere('Mosquito thorax',(-.065,-.628,.905),(.021,.025,.022),bronze,20,10)
 smooth_sphere('Tiny black bead head',(-.065,-.648,.912),(.018,.019,.016),fly,20,10)
 for side in [-1,1]:
  smooth_sphere('Comical mosquito bulb eye',(-.065+side*.016,-.655,.919),(.009,.011,.009),bronze,16,8)
  leaf('Curved little enamel mosquito wing',(-.065+side*.007,-.61,.911),(-.065+side*.061,-.582,.958),.026,wing,bronze)
  mesh_tube('Wiry bent insect leg',[(-.065+side*.013,-.61,.895),(-.065+side*.034,-.59,.876),(-.065+side*.041,-.60,.842)],.003,fly,6)
 mesh_tube('Silly projecting needle nose',[(-.065,-.66,.912),(-.065,-.685,.901),(-.065,-.709,.894)],.0027,bronze,6)
 # small rear silk knot and tails
 for side in [-1,1]:
  mesh_tube('Cranberry ribbon tied at back',[(c[0],c[1]+.096,c[2]),(c[0]+side*.05,c[1]+.12,c[2]+.022),(c[0]+side*.066,c[1]+.12,c[2]-.009),(c[0]+side*.018,c[1]+.11,c[2]-.02),(c[0],c[1]+.096,c[2])],.009,silk,7)
 export('larry_bog_reed_crown',c)
def badge():
 reset()
 # A polished brass teaspoon with glazed honey-drop pearl clipped to scarf.
 brass=material('Warm antique engraved silver-brass',(.62,.43,.18),.32,.72);jade=material('Deep jade cloisonne enamel',(.035,.24,.10),.32,.15,.28);amber=material('Translucent-look amber glazed tea drop',(.92,.34,.035),.23,.07,.4);leather=material('Worn burgundy backing leather',(.27,.037,.035),.79)
 # Its face is lateral +X off the visible scarf, not on the muzzle/chest.
 c=(.184,-.445,-.055)
 smooth_sphere('Brooch leather oval',c,(.022,.074,.105),leather,28,14)
 torus('Braided gold edge',(.205,-.445,-.055),.069,.006,brass,rot=(0,pi/2,0),scale=(1.47,1,1))
 smooth_sphere('Hand hammered oval spoon bowl',(.218,-.463,-.088),(.015,.043,.05),brass,30,16)
 smooth_sphere('Inset amber tea drop',(.231,-.463,-.089),(.008,.027,.036),amber,24,12)
 mesh_tube('Curving polished spoon handle',[(.224,-.463,-.05),(.229,-.442,-.007),(.231,-.423,.026),(.221,-.413,.045)],.010,brass,10)
 smooth_sphere('Jade enamel handle end',(.226,-.413,.045),(.011,.017,.019),jade,20,10)
 for z in [-.142,.031]:smooth_sphere('Tiny decorative dot nail',(.206,-.491,z),(.007,.006,.006),brass,12,8)
 export('larry_bog_teaspoon_badge',c)
def showercap():
 reset()
 # Low scalloped proper shower-cap shell with stitched elastic hem. Transparent effect avoided for mobile portability.
 vinyl=material('Glazed turquoise waterproof bonnet',(.065,.32,.30),.33,0,.3);stripe=material('Tinted darker blue green waterproof edge panels',(.025,.19,.18),.41,0,.22);gold=material('Honey-cream ruffled elastic',(.74,.57,.26),.72);bubble=material('Cream iridescent-look glass bubble ornament',(.74,.86,.68),.21,.12,.35)
 c=(.035,-.044,.944)
 n=64;layers=12;vs=[];faces=[]
 for j in range(layers+1):
  t=j/layers
  # Soft ruffled brim follows crown; lower front edge raised to preserve Ralph's huge spectacles.
  r=cos(t*pi*.5)**.81
  for i in range(n):
   a=i*2*pi/n
   wav=1+.043*cos(12*a)*(1-t)
   x=c[0]+.201*r*wav*cos(a);y=c[1]+.166*r*wav*sin(a)
   z=c[2]+.128*sin(t*pi*.5)+.008*cos(12*a)*(1-t)+.043*max(0,-sin(a))*(1-t)
   vs.append((x,y,z))
 for j in range(layers):
  for i in range(n):
   a=j*n+i;b=j*n+(i+1)%n;faces.append((a,b,b+n,a+n))
 faces.append(tuple(range(layers*n,(layers+1)*n)))
 shell=mesh('Rounded ribbed turquoise shower cap',vs,faces,vinyl);shell.data.materials.append(stripe)
 for p in shell.data.polygons:
  if p.index%16 in [0,1] and p.index<(layers*n):p.material_index=1
 mod=shell.modifiers.new('Thin bonnet lining','SOLIDIFY');mod.thickness=.004;bpy.context.view_layer.objects.active=shell;bpy.ops.object.modifier_apply(modifier=mod.name)
 mesh_tube('Cream rolled elastic hem',vs[:n]+[vs[0]],.010,gold,8)
 # Clusters of three very small bubble-shaped ornaments on rear-side cap rather than floating whole world.
 for i,(x,y,z,r) in enumerate([(.154,.036,1.036,.022),(.176,.023,1.017,.014),(.15,.01,1.06,.012)]):
  smooth_sphere('Sewn iridescent bubble bead', (x,y,z),(r,r,r),bubble,20,12)
 export('ralph_bog_shower_cap',c)
def watch():
 reset()
 brass=material('Weathered brass pocket watch case',(.58,.32,.08),.42,.67);face=material('Aged cream porcelain watch dial',(.83,.68,.4),.73);dark=material('Ink-dark watch numbers and hands',(.07,.045,.018),.65);jade=material('Green enamel frog accent',(.048,.22,.09),.38,.12);leather=material('Dark small loop strap',(.16,.07,.035),.79)
 c=(.093,-.172,.552)
 # Clip hangs from outer lapel, clear of the gesture hand and robe pockets. Front +Z in Godot.
 smooth_sphere('Antique watch backing',(.093,-.185,.527),(.053,.018,.056),brass,32,16)
 smooth_sphere('Raised cream dial',(.093,-.202,.527),(.045,.008,.048),face,32,16)
 torus('Rounded honey brass bezel',(.093,-.205,.527),.048,.006,brass,rot=(pi/2,0,0))
 for i in range(12):
  a=2*pi*i/12;v=Vector((cos(a),0,sin(a)));p=Vector((.093,-.214,.527))
  mesh_tube('Minute engraved tick',[p+v*.036,p+v*.041],.0017,dark,5)
 p=Vector((.093,-.216,.527))
 for a,length in [(2.4,.024),(.7,.032)]:
  mesh_tube('Frozen silly watch hand',[p,p+Vector((cos(a),0,sin(a)))*length],.0024,dark,6)
 smooth_sphere('Tiny jade pivot',p,(.006,.003,.006),jade,16,8)
 cylinder('Tiny wind up pin',(.093,-.186,.585),.01,.014,brass)
 torus('Small brass watch ring',(.093,-.186,.596),.012,.004,brass,rot=(pi/2,0,0))
 # Short drape of chain goes up to the lapel clasp and avoids hands.
 for i in range(10):
  t=i/9;x=.093-.043*t;y=-.187+.014*t;z=.602+.078*t-.015*sin(pi*t)
  torus('Individual small chain link',(x,y,z),.008,.0025,brass,rot=(pi/2,0,i*pi/2),scale=(.8,1.3,1))
 smooth_sphere('Tiny green frog clasp',(.05,-.18,.68),(.023,.012,.017),jade,20,10)
 for dx in [-.012,.012]:smooth_sphere('Frog clasp raised bead eyes',(.05+dx,-.191,.69),(.007,.004,.007),brass,12,8)
 export('ralph_bog_pond_watch',c)
crown();badge();showercap();watch()
