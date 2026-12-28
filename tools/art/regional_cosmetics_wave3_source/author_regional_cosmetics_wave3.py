"""Original decorative accessory masters for exact Walter/Gomez/Granny Ram native model mounts.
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

def fish_pack():
 reset()
 tin=mat('Aged hand painted seafoam tin',(.11,.36,.42),.42,.45,'metal')
 brass=mat('Warm brass perimeter',(.61,.33,.083),.34,.72,'metal')
 leather=mat('Russet flying harness',(.30,.095,.048),.77,pattern='leather')
 paper=mat('Matte cream enamel fish marking',(.77,.73,.50),.48,pattern='glaze')
 eye=mat('Dark round fish eye',(.025,.059,.07),.28,.2)
 # Flat-backed tin, rounded full volumetric fish along X, hanging behind penguin.
 # Blender +Y is rear. Tin curved wall and outlined lip on the rear side.
 sphere('Embossed tin fish body',(0,.035,0),(.115,.038,.068),tin,40,24)
 pts=[(.103*math.cos(2*pi*j/48),.065,.058*math.sin(2*pi*j/48)) for j in range(49)]
 tube('Rolled tin seam',pts,.0035,brass,9)
 # Raised side facing away from wearer, real fin geometry.
 def rear_plate(name,outline,depth,m):
  o=side_profile(name,[(-y,z) for y,z in outline],depth-.005,depth+.005,m)
  o.rotation_euler.z=pi/2
  return o
 rear_plate('Fish tail fork',[(-.09,0),(-.145,.043),(-.139,.007),(-.147,-.035),(-.091,-.004)],.040,tin)
 rear_plate('Stamped dorsal fin',[(-.04,.055),(-.02,.087),(.019,.063)],.037,tin)
 rear_plate('Stamped pectoral fin',[(.02,.006),(-.024,-.028),(.02,-.017)],.068,tin)
 sphere('Raised cream eye plate',(.066,.067,.017),(.016,.005,.016),paper,20,12)
 sphere('Dark riveted fish pupil',(.070,.072,.017),(.008,.004,.008),eye,14,8)
 tube('Stamped fish gill',[(.037,.073,.035),(.025,.074,.015),(.027,.074,-.01)],.0027,brass,8)
 for j in range(3):
  x=-.045+j*.027
  tube('Small raised scale seam',[(x,.069,-.022),(x+.014,.071,-.009),(x,.071,.004)],.0025,brass,7)
 # Low-profile rear pack, broad padded harness wraps along sides. 
 for x in [-.055,.055]:
  torus('Tin small strap eyelet',(x,.012,.054),.012,.004,brass,rot=(pi/2,0,0),major=20)
  tube('Padded pack loop',[(x,.03,.052),(x,.007,.096),(x,-.045,.13),(x,-.102,.127),(x,-.15,.09)],.012,leather,10)
 # Match penguin rear body slope; apply to all real components as a group.
 M=Matrix.Rotation(math.radians(27),4,'X')
 for o in bpy.context.scene.objects:
  if o.type=='MESH':o.matrix_world=M @ o.matrix_world
 export('walter_spires_fish_pack')
def chestnut_tin():
 reset()
 copper=mat('Warm worn hammered copper',(.49,.19,.08),.45,.64,'metal')
 brass=mat('Brass lid latch',(.60,.32,.075),.35,.70,'metal')
 cloth=mat('Faded woven wool holster',(.19,.20,.14),.86,pattern='cloth')
 leather=mat('Weathered warm leather',(.24,.10,.05),.75,pattern='leather')
 nuts=mat('Burnished roasted chestnut shells',(.33,.078,.020),.48,pattern='glaze')
 flesh=mat('Split chestnut creamy interior',(.72,.48,.17),.64,pattern='glaze')
 # Copper warming tin perched in old sled-dog personal sling.
 loft('Round hammered tin body',[(-.07,.043,.023,0),(-.063,.053,.023,0),(.025,.055,.023,0),(.038,.055,.023,0),(.038,.049,.023,0),(-.048,.046,.023,0),(-.05,.036,.023,0)],copper,40)
 torus('Rolled copper rim',(.023,0,.038),.053,.0033,brass)
 for j in range(4):
  a=2*pi*j/4+.4;x=.023+.028*math.cos(a);y=.028*math.sin(a)
  sphere('Rounded roasted chestnut',(x,y,.041+.004*(j%2)),(.018,.016,.018),nuts,24,16)
  sphere('Pale chestnut end',(x+.005,y,.057+.004*(j%2)),(.008,.008,.004),flesh,16,10)
  tube('Cracked shell opening',[(x-.009,y,.054),(x,y,.058),(x+.008,y,.052)],.002,flesh,7)
 # Lid is flipped back, a real visible copper disk with separate hinge.
 o=loft('Hinged lid',[(-.006,.048,0,0),(-.003,.055,0,0),(.006,.053,0,0),(.009,.043,0,0)],copper,36)
 o.location=(.016,.057,.070);o.rotation_euler.x=pi*.43
 tube('Copper hinge pin',[(.001,.050,.040),(.042,.050,.040)],.005,brass)
 strap('Worn saddle sling',[(-.046,0,.044),(-.016,0,-.060),(.024,0,-.080),(.07,0,-.044),(.074,0,.029)],.038,cloth)
 tube('Old waist hook',[(-.02,0,.036),(-.046,0,.073),(-.058,0,.061),(-.058,0,.038)],.0065,leather)
 export('gomez_lantern_pass_chestnut_tin')
def bell_charm():
 reset()
 white=mat('Hand glazed ivory porcelain',(.75,.74,.61),.27,pattern='glaze')
 blue=mat('Cobalt painted porcelain',(.075,.20,.40),.35,pattern='glaze')
 bronze=mat('Aged warm bronze finial',(.59,.34,.09),.43,.7,'metal')
 silk=mat('Braided crimson tassel',(.43,.054,.037),.82,pattern='cloth')
 thread=mat('Oat colored sash tie',(.62,.42,.20),.84,pattern='cloth')
 # Bell opens at bottom, thick modeled inner shell; clapper free visual only.
 cx=.022
 loft('Hollow porcelain bell',[(.061,.013,cx,0),(.048,.025,cx,0),(.024,.035,cx,0),(-.013,.039,cx,0),(-.034,.051,cx,0),(-.041,.051,cx,0),(-.041,.044,cx,0),(-.020,.038,cx,0),(.022,.026,cx,0),(.045,.011,cx,0)],white,40)
 torus('Cobalt lower lip',(cx,0,-.034),.049,.0033,blue,major=40)
 torus('Cobalt top painted accent',(cx,0,.027),.034,.0026,blue,major=32)
 for j in range(7):
  a=j*2*pi/7;pts=[]
  for k in range(9):
   q=(k/8-.5)*.52;z=-.006+.015*math.sin(pi*k/8);r=.039-.004*math.sin(pi*k/8)
   pts.append((cx+r*math.cos(a+q),r*math.sin(a+q),z))
  tube('Raised blue mountain brush mark',pts,.0025,blue,6)
 sphere('Metal clapper',(cx,0,-.036),(.010,.010,.016),bronze,20,12)
 tube('Tiny internal visible clapper thread',[(cx,0,-.027),(cx,0,-.06)],.0032,thread,8)
 torus('Bronze bell eyelet',(cx,0,.064),.012,.0035,bronze,rot=(0,pi/2,0),major=22)
 tube('Soft sash attachment cord',[(cx,0,.070),(-.012,.009,.105),(-.030,.014,.085),(-.029,-.014,.08),(cx,0,.075)],.0055,thread,8)
 sphere('Red decorative knot',(cx,0,-.064),(.013,.012,.011),silk,18,12)
 for j in range(16):
  a=j*2*pi/16;x=cx+.010*math.cos(a);y=.010*math.sin(a)
  tube('Silk individual tassel thread',[(x,y,-.067),(x+.005*math.cos(a),y*1.4,-.086),(x+.009*math.cos(a),y*1.6,-.109+.003*math.sin(j*2.7))],.0016,silk,5)
 export('ram_wind_bell_porcelain_charm')
fish_pack();chestnut_tin();bell_charm()
