"""Original decorative accessory masters for exact Carl/Larry native model mounts.
Run: blender -b --python author_ballet_chicken_costumes.py -- OUTPUT_DIRECTORY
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
 elif pattern=='eggshell':
  freckles=np.maximum(0,rng.normal(0,1,(n,n))-1.45)
  h=.035*speck+.014*freckles+.02*cloud
  var=.018*cloud-.17*freckles+speck*.35
 elif pattern=='carrot':
  fibers=np.sin(u*2*pi*26+.4*np.sin(v*16)+.22*np.cos(v*48))
  h=.11*fibers+.04*np.sin(v*2*pi*8+1.2*np.sin(u*4*pi))+.035*speck
  var=.025*fibers+.028*cloud+speck*.55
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




def ballet_wrap(side):
 reset()
 satin=mat('Dusty rose satin woven ribbon',(.71,.25,.31),.44,pattern='cloth',seed=8)
 contrast=mat('Deep raspberry ribbon edge',(.40,.08,.14),.51,pattern='cloth')
 cream=mat('Warm ivory woven ankle band',(.65,.46,.36),.73,pattern='cloth')
 gold=mat('Tiny satin gold heart buttons',(.50,.27,.07),.52,.55,'metal')
 # Open thin annulus; no sole or covering the original hoof. Actual asymmetric fetlock dimensions.
 # Blender X +/- side; -Y forward. Leg wrap at y .11–.17.
 rx=.047 if side=='left' else .042
 ry=.056 if side=='left' else .044
 loftrows=[(-.036,rx*.96,ry*.95),(-.027,rx,ry),(.020,rx*.84,ry*.9),(.027,rx*.82,ry*.90),(.027,rx*.82-.004,ry*.9-.004),(.020,rx*.84-.004,ry*.9-.004),(-.027,rx-.004,ry-.004),(-.036,rx*.96-.004,ry*.95-.004)]
 n=32;verts=[];faces=[];uv=[]
 for z,r1,r2 in loftrows:
  for j in range(n):
   a=2*pi*j/n;verts.append((r1*math.cos(a),r2*math.sin(a),z))
 for i in range(len(loftrows)):
  ni=(i+1)%len(loftrows)
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,ni*n+(j+1)%n,ni*n+j));uv.append([(j/n,i/len(loftrows)),((j+1)/n,i/len(loftrows)),((j+1)/n,(i+1)/len(loftrows)),(j/n,(i+1)/len(loftrows))])
 mesh('Open ankle wrap fabric',verts,faces,cream,uv)
 # Two helical satin ribbons across the outer cuff and fillet seams.
 for sign in [-1,1]:
  pts=[]
  for j in range(33):
   t=j/32;a=sign*(t*2*pi)*1.1+pi/2;z=-.027+.048*t
   pts.append(((rx*(1-.15*t)+.002)*math.cos(a),(ry*(1-.1*t)+.002)*math.sin(a),z))
  tube('Crossed satin dancing ribbon',pts,.006,satin,6)
 # Tail and bow deliberately located outside the visible hoof leg.
 sx=-1 if side=='left' else 1;loc=(sx*(rx+.006),-.009,.008)
 sphere('Central tied knot',loc,(.009,.013,.010),contrast,16,10)
 for sy in [-1,1]:
  o=sphere('Folded bow loops',(loc[0],loc[1]+sy*.024,.012),(.011,.024,.014),satin,18,12);o.rotation_euler.x=sy*.23
  tube('Loose ribbon tail',[(loc[0],-.009,.006),(loc[0]+sx*.006,loc[1]+sy*.022,-.018),(loc[0]+sx*.001,loc[1]+sy*.030,-.038)],.005,contrast,8)
 sphere('Little rounded clasp',(loc[0]+sx*.009,loc[1],loc[2]),(.004,.007,.007),gold,12,8)
 export('carl_jade_ballet_wrap_'+side)

def rubber_chicken():
 reset()
 rubber=mat('Sunshine yellow moulded toy rubber',(.78,.52,.055),.58,pattern='eggshell',seed=21)
 pale=mat('Cream soft belly moulding',(.82,.68,.17),.64,pattern='eggshell',seed=4)
 red=mat('Cherry red crest and wattle rubber',(.65,.035,.025),.61,pattern='matte')
 beak=mat('Orange rubber beak and chicken feet',(.83,.26,.038),.64,pattern='matte')
 dark=mat('Ink dark toy eyes',(.018,.013,.012),.55,pattern='solid')
 white=mat('Toy eye whites',(.86,.83,.64),.61,pattern='matte')
 brass=mat('Saddle strap brass clip',(.56,.28,.055),.5,.61,'metal')
 brown=mat('Short leather tether strap',(.21,.085,.035),.77,pattern='leather')
 # Mounted from Larry's side saddle, novelty rubber chicken dangles neck-up.
 # +X outward, body extends down; keep above knees and clear of rear can.
 x=.044
 sphere('Rounded rubber chicken body',(x,0,-.125),(.043,.051,.083),rubber,20,12)
 sphere('Pale molded breast',(x+.025,-.004,-.125),(.025,.039,.055),pale,18,10)
 tube('Moulded curved long neck',[(x,-.007,-.08),(x+.004,-.014,-.032),(x+.003,-.017,.012),(x+.005,-.023,.052)],.022,rubber,14)
 sphere('Silly rubber toy chicken head',(x+.008,-.024,.064),(.034,.035,.033),rubber,20,12)
 for i in range(3):sphere('Hand sculpted red crest',(x+.006,-.023+i*.013,.093+.010*math.sin(i*pi/2)),(.012,.010,.015),red,14,10)
 beak_ob=sphere('Exaggerated orange beak',(x+.009,-.059,.058),(.021,.029,.012),beak,20,12)
 sphere('Red drooping toy wattle',(x+.009,-.048,.034),(.014,.014,.017),red,14,8)
 for sign in [-1,1]:
  cx=x+.008+sign*.028
  sphere('White googly eye',(cx,-.036,.074),(.009,.013,.013),white,12,8)
  sphere('Painted dark side pupil',(cx+sign*.007,-.038,.074),(.004,.006,.006),dark,12,8)
  o=sphere('Moulded drooping toy wing',(x+sign*.035,0,-.125),(.016,.042,.055),rubber,16,10);o.rotation_euler.x=.3
  tube('Toy bent little leg',[(x+sign*.018,0,-.185),(x+sign*.021,-.005,-.214)],.008,beak,9)
  for j in [-1,0,1]:
   tube('Each toy toe',[(x+sign*.021,-.004,-.215),(x+sign*.021+j*.008,-.020,-.220)],.004,beak,6)
 sphere('Molded chicken tail',(x,.041,-.13),(.032,.025,.030),rubber,16,10)
 tube('Decorative saddle tether',[(0,0,.067),(.011,0,.083),(.035,0,.09),(x+.005,-.025,.09)],.005,brown,9)
 torus('Brass tether ring',(0,0,.075),.016,.0035,brass,rot=(pi/2,0,0),major=20)
 box('Small harness loop backing',(0,.006,.084),(.012,.019,.022),brown,.005)
 export('larry_cloud_dock_emergency_chicken')

ballet_wrap('left')
ballet_wrap('right')
rubber_chicken()
