"""Original decorative accessory masters for exact Stiffles/Larry native model mounts.
Run: blender -b --python author_lantern_jade_dock_cosmetics.py -- OUTPUT_DIRECTORY
Blender +Z up, -Y forward. Mesh component origins are Godot rest-model mount
points; no character model, skin, pose, rig or body physics is edited.
All image maps are original material-directed procedural paintings.
"""
import bpy, math, sys
from mathutils import Vector, Matrix
from pathlib import Path
import numpy as np
pi=math.pi
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve();OUT.mkdir(parents=True,exist_ok=True)

def reset():bpy.ops.wm.read_factory_settings(use_empty=True)
def put_image(name,a,noncolor=False):
 a=np.asarray(a,dtype=np.float32)
 if a.ndim==2:a=np.repeat(a[:,:,None],3,axis=2)
 h,w,_=a.shape;g=bpy.data.images.new(name,width=w,height=h,alpha=True)
 if noncolor:g.colorspace_settings.name='Non-Color'
 rgba=np.concatenate((np.clip(a,0,1),np.ones((h,w,1),dtype=np.float32)),axis=2)
 g.pixels.foreach_set(rgba.flatten());g.update();g.pack();return g
def mat(name,color,rough=.6,metal=0.,pattern='solid',seed=4):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 nodes=m.node_tree.nodes;p=nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if pattern=='solid':return m
 n=256;rng=np.random.default_rng(seed);u,v=np.meshgrid(np.arange(n)/n,np.arange(n)/n)
 cloud=np.sin(u*19+np.sin(v*12)*1.3)*np.cos(v*17-u*7)
 speck=rng.normal(0,.035,(n,n))
 if pattern=='bamboo':
  fibers=np.sin(u*2*pi*54+2*np.sin(v*14)+.5*np.cos(v*53));grain=.6*fibers+.25*np.sin(u*2*pi*8+v)
  h=.35*fibers+.25*grain;var=.08*cloud+.10*grain+speck
 elif pattern=='jade':
  veins=np.exp(-((np.sin(18*u+8*np.sin(v*10.))+0.1)*5)**2)
  h=.25*cloud+.32*veins;var=.16*cloud-.24*veins+speck*.6
 elif pattern=='cloth':
  a=np.sin(2*pi*u*52+.12*np.sin(v*60));b=np.sin(2*pi*v*48)
  h=.48*a*b+.23*a+.23*b;var=.09*a*b+.055*cloud+speck
 elif pattern=='leather':
  h=.52*np.sin(u*87+v*67)*np.cos(u*69-v*83)+.26*cloud+speck*.7
  var=.13*cloud+.07*h+speck
 elif pattern=='metal':
  h=.18*np.sin(v*2*pi*91+u*.7)+.21*cloud;var=.14*cloud+.034*np.sin(v*2*pi*91)+speck*.6
 else:
  h=.26*cloud+.13*speck;var=.075*cloud+speck*.5
 rgb=np.asarray(color)[None,None,:]*(1+var[:,:,None]);r=np.clip(rough+.055*cloud+.045*speck,.08,.98)
 gy,gx=np.gradient(h);normal=np.stack((-gx*1.4,-gy*1.4,np.ones_like(gx)),2);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
 for label,im,inp in [('albedo',put_image(name+'_albedo',rgb),p.inputs['Base Color']),('roughness',put_image(name+'_roughness',r,True),p.inputs['Roughness'])]:
  t=nodes.new('ShaderNodeTexImage');t.image=im;m.node_tree.links.new(t.outputs['Color'],inp)
 t=nodes.new('ShaderNodeTexImage');t.image=put_image(name+'_normal',(normal+1)*.5,True)
 normalmap=nodes.new('ShaderNodeNormalMap');normalmap.inputs['Strength'].default_value=.8
 m.node_tree.links.new(t.outputs['Color'],normalmap.inputs['Color']);m.node_tree.links.new(normalmap.outputs['Normal'],p.inputs['Normal'])
 return m
def mesh(name,vs,faces,m,uv=None):
 d=bpy.data.meshes.new(name+' mesh');d.from_pydata(vs,[],faces);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);d.materials.append(m)
 for p in d.polygons:p.use_smooth=True
 if uv:
  l=d.uv_layers.new(name='UVMap')
  for p in d.polygons:
   for i,idx in enumerate(p.loop_indices):l.data[idx].uv=uv[p.index][i]
 return o
def sphere(name,loc,scale,m,seg=28,rings=16):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=loc)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(m)
 for p in o.data.polygons:p.use_smooth=True
 return o
def tube(name,points,radius,m,n=10):
 pp=[Vector(q) for q in points];verts=[];faces=[];uv=[]
 for i,p in enumerate(pp):
  tang=(pp[min(i+1,len(pp)-1)]-pp[max(i-1,0)]).normalized()
  ref=Vector((0,0,1)) if abs(tang.z)<.94 else Vector((1,0,0))
  a=tang.cross(ref).normalized();b=tang.cross(a).normalized()
  for j in range(n):
   t=2*pi*j/n;verts.append(p+radius*(math.cos(t)*a+math.sin(t)*b))
 for i in range(len(pp)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
   uv.append([(j/n,i/(len(pp)-1)),((j+1)/n,i/(len(pp)-1)),((j+1)/n,(i+1)/(len(pp)-1)),(j/n,(i+1)/(len(pp)-1))])
 faces.extend([tuple(reversed(range(n))),tuple(range((len(pp)-1)*n,len(pp)*n))]);circle=[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)];uv.extend([list(reversed(circle)),circle])
 return mesh(name,verts,faces,m,uv)
def loft(name,rows,m,n=48):
 # Cross-section in XY, z profile. Include inside return rows for genuine wall thickness.
 verts=[];faces=[];uv=[]
 for z,r,dx,dy in rows:
  for j in range(n):
   a=2*pi*j/n;verts.append((dx+r*math.cos(a),dy+r*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/(len(rows)-1)),((j+1)/n,i/(len(rows)-1)),((j+1)/n,(i+1)/(len(rows)-1)),(j/n,(i+1)/(len(rows)-1))])
 for i in [0,len(rows)-1]:
  inds=list(range(i*n,(i+1)*n));uvrow=[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)]
  if i==0:inds.reverse();uvrow.reverse()
  faces.append(inds);uv.append(uvrow)
 return mesh(name,verts,faces,m,uv)
def torus(name,loc,r,t,m,rot=(0,0,0),major=32):
 bpy.ops.mesh.primitive_torus_add(major_segments=major,minor_segments=8,location=loc,rotation=rot,major_radius=r,minor_radius=t)
 o=bpy.context.object;o.name=name;o.data.materials.append(m)
 for p in o.data.polygons:p.use_smooth=True
 return o
def strap(name,points,width,m):
 # Flat fabric/leather strap following surface; cross-section is a real band.
 pp=[Vector(q) for q in points];vs=[];faces=[];uv=[]
 for i,p in enumerate(pp):vs.extend([p+Vector((0,-width*.5,0)),p+Vector((0,width*.5,0))])
 for i in range(len(pp)-1):faces.append((2*i,2*i+1,2*i+3,2*i+2));uv.append([(0,i/(len(pp)-1)),(1,i/(len(pp)-1)),(1,(i+1)/(len(pp)-1)),(0,(i+1)/(len(pp)-1))])
 o=mesh(name,vs,faces,m,uv);mod=o.modifiers.new('Actual strap thickness','SOLIDIFY');mod.thickness=.006;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name);return o
def export(name):
 # Merge all visual pieces into one scene mesh, retaining material slots;
 # sparse small accessory, no gameplay bones or effects.
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 # Preserve editable named individual components in the packed original master.
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'_master.blend')))
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object;o.name=name
 bpy.context.scene.cursor.location=(0.,0.,0.);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 o.data.calc_loop_triangles();print('ART',name,'triangles',len(o.data.loop_triangles),'materials',len(o.data.materials))
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)

def box(name,loc,half,m,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=2,location=loc);o=bpy.context.object;o.name=name;o.scale=half
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(m);v=o.modifiers.new('Rounded material edge','BEVEL');v.width=bevel;v.segments=3
 bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def side_profile(name,outline,x1,x2,m):
 vs=[(x,y,z) for x in (x1,x2) for y,z in outline];n=len(outline)
 faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 ys=[p[0] for p in outline];zs=[p[1] for p in outline]
 uvp=[((y-min(ys))/(max(ys)-min(ys)),(z-min(zs))/(max(zs)-min(zs))) for y,z in outline]
 uv=[list(reversed(uvp)),uvp]+[[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)] for i in range(n)]
 o=mesh(name,vs,faces,m,uv);bpy.context.view_layer.objects.active=o
 v=o.modifiers.new('Hand rounded edge','BEVEL');v.width=.003;v.segments=3;bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def scale_all(f):
 for o in bpy.context.scene.objects:
  if o.type=="MESH":
   o.location*=f;o.scale*=f

def bunny_slipper(side):
 reset()
 plush=mat('Warm oatmeal soft bunny fleece',(.67,.53,.35),.93,pattern='cloth')
 cream=mat('Ivory wool cuff trim',(.78,.73,.57),.94,pattern='cloth',seed=15)
 pink=mat('Soft dusty rose ear lining',(.61,.27,.23),.91,pattern='cloth',seed=26)
 eye=mat('Black stitched button eyes',(.055,.044,.04),.69,pattern='leather')
 sole=mat('Weathered teal felt trim',(.09,.23,.21),.88,pattern='cloth')
 # Open bottom decorative shell above actual hoof ground contact:
 # anchor y=-.805, lowest shell -.045 => -.850 (actual hoof -.858).
 # Front +Z in Godot / Blender -Y. Symmetric boot cuff fits each hoof.
 rows=[(-.042,.077,.101,-.016),(-.022,.083,.113,-.014),(.020,.081,.108,-.012),(.068,.064,.074,.005),(.082,.061,.060,.010),(.082,.053,.053,.010),(.044,.052,.053,.006),(-.015,.067,.085,-.011),(-.042,.069,.092,-.016)]
 n=36;vs=[];faces=[];uv=[]
 for z,rx,ry,dy in rows:
  for j in range(n):
   a=2*pi*j/n;vs.append((rx*math.cos(a),dy+ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/(len(rows)-1)),((j+1)/n,i/(len(rows)-1)),((j+1)/n,(i+1)/(len(rows)-1)),(j/n,(i+1)/(len(rows)-1))])
 mesh('Open bottom rabbit wool shoe shell',vs,faces,plush,uv)
 for label,z,rx,ry,dy,m,r in [('Soft ankle rim',.078,.062,.061,.010,cream,.007),('Teal lower side binding',-.030,.080,.106,-.014,sole,.0045)]:
  tube(label,[(rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z) for j in range(n+1)],r,m,8)
 # Bunny face is a real raised tufted upper toe, open underside.
 sphere('Rounded rabbit muzzle',(0,-.100,.002),(.050,.032,.035),plush,16,10)
 for x in [-.027,.027]:
  sphere('Tiny stitched eye',(x,-.124,.017),(.009,.005,.010),eye,14,8)
  # Long soft ears lean forward, safely away from ankle and front fur.
  o=sphere('Stuffed little rabbit ear',(x,-.087,.071),(.017,.021,.043),plush,16,10)
  o.rotation_euler.x=-.35
  q=sphere('Rose bunny ear lining',(x,-.106,.075),(.010,.008,.029),pink,16,10)
  q.rotation_euler.x=-.35
 sphere('Pink embroidered nose',(0,-.131,-.003),(.010,.005,.007),pink,16,10)
 for x in [-.023,.023]:sphere('Cream rounded whisker cheek',(x,-.125,-.012),(.018,.008,.013),cream,16,10)
 tube('Stitched mouth',[(0,-.135,-.007),(0,-.136,-.020),(-.013,-.133,-.023)],.0018,eye,6)
 tube('Stitched mouth second half',[(0,-.136,-.020),(.013,-.133,-.023)],.0018,eye,6)
 # Flat heel tab at rear, no bottom sole geometry.
 sphere('Soft pull-tab',(0,.086,.055),(.018,.013,.022),sole,14,10)
 export('stiffles_jade_bunny_slipper_'+side)
def ear_sock(side):
 reset()
 wool=mat('Deep muted blue knitted wool',(.095,.23,.45),.89,pattern='cloth',seed=18)
 red=mat('Warm cranberry knit stripe',(.44,.065,.055),.89,pattern='cloth',seed=10)
 cream=mat('Natural cream fluffy knit edging',(.79,.72,.58),.96,pattern='cloth',seed=15)
 # Each native ear-tip shape measured separately, local model axes +Z up.
 # Open cuff rests below the actual ear tip; tapered knit shell covers upper ear.
 # Slight asymmetric center changes follow original lopsided long ears.
 n=28
 if side=='left':
  rows=[(-.028,.048,.033,0,0),(-.017,.049,.034,0,0),(.012,.043,.030,.001,.004),(.052,.035,.026,-.002,.008),(.086,.023,.020,-.012,.007),(.103,.009,.010,-.018,.006),(.106,.003,.004,-.018,.006)]
 else:
  rows=[(-.028,.045,.037,0,0),(-.017,.045,.039,0,0),(.012,.042,.034,0,0),(.052,.031,.026,.002,-.002),(.084,.022,.017,.002,-.004),(.104,.008,.009,.003,-.004),(.107,.003,.004,.003,-.004)]
 vs=[];faces=[];uv=[]
 for z,rx,ry,dx,dy in rows:
  for j in range(n):
   a=2*pi*j/n;vs.append((dx+rx*math.cos(a),dy+ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/6),((j+1)/n,i/6),((j+1)/n,(i+1)/6),(j/n,(i+1)/6)])
 faces.append(tuple(range((len(rows)-1)*n,len(rows)*n)));uv.append([(.5+.4*math.cos(2*pi*j/n),.5+.4*math.sin(2*pi*j/n)) for j in range(n)])
 o=mesh('Tapered shaped ear-tip knit shell',vs,faces,wool,uv)
 bpy.context.view_layer.objects.active=o;mod=o.modifiers.new('Actual sleeve material thickness','SOLIDIFY');mod.thickness=.003;bpy.ops.object.modifier_apply(modifier=mod.name)
 for i in [0,1,3]:
  z,rx,ry,dx,dy=rows[i];tube('Contrasting rolled knitted band',[(dx+rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z) for j in range(n+1)],.0048,cream if i!=3 else red,8)
 # Low-poly plush volume with individual uneven pom-pom tuft geometry.
 z,rx,ry,dx,dy=rows[-1];center=(dx,dy,z+.015)
 sphere('Cream wool pompom core',center,(.028,.028,.028),cream,16,10)
 for j in range(10):
  a=j*2.399963;h=1-2*(j+.5)/10;r=math.sqrt(1-h*h)
  x=dx+.021*r*math.cos(a);y=dy+.021*r*math.sin(a);zz=z+.015+.021*h
  sphere('Small fluffy wool knot',(x,y,zz),(.009,.009,.011),cream,10,6)
 export('larry_lantern_pass_ear_sock_'+side)
bunny_slipper('left');bunny_slipper('right');ear_sock('left');ear_sock('right')
