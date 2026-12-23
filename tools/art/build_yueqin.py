"""Original game prop based on Met 89.4.53 (57.5 x 34.5 x 3.9 cm body).
Blender, X width Z height -Y front. Export glTF Y up and +Z front, foot origin.
No fake inscriptions or guitar sound hole. Authentic four paired strings,
short open pegbox, flared wooden tuning pegs and high frets. Wood photo crop
from public-domain digitisation, not a scan of the actual 3D object.
Usage: blender -b -P build_yueqin.py -- SOURCE_DIRECTORY
"""
import bpy,math,sys,pathlib
from mathutils import Vector
from math import pi,cos,sin
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]); scene=bpy.context.scene
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in bpy.data.materials: bpy.data.materials.remove(m)
def mat(name,file=None,rough=.45,color=(.55,.31,.16,1)):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;links=m.node_tree.links;p=n.get('Principled BSDF');p.inputs['Base Color'].default_value=color;p.inputs['Roughness'].default_value=rough
 if file:
  it=n.new('ShaderNodeTexImage');it.image=bpy.data.images.load(str(root/file),check_existing=True);it.image.pack();links.new(it.outputs['Color'],p.inputs['Base Color'])
  nt=n.new('ShaderNodeTexImage');nt.image=bpy.data.images.load(str(root/'wood_normal.png'),check_existing=True);nt.image.colorspace_settings.name='Non-Color';nt.image.pack();normal=n.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.4;links.new(nt.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],p.inputs['Normal'])
 m.diffuse_color=color;return m
w=mat('Wutong soundboard · photo grain','wutong.jpg',.49);r=mat('Rosewood stained sides · photo grain','rosewood.jpg',.36);d=mat('Dark tailpiece · photo grain','ebonized.jpg',.38);s=mat('Pale gut strings',rough=.5,color=(.79,.65,.43,1));g=mat('Darkened wooden peg shaft',file='rosewood.jpg',rough=.39);bone=mat('Pale wood nut and frets','wutong.jpg',.46)
parts=[]
def mesh(name,V,F,m,uvf=None,smooth=False):
 me=bpy.data.meshes.new(name);me.from_pydata(V,[],F);me.update();o=bpy.data.objects.new(name,me);scene.collection.objects.link(o);me.materials.append(m);uv=me.uv_layers.new(name='UVMap');
 for poly in me.polygons:
  poly.use_smooth=smooth
  for k,li in enumerate(poly.loop_indices):
   idx=me.loops[li].vertex_index;uv.data[li].uv=uvf(poly.index,k,idx,V[idx]) if uvf else (.5+V[idx][0]/.345,V[idx][2]/.575)
 parts.append(o);return o
# Shallow round resonator, separate subtly rounded rosewood side and wutong boards.
R=.1725;C=.1725;N=160
prof=[(.165,-.0195),(.1695,-.0194),(.1718,-.0177),(.1725,-.0145),(.1725,.0145),(.1718,.0177),(.1695,.0194),(.165,.0195)]
V=[(rr*cos(2*pi*j/N),y,C+rr*sin(2*pi*j/N)) for rr,y in prof for j in range(N)]
F=[]
for k in range(len(prof)-1):
 for j in range(N): F.append((k*N+j,k*N+(j+1)%N,(k+1)*N+(j+1)%N,(k+1)*N+j))
# side texture wraps long grain around the rim, full consistent UV.
def sideuv(face,corner,idx,pos):
 j=face%N;k=face//N;return ((j+(1 if corner in (1,2) else 0))/N,(k+(1 if corner in (2,3) else 0))/(len(prof)-1))
mesh('Resonator · rounded hardwood rim',V,F,r,sideuv,True)
for back in (False,True):
 y=(.0195 if back else -.0195);radius=.1695
 V=[(0,y,C)]+[(radius*cos(2*pi*j/N),y,C+radius*sin(2*pi*j/N)) for j in range(N)]
 F=[(0,1+(j+1)%N,1+j) if back else (0,1+j,1+(j+1)%N) for j in range(N)]
 mesh('Back board' if back else 'Soundboard',V,F,w,lambda p,k,i,v:(.5+v[0]/.345,.5+(v[2]-C)/.345))
# helpers 3D hardwood sections. Cross-section loft gives rounded shape without fake guitar body.
def loft(name,sections,m):
 # each section z, halfwidth, y center, half depth; bevelled octagonal rectangular cross-section
 V=[]
 for z,x,cy,dy in sections:
  for ax,ay in [(-.75,-1),(.75,-1),(1,-.65),(1,.65),(.75,1),(-.75,1),(-1,.65),(-1,-.65)]:V.append((x*ax,cy+dy*ay,z))
 F=[]
 for k in range(len(sections)-1):
  for j in range(8):F.append((k*8+j,k*8+(j+1)%8,(k+1)*8+(j+1)%8,(k+1)*8+j))
 F.append(tuple(reversed(range(8))));F.append(tuple((len(sections)-1)*8+j for j in range(8)))
 return mesh(name,V,F,m,lambda p,k,i,v:(.5+v[0]/.06,(v[2]-.31)/.265),True)
loft('Short fret neck',[(.315,.018,-.001,.016),(.329,.017,-.001,.016),(.346,.015,-.002,.015),(.374,.0132,-.003,.014),(.414,.012,-.002,.013),(.427,.012,-.001,.013)],r)
# Peg box, with a truly open center between side rails and rear bridge rather than solid rectangle.
def rect(name,loc,scale,m,bevel=.0007):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m);mod=o.modifiers.new('Soft woodworking edge','BEVEL');mod.width=bevel;mod.segments=3;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name);parts.append(o);return o
for side in (-1,1):
 rect('Open pegbox rail '+str(side),(side*.0135,.003,.469),(.007,.024,.099),w)
rect('Pegbox upper block',(0,.003,.521),(.032,.023,.015),w)
rect('Pegbox lower block',(0,.001,.421),(.033,.025,.012),w)
# flared paddle upper scroll, subtly raked back toward +Y
loft('Flared headstock crown',[(.516,.016,.003,.010),(.527,.018,.004,.010),(.553,.022,.007,.009),(.570,.024,.011,.008),(.575,.023,.011,.006)],r)
# round peg shafts with shaped flares, turned wood. One piece per side at alternate heights.
def peg(name,side,z,dy=0.):
 profile=[(.001,.0034),(.015,.0037),(.031,.0044),(.052,.0066),(.071,.0095),(.083,.0131),(.087,.0142),(.091,.0142),(.093,.0125),(.093,0.001)]
 M=40;V=[]
 for x,rr in profile:
  for j in range(M):
   t=2*pi*j/M;V.append((side*x,.004+rr*cos(t),z+dy*x/.093+rr*sin(t)))
 F=[]
 for i in range(len(profile)-1):
  for j in range(M):F.append((i*M+j,i*M+(j+1)%M,(i+1)*M+(j+1)%M,(i+1)*M+j) if side==1 else (i*M+(j+1)%M,i*M+j,(i+1)*M+j,(i+1)*M+(j+1)%M))
 F.append(tuple(range(M)));F.append(tuple((len(profile)-1)*M+j for j in reversed(range(M))))
 def uf(face,corner,idx,pos):return (idx%M/M,abs(pos[0])/.093)
 mesh(name,V,F,w,uf,True)
for name, side,z,tilt in [('Peg A',-1,.506,.007),('Peg B',1,.489,.010),('Peg C',-1,.450,.006),('Peg D',1,.432,-.004)]:peg(name,side,z,tilt)
# Ten raised wooden frets, body and neck, correct short-neck style; no guitar sound hole.
for i,z in enumerate([.182,.201,.221,.243,.263,.284,.310,.333,.355,.383]):
 width=.045-(max(0,z-.32)/.11)*.018
 rect('Raised wooden fret %02d'%i,(0,-.0225 if z<.345 else -.0208,z),(width,.007,.0038),bone,.0008)
rect('Raised upper nut',(0,-.021,.416),(.032,.008,.0045),bone,.0009)
# Real crescent/sector tailpiece from museum front silhouette, not a guitar bridge.
poly=[(-.052,.076),(-.044,.075),(-.02,.073),(0,.073),(.020,.073),(.044,.075),(.052,.076)]
poly += [( .052*cos(t),.076-.042*sin(t)) for t in [pi*i/56 for i in range(1,56)]]
# polygon order top left→right then lower arc right→left
V=[(x,y,z) for y in (-.0196,-.027) for x,z in poly];N2=len(poly);F=[tuple(range(N2)),tuple(reversed(range(N2,2*N2)))] + [(i,(i+1)%N2,N2+(i+1)%N2,N2+i) for i in range(N2)]
mesh('Crescent rosewood tailpiece',V,F,d,lambda p,k,i,v:(.5+v[0]/.104,(v[2]-.034)/.044))
# Tube actual gut strings, independent meshes for playing animation / rope attachment.
def tube(name,points,radius,m,sides=10):
 pp=list(map(Vector,points));V=[]
 for i,p in enumerate(pp):
  f=(pp[min(i+1,len(pp)-1)]-pp[max(0,i-1)]).normalized();a=f.cross(Vector((0,1,0))).normalized();b=f.cross(a).normalized()
  for j in range(sides):V.append(tuple(p+radius*(a*cos(2*pi*j/sides)+b*sin(2*pi*j/sides))))
 F=[]
 for i in range(len(pp)-1):
  for j in range(sides):F.append((i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j))
 F += [tuple(reversed(range(sides))),tuple((len(pp)-1)*sides+j for j in range(sides))]
 return mesh(name,V,F,m,None,True)
for i,x in enumerate([-.011,-.0075,.0075,.011]):
 nx=[-.007,-.004,.004,.007][i];zp=[.506,.489,.450,.432][i]
 tube('Gut string %d'%(i+1),[(x,-.028,.057),(x,-.031,.078),(nx,-.031,.34),(nx,-.027,.417),(nx,-.007,zp),(nx,.004,zp)],.00040+(i//2)*.00007,s,12)
 # two-thread loop at the actual tailpiece anchor. Small physical knot shapes.
 pts=[(x+.0014*cos(2*pi*j/16),-.0284,.057+.0024*sin(2*pi*j/16)) for j in range(17)]
 tube('Tail knot %d'%(i+1),pts,.00043,s,8)
# recalc all normals outward; apply selection-only export before adding cameras/lights.
for o in parts:
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 if o.type=='MESH':
  import bmesh
  bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(o.data);bm.free()
 o.select_set(False)
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.wm.save_as_mainfile(filepath=str(root/'yueqin.blend'));bpy.ops.export_scene.gltf(filepath=str(root/'yueqin.glb'),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_image_format='AUTO')
print('MODEL PARTS',len(parts),'vertices',sum(len(o.data.vertices) for o in parts),'triangles',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in parts))
