"""Original decorative accessory masters for exact Gomez/Granny Ram native model mounts.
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

def drifter_mantle():
 reset()
 wool=mat('Weathered deep pine travel wool',(.19,.27,.17),.90,pattern='cloth',seed=22)
 moss=mat('Mended faded green wool patch',(.32,.36,.19),.94,pattern='cloth',seed=17)
 blue=mat('Old indigo blanket patch',(.13,.20,.30),.93,pattern='cloth',seed=11)
 rust=mat('Faded rust plaid stripe wool',(.39,.16,.086),.92,pattern='cloth')
 thread=mat('Tawny hand-sewn darning thread',(.67,.49,.28),.91,pattern='cloth')
 leather=mat('Old leather shoulder fastening',(.22,.08,.028),.81,pattern='leather')
 brass=mat('Scuffed brass clasp',(.49,.26,.07),.59,.62,'metal')
 # Curved shortened shoulder mantle around actual trenchcoat rear.
 # Blender +Y rear, mount local y=.525. Tail below stays exposed.
 rows=[(.65,.105,.127,.104),(.61,.141,.156,.116),(.565,.161,.171,.115),(.518,.173,.178,.112),(.475,.178,.182,.112),(.43,.185,.191,.120),(.397,.190,.200,.125)]
 N=24;vs=[];faces=[];uv=[];mi=[]
 def surf(i,t):
  y,w,back,edge=rows[i];x=w*t;z=y-.525+.006*math.sin(t*2.8*pi+.21*i)*(i/6)
  by=back-(back-edge)*abs(t)**1.6+.004*math.sin(t*4*pi+i*.6)
  return (x,by,z)
 for i in range(len(rows)):
  for j in range(N+1):vs.append(surf(i,j/N*2-1))
 for i in range(len(rows)-1):
  for j in range(N):
   a=i*(N+1)+j;faces.append((a,a+1,a+N+2,a+N+1));uv.append([(j/N,i/6),((j+1)/N,i/6),((j+1)/N,(i+1)/6),(j/N,(i+1)/6)])
   mi.append(2 if i in [2,3] and 4<=j<9 else 1 if i in [3,4] and 16<=j<23 else 3 if i==5 else 0)
 o=mesh('Draped rear shoulder travel mantle',vs,faces,wool,uv)
 for m in [moss,blue,rust]:o.data.materials.append(m)
 for p,k in zip(o.data.polygons,mi):p.material_index=k
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual wool shell thickness','SOLIDIFY');mod.thickness=.007;bpy.ops.object.modifier_apply(modifier=mod.name)
 for t in [-1,1]:
  tube('Handbound mantle side hem',[surf(i,t) for i in range(len(rows))],.0045,thread,8)
 for i in [0,6]:
  tube('Handbound mantle horizontal border',[surf(i,j/N*2-1) for j in range(N+1)],.0047,thread,8)
 # Visible irregular darning stitch paths along both contrasting patches.
 for lo,hi,a,b in [(4,9,2,4),(16,23,3,5)]:
  for i in [a,b]:
   for j in range(lo,hi):
    p=Vector(surf(i,j/N*2-1));q=Vector(surf(i,(j+.55)/N*2-1));p.y+=.006;q.y+=.006
    tube('Short visible hand-mended stitch',[p,q],.0018,thread,6)
 for side in [-1,1]:
  p=Vector(surf(0,side*.86))
  tube('Old shoulder strap under collar',[p,p+Vector((.023*side,-.035,-.005)),p+Vector((.036*side,-.062,-.017))],.009,leather,8)
  sphere('Small brass rear strap button',p+Vector((0,.006,0)),(.010,.006,.010),brass,16,10)
 export('gomez_spires_drifter_mantle')
def garden_clog(side):
 reset()
 wood=mat('Warm lacquered dark cherry wood',(.31,.095,.048),.43,pattern='bamboo')
 blue=mat('Hand painted blue lacquer upper',(.105,.23,.38),.43,pattern='glaze',seed=21)
 cream=mat('Ivory hand painted petal',(.74,.66,.46),.50,pattern='glaze')
 rose=mat('Muted coral painted floral center',(.59,.15,.10),.51,pattern='glaze')
 brass=mat('Small aged gold flower accents',(.57,.33,.075),.48,.55,'metal')
 felt=mat('Soft natural wool ankle lip',(.61,.52,.34),.91,pattern='cloth')
 # Hoof-covering open-bottom decorative lacquer shoe. Existing sole is
 # still lowest physical/visual point; upper shaped to true asym hooves.
 if side=='left':
  rows=[(-.040,.072,.075,0,-.009),(-.022,.074,.078,0,-.009),(.015,.069,.069,.004,-.006),(.032,.055,.055,.004,.009),(.045,.047,.047,.004,.012)]
 else:
  rows=[(-.047,.052,.073,0,-.013),(-.027,.057,.075,0,-.011),(.011,.052,.065,0,.001),(.030,.044,.051,0,.010),(.043,.042,.049,0,.014)]
 n=34;vs=[];faces=[];uv=[]
 for z,rx,ry,dx,dy in rows:
  for j in range(n):
   a=2*pi*j/n;vs.append((dx+rx*math.cos(a),dy+ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/4),((j+1)/n,i/4),((j+1)/n,(i+1)/4),(j/n,(i+1)/4)])
 o=mesh('Carved lacquer garden clog open sole',vs,faces,blue,uv);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Authentic carved shell thickness','SOLIDIFY');mod.thickness=.0035;bpy.ops.object.modifier_apply(modifier=mod.name)
 z,rx,ry,dx,dy=rows[0];tube('Carved cherrywood lower side seam',[(dx+rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z+.004) for j in range(n+1)],.005,wood,8)
 z,rx,ry,dx,dy=rows[-1];tube('Soft padded ankle lip',[(dx+rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z) for j in range(n+1)],.0045,felt,8)
 # Three delicate hand-painted modeled flower emblems along rounded toe.
 z,rx,ry,dx,dy=rows[2]
 for k,a in enumerate([-2.0,-pi/2,-1.15]):
  x=dx+rx*math.cos(a);y=dy+ry*math.sin(a)
  normal=Vector((math.cos(a),math.sin(a),0));tangent=Vector((-math.sin(a),math.cos(a),0));p=Vector((x,y,z))+normal*.003
  for j in range(5):
   q=2*pi*j/5;c=p+tangent*.006*math.cos(q)+Vector((0,0,.006*math.sin(q)))
   pet=sphere('Raised ivory painted ornamental petal',c,(.005,.003,.006),cream,10,6);pet.rotation_euler.z=a-pi/2
  dotp=p+normal*.002;sphere('Tiny coral flower knot',dotp,(.0035,.0035,.0035),rose,10,6)
 for a in [-2.45,-.70]:
  p=(dx+rx*math.cos(a),dy+ry*math.sin(a),z)
  sphere('Little gold painted dot',p,(.004,.004,.004),brass,10,6)
 export('ram_jade_garden_clog_'+side)
drifter_mantle();garden_clog('left');garden_clog('right')
