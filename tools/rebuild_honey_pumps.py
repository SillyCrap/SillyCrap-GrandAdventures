"""Reconstruct only the two damaged vintage honey pumps, preserving station.
All geometry authoring done in Blender; original art/roof variant stay intact.
"""
import bpy,math,sys
from pathlib import Path
import numpy as np
from mathutils import Vector
source,master,stage,out=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name=='StationInterim')
orig=obj.data; assert len(orig.polygons)==22509
orig.calc_loop_triangles();M=obj.matrix_world
def engine(v):
 p=M@v;return np.array([p.x,p.z,-p.y])
uv0=orig.uv_layers.active.data
norm=np.array([tuple(n.vector) for n in orig.corner_normals])
kept=[];removed=[];protected=0
for p in orig.polygons:
 pts=np.array([engine(orig.vertices[i].co) for i in p.vertices])
 x,y,z=pts.mean(0);u,v=np.mean([tuple(uv0[i].uv) for i in p.loop_indices],0)
 # Storefront price placard from original exact UV + spatial board region.
 price=(.631<u<.655 and .437<1-v<.478)
 board=(x<-.415 and y>-.325 and z<.625)
 # Ground pad, stone floor, authored counter and original fascia stay intact.
 pump=(-.524<x<.142 and -.686<y<-.208 and z>.548)
 if pump and not (price or board):
  removed.append(p.index)
 else:
  kept.append(p.index);protected+=int(pump and (price or board))
assert 900<len(removed)<5000
new=bpy.data.meshes.new('StationInterim_AuthenticWithPumpsRebuilt')
new.from_pydata([tuple(v.co) for v in orig.vertices],[],[list(orig.polygons[i].vertices) for i in kept]);new.update()
for m in orig.materials:new.materials.append(m)
uv=new.uv_layers.new(name=orig.uv_layers.active.name);norms=[]
for p,k in zip(new.polygons,kept):
 old=orig.polygons[k];p.use_smooth=old.use_smooth;p.material_index=old.material_index
 for a,b in zip(p.loop_indices,old.loop_indices):uv.data[a].uv=uv0[b].uv;norms.append(norm[b])
new.normals_split_custom_set(norms);obj.data=new
print('KEPT',len(kept),'REMOVED PUmp faces',len(removed),'protected price board',protected)
# Keep the exact original 2K JPEG color (rather than re-encoding the derivative
# as a large lossless PNG). It is the actual supplied master, not a downsample.
orig_color=bpy.data.images.load(str(master));orig_color.pack()
for n in obj.data.materials[0].node_tree.nodes:
 if n.type=='TEX_IMAGE' and n.image and 'refined_color' in n.image.name:
  n.image=orig_color
  print('REUSED EXACT ORIGINAL 2K COLOR MASTER')
# Real surface materials: period cast brass, aged bronze, polished rings,
# dark braided hose, honey liquid and softly reflective glass.
def mat(name,color,metal=0.,rough=.5,alpha=1.,emit=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,alpha)
 s=m.node_tree.nodes.get('Principled BSDF');s.inputs['Base Color'].default_value=(*color,1)
 s.inputs['Metallic'].default_value=metal;s.inputs['Roughness'].default_value=rough
 s.inputs['Alpha'].default_value=alpha
 if emit:
  s.inputs['Emission Color'].default_value=(*color,1);s.inputs['Emission Strength'].default_value=emit
 if alpha<1:m.surface_render_method='BLENDED';m.use_backface_culling=True
 return m
brass=mat('PumpWarmCastBrass',(.50,.29,.095),.46,.42)
trim=mat('PumpPolishedBrassTrim',(.69,.43,.15),.72,.24)
aged=mat('PumpPatinatedBronze',(.20,.125,.05),.55,.46)
dark=mat('PumpBlackenedHoseRubber',(.033,.026,.023),.04,.60)
glass=mat('PumpGlazedCylinder',(.95,.87,.56),.06,.15,.16)
honey=mat('PumpAmberHoney',(.56,.185,.010),.06,.29,1,.025)
cream=mat('PumpEnamelGauge',(.60,.50,.31),.04,.48)
gauge_dark=mat('PumpGaugeNeedleAndTicks',(.085,.052,.029),.16,.42)
# Each actual vintage panel is sourced from original atlas and orientated
# as authored. No invented new branding, price or label.
def image_mat(name,path):
 m=mat(name,(1,1,1),.1,.57)
 n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(path));n.image.pack()
 m.node_tree.links.new(n.outputs['Color'],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
 return m
panelA=image_mat('OriginalPumpPanelA',stage/'pump_a.png')
panelB=image_mat('OriginalPumpPanelB',stage/'pump_b.png')
# Mesh batching by material, local source coordinates (engine x,y,z).
class Batch:
 def __init__(self):self.v=[];self.f=[];self.uv=[];self.sm=[]
 def patch(self,verts,faces,uvs=None,sm=False):
  a=len(self.v);self.v += [(x,-z,y) for x,y,z in verts]
  for i,f in enumerate(faces):
   self.f.append([a+v for v in f]);self.sm.append(sm)
   self.uv.append(uvs[i] if uvs else [(0,0),(1,0),(1,1),(0,1)][:len(f)])
 def create(self,name,m):
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],self.f);me.update()
  ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob);me.materials.append(m)
  uv=me.uv_layers.new(name='UVMap')
  for p,uvs,sm in zip(me.polygons,self.uv,self.sm):
   p.use_smooth=sm
   for i,t in zip(p.loop_indices,uvs):uv.data[i].uv=t
  me.calc_loop_triangles();print(name,len(me.loop_triangles));return ob
batches={}
def batch(m):return batches.setdefault(m.name,(m,Batch()))[1]
def profile(x,z,levels,m,n=32,axis='y'):
 # Revolved cylindrical profile, lathe height/radius measured from source.
 verts=[]
 for y,r in levels:
  for k in range(n):
   t=2*math.pi*k/n
   if axis=='y':verts.append((x+r*math.cos(t),y,z+r*math.sin(t)))
   else:verts.append((x+r*math.cos(t),z+r*math.sin(t),y))
 faces=[];uv=[]
 for j in range(len(levels)-1):
  for k in range(n):
   q=(k+1)%n
   f=[j*n+k,j*n+q,(j+1)*n+q,(j+1)*n+k]
   if axis=='y':f=f[::-1]
   faces.append(f);uv.append([(k/n,j/(len(levels)-1)),((k+1)/n,j/(len(levels)-1)),((k+1)/n,(j+1)/(len(levels)-1)),(k/n,(j+1)/(len(levels)-1))])
 batch(m).patch(verts,faces,uv,True)
def bevelbox(x,z,y0,y1,wx,wz,r,m):
 # Rounded-corner cast enclosure with bevelled lid and foot, four segments per corner.
 rings=[]
 for yy,shrink in [(y0,.004),(y0+.004,0),(y1-.004,0),(y1,.004)]:
  q=[];a=wx-shrink;b=wz-shrink;rr=min(r,a*.45,b*.45)
  for sx,sz,t0 in [(1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)]:
   for k in range(5):
    t=math.radians(t0+k*22.5)
    q.append((x+sx*(a-rr)+rr*math.cos(t),yy,z+sz*(b-rr)+rr*math.sin(t)))
  rings.append(q)
 n=len(rings[0]);verts=sum(rings,[]);faces=[];uv=[]
 for j in range(3):
  for i in range(n):
   k=(i+1)%n;faces.append([j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i]);uv.append([(0,0),(1,0),(1,1),(0,1)])
 # planar cap triangles; explicit center vertices
 for j,yy in [(0,y0),(3,y1)]:
  c=len(verts);verts.append((x,yy,z))
  for i in range(n):
   k=(i+1)%n;faces.append([c,j*n+k,j*n+i] if j==0 else [c,j*n+i,j*n+k]);uv.append([(.5,.5),(0,0),(1,0)])
 batch(m).patch(verts,[f[::-1] for f in faces],[u[::-1] for u in uv],False)
def rect_panel(x,z,y0,y1,w,m):
 v=[(x-w,y0,z),(x+w,y0,z),(x+w,y1,z),(x-w,y1,z)]
 batch(m).patch(v,[[0,1,2,3]],[[(0,0),(1,0),(1,1),(0,1)]])
def tube(points,rad,m,n=12):
 # Smooth Hermite spline via Catmull-Rom interpolation, tubular metal/hose
 q=[Vector(p) for p in points];s=[]
 for i in range(len(q)-1):
  a=q[max(0,i-1)];b=q[i];c=q[i+1];d=q[min(len(q)-1,i+2)]
  for k in range(8):
   t=k/8;s.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
 s.append(q[-1]);verts=[]
 for i,p in enumerate(s):
  tangent=(s[min(len(s)-1,i+1)]-s[max(0,i-1)]).normalized()
  u=tangent.cross(Vector((0,0,1)))
  if u.length<.01:u=tangent.cross(Vector((0,1,0)))
  u.normalize();v=tangent.cross(u).normalized()
  for k in range(n):
   t=2*math.pi*k/n;verts.append(tuple(p+rad*(math.cos(t)*u+math.sin(t)*v)))
 faces=[];uv=[]
 for i in range(len(s)-1):
  for k in range(n):
   t=(k+1)%n;faces.append([i*n+k,(i+1)*n+k,(i+1)*n+t,i*n+t]);uv.append([(k/n,i/(len(s)-1)),(k/n,(i+1)/(len(s)-1)),((k+1)/n,(i+1)/(len(s)-1)),((k+1)/n,i/(len(s)-1))])
 batch(m).patch(verts,[f[::-1] for f in faces],[u[::-1] for u in uv],True)
# Source pump bodies fit their measured center, within original y -.718 .. -.208,
# z .54 .. .796 and x -.524 .. .142. Actual stone apron is retained.
for j,(x,z,panel,side) in enumerate([(-.36,.650,panelA,-1),(-.045,.651,panelB,1)]):
 bevelbox(x,z,-.684,-.660,.103,.089,.011,aged)
 bevelbox(x,z,-.663,-.442,.090,.071,.012,brass)
 bevelbox(x,z,-.453,-.426,.098,.080,.010,trim)
 rect_panel(x,z+.072,-.650,-.459,.071,panel)
 # raised frame and original label remains visible above the physical dial.
 for sx in [-1,1]:
  tube([(x+sx*.077,-.650,z+.073),(x+sx*.077,-.461,z+.073)],.0034,aged,8)
 # precision round lower gauge dial, physically recessed dark ticks and pointer.
 gz=z+.076;gy=-.575
 profile(x,gy,[(gz,.030),(gz+.002,.032),(gz+.005,.027),(gz+.007,.027)],trim,32,'z')
 profile(x,gy,[(gz+.006,.026),(gz+.007,.025),(gz+.008,.0005)],cream,32,'z')
 for i in range(11):
  t=math.radians(220-i*26)
  p=(x+.020*math.cos(t),gy+.020*math.sin(t),gz+.009)
  q=(x+.024*math.cos(t),gy+.024*math.sin(t),gz+.009)
  tube([p,q],.0008,gauge_dark,6)
 t=math.radians(120-30*j)
 tube([(x,gy,gz+.010),(x+.017*math.cos(t),gy+.017*math.sin(t),gz+.010)],.0016,gauge_dark,8)
 profile(x,gy,[(gz+.010,.004),(gz+.013,.004),(gz+.014,.001)],trim,16,'z')
 # Brass lower collar, authentic honey liquid with separate glass envelope
 # and a physical slightly curved meniscus. No neon emission.
 profile(x,z,[(-.428,.073),(-.421,.076),(-.409,.076),(-.404,.067),(-.398,.061)],trim)
 profile(x,z,[(-.400,.058),(-.394,.058),(-.312,.058)],glass,40)
 profile(x,z,[(-.399,.053),(-.393,.053),(-.339-j*.012,.053),(-.337-j*.012,.049),(-.336-j*.012,.001)],honey,40)
 profile(x,z,[(-.320,.060),(-.311,.066),(-.304,.066),(-.298,.063),(-.291,.067),(-.280,.063),(-.267,.048),(-.256,.030),(-.247,.017),(-.240,.013)],brass)
 profile(x,z,[(-.242,.015),(-.235,.021),(-.228,.020),(-.222,.012),(-.220,.003)],trim)
 # glass vertical protective stays and outer specular highlight rings
 for k in range(4):
  t=math.pi/4+k*math.pi/2;xx=x+.059*math.cos(t);zz=z+.059*math.sin(t)
  tube([(xx,-.404,zz),(xx,-.316,zz)],.0029,trim,8)
 # J-hook rubber hose from source outer side, draped just above source apron.
 sx=x+side*.091
 tube([(sx,-.489,z+.008),(sx+side*.025,-.501,z+.017),(sx+side*.045,-.594,z+.035),
       (sx+side*.030,-.658,z+.073),(sx-side*.010,-.662,z+.090),(sx-side*.035,-.621,z+.088),
       (sx-side*.022,-.525,z+.084),(sx-side*.017,-.495,z+.075)],.0081,dark,14)
 tube([(sx-side*.017,-.495,z+.075),(sx-side*.008,-.478,z+.076),(sx+side*.011,-.472,z+.068)],.0085,trim,12)
 # actual tactile squeeze handle and raised coupling: stays within old hose envelope.
 tube([(sx-side*.012,-.493,z+.078),(sx-side*.002,-.484,z+.093),(sx+side*.013,-.478,z+.087)],.0034,aged,8)
 tube([(sx-side*.004,-.487,z+.075),(sx+side*.010,-.476,z+.068)],.0038,trim,8)
 tube([(sx,-.490,z+.008),(sx+side*.012,-.492,z+.014)],.012,trim,12)
for name,(m,b) in batches.items():b.create(name,m)
# Derivative only. Preserve exact source node transform and original all remaining meshes.
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_apply=False,
 export_texcoords=True,export_normals=True,export_tangents=True,export_materials='EXPORT',export_animations=False,
 export_cameras=False,export_lights=False,export_image_format='AUTO')
print('CANDIDATE',out,out.stat().st_size)
