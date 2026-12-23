'''Reproducible meter-scale weathered driftwood chime. Static art only: no gameplay or wind/audio hooks.'''
from pathlib import Path
import bpy,json,sys,math
from math import sin,cos,pi,atan2
from mathutils import Vector
D=Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(kind,title,strength):
 m=bpy.data.materials.new(title);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get('Principled BSDF')
 for mode in ['Color','Roughness','NormalGL']:
  t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(D/'maps'/f'{kind}_{mode}.jpg'))
  if mode!='Color': t.image.colorspace_settings.name='Non-Color'
  if mode=='NormalGL':
   a=n.new('ShaderNodeNormalMap');a.inputs['Strength'].default_value=strength;l.new(t.outputs['Color'],a.inputs['Color']);l.new(a.outputs[0],bs.inputs['Normal'])
  else:l.new(t.outputs['Color'],bs.inputs['Base Color' if mode=='Color' else 'Roughness'])
 return m
M=[mat('silver','Sea-weathered grey wood · longitudinal grain',.72),mat('bark','Retained CC0 Bark014 pockets',.52),mat('end','CC0 TreeEnd004 radial rings',.37),mat('hemp','Hand-twisted rough cord',.65)]
class Geom:
 def __init__(self):self.v=[];self.f=[];self.uv=[];self.mi=[]
 def pt(self,v): self.v.append(tuple(v));return len(self.v)-1
 def face(self,f,u,m):
  self.f.append(f);self.uv.append(u);self.mi.append(m)
 def obj(self,name,pivot=None,parent=None):
  mesh=bpy.data.meshes.new(name);mesh.from_pydata(self.v,[],self.f);mesh.update()
  o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
  for m in M:mesh.materials.append(m)
  layer=mesh.uv_layers.new()
  for p,u,t in zip(mesh.polygons,self.uv,self.mi):
   p.material_index=t;p.use_smooth=t!=2
   for k,co in zip(p.loop_indices,u):layer.data[k].uv=co
  if pivot:
   v=Vector(pivot);o.location=v
   for x in mesh.vertices:x.co-=v
  if parent:
   bpy.context.view_layer.update();mat=o.matrix_world.copy();o.parent=parent;o.matrix_world=mat
  return o
def basis(points,i):
 a=Vector(points[max(0,i-1)]);b=Vector(points[min(len(points)-1,i+1)])
 axial=(b-a).normalized();seed=Vector((0,1,0))
 if abs(axial.dot(seed))>.91:seed=Vector((1,0,0))
 u=(seed-axial*axial.dot(seed)).normalized();v=axial.cross(u).normalized()
 return u,v
def tubes(mesh,path,radii,key,grain=0,seed=0,n=18,ends=True):
 rows=[]
 for i,pt in enumerate(path):
  at=Vector(pt);u,v=basis(path,i);j=i/max(1,len(path)-1);r=radii[i]
  line=[]
  for k in range(n):
   a=2*pi*k/n
   s=1.+grain*(.5*sin(a*5.3+seed+j*2)+.28*cos(a*8.4+j*4)+.22*cos(a*12+seed))
   off=grain*.0009*sin(k*2.2+i*.7)*sin(j*pi)
   line.append(mesh.pt(at+(u*cos(a)+v*sin(a))*(r*s+off)))
  rows.append(line)
 for i in range(len(rows)-1):
  for k in range(n):
   j=(k+1)%n;v=i/(len(rows)-1);vv=(i+1)/(len(rows)-1);u=k/n;uu=(k+1)/n
   rgba=key
   mesh.face((rows[i][k],rows[i][j],rows[i+1][j],rows[i+1][k]),[(u*.97+(seed*.19%1)*.27,v*.68+(seed*.19%1)*.22+.04),(uu*.97+(seed*.19%1)*.27,v*.68+(seed*.19%1)*.22+.04),(uu*.97+(seed*.19%1)*.27,vv*.68+(seed*.19%1)*.22+.04),(u*.97+(seed*.19%1)*.27,vv*.68+(seed*.19%1)*.22+.04)],rgba)
 def cap(i,reverse):
  row=rows[i];at=mesh.pt(path[i]);scale=.395
  for k in range(n):
   j=(k+1)%n;u=k/n*2*pi;v=j/n*2*pi
   ids=[row[k],row[j],at]; vs=[(.508+scale*cos(u),.497+scale*sin(u)),(.508+scale*cos(v),.497+scale*sin(v)),(.508,.497)]
   mesh.face(ids[::-1] if reverse else ids,vs[::-1] if reverse else vs,2 if key==0 else key)
 if ends:
  cap(0,True);cap(-1,False)
 return rows
def blend(a,b,f):return Vector(a).lerp(Vector(b),f)
def rope(part,path,r=.0021):
 # Three independent wound strands taper together and carry helically wrapped grain.
 for s in range(3):
  points=[]
  for j,p in enumerate(path):
   uv=basis(path,j);a=j*.63+s*2*pi/3
   points.append(p+uv[0]*r*.43*cos(a)+uv[1]*r*.43*sin(a))
  tubes(part,points,[r*.72]*len(path),3,n=5)
def line(a,b,wiggle=.004,n=18):
 return [blend(a,b,j/n)+Vector((wiggle*sin(j/n*pi),-.35*wiggle*sin(j/n*pi),0)) for j in range(n+1)]
def coil(part,at,r=.005,h=.004,zturns=2.25):
 a=Vector(at)
 path=[a+Vector((r*cos(u*2*pi*zturns),r*sin(u*2*pi*zturns),h*(u-.5))) for u in [j/26 for j in range(27)]]
 rope(part,path,.0015)
def arm_point(t):
 return Vector((-.315+.612*t,.009*sin(t*7)+.015*t,.640+.028*sin(t*4.35)+.014*t))
def arm_rad(t):
 return (.020+.009*sin(t*pi)+.006*sin(t*12))*(.52+.48*sin(pi*t)**.44)
def make_arm():
 root=Geom()
 ts=[i/28 for i in range(29)]
 path=[arm_point(t) for t in ts]
 rad=[arm_rad(t) for t in ts]
 tubes(root,path,rad,0,.32,2.3,n=24)
 fork=[blend((-.245,-.005,.650),(-.350,-.054,.735),t)+Vector((0,.012*sin(t*3.0),.015*sin(t*2.3))) for t in ts]
 fr=[.015*(1.-.83*t) for t in ts];tubes(root,fork,fr,0,.38,3.1,n=16)
 twigs=[blend((.134,.027,.663),(.208,.045,.721),t)+Vector((0,0,-.009*sin(t*4))) for t in ts]
 tubes(root,twigs,[.010*(1-.81*t) for t in ts],0,.37,2.77,n=16)
 return root.obj('Driftwood_Branch_Hanger')
def bar(i,x,y,top,h,r):
 n=23;K=22;co=Geom();grid=[]
 seed=i*1.827+1.41
 path=[]
 for j in range(K+1):
  t=j/K
  path.append(Vector((x+.020*sin(seed)*t*t+.013*sin(t*4.3+seed)*t,y+.015*sin(seed*.58)*t+.008*sin(t*4+seed)*t,top-t*h)))
 # carve a split bore at the sound end; lip wobbles and chips naturally.
 def at(t,k,inside=False):
  a=k/n*2*pi;j=min(K,round(t*K));u,v=basis(path,j);p=path[j].copy()
  s=.96+.11*sin(t*pi)-.16*t+.09*cos(t*6+seed)+.088*cos(a*3+seed)+.059*sin(a*7+t)
  rough=.003*cos(a*9+seed)+.0022*sin(a*6+t*4)
  r0=r*s+rough
  if inside:r0*=.64+.045*sin(a*6+seed)
  if t>.83:p.z+=(.005*sin(a*5+seed)+.004*cos(a*9.0+seed))*((t-.83)/.17)
  if t<.07:p.z+=(.003*sin(a*5+seed))*(1.-t/.07)
  return p+(u*cos(a)+v*sin(a))*r0
 for j in range(K+1):
  grid.append([co.pt(at(j/K,k)) for k in range(n)])
 for j in range(K):
  t=j/K;t1=(j+1)/K
  for k in range(n):
   l=(k+1)%n;u=k/n;v=(k+1)/n
   type_=0
   co.face((grid[j][k],grid[j][l],grid[j+1][l],grid[j+1][k]),[(u*.82+seed*.22,t*.68+(seed*.22%1)*.20+.04),(v*.82+seed*.22,t*.68+(seed*.22%1)*.20+.04),(v*.82+seed*.22,t1*.68+(seed*.22%1)*.20+.04),(u*.82+seed*.22,t1*.68+(seed*.22%1)*.20+.04)],type_)
 def ring_uv(k,scale=1):
  a=k/n*2*pi
  return (.508+.392*scale*cos(a),.497+.392*scale*sin(a))
 center=co.pt(path[0])
 for k in range(n):
  l=(k+1)%n;co.face([grid[0][l],grid[0][k],center],[ring_uv(l),ring_uv(k),(.508,.497)],2)
 # Bore has a connected lip, aged interior, and a capped deep bed.
 inn=[[co.pt(at(t,k,True)) for k in range(n)] for t in [1,.91,.818,.77]]
 for k in range(n):
  l=(k+1)%n;co.face([grid[-1][k],grid[-1][l],inn[0][l],inn[0][k]],[ring_uv(k),ring_uv(l),ring_uv(l,.65),ring_uv(k,.65)],2)
  for j in range(len(inn)-1):
   co.face([inn[j][k],inn[j][l],inn[j+1][l],inn[j+1][k]],[(k/n,j*.29),(l/n,j*.29),(l/n,(j+1)*.29),(k/n,(j+1)*.29)],0)
 base=co.pt(path[round(.77*K)])
 for k in range(n):
  l=(k+1)%n;co.face([inn[-1][k],inn[-1][l],base],[ring_uv(k,.62),ring_uv(l,.62),(.508,.497)],2)
 name=['Outer_Weathered','Low_Fir','Broken_Birch','Long_Driftwood','Short_Silver','Outer_Ash'][i]
 return co.obj(f'Chime_{i+1:02d}_{name}',pivot=(x,y,top))
# Geometry (Blender Z+ is up; Godot import flips to Y+).
mount=Geom()
loop=[Vector((.016+.041*cos(a),-.012+.006*sin(a),.813+.037*sin(a))) for a in [i*2*pi/90 for i in range(91)]]
rope(mount,loop,.0027)
for t in [.154,.889]:
 at=arm_point(t);r=arm_rad(t)*1.06
 # Wind three real wraps around the branch, with the upper bridle tied to
 # the top of that loop. The exact branch radius/pivot determines contact.
 wrap=[at+Vector((.014*(u-.5),r*sin(u*pi*6.),r*cos(u*pi*6.))) for u in [j/48 for j in range(49)]]
 rope(mount,wrap,.0028)
 rope(mount,line((.013,-.007,.782),wrap[-1],.005),.0025)
 coil(mount,wrap[-1],.0055,.008,2.)
coil(mount,(.012,-.009,.776),.006,.011,2.35)
mount_obj=mount.obj('Mounting_Loop_Bridles_and_Ties',pivot=(.016,-.012,.851))
mount_obj['manual_mount']='Align this named top-loop pivot to a scene hook; no automatic placement or rigid bodies.'
arm=make_arm()
spec=[(-.230,-.011,.521,.240,.021),(-.145,.027,.530,.304,.027),(-.054,-.017,.511,.366,.028),(.053,.028,.503,.421,.029),(.146,-.018,.529,.319,.023),(.229,.026,.503,.263,.020)]
for i,(x,y,z,h,r) in enumerate(spec):
 b=bar(i,x,y,z,h,r)
 b['part']='Separate decorative wooden tone bar, with hollow sound end; no simulated sound/physics.'
 cords=Geom()
 hanger=.640+.028*sin((x+.315)/.612*4.35)+.014*(x+.315)/.612
 for s in [-1,1]:
  rope(cords,line((x,-.006,hanger+.008),(x+s*r*.87,y+.003,z-.018),s*.002),.00165)
 coil(cords,(x,y,z-.014),r*.89,.008,1.65)
 cords.obj(f'Cord_{i+1:02d}_Top_Lashing',parent=b)
# A short central striker and a thin weathered sail below the tone bars.
central=Geom();rope(central,line((.016,.041,.673),(.018,.052,.053),-.005,70),.0019)
coil(central,(.018,.052,.359),.005,.009,1.8);coil(central,(.018,.052,.053),.006,.006,2.0)
central.obj('Central_Striker_and_Sail_Cord')
hammer=Geom();pts=[Vector((.018+.006*sin(t*3.1),.052,.335+.057*t)) for t in [i/18 for i in range(19)]]
tubes(hammer,pts,[.010+.022*sin(i/18*pi)**.65 for i in range(19)],0,.27,1.8,n=25)
hammer.obj('Central_Driftwood_Striker',pivot=(.018,.052,.392))
sail=Geom();pts=[Vector((.022+.014*sin(t*3.4),.055,.005+.111*t)) for t in [i/24 for i in range(25)]]
rows=[]
for i,p in enumerate(pts):
 t=i/(len(pts)-1);r=.009+.018*sin(pi*t)**.9
 ids=[]
 for j in range(18):
  a=j*2*pi/18
  ids.append(sail.pt(p+Vector((r*cos(a)*(1.+.18*sin(a*3+t*2)),.0055*sin(a)+.002*cos(t*4),.003*sin(a*3+t*5)))))
 rows.append(ids)
for i in range(len(rows)-1):
 for j in range(18):
  k=(j+1)%18
  sail.face([rows[i][j],rows[i][k],rows[i+1][k],rows[i+1][j]],[(j/18,i/24),(k/18,i/24),(k/18,(i+1)/24),(j/18,(i+1)/24)],0)
for i in [0,len(rows)-1]:
 row=rows[i];uv=[(.51+.24*cos(j*2*pi/18),.5+.24*sin(j*2*pi/18)) for j in range(18)]
 if i==0:row=row[::-1];uv=uv[::-1]
 sail.face(row,uv,2)
sail.obj('Hand_Shaped_Driftwood_Wind_Sail',pivot=(.023,.055,.110))
for o in bpy.context.scene.objects:
 if o.type=='MESH':o.select_set(True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'driftwood_chime_master.blend'),compress=True)
# Object names and pivots are authoring landmarks; no runtime when unplaced.
bpy.ops.export_scene.gltf(filepath=str(D/'driftwood_chime.glb'),export_format='GLB',use_selection=True,export_yup=True,export_image_format='JPEG',export_jpeg_quality=90)
for o in bpy.context.scene.objects:
 if o.type=='MESH':
  o.data.calc_loop_triangles(); print('PART',o.name,len(o.data.loop_triangles),tuple(round(float(v),4) for v in o.location))
