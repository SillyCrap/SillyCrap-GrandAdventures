"""Original botanical-source-informed lotus asset. Blender 4.3+, no scan claimed."""
import bpy,sys,pathlib,math,random,json
from mathutils import Vector
from math import sin,cos,pi,sqrt,atan2
base=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve(); out=base/'native';out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(937)
def mat(name, color, rough, tex=None):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True;m.use_backface_culling=False
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough
 if tex:
  t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(base/'materials'/tex),check_existing=True);t.image.pack();t.image.colorspace_settings.name='sRGB'
  m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color'])
 return m
leafmat=mat('Leaf — Dinkum CC0 actual peltate leaf photo',(.20,.45,.08),.46,'lotus_leaf.png')
petalmat=mat('Petal — Hong Zhang CC0 photo grain',(.8,.25,.44),.47,'lotus_petal_grain.png')
goldmat=mat('Receptacle — Elise Smith public domain photo',(.75,.55,.04),.68,'lotus_gold.png')
stamenmat=mat('Golden pollen anthers',(.82,.38,.025),.62)
filmat=mat('Cream-yellow filaments',(.78,.66,.19),.65)
stemmat=mat('Emergent terete green stalk',(.15,.28,.045),.62)
stemlight=mat('Leaf ribs and underside',(.21,.36,.09),.57)
podside=mat('Pod wall — Dinkum CC0 actual fluting photo',(.37,.46,.14),.78,'lotus_pod_side.png')
podtop=mat('Pod top — Daderot CC0 mature receptacle photograph',(.53,.67,.27),.68,'lotus_seed_top.png')
cavity=mat('Recesses — living olive receptacle tissue',(.19,.25,.06),.85)
nutmat=mat('Mature emerging lotus nuts',(.34,.43,.12),.55)
darknut=mat('Mature umber nut tips',(.22,.125,.05),.63)
scene=bpy.context.scene
def collection(name):
 c=bpy.data.collections.new(name);scene.collection.children.link(c);return c
bloom=collection('Lotus — flowering live specimen')
seed=collection('Lotus — mature filled receptacle')
def objmesh(coll,name,V,F,UV,materials,mi=None,smooth=True):
 me=bpy.data.meshes.new(name+' mesh');me.from_pydata(V,[],F);me.update()
 ob=bpy.data.objects.new(name,me);coll.objects.link(ob)
 for m in materials:me.materials.append(m)
 if UV:
  layer=me.uv_layers.new(name='Original botanical UV')
  for loop in me.loops:layer.data[loop.index].uv=UV[loop.vertex_index]
 for i,p in enumerate(me.polygons):
  p.use_smooth=smooth
  if mi:p.material_index=mi[i]
 return ob
def tube(coll,name,points,radii,material,nseg=14):
 V=[];F=[];UV=[]
 for i,p in enumerate(points):
  p=Vector(p);d=(Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])).normalized()
  ref=Vector((1,0,0)) if abs(d.x)<.9 else Vector((0,1,0));a=d.cross(ref).normalized();b=d.cross(a).normalized()
  for j in range(nseg):
   t=2*pi*j/nseg;v=p+(a*cos(t)+b*sin(t))*radii[i];V.append(v);UV.append((j/nseg,i/(len(points)-1)))
 for i in range(len(points)-1):
  for j in range(nseg):k=(j+1)%nseg;F.append((i*nseg+j,i*nseg+k,(i+1)*nseg+k,(i+1)*nseg+j))
 F.extend([tuple(reversed(range(nseg))),tuple(range((len(points)-1)*nseg,len(points)*nseg))])
 return objmesh(coll,name,V,F,UV,[material])
def stalk(coll,name,foot,top,r1=.009,r2=.0065):
 P=[];R=[]
 for i in range(28):
  t=i/27;P.append((foot[0]+(top[0]-foot[0])*t*t,foot[1]+(top[1]-foot[1])*t*t,foot[2]+(top[2]-foot[2])*t));R.append(r1+(r2-r1)*t)
 return tube(coll,name,P,R,stemmat,20)
# Dinkum leaf photo projection boundary (preview 1000px width); actual circular blade
# has a central petiole, never a lily-pad cleft. UV projects inside photographed boundary.
cont=[(466,53),(555,58),(645,101),(732,181),(803,291),(839,401),(806,527),(787,603),(711,677),(626,722),(537,739),(457,724),(371,717),(298,680),(225,625),(139,537),(112,443),(108,381),(125,309),(152,300),(151,251),(205,163),(294,101),(378,74)]
CX,CY=466,424
def edge(a):
 dx,dy=cos(a),sin(a);best=1e6
 for k,A in enumerate(cont):
  B=cont[(k+1)%len(cont)];ex,ey=B[0]-A[0],B[1]-A[1];px,py=A[0]-CX,A[1]-CY
  det=dx*ey-dy*ex
  if abs(det)<1e-8:continue
  r=(px*ey-py*ex)/det;t=(px*dy-py*dx)/det
  if r>0 and 0<=t<=1:best=min(best,r)
 return best*.965
def leaf(coll,name,center,R,tilt,phase):
 n=128;nr=32;V=[center];UV=[((CX-100)/750,1-(CY-40)/705)];F=[]
 tx,ty=tilt
 for i in range(1,nr+1):
  r=i/nr
  for j in range(n):
   a=2*pi*j/n;rad=R*r*(1+.038*sin(5*a+phase)+.018*sin(9*a+phase))
   x=rad*cos(a);y=rad*sin(a)
   # dish, wrinkled radial ribs and gently wavy edge (not jagged)
   z=R*(.14*r*r+.032*r*sin(12*a+phase)*sin(pi*r*.9)+.032*r**4*sin(5*a+phase));z+=tx*x+ty*y
   V.append((center[0]+x,center[1]+y,center[2]+z))
   e=edge(a);px=CX+r*e*cos(a);py=CY+r*e*sin(a);UV.append(((px-100)/750,1-(py-40)/705))
 for j in range(n):F.append((0,1+j,1+(j+1)%n))
 for i in range(nr-1):
  for j in range(n):
   k=(j+1)%n;s=1+i*n;F.append((s+j,s+n+j,s+n+k,s+k))
 ob=objmesh(coll,name,V,F,UV,[leafmat]);ob['peltate_central_attachment']=True
 # physical blade thickness and subtle underside not a flat billboard.
 mod=ob.modifiers.new('Naturally thin leaf','SOLIDIFY');mod.thickness=.0008
 bpy.context.view_layer.objects.active=ob;bpy.ops.object.modifier_apply(modifier=mod.name)
 # ribs follow each radiating central vein on underside, independently curved tube geometry.
 for j in range(14):
  a=2*pi*j/14+phase*.09;P=[];rads=[]
  for i in range(13):
   r=i/12*.88;rad=R*r*(1+.038*sin(5*a+phase)+.018*sin(9*a+phase));x=rad*cos(a);y=rad*sin(a);z=R*(.14*r*r+.032*r*sin(12*a+phase)*sin(pi*r*.9)+.032*r**4*sin(5*a+phase))+tx*x+ty*y-.001
   P.append((center[0]+x,center[1]+y,center[2]+z));rads.append(.0013*(1-r)+.00024)
  tube(coll,name+' underside radial vein %02d'%j,P,rads,stemlight,6)
def petal(coll,name,c,a,L,W,lift,phase,layer):
 # Obovate concave true 3D petal: narrow at base, widest at mid/upper portion,
 # rounded asymmetric pointed tip. Solidify for closed, thin surface.
 V=[];UV=[];F=[];nu=32;nv=18
 for i in range(nu+1):
  t=i/nu;rad=.013+L*t;wf=(sin(pi*t)**.72)*(.79+.30*t)+.018
  for j in range(nv+1):
   u=2*j/nv-1;curve=W*wf*u*(1+.06*sin(8*t+phase)*u)
   rr=rad-.010*u*u*sin(pi*t)
   z=lift*(t**1.15)+.014*sin(pi*t)*u*u+.004*sin(2*pi*t+phase)*u+.002*sin(10*pi*t+phase)*u*u
   z+=.003*sin(pi*t)*sin(6*pi*u)*layer
   V.append((c[0]+rr*cos(a)-curve*sin(a),c[1]+rr*sin(a)+curve*cos(a),c[2]+z))
   UV.append((j/nv,i/nu))
 for i in range(nu):
  for j in range(nv):
   q=i*(nv+1)+j;F.append((q,q+1,q+nv+2,q+nv+1))
 ob=objmesh(coll,name,V,F,UV,[petalmat]);bpy.context.view_layer.objects.active=ob;mod=ob.modifiers.new('Petal thickness','SOLIDIFY');mod.thickness=.00045;bpy.ops.object.modifier_apply(modifier=mod.name)
 return ob
def cone_receptacle(coll,center,R,h):
 V=[];UV=[];F=[];nr=19;n=64
 for i in range(nr+1):
  t=i/nr;r=R*(.35+.65*t**.75)
  for j in range(n):
   a=2*pi*j/n;V.append((center[0]+r*cos(a),center[1]+r*sin(a),center[2]+h*t));UV.append((j/n,t))
 for i in range(nr):
  for j in range(n):q=(j+1)%n;F.append((i*n+j,i*n+q,(i+1)*n+q,(i+1)*n+j))
 F.extend([tuple(reversed(range(n))),tuple(range(nr*n,(nr+1)*n))]);objmesh(coll,'Pollination receptacle obconical',V,F,UV,[goldmat])
def ellipsoid_append(V,F,center,rx,ry,rz,rotation=0,n=14,nr=8):
 start=len(V);V.append((center[0],center[1],center[2]-rz))
 for i in range(1,nr):
  theta=-pi/2+pi*i/nr
  for j in range(n):
   a=2*pi*j/n;xx=rx*cos(theta)*cos(a);yy=ry*cos(theta)*sin(a)
   V.append((center[0]+xx*cos(rotation)-yy*sin(rotation),center[1]+xx*sin(rotation)+yy*cos(rotation),center[2]+rz*sin(theta)))
 top=len(V);V.append((center[0],center[1],center[2]+rz))
 for j in range(n):F.append((start,start+1+(j+1)%n,start+1+j))
 for i in range(nr-2):
  for j in range(n):a=start+1+i*n+j;b=start+1+i*n+(j+1)%n;F.append((a,b,b+n,a+n))
 for j in range(n):F.append((top,start+1+(nr-2)*n+j,start+1+(nr-2)*n+(j+1)%n))
def flower(coll,c):
 # Outer, middle, inward sets rotate with phyllotaxy and small natural variance.
 for layer,(n,r,lift,W) in enumerate([(8,.100,.024,.039),(8,.082,.055,.032),(7,.061,.065,.025)]):
  for j in range(n):
   a=2*pi*j/n+layer*.38+random.uniform(-.06,.06);petal(coll,'Bloom petal %d-%02d'%(layer,j),c,a,r*random.uniform(.91,1.07),W*random.uniform(.90,1.05),lift*random.uniform(.92,1.08),random.random()*2*pi,layer/2)
 cone_receptacle(coll,(c[0],c[1],c[2]+.005),.0175,.027)
 # Receptacle stigma bumps — 19 true small rounded styles, not painted black spots.
 V=[];F=[]
 for i in range(19):
  a=i*2.399963;r=.015*sqrt((i+.5)/19);ellipsoid_append(V,F,(c[0]+r*cos(a),c[1]+r*sin(a),c[2]+.033),.0015,.0015,.0018,0,10,6)
 objmesh(coll,'19 separate raised stigma surfaces',V,F,None,[stamenmat])
 # Numerous independently formed physical filament/anthers around the center.
 V=[];F=[];A=[];AF=[]
 for i in range(126):
  a=i*2.399963;rr=.018+.013*sqrt((i+.5)/126);h=.022+random.uniform(-.006,.007)
  x=c[0]+rr*cos(a);y=c[1]+rr*sin(a)
  # narrow slightly curved filaments, individual anthers
  sr=len(V)
  for k in range(8):
   t=k/7;r=rr+.004*t;z=c[2]+.006+h*t
   for j in range(6):
    a0=2*pi*j/6;V.append((c[0]+r*cos(a)+.00048*cos(a0),c[1]+r*sin(a)+.00048*sin(a0),z))
  for k in range(7):
   for j in range(6):q=(j+1)%6;F.append((sr+k*6+j,sr+k*6+q,sr+(k+1)*6+q,sr+(k+1)*6+j))
  F.append(tuple(reversed(range(sr,sr+6))));F.append(tuple(range(sr+42,sr+48)))
  ellipsoid_append(A,AF,(c[0]+(rr+.004)*cos(a),c[1]+(rr+.004)*sin(a),c[2]+.006+h),.0014,.0011,.0032,a,10,6)
 objmesh(coll,'126 filament tubes',V,F,None,[filmat]);objmesh(coll,'126 gold pollen anthers',A,AF,None,[stamenmat])
def mature(coll,c):
 # Real 18 recessed cavities in triangulated cap. Geometry follows source
 # photo-measured nuts and retains true hole walls / floor and individually modeled nuts.
 d=json.load(open(base/'generated/pod_top.json'));cx,cy=d['center'];sc=.105/580.;V=[];UV=[];F=[];M=[]
 for x,y in d['points']:
  r=sqrt((x-cx)**2+(y-cy)**2)/284;z=.044+.0018*sin((x-cx)*.031)*cos((y-cy)*.034)+.0012*r*r
  V.append((c[0]+(x-cx)*sc,c[1]-(y-cy)*sc,c[2]+z));UV.append(((x-198)/602,1-(y-60)/600))
 for tri in d['triangles']:F.append(tuple(reversed(tri)));M.append(0)
 # actual closed side wall / narrowed base, source photo fluting. UV cap uses separate image.
 n=len(d['outer']);prev=[]
 for k in range(15):
  t=k/14;curr=[]
  for j,ix in enumerate(d['outer']):
   x,y=d['points'][ix];dx=(x-cx)*sc;dy=-(y-cy)*sc;f=.18+.82*(t**.8);a=2*pi*j/n;flute=1+.055*sin(17*a)*sin(pi*t);z=.044*t
   curr.append(len(V));V.append((c[0]+dx*f*flute,c[1]+dy*f*flute,c[2]+z));UV.append((j/n,t))
  if prev:
   for j in range(n):q=(j+1)%n;F.append((prev[j],prev[q],curr[q],curr[j]));M.append(1)
  else:F.append(tuple(reversed(curr)));M.append(1)
  prev=curr
 for j in range(n):q=(j+1)%n;F.append((prev[j],prev[q],d['outer'][q],d['outer'][j]));M.append(1)
 # true wall and floor geometry with varying cavity depth and slightly tapered recess.
 for k,(ring,hole) in enumerate(zip(d['rings'],d['holes'])):
  x0,y0,rx,ry=hole;last=ring
  for j in range(1,7):
   t=j/6;curr=[]
   for ix in ring:
    x,y=d['points'][ix];f=1-.24*t;xx=x0+(x-x0)*f;yy=y0+(y-y0)*f
    z=V[ix][2]-(.013+.004*(k%3)/2)*t
    curr.append(len(V));V.append((c[0]+(xx-cx)*sc,c[1]-(yy-cy)*sc,z));UV.append(((xx-198)/602,1-(yy-60)/600))
   for j0 in range(len(ring)):q=(j0+1)%len(ring);F.append((last[j0],last[q],curr[q],curr[j0]));M.append(2)
   last=curr
  F.append(tuple(reversed(last)));M.append(2)
 ob=objmesh(coll,'Mature receptacle — 18 actual recessed cavities',V,F,UV,[podtop,podside,cavity],M);ob['recess_count']=18
 # Separate nut geometry individually sitting in 14 of 18 actual cavities.
 for k,(x,y,rx,ry) in enumerate(d['holes']):
  if k in (3,6,9,13):continue
  v=[];f=[];xx=c[0]+(x-cx)*sc;yy=c[1]-(y-cy)*sc;zz=c[2]+.038
  ellipsoid_append(v,f,(xx,yy,zz),rx*sc*.68,ry*sc*.68,.008,0,20,12)
  ob=objmesh(coll,'Lotus nut in cavity %02d'%k,v,f,None,[nutmat]);ob['seed_cavity']=k
  v=[];f=[];ellipsoid_append(v,f,(xx,yy,zz+.0072),.0014,.0015,.0012,0,10,6);objmesh(coll,'Nut dark tip %02d'%k,v,f,None,[darknut])
def assemble(coll,mode):
 # Ground origins at foot (pond sediment/surface staging). Erect stems of
 # realistic long habit, leaves centrally attached, flower/pod above leaves.
 c=(.055,.045,.91 if mode=='flower' else .78);stalk(coll,'Emergent floral peduncle',(0,0,0),c,.009,.0065)
 if mode=='flower':flower(coll,c)
 else:mature(coll,c)
 for idx,(ctr,R,tilt,phase) in enumerate([((-.24,-.03,.51),.23,(.16,-.10),.4),((.25,-.10,.61),.19,(-.16,.14),1.7)]):
  stalk(coll,'Leaf petiole '+str(idx),(.04*(-1 if idx==0 else 1),.05,0),ctr,.008,.0055)
  leaf(coll,'Peltate emergent blade '+str(idx),ctr,R,tilt,phase)
assemble(bloom,'flower');assemble(seed,'pod')
# Save separately with exact ground origin and no automatic scene integration.
def export(c,name):
 bpy.ops.object.select_all(action='DESELECT')
 for ob in c.objects:ob.select_set(True)
 bpy.context.view_layer.objects.active=next(iter(c.objects))
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'.gltf')),export_format='GLTF_SEPARATE',use_selection=True,export_yup=True,export_extras=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texture_dir='textures')
 print('EXPORTED',name,sum(len(o.data.polygons) for o in c.objects if o.type=='MESH'),flush=True)
export(bloom,'lotus_bloom');export(seed,'lotus_seed')
# Store one editable master, preview each collection separated side by side.
for ob in seed.objects:ob.location.x+=1.2
bpy.ops.wm.save_as_mainfile(filepath=str(base/'lotus_master.blend'),compress=True)
