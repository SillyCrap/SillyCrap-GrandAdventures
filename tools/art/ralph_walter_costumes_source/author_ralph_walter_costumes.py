"""Original decorative accessory masters for exact Ralph/Walter native model mounts.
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

def donut_float():
 reset()
 vinyl=mat('Warm honey gold inflatable vinyl',(.69,.34,.075),.41,pattern='glaze',seed=14)
 icing=mat('Amber honey glaze print on float',(.84,.48,.10),.34,pattern='glaze',seed=25)
 seam=mat('Matte cream welded vinyl seam',(.72,.58,.34),.57,pattern='cloth')
 teal=mat('Painted teal sprinkle accents',(.10,.44,.39),.48,pattern='glaze')
 rose=mat('Painted red sprinkle accents',(.55,.115,.095),.5,pattern='glaze')
 violet=mat('Painted purple sprinkle accents',(.33,.15,.40),.5,pattern='glaze')
 brass=mat('Tiny recessed valve cap',(.48,.26,.10),.44,pattern='metal')
 # Actual complete inflatable donut shell, elliptical around robe, open center.
 # Vertical offset sculpted irregularity; no functional buoyancy/physics.
 n,m=64,14
 def point(a,b,extra=0):
  rx=.275+.006*math.sin(3*a+.2);ry=.246+.006*math.cos(2*a)
  r=.048+extra+.002*math.sin(5*a+b*2)
  return ((rx+r*math.cos(b))*math.cos(a),(ry+r*math.cos(b))*math.sin(a),r*math.sin(b)*.90+.005*math.sin(a*3))
 vs=[];faces=[];uv=[]
 for i in range(n):
  a=2*pi*i/n
  for j in range(m):vs.append(point(a,2*pi*j/m))
 for i in range(n):
  for j in range(m):
   a=i*m+j;b=((i+1)%n)*m+j;c=((i+1)%n)*m+(j+1)%m;d=i*m+(j+1)%m
   faces.append((a,b,c,d));uv.append([(i/n,j/m),((i+1)/n,j/m),((i+1)/n,(j+1)/m),(i/n,(j+1)/m)])
 mesh('Inflatable donut shaped vinyl costume ring',vs,faces,vinyl,uv)
 # Separate molded glossy raised print surface on upper vinyl, irregular
 # dripped-looking edge (solid decoration, not edible liquid).
 N=10;vs=[];faces=[];uv=[]
 for i in range(n):
  a=2*pi*i/n
  low=.17+.14*math.sin(7*a)+.07*math.sin(13*a)
  high=pi-.15-.10*math.cos(8*a)
  for j in range(N+1):vs.append(point(a,low+(high-low)*j/N,.0025))
 for i in range(n):
  for j in range(N):
   a=i*(N+1)+j;b=((i+1)%n)*(N+1)+j;faces.append((a,b,b+1,a+1));uv.append([(i/n,j/N),((i+1)/n,j/N),((i+1)/n,(j+1)/N),(i/n,(j+1)/N)])
 mesh('Honey glazed vinyl print upper skin',vs,faces,icing,uv)
 for b in [0,pi]:
  tube('Welded inflatable ring seam',[point(2*pi*i/n,b,.0015) for i in range(n+1)],.0026,seam,7)
 for j in range(22):
  a=j*2*pi/22+.18*math.sin(j*2.1);b=.65+.55*(j%3)/2
  center=Vector(point(a,b,.004));t=Vector((-math.sin(a),math.cos(a),.12*math.sin(j)))
  t.rotate(Matrix.Rotation(.40*math.sin(j*2.1),3,'Z'))
  tube('Raised decorative printed sprinkle', [center-t*.007,center+t*.007],.0028,[teal,rose,violet][j%3],7)
 # Small real welded valve cap at rear, purely decorative plug.
 p=Vector(point(pi/2,.75,.003))
 sphere('Recessed decorative valve housing',p,(.016,.016,.005),seam,18,10)
 sphere('Little round valve plug',p+Vector((0,0,.004)),(.008,.008,.005),brass,14,8)
 export('ralph_cloud_dock_donut_float_belt')
def skyfish_bowtie():
 reset()
 wool=mat('Sky blue knitted wool bow fabric',(.115,.36,.46),.88,pattern='cloth',seed=29)
 trim=mat('Honey golden knit border',(.69,.44,.13),.86,pattern='cloth')
 cream=mat('Warm ivory fish skeleton embroidery',(.77,.68,.49),.94,pattern='cloth')
 red=mat('Muted cranberry center knot',(.43,.074,.052),.85,pattern='cloth')
 # Broad two padded folded bow wings in XZ plane; front is Blender -Y.
 # Fish tail silhouette on each wing and raised white fishbone stitching.
 for side in [-1,1]:
  rows=[(0,.018,.013,-.015),(.035,.034,.021,-.029),(.074,.048,.024,-.034),(.103,.041,.021,-.027),(.119,.014,.012,-.018)]
  n=24;vs=[];faces=[];uv=[]
  for x,rz,ry,dy in rows:
   for j in range(n):
    a=2*pi*j/n;vs.append((side*x,dy+ry*math.cos(a),rz*math.sin(a)))
  for i in range(len(rows)-1):
   for j in range(n):
    a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/4),((j+1)/n,i/4),((j+1)/n,(i+1)/4),(j/n,(i+1)/4)])
  for i in [0,4]:faces.append(tuple(range(i*n,(i+1)*n)));uv.append([(.5+.4*math.cos(2*pi*j/n),.5+.4*math.sin(2*pi*j/n)) for j in range(n)])
  mesh('Rounded folded skyfish bow wing',vs,faces,wool,uv)
  tube('Fine top border',[ (side*x,dy,rz+.001) for x,rz,ry,dy in rows],.003,trim,6)
  # Embroidered fish spine and branches, actual tiny threads.
  tube('Fishbone stitched spine',[(side*.026,-.052,0),(side*.050,-.059,.001),(side*.088,-.056,.001),(side*.104,-.049,0)],.0023,cream,7)
  for j in range(4):
   x=.044+.014*j;d=-.058+.004*(j/3)
   for z in [-1,1]:
    tube('Fishbone diagonal stitch',[(side*x,d,0),(side*(x+.007),d+.002,z*.010)],.0018,cream,6)
  sphere('Tiny stitched fish eye',(side*.030,-.049,.010),(.0045,.003,.0045),cream,12,8)
 sphere('Wrapped cranberry center knot',(0,-.026,0),(.027,.023,.027),red,24,16)
 # Soft collar ties taper behind the bow into existing scarf/chest contact.
 for side in [-1,1]:
  tube('Short knitted collar attachment',[(side*.015,-.005,.015),(side*.06,.004,.047),(side*.10,.025,.055)],.008,red,8)
 export('walter_lantern_pass_skyfish_bow_tie')
donut_float();skyfish_bowtie()
