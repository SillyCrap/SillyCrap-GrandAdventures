"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave6.py -- /absolute/output/cosmetics
Blender Z-up / -Y forward; glTF exporter converts to Godot Y-up / +Z forward.
All item origins are rest-model attachment locations, not bone-local axes.
No existing hero model, rig, import cache or source is modified.
"""
import bpy, math, sys, os
import numpy as np
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path

OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv else Path.cwd()/'cosmetics'
OUT.mkdir(parents=True,exist_ok=True)
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def material(name,color,rough=.4,metal=0,coat=0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 m.diffuse_color=(*color,1)
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*color,1); p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if 'Coat Weight' in p.inputs: p.inputs['Coat Weight'].default_value=coat
 return m
def addmat(o,m):
 o.data.materials.append(m)
 for p in o.data.polygons: p.use_smooth=True
 return o
def mesh(name,vs,faces,m):
 d=bpy.data.meshes.new(name+' Mesh'); d.from_pydata(vs,[],faces);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o)
 return addmat(o,m)
def smooth_sphere(name,loc,scale,m,segments=24,rings=12):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,location=loc);o=bpy.context.object;o.name=name;o.scale=scale
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return addmat(o,m)
def mesh_tube(name,coords,radius,m,res=8):
 # Swept circular polyline, stable frame across axis changes, caps.
 pts=[Vector(v) for v in coords];vs=[]; faces=[]
 for i,p in enumerate(pts):
  tangent=(pts[min(len(pts)-1,i+1)]-pts[max(0,i-1)]).normalized()
  ref=Vector((0,0,1)) if abs(tangent.z)<.92 else Vector((1,0,0))
  u=tangent.cross(ref).normalized();v=tangent.cross(u).normalized()
  for j in range(res):
   a=2*pi*j/res;vs.append(tuple(p+radius*(cos(a)*u+sin(a)*v)))
 for i in range(len(pts)-1):
  for j in range(res): a=i*res+j;b=i*res+(j+1)%res;faces.append((a,b,b+res,a+res))
 faces+=[tuple(reversed(range(res))),tuple(range((len(pts)-1)*res,len(pts)*res))]
 return mesh(name,vs,faces,m)
def loft(name,profile,m,n=64,cap=True):
 # (cx,cy,z,rx,ry,angle); ellipse per ring. Last ring can deliberately open.
 vs=[];faces=[]
 for cx,cy,z,rx,ry,angle in profile:
  ca,sa=cos(angle),sin(angle)
  for j in range(n):
   a=j*2*pi/n;x=rx*cos(a);y=ry*sin(a);vs.append((cx+x*ca-y*sa,cy+x*sa+y*ca,z))
 for i in range(len(profile)-1):
  for j in range(n): a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
 if cap:faces+=[tuple(reversed(range(n))),tuple(range((len(profile)-1)*n,len(profile)*n))]
 return mesh(name,vs,faces,m)
def oval_tube(name,cx,cy,z,rx,ry,r,m,angle=0,n=40):
 ca,sa=cos(angle),sin(angle); coords=[]
 for i in range(n+1):
  a=2*pi*i/n;x=rx*cos(a);y=ry*sin(a);coords.append((cx+x*ca-y*sa,cy+x*sa+y*ca,z))
 return mesh_tube(name,coords,r,m,10)
def torus(name,loc,major,minor,mat,rot=(0,0,0),scale=(1,1,1)):
 bpy.ops.mesh.primitive_torus_add(major_segments=28,minor_segments=8,location=loc,rotation=rot,major_radius=major,minor_radius=minor)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return addmat(o,mat)
def cylinder(name,loc,radius,depth,mat,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=radius,depth=depth,location=loc,rotation=rot)
 o=bpy.context.object;o.name=name;return addmat(o,mat)
def export(name,origin=(0,0,0),rotor_pivot=None):
 # Batch visual pieces into one mesh per logical independently animated part.
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 rotor=[o for o in objs if rotor_pivot is not None and o.name.startswith(('Ivory hub','Comical ivory rotor blade','Jade propeller tip','Propeller button'))]
 body=[o for o in objs if o not in rotor]
 for o in objs: o.location-=Vector(origin)
 def join(parts,label,pivot):
  bpy.ops.object.select_all(action='DESELECT')
  for o in parts:o.select_set(True)
  bpy.context.view_layer.objects.active=parts[0]
  bpy.ops.object.join();o=bpy.context.object;o.name=label
  bpy.context.scene.cursor.location=pivot;bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
  return o
 shell=join(body,name,(0,0,0))
 if rotor:
  spinning=join(rotor,'Rotor',Vector(rotor_pivot)-Vector(origin));mat=spinning.matrix_world.copy()
  spinning.parent=shell;spinning.matrix_world=mat
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
 print("AUTHORED",name)

def packed_image(name, rgb, noncolor=False):
    n,m=rgb.shape[:2]
    if rgb.ndim==2: rgb=np.repeat(rgb[...,None],3,axis=2)
    rgba=np.concatenate((np.clip(rgb,0,1),np.ones((n,m,1),dtype=np.float32)),axis=2)
    img=bpy.data.images.new(name,width=m,height=n,alpha=True,float_buffer=False)
    if noncolor: img.colorspace_settings.name='Non-Color'
    img.pixels.foreach_set(rgba.astype(np.float32).flatten());img.update();img.pack()
    return img

def texture_node(m,image):
    node=m.node_tree.nodes.new('ShaderNodeTexImage');node.image=image
    return node

def textured_material(name, rgb, rough, height, metallic, fallback, strength=.65):
    m=material(name,fallback,.69,metallic);p=m.node_tree.nodes.get('Principled BSDF')
    color=texture_node(m,packed_image(name+' PBR color',rgb))
    r=texture_node(m,packed_image(name+' PBR roughness',rough,True))
    m.node_tree.links.new(color.outputs['Color'],p.inputs['Base Color']);m.node_tree.links.new(r.outputs['Color'],p.inputs['Roughness'])
    # Measured stylized height gradient -> tangent-space normal; glTF keeps actual normal map.
    gy,gx=np.gradient(height)
    nx=-gx*strength;ny=-gy*strength;nz=np.ones_like(nx)
    normal=np.stack((nx,ny,nz),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    tex=texture_node(m,packed_image(name+' PBR normal',(normal+1)*.5,True))
    b=m.node_tree.nodes.new('ShaderNodeNormalMap');b.inputs['Strength'].default_value=.85
    m.node_tree.links.new(tex.outputs['Color'],b.inputs['Color']);m.node_tree.links.new(b.outputs['Normal'],p.inputs['Normal'])
    return m



def woven_wool():
 n=512;u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32))
 warp=np.sin(u*2*pi*57+np.sin(v*31)*.26);weft=np.sin(v*2*pi*49+np.sin(u*45)*.17)
 weave=(warp*weft*.32+.3*warp+.3*weft)
 cloud=np.cos(u*19+v*11)*np.sin(v*15-u*5)*.07
 base=np.array([.11,.19,.055])
 rgb=base[None,None,:]*(1+.13*weave+cloud)[...,None]
 rough=np.clip(.93+.03*weave,.85,.97)
 return textured_material('Brushed olive wool woven threads',rgb,rough,weave*.74,0,(.105,.18,.053),.65)
def leaf(name,base,tip,width,m,vein=None):
 b=Vector(base);t=Vector(tip);d=t-b;h=d.cross(Vector((0,1,0))).normalized()
 if h.length<.01:h=Vector((1,0,0))
 vs=[];faces=[]
 n=12
 for i in range(n+1):
  u=i/n;p=b+d*u+Vector((0,-.022*sin(pi*u),.018*sin(pi*u)))
  w=width*sin(pi*u)**.8
  vs+=[tuple(p-h*w),tuple(p+Vector((0,-.008,0))),tuple(p+h*w)]
 for i in range(n):
  k=i*3;faces+=[(k,k+1,k+4,k+3),(k+1,k+2,k+5,k+4)]
 o=mesh(name,vs,faces,m);sol=o.modifiers.new('Leaf thickness','SOLIDIFY');sol.thickness=.002;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=sol.name)
 if vein:mesh_tube(name+' raised midrib',[vs[i*3+1] for i in range(1,n)],.0015,vein,6)





def snail():
 reset();green=material('Glossy bright pond snail skin',(.14,.39,.074),.43,0,.22);honey=material('Amber glazed curly snail shell',(.72,.26,.035),.29,.05,.26);gold=material('Warm honey shell spiral',(.91,.51,.073),.43,.10);cream=material('Moon cream bead eyes',(.89,.82,.51),.32);ink=material('Glossy black snail pupils',(.009,.012,.006),.22);dark=material('Soft moss pilot cap clip',(.045,.13,.036),.75)
 c=(.035,-.092,.991)
 # Novelty tiny bog hitchhiker rides on the existing aviator cap, not a replacement helmet.
 x,y,z=c
 smooth_sphere('Low leaf base clip',(x,y,z),(.048,.040,.010),dark,24,12)
 smooth_sphere('Long soft body of snail',(x,y,z+.015),(.058,.023,.018),green,28,14)
 smooth_sphere('Tiny curled shell',(x+.012,y+.003,z+.036),(.037,.027,.038),honey,32,18)
 for sign in [-1,1]:
  # Sculpted spiral curves on exposed front/back of the shell.
  coords=[]
  for i in range(36):
   t=i/35;a=t*2*pi*1.30;r=.031*(1-t)+.004
   coords.append((x+.012+r*cos(a),y+.003+sign*(.020+.006*t),z+.036+r*sin(a)))
  mesh_tube('Raised shell spiral ridge',coords,.0028,gold,7)
 smooth_sphere('Tiny snail head',(x-.045,y-.012,z+.025),(.025,.020,.024),green,24,12)
 for side in [-1,1]:
  end=(x-.060,y-.012+side*.018,z+.066)
  mesh_tube('Long goofy eyestalk',[(x-.051,y-.012+side*.008,z+.036),(x-.053,y-.012+side*.016,z+.051),end],.004,green,8)
  smooth_sphere('Sculpted eyeball',end,(.011,.010,.012),cream,16,10)
  smooth_sphere('Little black pupil',(end[0]-.005,end[1]-.008,end[2]),(.005,.004,.006),ink,12,8)
 export('walter_bog_snail_hitchhiker',c)
def windsock():
 reset();canvas=material('Soft bog dark-teal waterproof windsock',(.038,.22,.18),.61);cream=material('Alternating pale cream windsock stripes',(.86,.72,.36),.65);brass=material('Aged bronze little weather pole',(.53,.28,.055),.43,.64);wood=material('Short honey-brown attachment peg',(.30,.135,.031),.75);green=material('Muted olive flight harness',(.075,.15,.04),.77)
 c=(0,.177,.515)
 # Shifted above tail and away from both animated wing hinges. Short windsock points aft, no gameplay wind sensor.
 mesh_tube('Curved short weather pole',[(0,.168,.50),(0,.229,.57),(0,.237,.675),(0,.238,.729)],.010,brass,10)
 smooth_sphere('Small leather back clip',(0,.188,.53),(.048,.021,.067),green,24,12)
 smooth_sphere('Gold pole finial',(0,.238,.737),(.015,.015,.015),brass,20,10)
 vs=[];faces=[];ls=20;nt=32
 for i in range(ls+1):
  t=i/ls;r=.048*(1-.76*t)
  for j in range(nt):
   a=2*pi*j/nt
   vs.append((.023*sin(t*pi*1.2)+r*cos(a),.232+.152*t,.674-.048*t+.020*sin(pi*t)+r*sin(a)))
 for i in range(ls):
  for j in range(nt):
   a=i*nt+j;b=i*nt+(j+1)%nt;faces.append((a,b,b+nt,a+nt))
 o=mesh('Soft open windsock cloth',vs,faces,canvas);o.data.materials.append(cream)
 for p in o.data.polygons:
  if (p.index//nt)//4%2:p.material_index=1
 mod=o.modifiers.new('Open doubled cloth hem','SOLIDIFY');mod.thickness=.003;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 mesh_tube('Bronze mouth ring',vs[:nt]+[vs[0]],.0045,brass,8)
 mesh_tube('Soft cream tip seam',vs[-nt:]+[vs[-nt]],.003,cream,6)
 export('walter_bog_windsock',c)
def sandals():
 for side,c,d,L,W in [('left',(-.20,-.015,.019),(-.72,-.69),.126,.079),('right',(.184,-.037,.019),(.63,-.78),.135,.080)]:
  reset();green=material('Pressed waterlily green leaf sole',(.074,.32,.10),.52,0,.10);light=material('Pale leaf midrib and lines',(.36,.49,.08),.65);dark=material('Dark damp leaf underside',(.042,.12,.035),.8);leather=material('Weathered honey leather sandal straps',(.43,.21,.045),.72);brass=material('Small honey bronze sandal clasp',(.58,.32,.06),.44,.62)
  x,y,z=c;d=Vector((d[0],d[1],0)).normalized();q=Vector((-d.y,d.x,0));b=Vector(c)
  def pos(u,v,h):return b+d*u+q*v+Vector((0,0,h))
  n=48;outline=[]
  for i in range(n):
   a=2*pi*i/n;r=1+.04*cos(7*a);outline.append((L*cos(a)*r,W*sin(a)*r*(.83+.17*cos(a))))
  vs=[tuple(pos(u,v,-.016)) for u,v in outline]+[tuple(pos(u,v,.003)) for u,v in outline]
  faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
  o=mesh('Shallow pressed leaf sandal sole',vs,faces,green);o.data.materials.append(dark);o.data.polygons[0].material_index=1
  bevel=o.modifiers.new('Rounded leaf edge','BEVEL');bevel.width=.004;bevel.segments=2;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=bevel.name)
  mesh_tube('Raised gentle leaf midrib',[pos(u,0,.006) for u in [-L*.82,-L*.48,0,L*.48,L*.86]],.0028,light,7)
  for t in [-.45,-.1,.25,.58]:
   for s in [-1,1]:mesh_tube('Leaf vein ridge',[pos(t*L,0,.006),pos(t*L+.023,s*W*.31,.007),pos(t*L+.033,s*W*.63,.007)],.0019,light,6)
  # Two soft crossing straps that leave the authentic orange toes visible, paired asymmetrical fit.
  for u in [-.025,.017]:
   coords=[pos(u,-W*.83,.006),pos(u,-W*.55,.032),pos(u,0,.072),pos(u,W*.55,.032),pos(u,W*.83,.006)]
   mesh_tube('Flat rounded leather sandal strap',coords,.0085,leather,9)
  p=pos(-.027,W*.55,.038);smooth_sphere('Tiny bronze clasp',p,(.011,.009,.008),brass,16,8)
  export('walter_bog_leaf_sandal_'+side,c)
def spoon():
 reset();wood=material('Warm figured honeywood spoon',(.53,.29,.082),.68);amber=material('Thick glossy honey droplet',(.91,.31,.016),.22,.05,.35);green=material('Soft olive leaf garnish',(.09,.28,.07),.72);cream=material('Bright pale spoon edge',(.75,.48,.16),.65);brass=material('Toque spoon clip dark bronze',(.43,.22,.055),.5,.58)
 c=(-.068,-.24,.882)
 # Little tasting spoon clipped at the front of actual offset puffed chef toque.
 x,y,z=c
 smooth_sphere('Tiny bronze hat clasp',(x,y,z),(.023,.012,.019),brass,24,12)
 mesh_tube('Long bent wood tasting spoon handle',[(x-.004,y-.016,z-.010),(x+.015,y-.025,z+.036),(x+.043,y-.036,z+.086)],.0075,wood,10)
 smooth_sphere('Curved scooped tasting spoon bowl',(x+.050,y-.041,z+.106),(.025,.009,.038),wood,28,16)
 smooth_sphere('Honey amber held in wooden spoon',(x+.050,y-.051,z+.108),(.017,.006,.024),amber,24,12)
 smooth_sphere('Hanging tiny glossy honey drip',(x+.048,y-.054,z+.081),(.007,.005,.010),amber,16,10)
 leaf('Little mint leaf garnish',(x+.057,y-.038,z+.110),(x+.080,y-.032,z+.138),.013,green,cream)
 export('chef_bog_tasting_spoon',c)
def apron_cloth():
 n=512;u,v=np.meshgrid(np.linspace(0,1,n,dtype=np.float32),np.linspace(0,1,n,dtype=np.float32));weave=.6*np.sin(u*2*pi*74)*np.sin(v*2*pi*70)+.25*np.sin(u*2*pi*74)+.25*np.sin(v*2*pi*70)
 mask=np.zeros_like(u)
 for x,y,r in [(.29,.26,.13),(.76,.19,.07),(.51,.47,.055),(.18,.37,.04),(.62,.12,.035)]:
  q=np.sqrt(((u-x)/r)**2+((v-y)/(r*.65))**2);mask=np.maximum(mask,np.clip((1-q+.12*np.sin(75*u+114*v)+.08*np.sin(210*u-v*159))*6,0,1))
 rgb=np.array([.75,.56,.26])[None,None,:]*(1+.07*weave)[...,None];stain=np.array([.35,.13,.022])
 rgb=rgb*(1-mask[...,None]*.66)+stain[None,None,:]*mask[...,None]*.66
 rough=.84+.035*weave-.10*mask
 return textured_material('Tea-colored honey stained woven apron cloth',rgb,rough,weave*.65+mask*.17,0,(.70,.51,.22),.66)
def apron():
 reset();cloth=apron_cloth();cream=material('Warm cream binding tape',(.80,.61,.31),.84);red=material('Rust red narrow apron piping and tie',(.40,.058,.029),.81);green=material('Dark olive stitched herb pocket',(.12,.23,.07),.89);gold=material('Honey gold herb embroidery',(.73,.43,.073),.79)
 c=(.024,-.312,.337)
 vs=[];faces=[];ns=13;nt=28
 for i in range(ns+1):
  t=i/ns
  for j in range(nt+1):
   a=(j/nt-.5)*2
   x=.025+a*(.126+.029*t);y=-.325+.084*a*a+.080*t*t+.006*cos(a*9)*t
   z=.399-.190*t+.007*cos(a*pi)*t*t
   vs.append((x,y,z))
 for i in range(ns):
  for j in range(nt):
   k=i*(nt+1)+j;faces.append((k,k+1,k+nt+2,k+nt+1))
 o=mesh('Fitted half-height tasting apron',vs,faces,cloth);uv=o.data.uv_layers.new(name='ApronUV')
 for f in o.data.polygons:
  for l in f.loop_indices:
   k=o.data.loops[l].vertex_index;uv.data[l].uv=(k%(nt+1)/nt,1-k//(nt+1)/ns)
 mod=o.modifiers.new('Soft apron fabric thickness','SOLIDIFY');mod.thickness=.004;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 for idx in [[i*(nt+1) for i in range(ns+1)],[i*(nt+1)+nt for i in range(ns+1)],list(range(ns*(nt+1),(ns+1)*(nt+1)))]:mesh_tube('Cream binding with red piping',[vs[k] for k in idx],.005,red,7)
 mesh_tube('Narrow woven apron waist tape',vs[:nt+1],.008,cream,8)
 # Side tie knots extend just around the belly without constraining the real paws.
 for s in [-1,1]:
  x=.025+s*.126
  mesh_tube('Soft red apron side tie',[(x,-.257,.399),(x+s*.032,-.205,.40),(x+s*.05,-.155,.395),(x+s*.06,-.141,.36)],.008,red,7)
 # Little hand-embroidered herb sprig, not a collectible.
 for s in [-1,1]:
  leaf('Small embroidered sage leaf',(.027,-.303,.285),(.027+s*.037,-.312,.317),.012,green,gold)
 mesh_tube('Gold herb stem',[(.025,-.290,.270),(.027,-.305,.289),(.027,-.317,.319)],.0027,gold,6)
 export('chef_bog_honey_apron',c)
def crock():
 reset();clay=material('Warm glazed earthenware cook pot',(.33,.105,.034),.37,0,.26);glazed=material('Honey glaze lip and lid',(.63,.32,.057),.31,0,.30);charcoal=material('Deep browned pot base',(.13,.054,.022),.79);leather=material('Weathered dark carrying harness',(.17,.068,.024),.78);wood=material('Warm smooth wooden ladle',(.55,.32,.087),.64);green=material('Olive glazed soup pot band',(.055,.20,.09),.49,.05,.14)
 c=(.09,.22,.420)
 x,y,z=c
 loft('Round earthenware soup crock',[(x,y,z-.082,.045,.043,0),(x,y,z-.073,.082,.073,0),(x,y,z-.025,.106,.092,0),(x,y,z+.034,.105,.090,0),(x,y,z+.065,.092,.083,0)],clay,n=40,cap=True)
 oval_tube('Brown soot-stained lower crock rim',x,y,z-.071,.080,.072,.007,charcoal,n=36)
 oval_tube('Green glaze painted crock band',x,y,z+.018,.106,.092,.008,green,n=40)
 oval_tube('Glossy honey glaze pot mouth',x,y,z+.065,.095,.085,.009,glazed,n=36)
 smooth_sphere('Earthenware rounded lidded top',(x,y,z+.074),(.099,.087,.019),glazed,32,16)
 smooth_sphere('Wooden crock lid handle',(x,y,z+.097),(.023,.023,.019),wood,24,12)
 for side in [-1,1]:
  pts=[(x+side*.088,y,z+.042),(x+side*.131,y,z+.048),(x+side*.15,y,z+.008),(x+side*.12,y,z-.02),(x+side*.091,y,z-.018)]
  mesh_tube('Genuine open crock handle',pts,.010,clay,10)
  mesh_tube('Pot harness leather strap',[(x+side*.050,y-.073,z+.060),(x+side*.055,y-.105,z+.12),(x+side*.055,y-.155,z+.070),(x+side*.075,y-.12,z-.033)],.012,leather,8)
 # Distinct real ladle tucked on rear outside of pot, fixed cosmetic attachment.
 mesh_tube('Long smoothly bent soup ladle handle',[(x+.065,y+.067,z-.040),(x+.082,y+.076,z+.025),(x+.088,y+.080,z+.106)],.0085,wood,10)
 smooth_sphere('Ladle spoon basin',(x+.088,y+.081,z-.046),(.025,.014,.029),wood,28,14)
 export('chef_bog_soup_crock',c)
snail();windsock();sandals();spoon();apron();crock()
