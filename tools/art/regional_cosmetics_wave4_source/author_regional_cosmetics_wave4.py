"""Original decorative accessory masters for exact Ralph/Cheeks native model mounts.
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

def fisher_hat():
 reset()
 reed=mat('Honey straw tightly woven reed',(.67,.44,.15),.82,pattern='bamboo')
 lining=mat('Dark ochre straw underside',(.45,.25,.075),.86,pattern='cloth',seed=9)
 silk=mat('Woven teal dock hatband',(.065,.25,.24),.75,pattern='cloth')
 brass=mat('Weathered brass fisher badge',(.53,.31,.095),.52,.72,'metal')
 cord=mat('The old twine binding',(.69,.47,.22),.81,pattern='cloth',seed=12)
 # Low crown accommodates raised frog eyes; brim ripples up at the front,
 # so native spectacles remain fully visible. Blender -Y front.
 rings=[(.130,.119,.055),(.148,.137,.049),(.159,.148,.024),(.169,.151,.005),(.205,.180,-.001),(.267,.224,-.017),(.305,.256,-.016),(.312,.263,-.01)]
 n=64;verts=[];faces=[];uv=[]
 for i,(rx,ry,z) in enumerate(rings):
  for j in range(n):
   a=2*pi*j/n;front=max(0,-math.sin(a));wave=(.003+.009*(i/7))*math.sin(3*a+.4)+.011*(i/7)*math.cos(a)
   lift=.029*front*(i/7)**1.3
   verts.append((rx*math.cos(a),ry*math.sin(a),z+wave+lift))
 for i in range(len(rings)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,a+n,b+n,b));uv.append([(j/n,i/7),(j/n,(i+1)/7),((j+1)/n,(i+1)/7),((j+1)/n,i/7)])
 # Shallow domed crown with real underlying cloth thickness.
 center=len(verts);verts.append((0,0,.108)); 
 for j in range(n):
  faces.append((center,j,(j+1)%n));uv.append([(.5,0),(j/n,.1),((j+1)/n,.1)])
 o=mesh('Sculpted floppy woven fisher hat',verts,faces,reed,uv);o.data.materials.append(lining)
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual woven shell thickness','SOLIDIFY');mod.thickness=.006;mod.material_offset=1;bpy.ops.object.modifier_apply(modifier=mod.name)
 # Separate woven seams follow cap shape; irregular broad brim has actual modeled edge piping.
 for i in [2,5,7]:
  rx,ry,z=rings[i];pts=[]
  for j in range(n+1):
   a=2*pi*j/n;front=max(0,-math.sin(a));wave=(.003+.009*(i/7))*math.sin(3*a+.4)+.011*(i/7)*math.cos(a);lift=.029*front*(i/7)**1.3
   pts.append((rx*math.cos(a),ry*math.sin(a),z+wave+lift+.003))
  tube('Concentric woven cord seam',pts,.003,cord,7)
 # Real hatband around low crown.
 points=[(.166*math.cos(2*pi*j/n),.152*math.sin(2*pi*j/n),.012) for j in range(n+1)]
 tube('Teal upper binding band',points,.012,silk,9)
 # Playful tiny fish-shaped brass badge at the side, not a wearable tool.
 sphere('Dock fisherman brass oval badge',(.177,-.052,.026),(.006,.025,.016),brass,24,12)
 side_profile('Badge little fish tail',[(-.083,.027),(-.092,.038),(-.09,.015)],.174,.185,brass)
 export('ralph_cloud_dock_floppy_hat')
def parade_mantle():
 reset()
 cloth=mat('Midnight navy dense parade wool',(.055,.10,.20),.79,pattern='cloth')
 red=mat('Dark red ceremonial cape lining',(.38,.055,.042),.86,pattern='cloth',seed=14)
 gold=mat('Braided old gold braid',(.67,.38,.095),.72,pattern='cloth',seed=11)
 brass=mat('Chased brass shoulder fasteners',(.56,.30,.07),.4,.67,'metal')
 # Absolute sampled rear body profile in Blender z up/+y back with mount y=.45.
 # Across each row, outer edges lie closer to torso than rear center.
 rows=[(.54,.155,.216,.190),(.51,.183,.255,.216),(.47,.223,.316,.258),(.43,.245,.410,.318),(.385,.264,.523,.404),(.346,.278,.609,.477),(.321,.282,.639,.517)]
 N=32;vs=[];faces=[];uv=[]
 def surface(i,t):
  z,w,y,yedge=rows[i];x=t*w;back=y-(y-yedge)*abs(t)**1.65
  f=.008*math.sin(t*3*pi+.33*i)*(.2+.8*i/6);hemdrop=.012*(i/6)**4*math.cos(t*3*pi)
  return (x,back+f,z-.45+hemdrop)
 for i in range(len(rows)):
  for j in range(N+1):vs.append(surface(i,j/N*2-1))
 for i in range(len(rows)-1):
  for j in range(N):
   a=i*(N+1)+j;faces.append((a,a+1,a+N+2,a+N+1));uv.append([(j/N,i/6),((j+1)/N,i/6),((j+1)/N,(i+1)/6),(j/N,(i+1)/6)])
 o=mesh('Tail draped ceremonial parade mantle',vs,faces,cloth,uv)
 o.data.materials.append(red);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Warm wool cape shell and backing','SOLIDIFY');mod.thickness=.007;mod.material_offset=1;bpy.ops.object.modifier_apply(modifier=mod.name)
 for t in [-1,1]:
  pts=[surface(i,t) for i in range(len(rows))]
  tube('Gold piped cape edge',pts,.006,gold,9)
 pts=[surface(6,j/N*2-1) for j in range(N+1)]
 tube('Heavy braided scalloped hem',pts,.007,gold,9)
 pts=[surface(0,j/N*2-1) for j in range(N+1)]
 tube('Top rear shoulder band',pts,.010,gold,9)
 # Three physically sewn chevrons, curved to exactly follow mantle surface rows.
 for i in [2,3,4]:
  pts=[]
  for j in range(21):
   t=-.36+.72*j/20;f=1-abs(t)/.36
   p=Vector(surface(i,t)).lerp(Vector(surface(i+1,t)),.6*f);p.y+=.006;pts.append(p)
  tube('Overstated cadet gold rank braid',pts,.006,gold,8)
 for t in [-.73,.73]:
  x,y,z=surface(0,t);sphere('Decorative top brass clasp',(x,y+.007,z),(.017,.008,.015),brass,18,12)
 export('cheeks_lantern_pass_parade_mantle')
fisher_hat();parade_mantle()
