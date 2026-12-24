"""Original plain Chinese four-lug stoneware storage jar, source-informed rather than museum scan."""
import bpy,math,pathlib,sys,json,collections
from math import pi,sin,cos
base=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve();out=base/'native';out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new("Photo-grain ash-brown glaze / raw clay foot");mat.use_nodes=True
bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Metallic'].default_value=0.;bs.inputs['Roughness'].default_value=.4
def img_node(file,noncolor=False):
 n=mat.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(base/'materials'/file));n.image.pack()
 if noncolor:n.image.colorspace_settings.name='Non-Color'
 return n
mat.node_tree.links.new(img_node('storage_albedo.jpg').outputs['Color'],bs.inputs['Base Color'])
mat.node_tree.links.new(img_node('storage_roughness.jpg',True).outputs['Color'],bs.inputs['Roughness'])
n=mat.node_tree.nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.48;mat.node_tree.links.new(img_node('storage_normal.jpg',True).outputs['Color'],n.inputs['Color']);mat.node_tree.links.new(n.outputs['Normal'],bs.inputs['Normal'])
floor_mat=bpy.data.materials.new("Raw planar ceramic base interior and underside");floor_mat.use_nodes=True
fbs=floor_mat.node_tree.nodes.get('Principled BSDF');fbs.inputs['Metallic'].default_value=0.
for name,sock,nonc in [('floor_albedo.jpg','Base Color',False),('floor_roughness.jpg','Roughness',True),('floor_normal.jpg','Normal',True)]:
 tex=floor_mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(base/'materials'/name));tex.image.pack()
 if nonc:tex.image.colorspace_settings.name='Non-Color'
 if sock=='Normal':
  fno=floor_mat.node_tree.nodes.new('ShaderNodeNormalMap');fno.inputs['Strength'].default_value=.38;floor_mat.node_tree.links.new(tex.outputs['Color'],fno.inputs['Color']);floor_mat.node_tree.links.new(fno.outputs['Normal'],fbs.inputs['Normal'])
 else:floor_mat.node_tree.links.new(tex.outputs['Color'],fbs.inputs[sock])
N=192;H=.365
# Continuous lathe path from recessed underside outward, around raised rim, down inside wall and to true inner floor.
# No fake cap spanning the mouth.
controls=[(.010,.006),(.035,.006),(.052,.005),(.057,.002),(.0625,.0009),(.067,.003),(.068,.013),(.073,.021),(.084,.041),(.099,.074),(.115,.115),(.123,.159),(.125,.204),(.121,.241),(.110,.265),(.098,.277),(.092,.284),(.091,.302),(.091,.328),(.094,.341),(.101,.345),(.104,.349),(.1045,.357),(.100,.363),(.093,.364),(.086,.361),(.084,.354),(.086,.345),(.083,.326),(.083,.303),(.083,.286),(.090,.274),(.102,.257),(.113,.236),(.117,.202),(.114,.158),(.106,.116),(.091,.077),(.077,.048),(.064,.027),(.052,.021),(.027,.019),(.010,.019)]
# Smooth but controlled Catmull-Rom samples between closely spaced control points.
profile=[];segments=[]
for i in range(len(controls)-1):
 a,b,c,d=controls[max(0,i-1)],controls[i],controls[i+1],controls[min(len(controls)-1,i+2)]
 L=math.hypot(c[0]-b[0],c[1]-b[1]);steps=max(2,int(L/.004))
 for j in range(steps):
  t=j/steps;t2=t*t;t3=t2*t
  p=tuple(.5*((2*b[k])+(-a[k]+c[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t2+(-a[k]+3*b[k]-3*c[k]+d[k])*t3) for k in range(2))
  profile.append(p);segments.append(i)
profile.append(controls[-1]);segments.append(len(controls)-2)
verts=[];faces=[];uvs=[];face_materials=[]
for r,z in profile:
 for j in range(N):
  theta=j*2*pi/N;h=z/H
  # Slight real wheel-thrown ovality and shallow hand-worked wheel shaping. No silhouette noise.
  amp=.0017*(.3+.7*sin(pi*max(0,min(1,h)))**2)
  shape=amp*(.56*sin(3*theta+h*4)+.26*sin(7*theta-h*6)+.18*cos(13*theta+h*8))
  rr=max(.007,r+shape*min(1,r/.06))
  zz=z+(.00055*sin(4*theta+.8)+.00028*cos(9*theta))*sin(pi*max(0,min(1,h)))
  if z<.007:zz=z # stable foot ring
  verts.append((rr*cos(theta),rr*sin(theta),zz))
def add(f,uv,mi=0):
 faces.append(f);uvs.append(uv);face_materials.append(mi)
def planar(f):
 return tuple((verts[i][0]/.145+.5,verts[i][1]/.145+.5) for i in f)
for i in range(len(profile)-1):
 za=profile[i][1]/H;zb=profile[i+1][1]/H
 # Keep interior glazing dark; the last sections create the real matte planar floor.
 segment=segments[i]
 if segment>=26:
  za=.30+za*.70;zb=.30+zb*.70
 for j in range(N):
  k=(j+1)%N;f=(i*N+j,i*N+k,(i+1)*N+k,(i+1)*N+j)
  mi=1 if segment<=2 or segment>=40 else 0
  add(f,planar(f) if mi else ((j/N,za),((j+1)/N,za),((j+1)/N,zb),(j/N,zb)),mi)
under=len(verts);verts.append((0,0,.006));inside=len(verts);verts.append((0,0,.019))
top=(len(profile)-1)*N
for j in range(N):
 k=(j+1)%N;f=(under,k,j);add(f,planar(f),1)
 f=(inside,top+j,top+k);add(f,planar(f),1)
def mesh_obj(name,verts,faces,uvs):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);me.materials.append(mat)
 uv=me.uv_layers.new(name="SourceGrain")
 for poly,coords in zip(me.polygons,uvs):
  poly.use_smooth=True
  for li,co in zip(poly.loop_indices,coords):uv.data[li].uv=co
 return ob
body=mesh_obj("Storage jug - continuous hollow wheel-thrown shell",verts,faces,uvs)
body.data.materials.append(floor_mat)
for poly,idx in zip(body.data.polygons,face_materials):poly.material_index=idx
# Four open shoulder U-handles, two embedded cap endpoints each, no intrusion into inner cavity.
# Closed individual tube components; the body closes the passage's inner side, as actual pulled ceramic loops.
objects=[body]
for i in range(4):
 phi=pi/2+i*pi/2;e=(cos(phi),sin(phi));t=(-sin(phi),cos(phi))
 v=[];f=[];uv=[];A=81;B=20
 for j in range(A):
  a=-pi/2+pi*j/(A-1);rr=.0885+.036*cos(a);zz=.313+.024*sin(a)
  # elliptical cross section perpendicular to longitudinal tangent
  dr=.024*cos(a);dz=.036*sin(a);L=math.hypot(dr,dz);dr/=L;dz/=L
  for k in range(B):
   b=2*pi*k/B;rT=.0055*(1+.11*cos(2*a+i*.4));r=rr+rT*dr*cos(b);z=zz+rT*dz*cos(b);tan=rT*sin(b)
   v.append((r*e[0]+tan*t[0],r*e[1]+tan*t[1],z))
 for j in range(A-1):
  for k in range(B):
   k2=(k+1)%B;q=(j*B+k,(j+1)*B+k,(j+1)*B+k2,j*B+k2);f.append(q)
   uv.append(tuple(((phi/(2*pi)+.024*sin((m%B)/B*2*pi))%1,v[m][2]/H) for m in q))
 # two cap disks; embedded endpoints stay above the inner-wall radius
 lo=len(v);v.append((.0885*e[0],.0885*e[1],.289));hi=len(v);v.append((.0885*e[0],.0885*e[1],.337))
 for k in range(B):
  k2=(k+1)%B
  for q in [(lo,k2,k),(hi,(A-1)*B+k,(A-1)*B+k2)]:
   f.append(q);uv.append(tuple((phi/(2*pi),v[m][2]/H) for m in q))
 objects.append(mesh_obj("Open shoulder lug %02d"%(i+1),v,f,uv))
# Recalculate winding on each closed component; verify edge count by actual polygon topology.
for ob in objects:
 bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');ob.select_set(False)
mesh_stats={}
for ob in objects:
 edges=collections.Counter()
 for poly in ob.data.polygons:
  ids=list(poly.vertices)
  for i,a in enumerate(ids):edges[tuple(sorted((a,ids[(i+1)%len(ids)])))]+=1
 assert all(n==2 for n in edges.values()),ob.name
 mesh_stats[ob.name]={'triangles':sum(len(p.vertices)-2 for p in ob.data.polygons),'edges':len(edges),'boundary_or_nonmanifold':sum(n!=2 for n in edges.values())}
print("MESH STATS",mesh_stats)
bpy.ops.wm.save_as_mainfile(filepath=str(base/'storage_jug_master.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'stoneware_storage_jug.gltf'),export_format='GLTF_SEPARATE',export_texture_dir='textures',export_yup=True,export_animations=False)
(base/'mesh_metrics.json').write_text(json.dumps(mesh_stats,indent=2))
