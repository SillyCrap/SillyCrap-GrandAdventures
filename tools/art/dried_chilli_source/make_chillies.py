"""Original textured, sculpted drying chilli bunch; no game placement, simulation, or reference imagery."""
import bpy,random,math,sys
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
D=Path(sys.argv[sys.argv.index('--')+1])
r=random.Random(349237)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def material(role,title,rough):
 m=bpy.data.materials.new(title);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get('Principled BSDF')
 for name in ['Color','Normal','Roughness']:
  t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(D/'maps'/f'{role}_{name}.jpg'))
  if name!='Color':t.image.colorspace_settings.name='Non-Color'
  if name=='Normal':
   a=n.new('ShaderNodeNormalMap');a.inputs['Strength'].default_value=rough;l.new(t.outputs['Color'],a.inputs['Color']);l.new(a.outputs[0],bs.inputs['Normal'])
  else:l.new(t.outputs['Color'],bs.inputs['Base Color' if name=='Color' else 'Roughness'])
 return m
M=[material('skin','Dry Capsicum skin, patchy wrinkle and sun fade',.6),material('stems','Aged calyces and woody stems',.48),material('hemp','Wound dry hemp',.66)]
class G:
 def __init__(self):self.v=[];self.faces=[];self.uv=[];self.mi=[]
 def V(self,p):self.v.append(tuple(p));return len(self.v)-1
 def F(self,f,u,mi):self.faces.append(f);self.uv.append(u);self.mi.append(mi)
 def bake(self,name,anchor=None):
  m=bpy.data.meshes.new(name);m.from_pydata(self.v,[],self.faces);m.update()
  o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
  for mat in M:m.materials.append(mat)
  uv=m.uv_layers.new()
  for poly,coords,i in zip(m.polygons,self.uv,self.mi):
   poly.material_index=i;poly.use_smooth=True
   for j,p in zip(poly.loop_indices,coords):uv.data[j].uv=p
  if anchor:
   o.location=anchor
   for v in m.vertices:v.co-=Vector(anchor)
  return o
def basis(path,j):
 p=path[min(j+1,len(path)-1)]-path[max(0,j-1)];p.normalize()
 a=Vector((0,1,0)) if abs(p.y)<.85 else Vector((1,0,0))
 u=(a-p*a.dot(p)).normalized()
 return u,p.cross(u).normalized()
def tube(g,path,rr,mat,sides=8):
 rings=[]
 for j,p in enumerate(path):
  u,v=basis(path,j)
  rings.append([g.V(p+rr[j]*(u*cos(k/sides*2*pi)+v*sin(k/sides*2*pi))) for k in range(sides)])
 for j in range(len(path)-1):
  a=j/(len(path)-1);b=(j+1)/(len(path)-1)
  for k in range(sides):
   l=(k+1)%sides;u=k/sides;v=(k+1)/sides
   g.F([rings[j][k],rings[j][l],rings[j+1][l],rings[j+1][k]],[(u,a),(v,a),(v,b),(u,b)],mat)
 for j,rev in [(0,True),(len(path)-1,False)]:
  f=rings[j][::-1] if rev else rings[j]
  g.F(f,[(.5+.3*cos(k/sides*2*pi),.5+.3*sin(k/sides*2*pi)) for k in range(sides)],mat)
def path_to(a,b,n):
 return [Vector(a).lerp(Vector(b),i/n) for i in range(n+1)]
def braid(g,path,radius):
 for strand in range(3):
  ps=[]
  for i,p in enumerate(path):
   u,v=basis(path,i);a=.91*i+strand*2*pi/3
   ps.append(p+radius*.48*(u*cos(a)+v*sin(a)))
  tube(g,ps,[radius*.65]*len(ps),2,5)
def pepper(g, top, stem_anchor, side, curl, length, width, seed, kind):
 P=Vector(top);S=Vector(stem_anchor);H=Vector((cos(side),sin(side),0));T=Vector((-sin(side),cos(side),0))
 K=25;N=23
 path=[P+H*(.61*width*sin(j/K*4)+curl*(j/K)**1.60)+T*(.28*curl*sin(j/K*5+seed)*j/K)+Vector((0,0,-length*j/K)) for j in range(K+1)]
 aa=[]
 for j in range(K+1):
  t=j/K;u,v=basis(path,j)
  bulk=(.59+.75*sin(pi*t)**.63)*(1.-t**1.34)
  rr=max(.00085,width*bulk)
  row=[]
  for i in range(N):
   a=2*pi*i/N
   height=1+.17*sin(a*4+seed+t*8)+.08*sin(a*7-t*12+seed)+.047*sin(a*12+t*16)+.07*cos(t*57+a*6+seed)+.062*sin(t*102+sin(a*5+seed)*.75)*(1-t)
   rind=(.71+.24*cos(a+seed)*sin(t*pi))*height
   row.append(g.V(path[j]+rr*(u*cos(a)*rind+v*sin(a)*height)+Vector((0,0,.0031*sin(a*3+seed)*(1-t)**6))))
  aa.append(row)
 for j in range(K):
  t0=j/K;t1=(j+1)/K
  v0=(kind+.057+t0*.886)/4.;v1=(kind+.057+t1*.886)/4.
  for i in range(N):
   k=(i+1)%N
   a=i/N;b=(i+1)/N
   g.F([aa[j][i],aa[j][k],aa[j+1][k],aa[j+1][i]],[(a,v0),(b,v0),(b,v1),(a,v1)],0)
 for j,rev in [(0,True),(K,False)]:
  q=aa[j][::-1] if rev else aa[j]
  uv=[(.5+.2*cos(k*2*pi/N),(kind+(.078 if j==0 else .922)+.016*sin(k*2*pi/N))/4) for k in range(N)]
  g.F(q,[(.5+.22*cos(k*2*pi/N),.55+.19*sin(k*2*pi/N)) for k in range(N)] if j==0 else uv,1 if j==0 else 0)
 # Five dried calyx lobes hug the tip and continue into the physically curved stem.
 cal0=[];cal1=[]
 u,v=basis(path,0)
 for i in range(15):
  a=i/15*2*pi;d=u*cos(a)+v*sin(a)
  cal0.append(g.V(P+d*width*.21+Vector((0,0,.004))))
  cal1.append(g.V(P+d*width*(.49+.21*sin(5*a+seed*.3))+Vector((0,0,-.005-.008*(.5+.5*cos(5*a+seed*.2))))))
 for i in range(15):
  j=(i+1)%15
  g.F([cal0[i],cal1[i],cal1[j],cal0[j]],[(i/15,.35),(i/15,.85),(j/15,.85),(j/15,.35)],1)
 mid=S.lerp(P,.49)+H*.011+Vector((0,0,.009))
 ps=[S*(1-t)**2+mid*(2*t*(1-t))+P*t*t for t in [i/17 for i in range(18)]]
 tube(g,ps,[.0024+.00045*sin(i*.48+seed) for i in range(18)],1,7)
rope=G()
loop=[Vector((.005+.045*cos(a),.006+.002*cos(a*2),.727+.040*sin(a))) for a in [i*pi*2/73 for i in range(74)]]
braid(rope,loop,.0026)
path=[Vector((.006+.014*sin(t*6),.007*cos(t*7),.690-t*.600)) for t in [i/94 for i in range(95)]]
braid(rope,path,.0027)
strand_points=[]
for k in range(6):
 t=.075+.148*k
 anchor=path[round(t*94)]
 strand_points.append(anchor)
 coil=[anchor+Vector((.006*cos(a*6*pi),.006*sin(a*6*pi),.019*(a-.5))) for a in [i/27 for i in range(28)]]
 braid(rope,coil,.00185)
 knot=path_to(anchor+Vector((.001,.001,.003)),anchor+Vector((.017,-.004,-.015)),8)
 braid(rope,knot,.002)
mount=rope.bake('Top_Mount_Loop_Central_Cord_and_Ties',anchor=(.005,.006,.769))
for i,S in enumerate(strand_points):
 g=G()
 # Every course alternates its fan azimuth, depth, and red-russet mix.
 count=[3,4,4,3,3,2][i]
 for j in range(count):
  a=i*2.399+j*2*pi/count+r.uniform(-.27,.27)
  axis=Vector((cos(a),sin(a),0))
  sa=S+axis*.0045+Vector((0,0,r.uniform(-.006,.007)))
  top=sa+axis*r.uniform(.025,.043)+Vector((0,0,-r.uniform(.019,.034)))
  length=r.uniform(.111,.174)*(1.-.035*i)
  width=r.uniform(.013,.021)
  curl=r.uniform(.031,.069)
  pepper(g,top,sa,a+r.uniform(-.42,.42),curl,length,width,r.random()*9,(j+i*3)%4)
 g.bake('Chilli_Cluster_%02d_%d_Pods'%(i+1,count),anchor=tuple(S))
for o in bpy.context.scene.objects:
 if o.type=='MESH':o.select_set(True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'dried_chilli_bunch_master.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(D/'dried_chilli_bunch.glb'),export_format='GLB',use_selection=True,export_yup=True,export_image_format='JPEG',export_jpeg_quality=91)
for o in bpy.context.scene.objects:
 if o.type=='MESH':o.data.calc_loop_triangles();print(o.name,len(o.data.loop_triangles))
