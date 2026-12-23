"""Original decorative Honey Bog fantasy prop, no functional internals or interaction."""
import bpy,random,math,sys
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
D=Path(sys.argv[sys.argv.index('--')+1])
r=random.Random(349237)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def material(role,title,rough,metal):
 m=bpy.data.materials.new(title);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get('Principled BSDF')
 for name in ['Color','Normal','Roughness']:
  t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(D/'maps'/f'{role}_{name}.jpg'))
  if name!='Color':t.image.colorspace_settings.name='Non-Color'
  if name=='Normal':
   a=n.new('ShaderNodeNormalMap');a.inputs['Strength'].default_value=rough;l.new(t.outputs['Color'],a.inputs['Color']);l.new(a.outputs[0],bs.inputs['Normal'])
  else:l.new(t.outputs['Color'],bs.inputs['Base Color' if name=='Color' else 'Roughness'])
 bs.inputs['Metallic'].default_value=metal
 return m
M=[material('copper','Hammered swamp copper',.76,.63),material('brass','Darkened chased brass',.62,.66),material('wood','Weathered larch',.55,0.),material('ceramic','Celadon over a rough clay foot',.54,0.)]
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

def revolve(g,center,profile,mat,sides=112,warp=.014):
 X,Y,Z=center;rings=[]
 for j,(z,rad) in enumerate(profile):
  ring=[]
  for k in range(sides):
   a=k/sides*2*pi
   rr=rad*(1+warp*(sin(3*a+.87*z)+.55*sin(7*a-4.5*z)+.27*sin(17*a+8*z)))
   zz=z+rad*warp*.3*sin(5*a+6*z)
   ring.append(g.V((X+rr*cos(a),Y+rr*sin(a),Z+zz)))
  rings.append(ring)
 total=[0.]
 for A,B in zip(profile,profile[1:]):total.append(total[-1]+math.dist(A,B))
 for j in range(len(profile)-1):
  a,b=total[j]/total[-1],total[j+1]/total[-1]
  for k in range(sides):
   l=(k+1)%sides;u,v=k/sides,(k+1)/sides
   g.F([rings[j][k],rings[j][l],rings[j+1][l],rings[j+1][k]],[(u,a),(v,a),(v,b),(u,b)],mat)
def border(g,center,z,R,t,mat,warp=.014):
 revolve(g,center,[(z+t*sin(-pi/2+j/12*2*pi),R+t*cos(-pi/2+j/12*2*pi)) for j in range(13)],mat,96,warp)
def orb(g,c,rx,ry,rz,mat):
 o=len(g.v);revolve(g,(0,0,0),[(rz*sin(-pi/2+j/14*pi),max(.0002,cos(-pi/2+j/14*pi))) for j in range(15)],mat,22,0.)
 for i in range(o,len(g.v)):
  x,y,z=g.v[i];g.v[i]=(c[0]+x*rx,c[1]+y*ry,c[2]+z)
def beam(g,c,s,mat):
 cx,cy,cz=c;w,d,h=s;e=min(w,d,h)*.18
 ring=[(-w/2+e,-d/2),(w/2-e,-d/2),(w/2,-d/2+e),(w/2,d/2-e),(w/2-e,d/2),(-w/2+e,d/2),(-w/2,d/2-e),(-w/2,-d/2+e)]
 levels=[(-h/2,.88),(-h/2+e,1),(h/2-e,1),(h/2,.88)]
 rings=[]
 for z,scale in levels:rings.append([g.V((cx+x*scale,cy+y*scale,cz+z)) for x,y in ring])
 for j in range(3):
  for k in range(8):
   l=(k+1)%8
   g.F([rings[j][k],rings[j][l],rings[j+1][l],rings[j+1][k]],[(k/4,j/3),((k+1)/4,j/3),((k+1)/4,(j+1)/3),(k/4,(j+1)/3)],mat)
 for ix in [0,-1]:g.F(rings[ix] if ix else rings[ix][::-1],[(v[0]/w+.5,v[1]/d+.5) for v in (ring if ix else ring[::-1])],mat)
# Body, finish and fittings are exterior disconnected scenery.
V=(-.25,.04,0)
g=G()
revolve(g,V,[(.21,.002),(.21,.24),(.224,.32),(.255,.367),(.30,.411),(.365,.447),(.444,.459),(.52,.456),(.607,.444),(.68,.418),(.742,.378),(.796,.331),(.815,.29),(.82,.008)],0)
revolve(g,V,[(.815,.019),(.815,.292),(.83,.323),(.852,.328),(.875,.31),(.898,.279),(.934,.23),(.964,.163),(.983,.093),(.985,.037),(.987,.003)],0)
for z,R,t,m in [(.231,.312,.018,1),(.329,.431,.011,1),(.699,.406,.010,0),(.810,.31,.017,1),(.845,.324,.014,1),(.858,.321,.006,0)]:
 border(g,V,z,R,t,m)
for side in [-1,1]:
 C=(V[0]+side*.446,.04,.59)
 orb(g,C,.052,.068,.056,1)
 p=[Vector((C[0]+side*(.023+.055*sin(i*pi/20)),C[1]+.075*cos(i*2*pi/20),C[2]-.083*sin(i*2*pi/20))) for i in range(21)]
 tube(g,p,[.015]*len(p),1,12)
for j in range(24):
 a=j*pi/12+.041
 orb(g,(V[0]+.423*cos(a),V[1]+.423*sin(a),.704),.012,.012,.008,1)
# External front floral plaque: subtle sculpted eight-petal relief, not a label.
orb(g,(V[0],V[1]-.446,.49),.085,.025,.085,0)
for j in range(8):
 a=j*pi/4
 t=[]
 for i in range(19):
  b=i/18*2*pi
  px=.033+.030*sin(b);py=.015*cos(b)*(1-.25*sin(b))
  t.append(Vector((V[0]+px*cos(a)-py*sin(a),V[1]-.469+.009*(px/.07)**2,.49+px*sin(a)+py*cos(a))))
 tube(g,t,[.0034]*19,1,7)
orb(g,(V[0],V[1]-.473,.49),.013,.008,.013,1)
g.bake('Hammered_Copper_Vessel_and_Seam_Bands')
g=G()
for k in range(8):
 a=k*pi/4
 p=[Vector((V[0]+cos(a)*(.028+.040*sin(pi*j/16)),V[1]+sin(a)*(.028+.040*sin(pi*j/16)),.989+.070*j/16)) for j in range(17)]
 tube(g,p,[.0085]*len(p),1,10)
orb(g,(V[0],V[1],1.064),.039,.039,.017,1)
# Ornamental closed serpentine fitting and incised collars, not connected to the jar.
p=[Vector((-.244+.969*(j/48),.04+.08*sin(pi*j/48),1.003+.244*sin(pi*j/48)-.253*(j/48)**4)) for j in range(49)]
rs=[.045-.018*(j/48)+.003*sin(j/48*pi) for j in range(49)]
tube(g,p,rs,0,26)
for idx in [2,5,33,39,45,47]:
 P=p[idx];u,v=basis(p,idx);t=[]
 for j in range(25):
  a=j/24*2*pi;t.append(P+(u*cos(a)+v*sin(a))*(rs[idx]+.005))
 tube(g,t,[.007 if idx in [5,39,47] else .009]*25,1,9)
orb(g,(.738,.044,.758),.063,.039,.049,1)
orb(g,(.788,.044,.743),.041,.027,.024,1)
orb(g,(.789,.044,.725),.038,.027,.010,0)
for side in [-1,1]:
 P=Vector((.732,.044+side*.028,.798))
 t=[P+Vector((-.038*(j/9),side*.018*(j/9),.067*sin(j*pi/18))) for j in range(10)]
 tube(g,t,[.012-.01*j/9 for j in range(10)],1,8)
for side in [-1,1]:
 orb(g,(.751,.044+side*.034,.777),.013,.008,.009,1)
 t=[Vector((.788+j*.009,.044+side*(.024+j*.006),.750+sin(j/8*pi)*.018)) for j in range(9)]
 tube(g,t,[.005*(1-j/12) for j in range(9)],1,7)
g.bake('Sealed_Cloud_Dragon_Ornamental_Fitting')
g=G()
for xx in [-.57,.08]:
 for yy in [-.24,.27]:beam(g,(xx,yy,.092),(.116,.125,.184),2)
for j in range(4):
 beam(g,(-.25,-.262+j*.165,.177+(.003 if j==2 else 0)),(.88,.152,.095),2)
for yy in [-.255,.275]:beam(g,(-.25,yy,.107),(.88,.08,.096),2)
g.bake('Four_Foot_Timber_Cradle')
g=G()
C=(.714,.035,.0)
revolve(g,C,[(.0,.001),(.0,.113),(.016,.134),(.067,.145),(.169,.174),(.25,.18),(.315,.169),(.365,.136),(.392,.101),(.423,.093),(.436,.104),(.458,.105),(.471,.101),(.471,.082),(.446,.076),(.42,.077),(.378,.089),(.315,.111),(.255,.116),(.22,.001)],3,96,.028)
border(g,C,.437,.095,.007,3,.028)
g.bake('Celadon_Jar_with_Flared_Rim')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'honey_brew_still_master.blend'))
bpy.ops.export_scene.gltf(filepath=str(D/'honey_brew_still.glb'),export_format='GLB',export_tangents=True)

