"""Original decorative accessory masters for exact Stiffles/Walter native model mounts.
Run: blender -b --python author_pillow_wing_costumes.py -- OUTPUT_DIRECTORY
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
 elif pattern=='eggshell':
  freckles=np.maximum(0,rng.normal(0,1,(n,n))-1.45)
  h=.035*speck+.014*freckles+.02*cloud
  var=.018*cloud-.17*freckles+speck*.35
 elif pattern=='carrot':
  fibers=np.sin(u*2*pi*26+.4*np.sin(v*16)+.22*np.cos(v*48))
  h=.11*fibers+.04*np.sin(v*2*pi*8+1.2*np.sin(u*4*pi))+.035*speck
  var=.025*fibers+.028*cloud+speck*.55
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





def pillow():
 reset()
 blue=mat('Worn indigo quilt pillow',(.18,.30,.48),.85,pattern='cloth',seed=41)
 cream=mat('Warm moonbeam golden embroidery',(.78,.60,.27),.84,pattern='cloth')
 seam=mat('Stitched navy edge piping',(.09,.14,.24),.94,pattern='cloth')
 leather=mat('Pillow travel belt leather',(.18,.08,.035),.76,pattern='leather')
 brass=mat('Small old travel brass clasp',(.48,.26,.065),.58,.55,'metal')
 # A real stuffed pillow (not a seat surface). Flat on inside, soft domed front.
 n=48;verts=[];faces=[];uv=[]
 rows=[(-.105,.016,.012),(-.095,.065,.042),(-.082,.117,.078),(-.057,.145,.097),(-.024,.151,.1),(.006,.139,.091),(.026,.095,.063),(.035,.04,.025),(.038,.005,.003)]
 for x,ry,rz in rows:
  for j in range(n):
   a=2*pi*j/n;verts.append((x,ry*math.copysign(abs(math.cos(a))**.62,math.cos(a)),rz*math.copysign(abs(math.sin(a))**.62,math.sin(a))))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/8),((j+1)/n,i/8),((j+1)/n,(i+1)/8),(j/n,(i+1)/8)])
 faces.extend([tuple(reversed(range(n))),tuple(range((len(rows)-1)*n,len(rows)*n))])
 uv.extend([[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)] for i in range(2)])
 p=mesh('Soft plump stuffed mountain rest pillow',verts,faces,blue,uv)
 for pol in p.data.polygons:pol.use_smooth=True
 # Sewn piping traces rounded broad outline, and topmost corner ties.
 ring=[]
 for j in range(65):
  a=j/64*2*pi
  y=.151*math.copysign(abs(math.cos(a))**.62,math.cos(a))
  z=.100*math.copysign(abs(math.sin(a))**.62,math.sin(a))
  ring.append((-.024,y,z))
 tube('Continuous thick stitched quilt piping',ring,.006,seam,7)
 # Embroidered crescent moon and two tiny stars on outer-facing -X pillow.
 crescent=[]
 for j in range(20):
  a=-1.05+j/19*4.16
  cy=.052+.039*math.cos(a);cz=.01+.043*math.sin(a);cx=-.107+.025*((cy/.15)**2+(cz/.10)**2);crescent.append((cx,cy,cz))
 tube('Embroidered crescent moon on pillow',crescent,.0054,cream,7)
 for cy,cz in [(-.045,.032),(-.076,-.018)]:
  # Four short hand-sewn glimmer stitches.
  tube('Four point stitch', [(-.103,cy-.011,cz),(-.106,cy,cz),(-.103,cy+.011,cz)],.0028,cream,6)
  tube('Cross stitch', [(-.103,cy,cz-.011),(-.106,cy,cz),(-.103,cy,cz+.011)],.0028,cream,6)
 for z in [-.052,.052]:
  # Leather holding loops reach inward toward side waist.
  tube('Pillow waist loop strap',[(.024,-.105,z),(.056,-.065,z),(.064,.025,z),(.033,.091,z)],.009,leather,9)
  sphere('Brass leather fastener',(-.037,.115,z),(.006,.008,.009),brass,14,8)
 # Tiny tassel made of three real pieces per corner.
 for sy in [-1,1]:
  for j in range(3):
   tube('Pillow corner tassel',[(-.02,sy*.125,-.073),(-.025+j*.008,sy*.155,-.095),(-.033+j*.011,sy*.163,-.109)],.0028,cream,6)
 export('stiffles_spires_nap_pillow')
def wing_cuff(side):
 reset()
 navy=mat('Captain navy woven flipper sleeve',(.10,.19,.31),.77,pattern='cloth')
 red=mat('Signal crimson sleeve patch',(.58,.047,.040),.66,pattern='cloth')
 green=mat('Signal jade sleeve patch',(.13,.38,.22),.71,pattern='cloth')
 gold=mat('Gold thread rank bands',(.63,.42,.15),.75,pattern='cloth')
 sign=-1 if side=='left' else 1
 rx=.080 if side=='left' else .084
 ry=.035 if side=='left' else .036
 # Native weighted wing section PCA, original model x/y/z transformed into Blender x/-z/y.
 axis=Vector((-.953080,-.030888,-.301138) if side=='left' else (.841601,-.004871,-.540078)).normalized()
 across=Vector((-.179671,-.742894,.644847) if side=='left' else (-.200816,.925448,-.321278)).normalized()
 depth=(axis.cross(across)).normalized()
 # Flat wing cuff: short flexible-looking open shell, not mittens or wing physics.
 def point(z,r1,r2,a):
  return across*(r1*math.copysign(abs(math.cos(a))**.76,math.cos(a)))+depth*(r2*math.copysign(abs(math.sin(a))**.76,math.sin(a)))+axis*z
 rows=[(-.025,rx*1.04,ry*1.08),(-.018,rx,ry),(.018,rx*.91,ry*.94),(.025,rx*.89,ry*.92),(.025,rx*.89-.004,ry*.92-.004),(.018,rx*.91-.004,ry*.94-.004),(-.018,rx-.004,ry-.004),(-.025,rx*1.04-.004,ry*1.08-.004)]
 n=40;vs=[];faces=[];uv=[]
 for z,r1,r2 in rows:
  for j in range(n):vs.append(point(z,r1,r2,2*pi*j/n))
 for i in range(len(rows)):
  ni=(i+1)%len(rows)
  for j in range(n):
   k=(j+1)%n;faces.append((i*n+j,i*n+k,ni*n+k,ni*n+j));uv.append([(j/n,i/len(rows)),((j+1)/n,i/len(rows)),((j+1)/n,(i+1)/len(rows)),(j/n,(i+1)/len(rows))])
 wrap=mesh('Open woven flipper captain sleeve',vs,faces,navy,uv)
 # Three conspicuous contrasting bands, following actual cuff elliptical surface.
 for index,z in enumerate([-.019,0.,.019]):
  t=(z+.025)/.050;r1=rx*(1.04-.15*t);r2=ry*(1.08-.16*t)
  pts=[point(z,r1+.002,r2+.002,2*pi*j/40) for j in range(41)]
  tube('Gold captain cuff rank stripe' if index!=1 else 'Signal red or green cuff stripe',pts,.0034,gold if index!=1 else (red if side=='left' else green),7)
 export('walter_cloud_dock_captain_cuff_'+side)
pillow()
wing_cuff('left')
wing_cuff('right')
