"""Original toy-like animal mecha costume for Stiffles. Fitted to existing goat model.
No franchise marks/model copying or weapons. Existing face, horns, bell and locomotion retained.
Run Blender --background --python author_stiffles_mech_full_suit.py -- OUTPUT_DIR.
"""
import bpy,bmesh,sys,math,numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve();OUT.mkdir(parents=True,exist_ok=True)
NAME='stiffles_wind_bell_mech_suit'

def tex(name,rgb,kind):
 n=128;Y,X=np.mgrid[:n,:n].astype('float32')/n
 brushed=np.sin(2*pi*(31*Y+X))*.5+np.sin(2*pi*(59*Y-X))*.3
 noise=np.random.default_rng(911).uniform(-1,1,(n,n)).astype('float32')
 a=np.ones((n,n,4),dtype='float32')
 if kind=='color':a[:,:,:3]=np.clip(np.array(rgb)[None,None,:]*(1+.025*brushed[:,:,None]+.016*noise[:,:,None]),0,1)
 elif kind=='rough':a[:,:,:3]=np.clip(.38+.045*brushed[:,:,None]+.025*noise[:,:,None],0,1)
 else:a[:,:,0]=.5+.015*np.sin(2*pi*31*X);a[:,:,1]=.5+.035*np.cos(2*pi*59*Y);a[:,:,2]=.999
 im=bpy.data.images.new(name,width=n,height=n,alpha=True)
 if kind!='color':im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(a.flatten());im.pack();return im

def mat(name,rgb,rough,metal=0,mapped=False,emission=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
 nodes=m.node_tree.nodes;p=nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*rgb,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if emission:p.inputs['Emission Color'].default_value=(*rgb,1);p.inputs['Emission Strength'].default_value=emission
 if mapped:
  for k in ['color','rough','normal']:
   t=nodes.new('ShaderNodeTexImage');t.image=tex(name+' '+k,rgb,k)
   if k=='normal':
    nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.40;m.node_tree.links.new(t.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],p.inputs['Normal'])
   else:m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color' if k=='color' else 'Roughness'])
 return m

# One editable source scene, per-part independent origin in Stiffles rest axes.
bpy.ops.wm.read_factory_settings(use_empty=True)
BLUE=mat('Cobalt blue ceramic coat',(.022,.105,.38),.39,.25,True)
WHITE=mat('Pale tactical ivory ceramic',(.82,.87,.91),.40,.24,True)
METAL=mat('Brushed graphite metal',(.05,.07,.11),.41,.78,True)
SILVER=mat('Bright machined alloy',(.48,.57,.67),.31,.84)
AMBER=mat('Honey amber visor glass',(.88,.39,.025),.22,.24,False,.18)
CYAN=mat('Blue-green circuitry details',(.04,.58,.70),.26,.4,False,.25)
RED=mat('Vermilion cheek accents',(.55,.025,.025),.39,.27)
PAD=mat('Dark cushioned suit liner',(.03,.039,.05),.82)
origin=(0,0,0);part=None;parts={}
def B(p):return Vector((p[0]-origin[0],-(p[2]-origin[2]),p[1]-origin[1]))
def mesh(name,vs,fs,m,bevel=.0):
 d=bpy.data.meshes.new(name);d.from_pydata(vs,[],fs);d.update();o=bpy.data.objects.new(name,d);part.objects.link(o);o.data.materials.append(m)
 uv=d.uv_layers.new(name='UVMap')
 for p in d.polygons:
  for i,k in enumerate(p.loop_indices):uv.data[k].uv=((0,0),(1,0),(1,1),(0,1),(0.5,0.8),(0.2,0.7),(0.0,0.5),(0.0,0.25))[i%8]
 if bevel:
  mod=o.modifiers.new('Molded hard edges','BEVEL');mod.width=bevel;mod.segments=2
  mod=o.modifiers.new('Weighted highlights','WEIGHTED_NORMAL')
 return o
def shape(name,top,bottom,m,bevel=.004):
 # Same count cross sections; closed sculpted plate.
 pts=[tuple(B(v)) for v in top+bottom];n=len(top);fs=[tuple(range(n)),tuple(reversed(range(n,n*2)))]
 for i in range(n):j=(i+1)%n;fs.append((i+n,j+n,j,i))
 o=mesh(name,pts,fs,m,bevel)
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
 return o
def block(name,center,dims,m,bevel=.009,rot=None):
 x,y,z=center;rx,ry,rz=[v*.5 for v in dims]
 top=[(x-rx,y+ry,z-rz),(x+rx,y+ry,z-rz),(x+rx,y+ry,z+rz),(x-rx,y+ry,z+rz)]
 bottom=[(a,y-ry,c) for a,b,c in top];o=shape(name,top,bottom,m,bevel)
 if rot:o.rotation_euler=rot
 return o
def panel(name,ps,m,thick=.015,bevel=.004,dir_=None):
 P=[Vector(p) for p in ps];c=sum(P,Vector())/len(P)
 n=(P[1]-P[0]).cross(P[2]-P[0]).normalized()
 ref=Vector(dir_ or (c.x,0,max(c.y+.15,.02)))
 if n.dot(ref)<0:n=-n
 return shape(name,[tuple(v+n*thick) for v in P],list(ps),m,bevel)
def cylinder(name,center,r,depth,m,axis=(1,0,0),segments=16,bevel=.003):
 c=Vector(center);a=Vector(axis).normalized();d=Vector((0,1,0)) if abs(a.y)<.9 else Vector((1,0,0));u=a.cross(d).normalized();v=a.cross(u).normalized()
 top=[tuple(c+a*depth*.5+r*(cos(2*pi*j/segments)*u+sin(2*pi*j/segments)*v)) for j in range(segments)]
 bot=[tuple(Vector(p)-a*depth) for p in top]
 return shape(name,top,bot,m,bevel)
def tube(name,pts,r,m,res=8):
 P=[B(v) for v in pts];vs=[];fs=[]
 for i,p in enumerate(P):
  tangent=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized()
  ref=Vector((0,0,1)) if abs(tangent.z)<.9 else Vector((1,0,0));u=tangent.cross(ref).normalized();v=tangent.cross(u).normalized()
  vs.extend(tuple(p+r*(cos(2*pi*j/res)*u+sin(2*pi*j/res)*v)) for j in range(res))
 for i in range(len(P)-1):
  for j in range(res):k=(j+1)%res;fs.append((i*res+j,i*res+k,(i+1)*res+k,(i+1)*res+j))
 fs.extend([tuple(reversed(range(res))),tuple(range((len(P)-1)*res,len(P)*res))])
 return mesh(name,vs,fs,m)
def loft(name,rows,m,n=10,cap=True):
 # oval cross sections in XZ plane, horizontal (positive Y) caps
 vs=[];fs=[]
 for x,y,z,rx,rz in rows:
  for j in range(n):
   a=(j+.5)*2*pi/n;vs.append(tuple(B((x+rx*cos(a),y,z+rz*sin(a)))))
 for i in range(len(rows)-1):
  for j in range(n):k=(j+1)%n;fs.append((i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j))
 if cap:fs.extend([tuple(reversed(range(n))),tuple(range((len(rows)-1)*n,len(rows)*n))])
 return mesh(name,vs,fs,m,.004)
def new(label,at):
 global origin,part
 origin=at;part=bpy.data.collections.new(label);bpy.context.scene.collection.children.link(part);parts[label]=part

def hex_bolt(x,y,z,sign=1,r=.012):
 cylinder('Hex bolt',(x,y,z),r,.008,SILVER,(sign,0,0),6,.001)
def hub(sign,x,y,z,r,thick=.048):
 # Strong toy-like visible joint profile, moving independently with original adjacent bone.
 cylinder('Graphite mechanical joint housing',(x,y,z),r*1.08,thick,METAL,(sign,0,0),12,.005)
 cylinder('Cobalt stepped joint cover',(x+sign*thick*.52,y,z),r*.92,.025,BLUE,(sign,0,0),12,.004)
 cylinder('Ivory joint ring',(x+sign*(thick*.52+.017),y,z),r*.64,.012,WHITE,(sign,0,0),12,.003)
 cylinder('Honey amber joint insert',(x+sign*(thick*.52+.026),y,z),r*.32,.014,AMBER,(sign,0,0),10,.002)
 for a in (0,pi/2,pi,pi*1.5):hex_bolt(x+sign*(thick*.52+.027),y+r*.72*cos(a),z+r*.72*sin(a),sign,.009)

# Bold brow/crown silhouette with eye cut-out below and horn clearance lateral.
new('crown',(0,.30,.52))
# A broad angular helmet cap is supported against original forehead/hat, no eye mask.
cap_top=[(-.17,.59,.55),(-.105,.70,.61),(.105,.70,.61),(.17,.59,.55),(.205,.58,.70),(.13,.585,.82),(-.13,.585,.82),(-.205,.58,.70)]
cap_bottom=[(x,y-.045,z-.006) for x,y,z in cap_top]
shape('Armored angular forehead crown',cap_top,cap_bottom,BLUE,.012)
# Pointed central accent with short broad rounded helmet 'crest', no functional weapon.
panel('Ivory center crest',[(-.071,.692,.61),(.071,.692,.61),(.105,.582,.813),(0,.556,.852),(-.105,.582,.813)],WHITE,.018,.006,(0,1,1))
panel('Amber jewel panel',[(-.048,.617,.74),(.048,.617,.74),(.067,.575,.807),(0,.553,.836),(-.067,.575,.807)],AMBER,.012,.004,(0,1,1))
for s in [-1,1]:
 # Bold cheek-brow wing remains ABOVE actual eyes; cheek gap allows blink and tongue.
 ps=[(s*.12,.61,.61),(s*.213,.559,.59),(s*.245,.543,.686),(s*.183,.543,.779),(s*.098,.575,.747)]
 panel('Cobalt molded brow wing',ps,BLUE,.03,.008,(s,1,0))
 panel('Ivory side eyebrow armor',[(s*.151,.587,.625),(s*.227,.559,.654),(s*.189,.552,.743),(s*.133,.582,.725)],WHITE,.016,.005,(s,1,0))
 tube('Red visor accent',[(s*.16,.549,.748),(s*.213,.552,.692)],.011,RED)
 # No motorized weapons, just vented wearable crown plates.
 for k in range(2):tube('Small crown detail',[(s*.188,.576,.64+k*.025),(s*.206,.566,.65+k*.025)],.005,CYAN)

# Substantial open-face helmet sides that wrap the head behind existing eyes,
# original ears through the open upper side and jaws through the lower front aperture.
for sign in (-1,1):
 # faceted temple/horn base cowl; deliberately broad across the face silhouette
 side=[(sign*.15,.675,.54),(sign*.24,.625,.49),(sign*.275,.553,.47),(sign*.27,.47,.51),
       (sign*.252,.465,.612),(sign*.195,.532,.735),(sign*.13,.602,.765)]
 panel('Large cobalt temple cowl',side,BLUE,.027,.012,(sign,1,0))
 panel('Ivory helmet side cheek stripe',[(sign*.267,.571,.486),(sign*.286,.522,.50),(sign*.278,.487,.589),(sign*.232,.531,.635),(sign*.206,.584,.61)],WHITE,.015,.006,(sign,0,0))
 # Lower cowl on rear cheeks, under existing ear, behind the eye opening.
 cheek=[(sign*.237,.402,.405),(sign*.270,.364,.461),(sign*.282,.283,.507),
        (sign*.260,.208,.550),(sign*.218,.128,.469),(sign*.192,.17,.390),(sign*.210,.306,.363)]
 panel('Graphite open-face cheek frame',cheek,METAL,.023,.009,(sign,0,0))
 c=sum((Vector(p) for p in cheek),Vector())/len(cheek)
 panel('Coated blue helmet cheek shield',[tuple(c+(Vector(p)-c)*.85+Vector((sign*.025,0,0))) for p in cheek],BLUE,.019,.007,(sign,0,0))
 panel('Ivory cheek insert',[(sign*.30,.285,.467),(sign*.293,.246,.518),(sign*.274,.207,.501),(sign*.264,.243,.447)],WHITE,.011,.004,(sign,0,0))
 cylinder('Helmet side dial housing',(sign*.30,.347,.456),.047,.026,METAL,(sign,0,0),12,.003)
 cylinder('Helmet ear-side amber dial',(sign*.317,.347,.456),.032,.012,AMBER,(sign,0,0),12,.003)
# Broad mechanical face frame extending under visible eye aperture and around cheek.
for sign in (-1,1):
 jawframe=[(sign*.250,.298,.478),(sign*.268,.266,.585),(sign*.245,.208,.70),
           (sign*.198,.155,.752),(sign*.170,.115,.685),(sign*.202,.125,.54)]
 panel('Armored open cheek extension',jawframe,BLUE,.024,.008,(sign,0,0))
 panel('Ivory segmented lower cheek arc',[(sign*.284,.245,.586),(sign*.269,.202,.681),(sign*.219,.171,.729),(sign*.230,.180,.652)],WHITE,.012,.005,(sign,0,0))
 # Short stylized molded muzzle surround: nostrils and mouth stay original/open.
 panel('Muzzle side armor',[(sign*.153,.258,.778),(sign*.140,.228,.870),(sign*.111,.181,.912),(sign*.13,.143,.879),(sign*.171,.171,.795)],BLUE,.015,.006,(sign,0,1))
# A broad visor frame wraps forehead and nose bridge, with eyes below left and right.
panel('Mechanical upper nose-bridge shield',[(-.08,.515,.771),(.08,.515,.771),(.108,.469,.836),(.066,.425,.900),(-.066,.425,.900),(-.108,.469,.836)],BLUE,.023,.008,(0,0,1))
panel('Ivory center nose bridge',[(-.032,.503,.801),(.032,.503,.801),(.047,.443,.892),(-.047,.443,.892)],WHITE,.012,.005,(0,0,1))

# Front breastplate independently follows original neck and keeps mouth/chin free.
new('breastplate',(0,.02,.22))
front=[(-.22,-.345,.205),(-.255,-.20,.245),(-.168,-.07,.335),(-.098,.15,.286),(.098,.15,.286),(.168,-.07,.335),(.255,-.20,.245),(.22,-.345,.205),(0,-.40,.243)]
panel('Dark chest cuirass',front,METAL,.035,.012,(0,0,1))
front2=[(x*.93,y*.95,z+.029) for x,y,z in front]
panel('Cobalt sculpted breastplate',front2,BLUE,.028,.009,(0,0,1))
panel('Ceramic central chest plastron',[(-.145,-.24,.315),(-.128,-.095,.37),(-.08,.058,.323),(.08,.058,.323),(.128,-.095,.37),(.145,-.24,.315),(0,-.345,.295)],WHITE,.020,.008,(0,0,1))
panel('Honey amber chest status lozenge',[(0,.01,.376),(.065,-.09,.397),(0,-.17,.373),(-.065,-.09,.397)],AMBER,.014,.005,(0,0,1))

# Massive connected flank shells, vents and distinctive molded chamfers on each side.
def torso(label,at,rows):
 new(label,at)
 # Hard shell follows real rib silhouette. In contrast to earlier plates,
 # this is a broad wrap garment covering almost the whole barrel, not small pads.
 # Separate sections follow hips and chest independently for bends.
 profile=[]
 for z,rx,cy,ry in rows:
  ring=[]
  for j in range(17):
   # left upper rim -> around left flank and belly -> right flank to
   # a low right upper edge, out of original bell swing.
   a=pi*.57+(pi*1.72)*(j/16)
   xx=rx*cos(a);yy=cy+ry*sin(a)
   if xx>0:yy=min(yy,-.019)
   ring.append((xx,yy,z))
  profile.append(ring)
 for i in range(len(profile)-1):
  for j in range(16):
   ps=[profile[i][j],profile[i][j+1],profile[i+1][j+1],profile[i+1][j]]
   outward=(sum(p[0] for p in ps)*.25,sum(p[1] for p in ps)*.25+.18,0)
   if abs(outward[0])+abs(outward[1])<.01:outward=(0,-1,0)
   panel('Graphite continuous rib hull',ps,METAL,.014,.004,outward)
   c=sum((Vector(p) for p in ps),Vector())/len(ps)
   n=Vector(outward).normalized()
   q=[tuple(c+(Vector(p)-c)*.93+n*.012) for p in ps]
   # Wide cobalt areas interrupted by an ivory chest/hip band, toy-like segmentation.
   color=WHITE if (j in [2,3,10,11] and i in [0,2]) else BLUE
   panel('Large continuous faceted armor segment',q,color,.018,.006,outward)
 # Bounded broad shoulder shell bridging the front cuirass and torso barrel.
 # It is below the native bell sweep and independent of the actual upper limb.
 if label=='torso_front':
  for sign in [-1,1]:
   ps=[(sign*.188,.020,-.165),(sign*.224,.070,-.075),(sign*.248,.034,.023),(sign*.241,-.035,.137),
       (sign*.221,-.224,.146),(sign*.238,-.285,.035),(sign*.262,-.254,-.131)]
   panel('Graphite complete shoulder shell',ps,METAL,.020,.010,(sign,0,0))
   c=sum((Vector(p) for p in ps),Vector())/len(ps)
   ins=[tuple(c+(Vector(p)-c)*.91+Vector((sign*.022,0,0))) for p in ps]
   panel('Broad continuous cobalt shoulder shell',ins,BLUE,.016,.008,(sign,0,0))
   panel('Large ivory shoulder highlight',[(sign*.270,.012,-.079),(sign*.280,-.01,.048),(sign*.263,-.126,.095),(sign*.265,-.205,-.011),(sign*.280,-.160,-.094)],WHITE,.011,.005,(sign,0,0))
 # Broader forward shoulders & haunch shield integrated over shell surfaces.
 z0,rx,cy,ry=rows[0];z1,rx1,cy1,ry1=rows[-1];w=max(r[1] for r in rows)
 for sign in [-1,1]:
  x=w+.028;yy=-.20
  ps=[(sign*(x-.025),yy+.11,z0+.055),(sign*x,yy+.081,z1-.035),(sign*(x+.025),yy+.015,z1-.035),
      (sign*(x+.022),yy-.08,z0+.065),(sign*x,yy-.039,z0+.025)]
  panel('Large angular torso flank guard',ps,BLUE,.020,.009,(sign,0,0))
  vent=[(sign*(x+.032),yy+.050,z0+.075),(sign*(x+.043),yy+.055,z1-.07),(sign*(x+.045),yy-.010,z1-.055),(sign*(x+.033),yy-.035,z0+.085)]
  panel('Broad ivory integrated radiator panel',vent,WHITE,.012,.006,(sign,0,0))
  for k in range(4):
   z=z0+.09+k*(z1-z0-.18)/3
   panel('Graphite mechanical grille',[(sign*(x+.055),yy+.032,z-.007),(sign*(x+.058),yy+.029,z+.009),(sign*(x+.058),yy-.009,z+.009),(sign*(x+.055),yy-.012,z-.007)],METAL,.006,.002,(sign,0,0))
  tube('Cyan armor seam',[(sign*(x+.040),yy+.085,z0+.07),(sign*(x+.050),yy+.082,z1-.065)],.007,CYAN)
  for z in [z0+.07,z1-.055]:hex_bolt(sign*(x+.055),yy-.050,z,sign,.011)
torso('torso_front',(0,.10,-.225),[(-.425,.270,-.185,.250),(-.330,.247,-.185,.260),(-.228,.223,-.180,.278),(-.080,.226,-.14,.284)])
torso('torso_rear',(0,.057,-.55),[(-.720,.197,-.185,.231),(-.635,.275,-.177,.251),(-.535,.288,-.173,.260),(-.430,.275,-.185,.25)])
# Upper limb segments with large rotating cylindrical decorative cap at actual joint.
for name,x,y,z in [('fl',.1405,-.38,.1436),('fr',-.1416,-.38,.141),('bl',.1918,-.38,-.6303),('br',-.1933,-.38,-.6324)]:
 s=1 if x>0 else -1
 new(name+'_upper',(x,y,z))
 # Closed lower shank liner around existing leg width, ends before knee.
 loft('Mechanical upper leg housing',[(x,y+.024,z,.079,.075),(x,y-.03,z,.084,.073),(x,y-.115,z,.063,.057),(x,y-.17,z,.053,.051)],METAL,10)
 # Angular broad ivory and cobalt thigh plates cover the open sides, joint independent.
 side=[(x+s*.055,y+.024,z-.045),(x+s*.095,y-.014,z-.066),(x+s*.088,y-.127,z-.057),(x+s*.059,y-.174,z-.022),(x+s*.059,y-.146,z+.060),(x+s*.086,y-.031,z+.065)]
 panel('Cobalt angular thigh armor',side,BLUE,.028,.008,(s,0,0))
 panel('Ivory thigh guard',[(x+s*.111,y-.060,z-.045),(x+s*.109,y-.119,z-.040),(x+s*.083,y-.164,z-.012),(x+s*.084,y-.138,z+.034),(x+s*.108,y-.056,z+.041)],WHITE,.012,.005,(s,0,0))
 hub(s,x+s*.088,y,z,.098,.038)
 # Bright nonfunctional piston detail on each leg segment.
 tube('Chromed mechanical piston rod',[(x+s*.084,y-.076,z+.045),(x+s*.060,y-.160,z+.031)],.011,SILVER)
 tube('Graphite piston cylinder',[(x+s*.090,y-.074,z+.045),(x+s*.076,y-.126,z+.037)],.017,METAL)

# Independent knee shells are big enough to read from gameplay camera.
for name,x,y,z in [('fl',.1405,-.6015,.1636),('fr',-.1416,-.6015,.161),('bl',.1918,-.6015,-.6103),('br',-.1933,-.6015,-.6124)]:
 s=1 if x>0 else -1
 new(name+'_lower',(x,y,z))
 loft('Graphite moving shin sleeve',[(x,y+.02,z,.056,.057),(x,y-.02,z,.061,.06),(x,y-.105,z-.008,.049,.05),(x,y-.155,z-.014,.045,.046)],METAL,10)
 panel('Cobalt faceted shin shell',[(x+s*.054,y+.018,z-.049),(x+s*.074,y-.027,z-.054),(x+s*.062,y-.139,z-.047),(x+s*.041,y-.157,z-.012),(x+s*.050,y-.138,z+.042),(x+s*.071,y-.025,z+.045)],BLUE,.022,.006,(s,0,0))
 panel('Ivory shin insert',[(x+s*.087,y-.025,z-.034),(x+s*.076,y-.117,z-.036),(x+s*.067,y-.139,z+.014),(x+s*.082,y-.025,z+.029)],WHITE,.012,.004,(s,0,0))
 hub(s,x+s*.065,y,z,.077,.025)
# Mecha hoof toe armor; original contact soles remain exposed, no colliders or movement modifications.
for name,x,y,z in [('fl',.1405,-.7828,.1436),('fr',-.1416,-.7828,.141),('bl',.1918,-.7828,-.6303),('br',-.1933,-.7828,-.6324)]:
 new(name+'_hoof',(x,y,z))
 loft('Open armored hoof collar',[(x,y+.054,z,.074,.068),(x,y+.02,z,.081,.074),(x,y-.028,z+.017,.086,.087),(x,y-.054,z+.018,.085,.090)],METAL,10,False)
 # mechanical white toe visor with chunky angled solid outline; lower sole remains original.
 top=[(x-.073,y+.030,z-.013),(x+.073,y+.030,z-.013),(x+.080,y-.007,z+.087),(x+.060,y-.035,z+.11),(x-.060,y-.035,z+.11),(x-.080,y-.007,z+.087)]
 panel('Ivory mechanical toe cap',top,WHITE,.017,.008,(0,1,1))
 panel('Blue hoof inlay',[(x-.052,y+.039,z+.006),(x+.052,y+.039,z+.006),(x+.055,y+.012,z+.060),(x-.055,y+.012,z+.060)],BLUE,.010,.005,(0,1,1))

# Original editable source scene for all independent attachment collections.
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(NAME+'_master.blend')))
for label,collection in parts.items():
 objs=[o for o in collection.objects if o.type=='MESH']
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:
  bpy.context.view_layer.objects.active=o;o.select_set(True)
  for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
  o.select_set(False)
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object;o.name=NAME+'_'+label
 bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.ops.export_scene.gltf(filepath=str(OUT/(NAME+'_'+label+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
 print('AUTHORED',label,'faces',len(o.data.polygons),flush=True)
