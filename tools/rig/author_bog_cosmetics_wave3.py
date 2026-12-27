"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_bog_cosmetics_wave3.py -- /absolute/output/cosmetics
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


def mitts():
 for side,c,rx,ry in [('left',(.016,-.448,.438),.081,.093),('right',(.281,-.365,.443),.064,.080)]:
  reset()
  # Mud wrestling is a joke costume, not the red damaging boxing-glove powerup.
  leather=material('Wet marsh brown leather',(.19,.093,.031),.53,0,.12);green=material('Pond olive leather cuff',(.105,.155,.042),.78);gold=material('Coarse ochre stitching cord',(.61,.38,.102),.81);mud=material('Dried irregular umber mud flecks',(.091,.044,.017),.88);brass=material('Worn little brass clasp',(.41,.20,.043),.51,.62)
  x,y,z=c
  prof=[(x,y,z-.067,.020,.024,0),(x,y,z-.057,rx*.65,ry*.65,0),(x,y,z-.039,rx*.98,ry*.93,0),(x,y,z+.005,rx,ry,0),(x-.008,y+.006,z+.038,rx*.84,ry*.87,0),(x-.018,y+.024,z+.064,rx*.70,ry*.70,0),(x-.018,y+.024,z+.078,rx*.70,ry*.68,0)]
  loft('Soft bulbous hoof mitten shell',prof,leather,n=40,cap=False)
  # Heel closure and open sleeve with a rolled cuff; fits actual weighted hoof envelope.
  smooth_sphere('Sewn toe cap',(x,y,z-.051),(rx*.80,ry*.78,.025),leather,24,12)
  loft('Olive contrasting mitten cuff',[(x-.018,y+.024,z+.063,rx*.76,ry*.76,0),(x-.018,y+.024,z+.084,rx*.74,ry*.74,0)],green,n=36,cap=False)
  oval_tube('Rolled upper seam', x-.018,y+.024,z+.084,rx*.74,ry*.74,.005,gold,n=36)
  oval_tube('Lower cuff stitched seam',x-.018,y+.024,z+.063,rx*.77,ry*.77,.0032,gold,n=36)
  # A false leather thumb shape for cartoon wrestling appearance, split from actual rig hoof.
  smooth_sphere('Comedy thumb patch',(x-rx*.72,y-ry*.12,z+.005),(rx*.42,ry*.62,.037),green,24,12)
  for i in range(10):
   a=2*pi*i/10;px=x+rx*.90*cos(a);py=y+ry*.90*sin(a)
   mesh_tube('Visible short mitten stitch',[(px,py,z-.034),(px,py,z-.027)],.0025,gold,5)
  # Local worn mud spotting sits on lower toe shell as small irregular ellipsoidal texture forms.
  for i,(a,h,r) in enumerate([(1.75,-.037,.015),(-1.1,-.031,.017),(-1.36,-.015,.012),(-2,-.028,.009),(2.3,-.020,.010)]):
   p=(x+rx*.94*cos(a),y+ry*.94*sin(a),z+h)
   smooth_sphere('Mud fleck %d'%i,p,(r*.7,r*.7,r*.3),mud,16,8)
  smooth_sphere('Brass cuff badge',(x-.018,y-ry*.5,z+.075),(.017,.005,.010),brass,16,8)
  export('belton_bog_mud_mitt_'+side,c)
def belt():
 reset();bronze=material('Hammered antique gold trophy bronze',(.64,.36,.068),.42,.66);green=material('Deep rich emerald glazed inset',(.035,.225,.09),.35,.16,.24);leather=material('Thick dark hide belt plate lining',(.13,.057,.029),.82);cream=material('Championship enamel honey cream',(.83,.69,.31),.43,.1);dark=material('Deep brown indented lettering',(.11,.053,.018),.82)
 c=(.015,-.245,.342)
 # Wide decorative replacement face on existing belt, no geometry deleted.
 smooth_sphere('Oval leather backplate',c,(.111,.016,.048),leather,36,18)
 smooth_sphere('Gold championship oval',(.015,-.263,.342),(.100,.014,.042),bronze,36,18)
 torus('Raised carved oval trophy border',(.015,-.274,.342),.050,.0045,bronze,rot=(pi/2,0,0),scale=(1.77,.73,1))
 smooth_sphere('Green enamel champion field',(.015,-.277,.342),(.084,.006,.031),green,32,16)
 # Stylized marsh frog king symbol; no false combat ability.
 smooth_sphere('Crowned frog trophy face',(.015,-.286,.341),(.035,.005,.016),cream,24,12)
 for dx in [-.022,.022]:
  smooth_sphere('Frog trophy eye bump',(.015+dx,-.285,.355),(.012,.005,.010),cream,16,8)
  smooth_sphere('Dark eye stamp',(.015+dx,-.291,.356),(.004,.002,.004),dark,12,6)
 mesh_tube('Frog mouth line',[(-.006,-.292,.338),(.015,-.292,.333),(.036,-.292,.338)],.0018,dark,6)
 for dx in [-.055,.055]:
  for z in [.334,.350]:smooth_sphere('Tiny pressed belt stud',(.015+dx,-.283,z),(.005,.004,.005),bronze,12,8)
 export('belton_bog_champion_buckle',c)
def horns():
 reset();green=material('Lacquered malachite horn band',(.06,.27,.11),.39,.18,.24);bronze=material('Tarnished brass engraved band edges',(.52,.28,.054),.48,.65);gold=material('Warm polished tiny bells',(.68,.41,.085),.37,.68);dark=material('Dark bell interior',(.09,.045,.01),.73)
 # Curved horn rings measured on the native asymmetric horn vertices, with small bell ornaments on each outside.
 for c,rot,r in [((-.122,-.347,.927),(0,pi/2-.40,0),.030),((.214,-.322,.917),(0,-pi/2+.47,0),.039)]:
  torus('Green horn wrap',c,r,.008,green,rot=rot,scale=(1.0,1.05,1))
  d=Vector((cos(.4),0,.35))*(.011 if c[0]>0 else -.011)
  for k in [-1,1]:torus('Brass engraving edge',Vector(c)+d*k,r,.0037,bronze,rot=rot)
  x,y,z=c;s=-1 if x<0 else 1
  mesh_tube('Short decorative bell loop',[(x+s*.03,y,z),(x+s*.044,y-.012,z-.025),(x+s*.04,y-.015,z-.042)],.0045,bronze,8)
  cb=(x+s*.04,y-.015,z-.052)
  loft('Miniature hollow warm bell',[(cb[0],cb[1],cb[2]-.020,.019,.018,0),(cb[0],cb[1],cb[2]-.012,.017,.016,0),(cb[0],cb[1],cb[2]+.004,.012,.011,0),(cb[0],cb[1],cb[2]+.011,.005,.004,0)],gold,n=24,cap=False)
  oval_tube('Deep bell rim',cb[0],cb[1],cb[2]-.02,.019,.018,.0025,dark,n=24)
  smooth_sphere('Tiny clapper',(cb[0],cb[1],cb[2]-.020),(.005,.005,.006),bronze,12,8)
 export('belton_bog_horn_bells',(0,-.33,.92))
def capclip():
 reset();gold=material('Pressed honey gold scout clasp',(.60,.34,.067),.42,.62);jade=material('Forest green glazed tiny visor badge',(.043,.22,.08),.40,.10);leafgreen=material('Marsh green soft plume',(.15,.31,.11),.84);sage=material('Pale lime wet plume edging',(.39,.47,.14),.82);dark=material('Deep olive ribbon backing',(.08,.13,.035),.85)
 c=(-.10,-.055,.985)
 # Clip onto cap crown (not a helmet replacing original red cap), with stylized waterbird plume.
 smooth_sphere('Tiny brass scout badge pin',c,(.031,.022,.016),gold,24,12)
 smooth_sphere('Glazed green scout badge',(-.10,-.075,.993),(.022,.008,.012),jade,20,12)
 leaf('Soft broad feather plume',(-.104,-.043,.994),(-.17,.024,1.145),.032,leafgreen,sage)
 leaf('Short adjacent feather plume',(-.104,-.04,1.0),(-.055,.027,1.105),.023,sage,leafgreen)
 mesh_tube('Tied olive cap ribbon',[(-.13,-.041,.992),(-.16,-.012,1.012),(-.12,.016,.993),(-.1,-.041,.992),(-.06,-.012,1.008),(-.042,-.035,.995),(-.10,-.041,.992)],.006,dark,7)
 export('cheeks_bog_plume_clip',c)
def medal():
 reset();bronze=material('Pressed antique gold medal',(.57,.31,.052),.42,.65);green=material('Deep marsh olive silk ribbon',(.10,.23,.07),.79);cream=material('Ivory embroidery in ribbon',(.84,.64,.25),.78);jade=material('Honey jade scout badge enamel',(.05,.29,.10),.35,.15);dark=material('Engraved dark lettering',(.08,.044,.017),.8)
 # Little cloth-ribboned marsh service medal below right flank of original gold CHEEKS logo.
 c=(.073,-.227,.335)
 # Two thick folded medal ribbon strips.
 v=[(.025,-.218,.402),(.111,-.208,.401),(.101,-.234,.353),(.053,-.244,.353),(.027,-.23,.390),(.105,-.22,.390)]
 ribbon=mesh('Folded fabric medal ribbon',v,[(0,1,2,3),(0,3,4),(1,5,2)],green)
 mod=ribbon.modifiers.new('Medal ribbon solid side','SOLIDIFY');mod.thickness=.004;bpy.context.view_layer.objects.active=ribbon;bpy.ops.object.modifier_apply(modifier=mod.name)
 for x in [.045,.087]:mesh_tube('Woven golden stripes',[(x,-.225,.397),(x,-.235,.376),(x,-.244,.353)],.003,cream,6)
 torus('Medal ring',(.073,-.248,.35),.012,.004,bronze,rot=(pi/2,0,0))
 smooth_sphere('Gold medal disc',(.073,-.25,.311),(.036,.009,.036),bronze,32,16)
 smooth_sphere('Glazed jade medal field',(.073,-.258,.311),(.028,.004,.028),jade,24,12)
 # Simple three-wave marsh emblem.
 for z in [.300,.311,.322]:
  mesh_tube('Pressed water wave emblem',[(.053+i*.005,-.263,z+.003*sin(i*pi*.48)) for i in range(9)],.0022,cream,6)
 for o in bpy.context.scene.objects:
  if o.type=='MESH':o.location+=Vector((.038,.008,0))
 export('cheeks_bog_marsh_medal',Vector(c)+Vector((.038,.008,0)))
def pack():
 reset();canvas=material('Waxy muted green field canvas',(.105,.18,.055),.73);trim=material('Weathered honey hide',(.29,.12,.035),.8);brass=material('Antique brass pack closure',(.51,.27,.063),.42,.62);roll=material('Honey-yellow rolled rain slicker',(.72,.43,.052),.5,.0,.11);cream=material('Pale canvas stitch',(.73,.58,.29),.83)
 c=(-.10,.315,.48)
 # Small canvas bag on back above tail, curved flatter front against native body.
 smooth_sphere('Rounded rain-cadet field pack',(-.10,.342,.49),(.126,.093,.118),canvas,32,16)
 smooth_sphere('Waxed curved pack flap',(-.10,.39,.547),(.126,.042,.064),canvas,28,14)
 mesh_tube('Rolled stitched flap piping',[(-.10+.12*cos(a),.414,.54+.052*sin(a)) for a in [i*pi/24 for i in range(49)]],.0045,cream,8)
 # Horizontal rolled slicker lies over upper bag rather than obstructing wings, brass clips at ends.
 o=cylinder('Rolled yellow rain slicker',(-.10,.344,.627),.038,.205,roll,rot=(0,pi/2,0))
 for x in [-.170,-.030]:
  torus('Brown leather packing roll strap',(x,.344,.627),.040,.007,trim,rot=(0,pi/2,0))
  mesh_tube('Leather fastening strap',[(x,.354,.602),(x,.406,.57),(x,.417,.515),(x,.395,.48)],.010,trim,8)
  smooth_sphere('Brass buckle',(x,.422,.533),(.015,.006,.012),brass,16,8)
 # Two decorative shoulder straps curve down only to upper side body, not actual moving wings.
 for x in [-.19,-.025]:
  mesh_tube('Woven shoulder harness',[(x,.294,.58),(x,.21,.602),(x,.165,.545),(x,.205,.476),(x,.29,.44)],.013,trim,8)
 for o in bpy.context.scene.objects:
  if o.type=='MESH':o.location+=Vector((0,.044,-.085))
 export('cheeks_bog_rain_pack',Vector(c)+Vector((0,.044,-.085)))
mitts();belt();horns();capclip();medal();pack()
