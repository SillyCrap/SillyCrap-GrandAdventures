"""Original decorative accessory masters for exact Granny Ram/Casey native model mounts.
Run: blender -b --python author_teapot_rosette_costumes.py -- OUTPUT_DIRECTORY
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
 elif pattern=='porcelain':
  # Fine hand-glazed celadon: low-relief irregular kiln crazing with no repeating waves.
  sites=rng.uniform(0.,1.,(180,2))
  first=np.full((n,n),4.);second=first.copy()
  for sx,sy in sites:
   dx=np.abs(u-sx);dy=np.abs(v-sy)
   d=np.minimum(dx,1-dx)**2+np.minimum(dy,1-dy)**2
   second=np.minimum(second,np.maximum(first,d));first=np.minimum(first,d)
  fissure=np.exp(-((np.sqrt(second)-np.sqrt(first))/.0016)**2)
  h=.012*fissure+.018*speck
  var=.018*cloud-.045*fissure+speck*.16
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






def teapot_hat():
 reset()
 ceramic=mat('Warm celadon glazed porcelain',(.34,.57,.51),.40,pattern='porcelain',seed=23)
 cream=mat('Pale glazed trim clay',(.75,.70,.52),.37,pattern='matte')
 indigo=mat('Cobalt painted porcelain floral motif',(.075,.22,.39),.48,pattern='matte')
 brass=mat('Small old brass attachment',(.47,.25,.068),.62,.54,'metal')
 cloth=mat('Rose linen bonnet pad',(.39,.145,.15),.86,pattern='cloth')
 # Nonfunctional closed decorative tea pot hat, with real rounded belly, curved spout and handle.
 sphere('Small rounded fabric hair pad',(0,0,.005),(.080,.070,.022),cloth,28,12)
 rows=[(.009,.048,0,0),(.018,.055,0,0),(.045,.077,0,0),(.073,.085,0,0),(.101,.078,0,0),(.126,.060,0,0),(.135,.052,0,0)]
 loft('Turned celadon teapot belly',rows,ceramic,48)
 torus('Pale glazed neck rim',(0,0,.130),.052,.0055,cream,major=32)
 loft('Fitted domed pottery lid',[(.133,.053,0,0),(.147,.049,0,0),(.158,.022,0,0),(.163,.012,0,0)],ceramic,32)
 sphere('Rounded cobalt lid finial',(0,0,.172),(.015,.015,.015),indigo,18,12)
 # Spout curves forward to -Y, tip closed as purely decorative costume.
 pts=[(0,-.063,.064),(0,-.093,.07),(0,-.112,.097),(0,-.126,.12),(0,-.135,.13)]
 tube('Curved ceramic spout',pts,.016,ceramic,16)
 torus('Glaze lip at decorative spout',(0,-.135,.132),.015,.0038,cream,rot=(pi/4,0,0),major=20)
 # Rear loop with taper profile.
 tube('Teapot loop handle',[(0,.059,.10),(0,.094,.137),(0,.126,.127),(0,.132,.075),(0,.101,.042),(0,.064,.052)],.010,ceramic,14)
 # Hand painted floral branches around three mutually visible outer faces.
 for phi in [0,2*pi/3,4*pi/3]:
  def sp(a,z):
   r=.085-.15*abs(z-.073)
   return (r*math.cos(a),r*math.sin(a),z)
  pts=[sp(phi-.20+.05*i,.045+.009*i) for i in range(7)]
  tube('Cobalt fine leaf stem',pts,.0024,indigo,6)
  for j in [1,3,5]:
   a=phi-.20+.05*j;z=.045+.009*j
   tube('Cobalt painted leaves',[sp(a,z),sp(a+.13,z+.007),sp(a+.18,z+.003)],.0022,indigo,6)
  # Small floral center and petals at actual body surface.
  for j in range(5):
   a=2*pi*j/5
   pp=[sp(phi+.025,.112),sp(phi+.025+.038*math.cos(a),.112+.009*math.sin(a))]
   tube('Cobalt little petal strokes',pp,.0022,indigo,6)
 for sgn in [-1,1]:
  tube('Tiny bonnet clasp tie',[(sgn*.05,.04,.007),(sgn*.075,.035,-.006),(sgn*.063,.018,-.018)],.0045,brass,8)
 export('ram_lantern_pass_teapot_hat')

def tail_rosette():
 reset()
 blue=mat('Indigo woven county-fair silk',(.13,.24,.55),.68,pattern='cloth')
 red=mat('Deep red folded rosette ribbon',(.62,.055,.038),.69,pattern='cloth')
 cream=mat('Ivory ribbon piping',(.77,.62,.36),.66,pattern='cloth')
 brass=mat('Tiny gold horseshoe rosette badge',(.60,.34,.078),.49,.65,'metal')
 leather=mat('Soft braided tail fastening',(.22,.095,.042),.86,pattern='leather')
 # Native tail has actual narrow asymmetric cross section, max x ~.07.
 # Band surrounds the upper-mid portion; rear-facing rosette outside the hair.
 rows=[(-.026,.064,.066),(-.018,.070,.072),(.018,.070,.072),(.026,.064,.066),(.026,.060,.062),(.018,.066,.068),(-.018,.066,.068),(-.026,.060,.062)]
 n=40;vs=[];faces=[];uv=[]
 for z,rx,ry in rows:
  for j in range(n):
   a=2*pi*j/n;vs.append((rx*math.cos(a),ry*math.sin(a),z))
 for i in range(len(rows)):
  ni=(i+1)%len(rows)
  for j in range(n):
   k=(j+1)%n;faces.append((i*n+j,i*n+k,ni*n+k,ni*n+j));uv.append([(j/n,i/len(rows)),((j+1)/n,i/len(rows)),((j+1)/n,(i+1)/len(rows)),(j/n,(i+1)/len(rows))])
 mesh('Open woven upper tail band',vs,faces,leather,uv)
 # Three-piece sculpted cloth rosette with folded ruffles radiating out.
 center=(.0,.076,.004)
 n=64;verts=[];faces=[];uv=[]
 for radius,dep in [(.023,.085),(.038,.093),(.059,.091),(.073,.079)]:
  for j in range(n):
   a=j*2*pi/n
   # scalloped rim and alternating folds; real depth instead of flat print
   r=radius*(1+.047*math.sin(12*a))
   verts.append((r*math.cos(a),dep+.0055*math.sin(12*a),.004+r*math.sin(a)))
 for i in range(3):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/3),((j+1)/n,i/3),((j+1)/n,(i+1)/3),(j/n,(i+1)/3)])
 ob=mesh('Folded outer prize rosette',verts,faces,blue,uv)
 ob.data.materials.append(red)
 for pol in ob.data.polygons:pol.material_index=int(pol.index//n==1)
 bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Actual rosette cloth shell','SOLIDIFY');mod.thickness=.004;bpy.ops.object.modifier_apply(modifier=mod.name)
 sphere('Gold central medallion',(0,.098,.004),(.031,.010,.031),brass,24,12)
 # Horseshoe embossed on centre, open upper tips and small rounded nails.
 tube('Horseshoe centre relief',[(.020*math.cos(a),.111,.004+.018*math.sin(a)) for a in np.linspace(pi*.13,pi*1.87,22)],.0032,cream,7)
 for s in [-1,1]:sphere('Tiny horseshoe nail',(s*.012,.111,-.006),(.003,.0027,.003),cream,10,6)
 for s in [-1,1]:
  # Two short ribbon tails deliberately follow original long tail silhouette.
  vs=[(s*.010,.077,-.045),(s*.046,.087,-.075),(s*.050,.074,-.136),(s*.032,.075,-.125),(s*.020,.076,-.139),(s*.010,.073,-.083)]
  ob=mesh('Short forked county-fair silk tail',vs,[tuple(range(len(vs)))],red if s==1 else blue, [[(0,1),(1,1),(1,0),(.6,.1),(.4,0),(0,.5)]])
  bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Actual silk thickness','SOLIDIFY');mod.thickness=.003;bpy.ops.object.modifier_apply(modifier=mod.name)
 export('casey_wind_bell_tail_rosette')
teapot_hat()
tail_rosette()
