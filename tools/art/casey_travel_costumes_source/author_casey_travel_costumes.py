"""Original decorative accessory masters for exact Casey native model mounts.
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

def export_spinning(name,rotor_parts,hub):
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH'];fixed=[o for o in objs if o not in rotor_parts]
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'_master.blend')))
 def join(parts,label,origin):
  bpy.ops.object.select_all(action='DESELECT')
  for o in parts:o.select_set(True)
  bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;o.name=label
  bpy.context.scene.cursor.location=origin;bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
  o.data.calc_loop_triangles();print('ART_PART',label,len(o.data.loop_triangles),len(o.data.materials));return o
 join(fixed,'SaddleMount',(0,0,0));join(rotor_parts,'Rotor',hub)
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
def whirligig():
 reset()
 wood=mat('Weathered dock bamboo',(.44,.23,.075),.69,pattern='bamboo')
 brass=mat('Old polished wind vane brass',(.57,.32,.083),.35,.70,'metal')
 tin=mat('Seafoam painted paddle tin',(.13,.38,.35),.43,.45,'metal',seed=22)
 red=mat('Warm rust painted paddle tin',(.43,.092,.04),.51,.35,'metal',seed=18)
 cloth=mat('Old red saddle harness webbing',(.32,.07,.032),.78,pattern='cloth')
 # Small upright post on the opposite side of existing independent jug.
 sphere('Rounded padded saddle foot',(0,0,.002),(.050,.040,.014),cloth,28,16)
 torus('Brass mount retaining eye',(0,0,.017),.021,.004,brass,major=24)
 for x in [-.035,.035]:sphere('Brass riveted mounting stud',(x,0,.014),(.007,.007,.005),brass,16,10)
 strap('Hooked leather mount',[(.04,0,.015),(-.029,0,.015),(-.060,0,-.02),(-.078,0,-.041)],.040,cloth)
 tube('Carved upright bamboo pole',[(0,0,0),(0,0,.105),(0,0,.164)],.010,wood,12)
 torus('Lower brass fitting',(0,0,.027),.011,.0035,brass,major=20)
 torus('Upper collar bearing',(0,0,.145),.015,.004,brass,major=24)
 hub=(0,0,.174);parts=[]
 parts.append(sphere('Spinning brass hub',hub,(.019,.019,.018),brass,24,16))
 # Four distinctive bent scoops; centered on true vertical hub.
 for i in range(4):
  a=i*pi/2;d=Vector((math.cos(a),math.sin(a),0));t=Vector((-math.sin(a),math.cos(a),0));c=Vector(hub)
  parts.append(tube('Bamboo spoke '+str(i),[c+d*.009,c+d*.048,c+d*.096],.0048,wood,8))
  # Tiny paddle is a curved wind scoop, not a weapon, with rolled edge.
  vs=[];N=8
  for j in range(N+1):
   u=j/N;rad=.051+.069*u
   for v in [-1,0,1]:
    p=c+d*rad+t*(.019*v+.012*u*u)+Vector((0,0,.019*v*v+.013*u))
    vs.append(p)
  faces=[];uv=[]
  for j in range(N):
   for v in range(2):
    x=j*3+v;faces.append((x,x+1,x+4,x+3));uv.append([(j/N,v/2),(j/N,(v+1)/2),((j+1)/N,(v+1)/2),((j+1)/N,v/2)])
  m=tin if i%2==0 else red;o=mesh('Curved painted wind scoop '+str(i),vs,faces,m,uv);bpy.context.view_layer.objects.active=o
  mod=o.modifiers.new('Real curved tin thickness','SOLIDIFY');mod.thickness=.0028;bpy.ops.object.modifier_apply(modifier=mod.name);parts.append(o)
  for v in [-1,1]:
   pts=[vs[j*3+(0 if v==-1 else 2)] for j in range(N+1)]
   parts.append(tube('Paddle rolled gold edge',pts,.0024,brass,6))
 parts.append(sphere('Brass shaft cap',(0,0,.203),(.010,.010,.012),brass,20,10))
 export_spinning('casey_cloud_dock_whirligig',parts,hub)
def boot(side):
 reset()
 leather=mat('Jade valley dark dyed boot leather',(.13,.055,.032),.76,pattern='leather')
 lining=mat('Warm padded cream inner felt',(.55,.42,.22),.88,pattern='cloth')
 brass=mat('Decorative chased brass horseshoe rim',(.62,.37,.10),.43,.65,'metal')
 red=mat('Crimson stitched boot strap',(.36,.049,.032),.78,pattern='cloth')
 # A rear fetlock padded leather boot cuff, not a collider/ground height change.
 # Actual hoof stays visible below cuff. Slight elliptical to follow equine leg.
 n=36
 rows=[(-.036,.044,.039),(-.025,.052,.046),(.018,.052,.046),(.049,.045,.039),(.055,.045,.039),(.055,.039,.034),(.018,.043,.038),(-.025,.044,.040),(-.036,.039,.035)]
 vs=[];faces=[];uv=[]
 for z,rx,ry in rows:
  for j in range(n):
   a=j*2*pi/n;vs.append((rx*math.cos(a),ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/(len(rows)-1)),((j+1)/n,i/(len(rows)-1)),((j+1)/n,(i+1)/(len(rows)-1)),(j/n,(i+1)/(len(rows)-1))])
 mesh('Padded open fetlock boot shell',vs,faces,leather,uv)
 for z,rx,ry in [(0.049,.046,.041),(-.025,.052,.046)]:
  pts=[(rx*math.cos(2*pi*j/n),ry*math.sin(2*pi*j/n),z) for j in range(n+1)]
  tube('Decorative red rolled padding',pts,.005,red,8)
 # Gold horseshoe ornament on outer leg, individually modeled nail dots, not traction.
 sign=-1 if side=='left' else 1
 pts=[]
 for j in range(25):
  a=math.pi*1.28+math.pi*1.45*j/24
  pts.append((sign*.050,.025*math.sin(a),.007+.027*math.cos(a)))
 tube('Tiny ornamental horseshoe',pts,.0058,brass,9)
 for j in range(6):
  a=math.pi*1.28+math.pi*1.45*j/5
  sphere('Brass nail decoration',(sign*.055,.025*math.sin(a),.007+.027*math.cos(a)),(.0025,.003,.003),lining,10,6)
 export('casey_jade_lucky_cuff_'+side)
whirligig();boot('left');boot('right')
