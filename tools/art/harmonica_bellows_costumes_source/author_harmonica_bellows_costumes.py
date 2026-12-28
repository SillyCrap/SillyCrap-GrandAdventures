"""Original decorative accessory masters for exact Alf/Belton native model mounts.
Run: blender -b --python author_harmonica_bellows_costumes.py -- OUTPUT_DIRECTORY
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



def harmonica():
 reset()
 brass=mat('Weathered brass harmonica cover',(.57,.30,.08),.51,.65,'metal')
 wood=mat('Honey stained rosewood comb',(.26,.092,.045),.67,pattern='bamboo')
 hole=mat('Shadowed mouth ports',(.019,.012,.009),.9,pattern='matte')
 leather=mat('Cordovan leather necklace cord',(.22,.073,.035),.86,pattern='leather')
 flower=mat('Painted ivory daisy petals',(.78,.68,.35),.77,pattern='matte')
 center=mat('Turmeric golden daisy seed',(.72,.39,.056),.81,pattern='eggshell')
 # mount at actual high front neck: collar ornaments / peace pendant remain below.
 box('Hardwood comb with rounded ends',(0,0,-.013),(.079,.017,.026),wood,.009)
 for z in [-.035,.010]:
  box('Shaped brass harmonica cover',(0,0,z),(.084,.021,.012),brass,.008)
 for i in range(9):
  x=(i-4)*.016
  box('Separate visible reed mouth port '+str(i),(x,-.018,-.012),(.005,.0027,.008),hole,.001)
 for side in [-1,1]:
  sphere('End cap brass rivet',(side*.077,-.022,-.011),(.006,.003,.006),brass,12,8)
  # Braided short cord sits on front surface and wrapped around high neck.
  pts=[(side*.076,0,.011),(side*.090,.035,.058),(side*.092,.104,.071),(side*.076,.161,.065),(side*.040,.194,.048),(0,.202,.044)]
  tube('Cord necklace half',pts,.0043,leather,9)
 # A small daisy on left harmonica corner, visible petals not a flat decal.
 for j in range(7):
  a=j*2*pi/7
  o=sphere('Painted daisy inlay petal',(-.052+.010*math.cos(a),-.024,.018+.010*math.sin(a)),(.005,.003,.009),flower,12,8);o.rotation_euler.y=pi/2-a
 sphere('Daisy center',(-.052,-.027,.018),(.007,.003,.007),center,16,10)
 export('alf_spires_harmonica_necklace')
def bellows():
 reset()
 wood=mat('Dark ironwood bellows boards',(.39,.20,.084),.77,pattern='bamboo')
 edge=mat('Weathered carved ironwood edge',(.54,.29,.10),.74,pattern='bamboo')
 leather=mat('Accordion bellows oxblood leather',(.28,.07,.036),.82,pattern='leather')
 brass=mat('Soot worn brass fittings',(.51,.25,.065),.50,.58,'metal')
 strapmat=mat('Dark leather mount harness',(.11,.073,.044),.88,pattern='leather')
 # A decorative portable bellows shaped as tapering teardrop on the actual bull's back.
 # Blender +Y rear. Body mounting origin near dorsal coat center, thickness modest.
 n=48
 def outline(a,scale=1.):
  return (.133*math.cos(a)*(1-.26*math.sin(a))*scale,.185*math.sin(a)*scale)
 def ring(depth,scale=1.):
  return [(outline(j*2*pi/n,scale)[0],depth,outline(j*2*pi/n,scale)[1]) for j in range(n)]
 def board(name,d):
  vv=ring(d-.012)+ring(d+.012);ff=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
  uv=[[(.5+.45*math.cos(j*2*pi/n),.5+.45*math.sin(j*2*pi/n)) for j in range(n-1,-1,-1)],[(.5+.45*math.cos(j*2*pi/n),.5+.45*math.sin(j*2*pi/n)) for j in range(n)]]
  for j in range(n):
   ff.append((j,(j+1)%n,(j+1)%n+n,j+n));uv.append([(j/n,0),((j+1)/n,0),((j+1)/n,1),(j/n,1)])
  ob=mesh(name,vv,ff,wood,uv);bpy.context.view_layer.objects.active=ob
  ob.data.materials.append(edge)
  for p in ob.data.polygons:p.material_index=1 if p.index>1 else 0
  v=ob.modifiers.new('Weathered edges','BEVEL');v.width=.006;v.segments=2;bpy.ops.object.modifier_apply(modifier=v.name)
 board('Inner back-fitting bellows board',.014)
 board('Outer handcarved bellows board',.095)
 verts=[];faces=[];uv=[]
 for i in range(9):
  d=.025+i*.0075;sc=1. if i%2 else .83
  verts+=ring(d,sc)
 for i in range(8):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/8),((j+1)/n,i/8),((j+1)/n,(i+1)/8),(j/n,(i+1)/8)])
 mesh('Actual leather compressed pleated bellows',verts,faces,leather,uv)
 for i in [0,2,4,6]:
  line=ring(.025+i*.0075,.83);tube('Pleat stitched seam',line+[line[0]],.0018,edge,6)
 nozzle=loft('Decorative capped brass nozzle',[(.14,.029,0,.055),(.17,.025,0,.055),(.21,.014,0,.06),(.23,.012,0,.065),(.237,.012,0,.065),(.239,.002,0,.065)],brass,24)
 # Decorative raised brass rim on weathered outer board.
 r=ring(.110,.93)
 tube('Hand-bent brass edging',r+[r[0]],.0038,brass,8)
 # Three discrete forge mark bars radiate from upper face.
 for x in [-.033,0,.033]:
  tube('Embossed forge emblem',[(x-.009,.111,.085),(x,.114,.103),(x+.009,.111,.085)],.004,brass,8)
 # Handle sits on outer board, brass rivets and leather anchor straps at sides.
 tube('Carry loop wood handle',[(0,.105,-.05),(0,.144,-.035),(0,.157,0),(0,.144,.035),(0,.105,.05)],.013,wood,10)
 for sign in [-1,1]:
  for z in [-.093,.08]:sphere('Round brass board fastener',(sign*.075,.108,z),(.009,.004,.009),brass,16,8)
  for z in [-.08,.09]:
   tube('Curved leather harness anchor',[(sign*.105,.01,z),(sign*.145,-.035,z),(sign*.16,-.071,z+.015)],.012,strapmat,9)
 scale_all(.77)
 for ob in bpy.context.scene.objects:
  if ob.type=='MESH':ob.matrix_world=Matrix.Rotation(.65,4,'X') @ ob.matrix_world
 export('belton_wind_bell_forge_bellows')
harmonica()
bellows()
