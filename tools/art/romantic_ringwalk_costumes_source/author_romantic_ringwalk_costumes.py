"""Original decorative accessory masters for exact Carl/Belton native model mounts.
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

def romantic_bow():
 reset()
 satin=mat('Deep rose damask red silk',(.49,.055,.082),.65,pattern='cloth',seed=24)
 blush=mat('Soft rose inner silk',(.68,.18,.19),.67,pattern='cloth',seed=17)
 trim=mat('Cream heart embroidery thread',(.80,.68,.49),.84,pattern='cloth')
 leather=mat('Worn collar leather tie',(.26,.11,.045),.78,pattern='leather')
 gold=mat('Tiny chased brass collar clasp',(.63,.34,.08),.42,.65,'metal')
 # Outward +X on Carl's existing near-side collar; shape modeled in YZ.
 # Two naturally pinched plush ribbon loops, clear of bronze central bell.
 for side in [-1,1]:
  rows=[(0,.018,.018,.016),(.036,.039,.025,.032),(.078,.055,.027,.034),(.105,.043,.025,.029),(.120,.012,.012,.018)]
  n=24;vs=[];faces=[];uv=[]
  for y,rz,rx,x in rows:
   for j in range(n):
    a=2*pi*j/n;vs.append((x+rx*math.cos(a),side*y,rz*math.sin(a)+.008*(y/.12)**2))
  for i in range(len(rows)-1):
   for j in range(n):
    a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/4),((j+1)/n,i/4),((j+1)/n,(i+1)/4),(j/n,(i+1)/4)])
  for i in [0,4]:
   faces.append(tuple(range(i*n,(i+1)*n)));uv.append([(.5+.4*math.cos(2*pi*j/n),.5+.4*math.sin(2*pi*j/n)) for j in range(n)])
  mesh('Hand folded satin bow wing '+str(side),vs,faces,satin,uv)
  # Cream sewn outline and a short actual heart-shaped embroidered ridge.
  pts=[(xx,side*y,rz+.008*(y/.12)**2+.001) for y,rz,rx,xx in rows]
  tube('Satin wing cream piping',pts,.0032,trim,8)
  pts=[]
  for j in range(33):
   t=2*pi*j/32;hy=16*math.sin(t)**3/17;hz=(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/19
   pts.append((.061,side*.073+.019*hy,.009+.021*hz))
  tube('Hand sewn mini heart embroidery',pts,.0022,trim,6)
 # Two folded drooping fabric tails, explicitly modeled rather than cloth sim.
 for side in [-1,1]:
  vs=[]
  for i in range(8):
   t=i/7;y=side*(.018+.039*t);z=-.012-.097*t;w=.026-.005*t
   for u in [-1,0,1]:
    vs.append((.021+.007*math.sin(t*pi)+.005*u*u,y+w*u,z+(.016 if i==7 and u==0 else 0)))
  faces=[];uv=[]
  for i in range(7):
   for j in range(2):
    a=i*3+j;faces.append((a,a+1,a+4,a+3));uv.append([(j/2,i/7),((j+1)/2,i/7),((j+1)/2,(i+1)/7),(j/2,(i+1)/7)])
  o=mesh('Folded forked ribbon tail',vs,faces,blush,uv);bpy.context.view_layer.objects.active=o
  mod=o.modifiers.new('Real satin ribbon thickness','SOLIDIFY');mod.thickness=.004;bpy.ops.object.modifier_apply(modifier=mod.name)
 sphere('Wrapped bow knot',(.035,0,.002),(.026,.031,.031),blush,24,16)
 tube('Collar attachment tie',[(-.035,0,.021),(-.019,0,.046),(.008,0,.038),(.010,0,-.025),(-.023,0,-.038)],.009,leather,10)
 torus('Little collar clasp',(-.011,0,.027),.012,.0038,gold,rot=(0,pi/2,0),major=20)
 export('carl_lantern_pass_romantic_bow')
def ring_boot(side):
 reset()
 red=mat('Red boxing boot dyed leather',(.49,.061,.033),.65,pattern='leather')
 dark=mat('Dark rubber side trim',(.048,.037,.032),.81,pattern='leather')
 lining=mat('Cream padding felt lining',(.69,.59,.43),.91,pattern='cloth')
 lace=mat('White woven laces',(.78,.72,.60),.81,pattern='cloth')
 brass=mat('Warm brass eyelet rims',(.61,.36,.08),.46,.70,'metal')
 # Real tapered open bottom boxing boots; each asymmetric lower hoof and
 # upper leg center measured from actual model. Bottom > original ground.
 if side=='left':
  rows=[(-.038,.049,.071,0,-.015),(-.019,.052,.075,0,-.015),(.012,.050,.062,.005,-.006),(.041,.035,.045,.018,.014),(.067,.036,.045,.022,.035),(.086,.039,.041,.023,.041)]
 else:
  rows=[(-.038,.060,.067,0,0),(-.019,.063,.070,0,0),(.012,.056,.060,-.005,.009),(.041,.038,.047,-.021,.034),(.067,.037,.044,-.031,.046),(.086,.041,.042,-.039,.055)]
 n=32;vs=[];faces=[];uv=[]
 for z,rx,ry,dx,dy in rows:
  for j in range(n):
   a=j*2*pi/n;vs.append((dx+rx*math.cos(a),dy+ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/5),((j+1)/n,i/5),((j+1)/n,(i+1)/5),(j/n,(i+1)/5)])
 o=mesh('Open bottom race red leather boot',vs,faces,red,uv);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual leather shell thickness','SOLIDIFY');mod.thickness=.0035;bpy.ops.object.modifier_apply(modifier=mod.name)
 for i,m,r in [(0,dark,.0035),(5,lining,.005)]:
  z,rx,ry,dx,dy=rows[i]
  tube('Raised padded boot trim',[(dx+rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z) for j in range(n+1)],r,m,8)
 # Perspectively correct lacing follows the actual sculpted front contour.
 centers=[]
 for i in [2,3,4,5]:
  z,rx,ry,dx,dy=rows[i];y=dy-ry-.005;centers.append((dx,y,z))
  for s in [-1,1]:
   torus('Metal eyelet', (dx+s*.014,y,z),.0048,.0017,brass,rot=(pi/2,0,0),major=14)
 for i in range(3):
  a=centers[i];b=centers[i+1]
  for s in [-1,1]:
   tube('Criss crossed woven cream shoelace',[(a[0]+s*.014,a[1]-.001,a[2]),((a[0]+b[0])/2,(a[1]+b[1])/2-.004,(a[2]+b[2])/2),(b[0]-s*.014,b[1]-.001,b[2])],.0029,lace,7)
 x,y,z=centers[-1]
 for s in [-1,1]:
  pts=[(x+s*.010+math.cos(2*pi*j/18)*.013,y-.002,z+.005+math.sin(2*pi*j/18)*.007) for j in range(19)]
  tube('Tied boot lace bow',pts,.0026,lace,6)
 # Gold vertical side accent like old boxing boot piping.
 outer=-1 if side=='left' else 1
 pts=[(dx+outer*(rx+.002),dy,z) for z,rx,ry,dx,dy in rows]
 tube('Warm gold side binding',pts,.0035,brass,8)
 export('belton_jade_ringwalk_boot_'+side)
romantic_bow();ring_boot('left');ring_boot('right')
