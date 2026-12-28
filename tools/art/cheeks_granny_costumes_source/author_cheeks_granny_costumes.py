"""Original decorative accessory masters for exact Cheeks/Granny Ram native model mounts.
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

def parade_bootie(side):
 reset()
 navy=mat('Midnight parade canvas',(.065,.11,.24),.86,pattern='cloth')
 crimson=mat('Scarlet rolled cadet bootie hem',(.51,.064,.049),.77,pattern='cloth')
 gold=mat('Warm brass piping and embroidered rank',(.65,.38,.10),.7,pattern='cloth')
 brass=mat('Tiny parade clasp',(.52,.29,.07),.47,.63,'metal')
 cream=mat('Old cream padded bootie binding',(.72,.62,.44),.88,pattern='cloth')
 # A tiny open-toe ankle parade bootie around actual asymmetrical chick
 # leg: existing orange spread toes stay unobstructed and physical sole
 # remains the lowest point. Front +Z = Blender -Y.
 if side=='left':
  rows=[(-.025,.038,.048,-.008,.010),(-.009,.043,.050,-.006,.009),(.012,.039,.038,.008,.013),(.036,.034,.033,.014,.015)]
 else:
  rows=[(-.025,.043,.044,0,-.008),(-.009,.041,.041,-.002,.002),(.012,.033,.034,-.008,.011),(.036,.028,.029,-.015,.019)]
 n=30;vs=[];faces=[];uv=[]
 # Cut the bottom front arc upwards into an open tongue edge. Upper cuff
 # remains closed and circles ankle only (not a sealed shoe/sole).
 for i,(z,rx,ry,dx,dy) in enumerate(rows):
  for j in range(n):
   a=j*2*pi/n;front=max(0,-math.sin(a));lift=.012*front**2*(1-i/3)
   vs.append((dx+rx*math.cos(a),dy+ry*math.sin(a),z+lift))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/3),((j+1)/n,i/3),((j+1)/n,(i+1)/3),(j/n,(i+1)/3)])
 o=mesh('Open bottom cadet ankle bootie',vs,faces,navy,uv);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual canvas shell thickness','SOLIDIFY');mod.thickness=.003;bpy.ops.object.modifier_apply(modifier=mod.name)
 for i,m,r in [(0,cream,.0032),(3,crimson,.004)]:
  pts=[vs[i*n+j] for j in range(n)]+[vs[i*n]]
  tube('Rolled cuff binding',pts,r,m,8)
 # Little rank stitches as a physically raised pair of angular gold chevrons.
 outer=-1 if side=='left' else 1
 for i,zoff in [(1,.002),(2,.002)]:
  z,rx,ry,dx,dy=rows[i];x=dx+outer*(rx+.002)
  tube('Gold cadet chevron',[(x,dy-.016,z+.009),(x+.002*outer,dy,z-.001),(x,dy+.016,z+.009)],.0025,gold,7)
 # Red saddle-style cross strap over front ankle, little metal fastener.
 z,rx,ry,dx,dy=rows[2]
 pts=[(dx+rx*math.cos(a),dy+ry*math.sin(a)-.002,z+.004) for a in np.linspace(pi,2*pi,18)]
 tube('Tight crimson ankle strap',pts,.0048,crimson,8)
 sphere('Small brass strap clasp',(dx,dy-ry-.006,z+.004),(.010,.005,.009),brass,14,8)
 export('cheeks_wind_bell_parade_bootie_'+side)
def granny_scarflet():
 reset()
 # Wool and flower palette from her existing floral coat, not a recolor.
 wool=mat('Hand crocheted dusty plum wool',(.245,.125,.20),.92,pattern='cloth',seed=13)
 ivory=mat('Soft natural cream crochet edge',(.77,.67,.44),.95,pattern='cloth',seed=19)
 rose=mat('Muted red flower petals',(.43,.155,.135),.9,pattern='cloth')
 teal=mat('Sage green embroidered leaves',(.16,.34,.25),.87,pattern='cloth')
 amber=mat('Gold wool flower centers',(.64,.37,.10),.86,pattern='cloth')
 # Short curved scarflet on actual front of coat below original chin scarf.
 # Blender -Y front. Broad scalloped lower silhouette but clear cane hands.
 nx,ny=24,7
 def surface(u,v):
  x=u*(.124+.028*v)
  z=.047-.110*v+.009*math.cos(3*pi*u)*v**3
  y=-.046-.014*v+.066*(abs(u)**1.8)+.004*math.sin(4*pi*u)*math.sin(pi*v)
  return (x,y,z)
 vs=[];faces=[];uv=[]
 for i in range(ny+1):
  for j in range(nx+1):vs.append(surface(j/nx*2-1,i/ny))
 for i in range(ny):
  for j in range(nx):
   a=i*(nx+1)+j;faces.append((a,a+1,a+nx+2,a+nx+1));uv.append([(j/nx,i/ny),((j+1)/nx,i/ny),((j+1)/nx,(i+1)/ny),(j/nx,(i+1)/ny)])
 o=mesh('Hand knitted short flower collar',vs,faces,wool,uv);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual thick knitted scarflet backing','SOLIDIFY');mod.thickness=.006;bpy.ops.object.modifier_apply(modifier=mod.name)
 for v in [0,1]:
  pts=[surface(j/nx*2-1,v) for j in range(nx+1)]
  tube('Cream hand crocheted scalloped edge',pts,.0045,ivory,8)
 for side in [-1,1]:tube('Hand bound collar side edge',[surface(side,i/ny) for i in range(ny+1)],.0038,ivory,8)
 # Small real crocheted flower chain: raised petals, knitted center, leaves.
 for k,u in enumerate([-.64,-.32,0,.32,.64]):
  x,y,z=surface(u,.57+.05*(k%2));y-=.007;r=.015 if k!=2 else .020
  for j in range(5):
   a=2*pi*j/5
   p=sphere('Knitted flower petal',(x+r*.65*math.cos(a),y,z+r*.65*math.sin(a)),(.009,.0045,.012),rose,10,6)
   p.rotation_euler.y=-a
  sphere('Golden hand stitched flower knot',(x,y-.003,z),(.007,.005,.007),amber,10,6)
  if k<4:
   xx,yy,zz=surface(u+.15,.77)
   o=sphere('Raised sage leaf',(xx,yy-.006,zz),(.014,.004,.006),teal,10,6);o.rotation_euler.y=.45 if k%2 else -.45
 for side in [-1,1]:
  x,y,z=surface(side,0)
  tube('Soft knitted side collar tie',[(x,y,z),(x+.018*side,y+.018,z+.002),(x+.033*side,y+.030,z-.009)],.0065,wool,8)
 # Small cream catch at center, not an extra detached scarf accessory.
 sphere('Small knitted collar fastening',(0,-.05,.041),(.012,.007,.012),ivory,16,10)
 export('ram_lantern_pass_flower_scarflet')
parade_bootie('left');parade_bootie('right');granny_scarflet()
