'''Closed, bark-covered split billet stack reconstructed in meter scale; no gameplay nodes.
Run make_maps.py, then blender -b -t 2 -P build_stack.py -- WORKDIR.
CC0 endgrain TreeEnd004 and bark Bark014; authored split profile/fiber map.'''
import bpy,sys,math,json,random
from pathlib import Path
from math import sin,cos,pi
D=Path(sys.argv[-1]); profile=json.loads((Path(__file__).resolve().parent/'ring.json').read_text()); rng=random.Random(75807)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def make_mat(kind,title,strength):
 m=bpy.data.materials.new(title);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get('Principled BSDF')
 for typ in ['Color','Roughness','NormalGL']:
  tx=n.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(str(D/'maps'/f'{kind}_{typ}.jpg'))
  if typ!='Color':tx.image.colorspace_settings.name='Non-Color'
  if typ=='NormalGL':
   nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength;l.new(tx.outputs['Color'],nm.inputs['Color']);l.new(nm.outputs[0],bs.inputs['Normal'])
  else:l.new(tx.outputs['Color'],bs.inputs['Base Color' if typ=='Color' else 'Roughness'])
 return m
M=[make_mat('bark','Bark014 · retained ridged bark',.78),make_mat('end','TreeEnd004 · growth rings',.31),make_mat('split','Raw split wood · longitudinal fibers',.27)]
prof=profile['radii']; u0=profile['cx']/4096;v0=1-profile['cy']/4096
def radius(t):
 a=(t/(2*pi)%1)*len(prof);i=int(a);f=a-i
 return (prof[i]*(1-f)+prof[(i+1)%len(prof)]*f)/max(prof)
def make_piece(i,y,z,rr,length,sweep,turn,ox,skew):
 K=21 if sweep>2*pi*.65 else 17
 closed=sweep>6.
 count=28 if closed else K+1
 # Cross-section with circular bark, then two irregular cleavage faces to pith.
 t=[-sweep/2+sweep*k/(count if closed else count-1) for k in range(count)]
 arc=[(radius(a)*cos(a),radius(a)*sin(a)) for a in t]
 section=arc[:] 
 if not closed:
  for k in range(1,16):
   f=k/16.
   if f<.5:
    g=f*2; p=arc[-1]
    section.append(((1-g)*p[0]+g*.047+sin(g*13)*.052,(1-g)*p[1]+g*.021))
   else:
    g=(f-.5)*2; p=arc[0]
    section.append((g*p[0]+(1-g)*.047+sin(g*13+2)*.046,g*p[1]+(1-g)*.021))
 N=len(section);step=14;V=[];F=[];UV=[];MI=[]
 def add(face,uv,mat):F.append(face);UV.append(uv);MI.append(mat)
 for j in range(step+1):
  h=j/step
  for k,(a,b) in enumerate(section):
   off=(.009*sin(k*2.43+j*.61+i)+.004*sin(k*3.15-j*.42))*sin(h*pi)
   scale=rr*(1.+.055*sin(h*4.+i)+.035*h)
   ridge=(.009*sin(k*1.89+i*1.4)+(.017 if k>=count-1 and not closed else .004)*cos(k*2.61+i*3.7))*(1 if j==0 else .67 if j==step else 0.)
   # Thin lips of torn wood rise irregularly along cleavage, not across bark.
   if k>=count-1 and not closed:
    off+=.010*sin(k*2.54+i*1.2)*(0.28+0.72*sin(h*pi))
   x=ox+(h-.5)*length+ridge
   yy=(a*cos(turn)-b*sin(turn))*scale+y+skew*(h-.5)+off
   zz=(a*sin(turn)+b*cos(turn))*scale+z+.004*sin(h*6.+i)+off*.55
   V.append((x,yy,zz))
 szbias=(i*.321)%1.
 uvla=.12+(length/.65)*.55
 for j in range(step):
  for k in range(N):
   q=(k+1)%N
   edge=[j*N+k,j*N+q,(j+1)*N+q,(j+1)*N+k]
   split=not closed and k>=count-1
   if split:
    u=.04+(k-count+1)*.047+szbias*.18;us=.047
    v=j/step*uvla+(i*.117)%0.33;vf=v+uvla/step
   else:
    u=szbias+k*.027;us=.027
    v=j/step*uvla+i*.21;vf=v+uvla/step
   add(edge,[(u,v),(u+us,v),(u+us,vf),(u,vf)],2 if split else 0)
 for end in [0,step]:
  # The split section is simple, close with Blender's polygon tessellator; end has ring-shaped UV sub-sector.
  cap=list(range(end*N,(end+1)*N))
  a=[(u0+d*.399,v0+e*.399) for d,e in section]
  if end==0:cap.reverse();a.reverse()
  add(cap,a,1)
 me=bpy.data.meshes.new(f'Billet_{i+1:02d}');me.from_pydata(V,[],F);me.update()
 obj=bpy.data.objects.new(f'Billet_{i+1:02d}',me);bpy.context.collection.objects.link(obj)
 for mat in M:me.materials.append(mat)
 uv=me.uv_layers.new()
 for poly,coords,mi in zip(me.polygons,UV,MI):
  poly.material_index=mi;poly.use_smooth=mi==0
  for loop,coord in zip(poly.loop_indices,coords):uv.data[loop].uv=coord
 return obj
# Stable, uneven three-course stacking; alternating half-rounds, wedges and two kindling scraps.
layout=[
 (-.265,.102,.142,.78,3.53,-.55),(-.102,.111,.157,.81,3.13,.53),(.082,.101,.139,.73,3.55,-.40),(.256,.110,.144,.78,3.42,1.76),
 (-.234,.265,.143,.74,2.32,-2.26),(-.066,.263,.145,.82,3.25,-.33),(.106,.265,.162,.77,3.46,1.87),(.247,.259,.118,.68,3.21,2.15),
 (-.152,.408,.148,.74,2.97,-.75),(.032,.412,.171,.81,3.62,1.36),(.196,.396,.119,.72,2.53,-2.06),
 (-.064,.529,.091,.63,2.12,-.72),(.106,.499,.082,.57,2.63,.44)]
pieces=[]
for i,(y,z,r,l,s,t) in enumerate(layout):
 pieces.append(make_piece(i,y,z,r,l,s,t,rng.uniform(-.078,.073),rng.uniform(-.087,.08)))
# Stack against broad convex envelopes of the *actual* cross-sections,
# including lengthwise wobble. This conservative seating prevents raw edges
# from stabbing through bark as seen in hand-intersected log piles.
def hull(points):
 pts=sorted(set(points))
 def side(a,b,c):return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
 def chain(vals):
  r=[]
  for p in vals:
   while len(r)>1 and side(r[-2],r[-1],p)<=0:r.pop()
   r.append(p)
  return r[:-1]
 return chain(pts)+chain(pts[::-1])
def overlap(a,b):
 for p in [a,b]:
  for k,(x,y) in enumerate(p):
   q=p[(k+1)%len(p)];n=(y-q[1],q[0]-x)
   aa=[n[0]*y+n[1]*z for y,z in a];bb=[n[0]*y+n[1]*z for y,z in b]
   if min(aa)>=max(bb)-1e-8 or min(bb)>=max(aa)-1e-8:return False
 return True
def swept_top(a,b):
 lo,hi=-float('inf'),float('inf')
 for p in [a,b]:
  for k,(x,y) in enumerate(p):
   q=p[(k+1)%len(p)];n=(y-q[1],q[0]-x)
   aa=[n[0]*y+n[1]*z for y,z in a];bb=[n[0]*y+n[1]*z for y,z in b]
   left=min(bb)-max(aa);right=max(bb)-min(aa)
   if abs(n[1])<1e-10:
    if left>0 or right<0:return -float('inf')
    continue
   q0,q1=sorted((left/n[1],right/n[1]));lo=max(lo,q0);hi=min(hi,q1)
   if lo>=hi:return -float('inf')
 return hi
# Set the piece spacing per course from its footprint rather than a fixed
# guessed pitch. Stagger succeeding courses across the seams below them.
courses=[pieces[:4],pieces[4:8],pieces[8:11],pieces[11:]]
for tier,row in enumerate(courses):
 cursor=0.0
 for o in row:
  left=min(v.co.y for v in o.data.vertices)
  right=max(v.co.y for v in o.data.vertices)
  for v in o.data.vertices:v.co.y+=cursor-left
  cursor+=(right-left)+.004
 for o in row:
  for v in o.data.vertices:v.co.y-=cursor*.5 + ([.00,.057,.026,.013][tier])
settled=[]
for o in pieces:
 section=hull([(float(v.co.y),float(v.co.z)) for v in o.data.vertices])
 delta=max([-min(z for y,z in section)]+[swept_top(section,other) for other in settled])+.002
 settled.append([(y,z+delta) for y,z in section])
 for v in o.data.vertices:v.co.z+=delta
assert not any(overlap(a,b) for i,a in enumerate(settled) for b in settled[i+1:])
min_z=min(v.co.z for o in pieces for v in o.data.vertices)
for o in pieces:
 for v in o.data.vertices:v.co.z-=min_z
 o['kind']='Decorative firewood, split wood and authentic CC0 scans'
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(D/'firewood_stack_master.blend'),compress=True)
# Maintain separate pieces in the editable master; merge to one runtime draw object with three material surfaces.
for o in pieces:o.select_set(True)
bpy.context.view_layer.objects.active=pieces[0];bpy.ops.object.join()
bpy.context.object.name='Split_Firewood_Stack'
bpy.ops.export_scene.gltf(filepath=str(D/'firewood_stack.glb'),export_format='GLB',use_selection=True,export_yup=True,export_image_format='JPEG',export_jpeg_quality=91)
me=bpy.context.object.data;me.calc_loop_triangles()
print('FIREWOOD',len(me.loop_triangles),'triangles',len(me.vertices),'welded vertices',len(me.materials),'materials')
