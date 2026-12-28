"""Original decorative accessory masters for exact Alf/Carl/Belton native model mounts.
Run: blender -b --python author_lantern_jade_dock_cosmetics.py -- OUTPUT_DIRECTORY
Blender +Z up, -Y forward. Mesh component origins are Godot rest-model mount
points; no character model, skin, pose, rig or body physics is edited.
All image maps are original material-directed procedural paintings.
"""
import bpy, math, sys
from mathutils import Vector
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

def pick_case():
 reset()
 leather=mat('Burgundy saddle leather',(.25,.059,.034),.71,pattern='leather')
 trim=mat('Ochre saddle stitch',(.69,.36,.12),.78,pattern='cloth')
 bronze=mat('Brass hook',(.62,.34,.09),.35,.7,'metal')
 picks=[mat('Hand polished teal jade',(.10,.45,.32),.33,pattern='jade'),mat('Amber bamboo plectrum',(.67,.30,.07),.41,pattern='bamboo'),mat('Ceramic purple pick',(.38,.11,.40),.28,pattern='glaze')]
 # Small attachable case covering only one corner of original saddle satchel.
 box('Rounded stitched case',(.020,0,0),(.023,.063,.069),leather,.011)
 for z in [-.057,.012]:
  tube('Stitched lip',[(.046,-.052,z),(.053,-.018,z-.004),(.053,.018,z-.004),(.046,.052,z)],.003,trim,8)
 for j,m in enumerate(picks):
  y=-.033+.033*j;z=.037+.008*(j%2)
  outline=[(y-.014,z+.019),(y-.018,z+.005),(y,z-.023),(y+.017,z+.005),(y+.015,z+.019),(y,z+.025)]
  side_profile('Distinct exposed musician plectrum '+str(j),outline,.047,.058,m)
 box('Lower folded retaining pocket',(.046,0,-.033),(.015,.056,.029),leather,.008)
 for j in range(9):
  sphere('Hand stitched thread',(.062,-.047+.012*j,-.048),(.0027,.0036,.002),trim,10,6)
 torus('Case brass top clip',(.008,0,.070),.014,.004,bronze,rot=(0,pi/2,0),major=22)
 tube('Saddle attachment hook',[(-.025,0,.062),(-.013,0,.084),(.009,0,.084)],.007,bronze,8)
 scale_all(.76);export('alf_spires_pick_case')
def grooming():
 reset()
 cloth=mat('Jade green woven grooming holster',(.10,.31,.22),.84,pattern='cloth')
 reed=mat('Polished honey bamboo',(.51,.27,.085),.52,pattern='bamboo')
 jade=mat('Carved jade grip',(.15,.48,.34),.34,pattern='jade')
 bronze=mat('Chased brass mirror frame',(.60,.32,.075),.34,.72,'metal')
 glass=mat('Polished cosmetic mirror',(.54,.65,.66),.16,.74,'metal',seed=19)
 cord=mat('Handspun flax',(.55,.36,.17),.80,pattern='cloth')
 box('Woven grooming pouch',(.016,0,-.018),(.032,.085,.077),cloth,.012)
 # Visible mirror held in side pouch, no gameplay reflection implementation.
 sphere('Round bronze mirror back',(.051,-.035,.060),(.014,.041,.044),bronze,32,16)
 sphere('Inset polished mirror face',(.063,-.035,.060),(.004,.033,.036),glass,32,16)
 tube('Jade mirror handle',[(.052,-.035,.03),(.049,-.035,-.041)],.011,jade,12)
 box('Curved bamboo comb base',(.057,.035,.064),(.009,.038,.016),reed,.005)
 for j in range(9):
  y=.002+.008*j
  tube('Rounded bamboo comb tooth '+str(j),[(.057,y,.056),(.059,y,.030+.003*math.cos(j))],.0035,reed,6)
 box('Woven retaining band',(.057,0,-.007),(.008,.079,.017),cloth,.005)
 # Holster hangs from actual back saddle band crossing body; ends tuck into side.
 strap('Broad upper saddle band',[(.003,0,.049),(-.035,0,.101),(-.11,0,.137),(-.19,0,.135),(-.28,0,.116),(-.37,0,.070),(-.44,0,.012)],.034,cord)
 for y in [-.058,.058]:torus('Small holster ring',(.009,y,.056),.015,.004,bronze,rot=(0,pi/2,0),major=20)
 export('carl_jade_grooming_kit')
def anvil():
 reset()
 iron=mat('Worked graphite cast iron',(.13,.14,.15),.52,.65,'metal')
 brass=mat('Hand chased decorative brass',(.57,.30,.075),.34,.75,'metal')
 leather=mat('Dark waist strap leather',(.22,.079,.035),.79,pattern='leather')
 # Decorative belt badge oriented facing Godot front (-Blender Y).
 def front_profile(name,outline,y1,y2,m):
  o=side_profile(name,[(-x,z) for x,z in outline],y1,y2,m);o.rotation_euler.z=pi/2;return o
 box('Small leather mounting plate',(0,0,.008),(.073,.012,.064),leather,.009)
 box('Anvil carved base',(0,-.019,-.034),(.056,.021,.012),iron,.006)
 front_profile('Miniature anvil curved forged silhouette',[(-.043,-.025),(-.033,.009),(-.073,.034),(-.083,.052),(-.012,.046),(.068,.046),(.085,.031),(.061,.015),(.030,.011),(.021,-.025)],-.043,-.015,iron)
 box('Brass top enamel decorative inlay',(.015,-.032,.05),(.046,.017,.006),brass,.003)
 for x in [-.058,.058]:sphere('Brass mount peened rivet',(x,-.014,.038),(.009,.006,.009),brass,16,10)
 torus('Upper belt fastener',(0,.011,.064),.020,.005,brass,rot=(pi/2,0,0),major=24)
 tube('Back clip',[(0,.005,.072),(0,.026,.072),(0,.026,.018)],.006,brass,9)
 scale_all(.83);export('belton_wind_bell_anvil_charm')
pick_case();grooming();anvil()
