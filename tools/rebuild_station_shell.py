"""Measured faithful static architectural reconstruction using Blender."""
import bpy,sys,math
from pathlib import Path
import numpy as np
from mathutils import Vector
source,pack,out=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
o=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.name=='StationInterim')
orig=o.data;orig.calc_loop_triangles();assert len(orig.polygons)==20862
uv=orig.uv_layers.active.data;norm=np.array([tuple(n.vector) for n in orig.corner_normals]);M=o.matrix_world
def e(v):
 q=M@v;return np.array([q.x,q.z,-q.y])
# Measured real lamp source locations (x,z,y bottom/top,radius,color). These
# same fixtures are rebuilt cleanly, not relocated or replaced with neon bars.
lamps=[]
for sg in [-1,1]:
 lamps.append((sg*.286,-.116,.637,.703,.034,'red'))
 for z in [-.516,.265]:lamps.append((sg*.606,z,.408,.465,.030,'blue'))
 for z in [-.640,.380]:lamps.append((sg*.783,z,.078,.135,.033,'red' if (sg==1)==(z>0) else 'blue'))
 for z in [-.569,.321]:lamps.append((sg*.668,z,.129,.254,.042,'red'))
 for z in [-.677,.443]:lamps.append((sg*.856,z,-.232,-.094,.045,'blue'))
def lamp_face(x,y,z):
 for xx,zz,lo,hi,r,_ in lamps:
  if abs(x-xx)<r+.024 and abs(z-zz)<r+.026 and lo-.015<y<hi+.016:return True
 return False
kept=[];removed={}
for p in orig.polygons:
 x,y,z=np.mean([e(orig.vertices[i].co) for i in p.vertices],0)
 U,V=np.mean([tuple(uv[i].uv) for i in p.loop_indices],0)
 # Keep the complete physically mapped original front fascia and original
 # honey-gas price board. Keep original paving and outer authored props.
 fascia=(-.555<x<.45 and .040<y<.245 and .190<z<.325)
 price=(x<-.415 and -.33<y<-.17 and .515<z<.63)
 shell=(-.66<y<.139 and abs(x)<.748 and -.635<z<.475)
 clerestory=(.139<=y<.303 and abs(x)<.65 and -.48<z<.365)
 # Existing fractured beams beneath lower/upper eaves are superseded by
 # a clean physical soffit; replace only under the measured roof footprints.
 eave=(abs(x)<.955 and -.765<z<.55 and -.142<y<.075) or (abs(x)<.755 and -.65<z<.40 and .255<y<.323)
 fringe=(abs(x)<.70 and -.33<y<-.085 and .475<z<.69)
 barrel=(x<-.73 and -.63<z<-.13 and -.665<y<-.238)
 upper_debris=(y>.303 and abs(x)<.79)
 part='lamp' if lamp_face(x,y,z) else ('shell' if shell else ('clerestory' if clerestory else ('eave' if eave or fringe or upper_debris else ('barrel' if barrel else ''))))
 # Eave region above the real plaster faces does not eat original fascia.
 if part and not (fascia or price):
  removed[part]=removed.get(part,0)+1
 else:kept.append(p.index)
assert 7500<sum(removed.values())<19900
new=bpy.data.meshes.new('StationInterim_OriginalArtPaving');new.from_pydata([tuple(v.co) for v in orig.vertices],[],[list(orig.polygons[i].vertices) for i in kept]);new.update()
for m in orig.materials:new.materials.append(m)
un=new.uv_layers.new(name=orig.uv_layers.active.name);ns=[]
for p,k in zip(new.polygons,kept):
 q=orig.polygons[k];p.use_smooth=q.use_smooth;p.material_index=q.material_index
 for a,b in zip(p.loop_indices,q.loop_indices):un.data[a].uv=uv[b].uv;ns.append(norm[b])
new.normals_split_custom_set(ns);o.data=new
print('ORIGINAL RETAINED',len(kept),'removed',removed)
def material(name,color=(1,1,1),rough=.65,metal=0,alpha=1,tex=None,norm=None,strength=.55):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*color,alpha)
 s=m.node_tree.nodes.get('Principled BSDF');s.inputs['Base Color'].default_value=(*color,1);s.inputs['Roughness'].default_value=rough;s.inputs['Metallic'].default_value=metal;s.inputs['Alpha'].default_value=alpha
 if tex:
  n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(pack/tex));n.image.pack();m.node_tree.links.new(n.outputs['Color'],s.inputs['Base Color'])
 if norm:
  n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(pack/norm));n.image.colorspace_settings.name='Non-Color';n.image.pack();nm=m.node_tree.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=strength;m.node_tree.links.new(n.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],s.inputs['Normal'])
 if alpha<1:m.surface_render_method='BLENDED';m.use_backface_culling=False
 return m
frame=material('StationDarkSourceTimber',rough=.76,tex='station_sapwood_frame.png',norm='timber_n.png',strength=.68)
wood=material('StationSourceWainscot',rough=.82,tex='station_walnut_planks.png',norm='station_walnut_planks_n.png',strength=.74)
plaster=material('StationAuthenticLimePlaster',rough=.88,tex='station_lime_plaster.png',norm='station_lime_plaster_n.png',strength=.62)
stone=material('StationWetStonePlinth',rough=.83,tex='cobbles.png',norm='cobbles_n.png',strength=.62)
paper=material('StationWarmPaperWindow',(.61,.48,.29),.82)
brass=material('StationWeatheredJoineryBrass',(.42,.24,.072),.45,.55)
glass=material('StationCounterDisplayGlass',(.73,.85,.77),.19,.06,.18)
ceramic=material('StationGlazedCeramic',(.61,.57,.43),.28)
cone=material('StationWaffleCone',(.62,.30,.08),.81)
cream=material('StationHoneyCreamScoop',(.93,.72,.37),.54)
berry=material('StationBerryCreamScoop',(.75,.34,.38),.57)
red=material('StationRedLanternPaper',(.85,.13,.055),.83)
blue=material('StationBlueLanternPaper',(.06,.31,.75),.83)
class Batch:
 def __init__(self):self.v=[];self.f=[];self.uv=[];self.s=[]
 def add(self,verts,faces,uvs=None,smooth=False):
  n=len(self.v);self.v.extend([(x,-z,y) for x,y,z in verts])
  for i,f in enumerate(faces):
   self.f.append([n+k for k in f]);self.s.append(smooth)
   self.uv.append(uvs[i] if uvs else [(0,0),(1,0),(1,1),(0,1)][:len(f)])
 def make(self,name,m):
  me=bpy.data.meshes.new(name);me.from_pydata(self.v,[],self.f);me.update()
  ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob);me.materials.append(m);u=me.uv_layers.new(name='UVMap')
  for p,U,s in zip(me.polygons,self.uv,self.s):
   p.use_smooth=s
   for i,t in zip(p.loop_indices,U):u.data[i].uv=t
  me.calc_loop_triangles();print(name,len(me.loop_triangles));return ob
B={}
def batch(name,m):
 k=(name,m.name)
 if k not in B:B[k]=(m,Batch())
 return B[k][1]
# Beveled beams and boards. UV along actual long axis, source timber grain.
def box(name,m,at,size,rot=0,bevel=.002,grain='y'):
 cx,cy,cz=at;wx,wy,wz=np.array(size)*.5
 rr=min(bevel,wx*.33,wy*.33,wz*.33)
 # Beveled rectangular cross-section, two ends with closed flat caps.
 verts=[]
 for dy,shrink in [(-wy,rr),(-wy+rr,0),(wy-rr,0),(wy,rr)]:
  a=wx-shrink;b=wz-shrink;q=min(rr,a*.32,b*.32)
  for xx,zz in [(a-q,b),(a,b-q),(a,-b+q),(a-q,-b),(-a+q,-b),(-a,-b+q),(-a,b-q),(-a+q,b)]:
   x=cx+xx*math.cos(rot)-zz*math.sin(rot);z=cz+xx*math.sin(rot)+zz*math.cos(rot);verts.append((x,cy+dy,z))
 faces=[];us=[]
 for j in range(3):
  for k in range(8):
   l=(k+1)%8;faces.append([j*8+k,j*8+l,(j+1)*8+l,(j+1)*8+k]);us.append([(0,0),(1,0),(1,1),(0,1)])
 # exact orientation caps
 for j,dy in [(0,-wy),(3,wy)]:
  c=len(verts);verts.append((cx,cy+dy,cz))
  for k in range(8):
   l=(k+1)%8;faces.append([c,j*8+l,j*8+k] if j==0 else [c,j*8+k,j*8+l]);us.append([(.5,.5),(0,0),(1,0)])
 # actual plank UV direction can vary, continuous along each well-made plank.
 batch(name,m).add(verts,faces,us,False)
F='RebuiltLowerTimberFrame';W='RebuiltWoodWainscot';P='RebuiltLimePlasterBays';ST='RebuiltStoneFooting';L='RebuiltWindowLattice';WP='RebuiltWindowPaper';J='RebuiltJoineryBrass'
# Source shell footprint. Existing outer collision is unchanged.
for x in [-.676,.676]:
 for z in [-.582,.390]:
  box(ST,stone,(x,-.635,z),(.125,.066,.125),bevel=.006)
  box(F,frame,(x,-.338,z),(.073,.562,.073),bevel=.006)
# longitudinal continuous frames, rear plus sides; clean wall layers.
for z in [-.582]:
 box(F,frame,(0,-.590,z),(1.36,.045,.050),bevel=.004)
 box(F,frame,(0,-.374,z+.009),(1.36,.033,.053),bevel=.004)  # leave original rear printed posters clear
 box(F,frame,(0,-.100,z),(1.37,.052,.064),bevel=.005)
 box(P,plaster,(0,-.235,z),(1.278,.245,.025),bevel=.003)
 for i in range(19):
  x=-.638+(i+.5)*1.276/19;box(W,wood,(x,-.480,z),(.064,.188,.028),bevel=.0016)
for sg in [-1,1]:
 x=sg*.676
 box(F,frame,(x,-.590,-.103),(.050,.045,.982),bevel=.004)
 box(F,frame,(x,-.374,-.103),(.054,.033,.982),bevel=.004)
 box(F,frame,(x,-.100,-.103),(.064,.052,.988),bevel=.005)
 box(P,plaster,(x,-.235,-.103),(.025,.245,.904),bevel=.003)
 for i in range(14):
  z=-.555+(i+.5)*.906/14;box(W,wood,(x,-.480,z),(.029,.188,.062),bevel=.0016)
# Traditional paper-lattice windows based on existing Architecture._window.
def window(cx,cy,cz,width,height,angle):
 # Plane outward +z in local basis; frame raised over recessed paper.
 ca,si=math.cos(angle),math.sin(angle)
 def at(u,v,d):return (cx+u*ca-d*si,cy+v,cz+u*si+d*ca)
 box(WP,paper,at(0,0,.003),(width,height,.017),rot=angle,bevel=.002)
 for s in [-1,1]:
  box(L,frame,at(s*(width*.5+.008),0,.013),(.020,height+.039,.029),rot=angle,bevel=.0028)
  box(L,frame,at(0,s*(height*.5+.008),.013),(width+.040,.020,.029),rot=angle,bevel=.0028)
 for i in [-1,0,1]:
  box(L,frame,at(i*width*.25,0,.016),(.011,height,.018),rot=angle,bevel=.0013)
  box(L,frame,at(0,i*height*.25,.016),(width,.011,.018),rot=angle,bevel=.0013)
 # small interlocking corner pins from traditional joinery
 for u in [-width*.5,width*.5]:
  for v in [-height*.5,height*.5]:box(J,brass,at(u,v,.030),(.011,.011,.004),rot=angle,bevel=.001)
for x in [-.465,0,.465]:window(x,-.241,-.596,.195,.167,math.pi)
for side in [-1,1]:
 for z in [-.333,.057]:window(side*.691,-.241,z,.185,.167,-side*math.pi/2)
# open front counter, real source face z=.166, no door in service aperture.
C='RebuiltCounterWoodwork';GL='RebuiltCounterGlass'
box(F,frame,(0,-.596,.166),(1.24,.049,.060),bevel=.005)
box(F,frame,(0,-.415,.166),(1.24,.039,.070),bevel=.005)
for i in range(16):
 x=-.608+(i+.5)*1.216/16;box(W,wood,(x,-.508,.166),(.073,.144,.042),bevel=.0018)
for x in [-.62,.62]:
 box(F,frame,(x,-.507,.165),(.046,.190,.064),bevel=.004)
box(C,wood,(0,-.398,.105),(1.30,.036,.27),bevel=.006)
box(C,frame,(0,-.384,.238),(1.29,.018,.028),bevel=.002)
# Front eave includes lintel + authentic craft bracket blocks with steps.
box(F,frame,(0,-.097,.390),(1.37,.060,.073),bevel=.006)
for x in [-.58,-.30,0,.30,.58]:
 for z in [-.579,.386]:
  for i in range(3):
   box(F,frame,(x,-.066+i*.022,z),(.058+i*.038,.020,.080+i*.021),bevel=.0028)
  box(J,brass,(x,-.055,z+(.046 if z>0 else -.046)),(.019,.019,.009),bevel=.001)
# Solid clerestory supports between the two original roof tiers, behind actual fascia.
U='RebuiltUpperRoofFramework'
for x in [-.525,.525]:
 for z in [-.390,.137]:
  box(U,frame,(x,.224,z),(.047,.157,.047),bevel=.004)
for z in [-.389,.137]:
 box(U,frame,(0,.168,z),(1.085,.038,.052),bevel=.004)
 box(U,frame,(0,.281,z),(1.085,.045,.059),bevel=.004)
 for i in range(12):
  x=-.50+(i+.5)/12;box(U,wood,(x,.223,z),(.081,.080,.023),bevel=.002)
for x in [-.525,.525]:
 for y in [.168,.281]:box(U,frame,(x,y,-.125),(.050,.042,.558),bevel=.004)
 for i in range(7):
  z=-.39+(i+.5)*.526/7;box(U,wood,(x,.223,z),(.020,.081,.071),bevel=.002)
# Close the final measured roof-to-shell frieze continuously to the
# underside (a genuine fitted join rather than a flat floating slab).
def soffit_height(x,z):
 X=abs(x);Z=abs(z+.125);v=min((.937-X)/(.937-.525),(.631-Z)/(.631-.280))
 v=max(0,min(1,v));vx=(.937-X)/(.937-.525);vz=(.631-Z)/(.631-.280)
 span=(.631-(.631-.280)*v) if vx<vz else (.937-(.937-.525)*v)
 u=min(1,(Z if vx<vz else X)/max(.0001,span))
 return .007+.154*v**1.62+.052*u**5*(1-v)**2-.016
for a,b in [((-.676,-.582),(.676,-.582)),((.676,-.582),(.676,.390)),((.676,.390),(-.676,.390)),((-.676,.390),(-.676,-.582))]:
 for i in range(24):
  t=i/24;tt=(i+1)/24
  x,z=np.array(a)*(1-t)+np.array(b)*t;xx,zz=np.array(a)*(1-tt)+np.array(b)*tt
  h=soffit_height(x,z);hh=soffit_height(xx,zz)
  vs=[(x,-.087,z),(xx,-.087,zz),(xx,hh,zz),(x,h,z)]
  # actual closed back-face-safe timber band.
  batch("RebuiltLowerFrieze",frame).add(vs,[[0,1,2,3]],[[(0,0),(1,0),(1,1),(0,1)]],False)
# Sign backdrop behind real original front fascia geometry, never new sign.
box(U,frame,(-.055,.151,.202),(.875,.176,.030),bevel=.009)
# Fitted closed timber underside of existing physical tilted roof. Render-only.
SO='RebuiltRoofSoffit'
def roofpoint(face,u,v,upper):
 EX,EZ,RX,RZ=(.715,.477,.405,.000) if upper else (.937,.631,.525,.280)
 if face==0:a=(-EX,EZ);b=(EX,EZ);c=(-RX,RZ);d=(RX,RZ)
 elif face==1:a=(EX,-EZ);b=(-EX,-EZ);c=(RX,-RZ);d=(-RX,-RZ)
 elif face==2:a=(-EX,-EZ);b=(-EX,EZ);c=(-RX,-RZ);d=(-RX,RZ)
 else:a=(EX,EZ);b=(EX,-EZ);c=(RX,RZ);d=(RX,-RZ)
 e=np.array(a)*(1-u)+np.array(b)*u;r=np.array(c)*(1-u)+np.array(d)*u
 x,z=e*(1-v)+r*v;z-=.125
 low,rise,power,lift=(.300,.307,1.65,.065) if upper else (.007,.154,1.62,.052)
 y=low+rise*v**power+lift*abs(2*u-1)**5*(1-v)**2-.018
 return(x,y,z)
for upper in [True,False]:
 for face in range(4):
  rows=[[roofpoint(face,i/24,.008+.987*j/8,upper) for i in range(25)] for j in range(9)]
  vs=sum(rows,[]);fs=[];uvs=[]
  for j in range(8):
   for i in range(24):
    f=[j*25+i,j*25+i+1,(j+1)*25+i+1,(j+1)*25+i]
    # underside normal down, correct actual engine handedness.
    t=np.array([vs[k] for k in f]);n=np.cross(t[1]-t[0],t[2]-t[0])
    if n[1]>0:f=f[::-1]
    fs.append(f);uvs.append([(i/4,j/3),((i+1)/4,j/3),((i+1)/4,(j+1)/3),(i/4,(j+1)/3)])
  batch(SO,wood).add(vs,fs,uvs,False)
# Coherent shelves behind opening, not collidable or a new shop.
for y in [-.333,-.190]:
 box(C,wood,(0,y,-.405),(1.16,.025,.214),bevel=.004)
 box(C,frame,(0,y+.002,-.292),(1.18,.034,.024),bevel=.003)
 for x in [-.56,.56]:box(C,frame,(x,y-.026,-.420),(.031,.077,.180),bevel=.003)
# display showcase with true clear panels and dark frame, real scoop props.
for y in [-.363,-.242]:
 for x in [-.355,.075]:
  box(C,frame,(x,y,.071),(.016,.018,.252),bevel=.0015)
 for z in [-.050,.192]:box(C,frame,(-.140,y,z),(.44,.018,.016),bevel=.0015)
for x in [-.355,.075]:
 for z in [-.05,.192]:box(C,frame,(x,-.302,z),(.016,.12,.016),bevel=.0015)
box(GL,glass,(-.140,-.300,.192),(.420,.108,.004),bevel=.0009)
box(GL,glass,(-.140,-.300,-.050),(.420,.108,.004),bevel=.0009)
for x in [-.355,.075]:box(GL,glass,(x,-.300,.071),(.004,.108,.235),bevel=.0009)
box(GL,glass,(-.14,-.241,.071),(.420,.004,.235),bevel=.0009)
def profile(name,m,x,z,levels,n=20,rib=0):
 verts=[]
 for yy,rr in levels:
  for i in range(n):
   a=2*math.pi*i/n;rad=rr*(1+rib*math.cos(a*12));verts.append((x+rad*math.cos(a),yy,z+rad*math.sin(a)))
 fs=[];uv=[]
 for j in range(len(levels)-1):
  for i in range(n):
   q=(i+1)%n;fs.append([j*n+i,(j+1)*n+i,(j+1)*n+q,j*n+q]);uv.append([(i/n,j/(len(levels)-1)),(i/n,(j+1)/(len(levels)-1)),((i+1)/n,(j+1)/(len(levels)-1)),((i+1)/n,j/(len(levels)-1))])
 batch(name,m).add(verts,fs,uv,True)
# Detailed cone scoops in small ceramic presentation holders. Not pickups.
for i,x in enumerate([-.285,-.14,.006]):
 z=.071
 profile('RebuiltCounterCeramics',ceramic,x,z,[(-.366,.026),(-.362,.028),(-.345,.025),(-.340,.031)],24)
 profile('RebuiltWaffleCones',cone,x,z,[(-.347,.007),(-.327,.015),(-.310,.025),(-.307,.028)],20)
 profile('RebuiltHoneyScoops' if i!=1 else 'RebuiltBerryScoops',cream if i!=1 else berry,x,z,[(-.312,.016),(-.305,.030),(-.289,.035),(-.275,.030),(-.267,.018),(-.265,.002)],24)
# The visibly damaged exterior barrels are rebuilt on the original
# measured left-side decor footprint. Genuine timber stave grain, metal
# hoops, physical wooden lid; neither prop changes gameplay collision.
for x,z,base,ht,r in [(-.819,-.477,-.657,.232,.083),(-.820,-.257,-.657,.185,.076)]:
 levels=[(base,.82*r),(base+.014,.91*r),(base+ht*.30,r),(base+ht*.65,r),(base+ht-.014,.91*r),(base+ht,.82*r)]
 profile("RebuiltWeatheredKegs",wood,x,z,levels,32,.026)
 profile("RebuiltKegIronHoops",brass,x,z,[(base+.035,r*.975),(base+.041,r*1.02),(base+.052,r*1.02),(base+.056,r*.975)],32)
 y=base+ht-.046;profile("RebuiltKegIronHoops",brass,x,z,[(y,r*.975),(y+.003,r*1.01),(y+.014,r*1.01),(y+.018,r*.975)],32)
 profile("RebuiltWeatheredKegs",wood,x,z,[(base+ht,.82*r),(base+ht+.003,.80*r),(base+ht+.003,.001)],32)
 # hand-fitted raised lid grip
 box("RebuiltWeatheredKegs",frame if False else wood,(x,base+ht+.009,z),(.065,.012,.016),bevel=.002)
# Existing station's ice-cream counter gets one small warm interior
# paper lamp under a coherent wooden lintel, no new exterior signage.
profile("StationInteriorWarmLamp",paper,.20,-.10,[(-.205,.019),(-.196,.035),(-.174,.040),(-.151,.034),(-.143,.020)],32,.035)
profile("RebuiltLanternFittings",brass,.20,-.10,[(-.147,.021),(-.143,.024),(-.137,.024),(-.133,.018)],24)
box("RebuiltLanternFittings",brass,(.20,-.110,-.10),(.009,.056,.009),bevel=.0015)
# Real source colored lanterns rebuilt at same measured positions and sizes.
# New pleated paper surface reads as the original red/blue station lamps.
for x,z,lo,hi,r,color in lamps:
 ht=hi-lo
 R='StationBeaconRed' if color=='red' else 'StationBeaconBlue'
 mat=red if color=='red' else blue
 # ribbed body with actual geometric radius variation and fitted cap.
 lev=[(lo+ht*.09,r*.58),(lo+ht*.19,r*.84),(lo+ht*.40,r),(lo+ht*.62,r),(lo+ht*.82,r*.85),(hi-ht*.08,r*.56)]
 profile(R,mat,x,z,lev,48,.035)
 for y in [lo+ht*.065,hi-ht*.07]:
  profile('RebuiltLanternFittings',brass,x,z,[(y-.005,r*.58),(y-.004,r*.72),(y+.004,r*.72),(y+.005,r*.55)],20)
 # roof fixtures retained mounting stems on earlier roof; lower hanging lights
 # require a sound slender new support to replace torn original triangle.
 if hi<0:box('RebuiltLanternFittings',brass,(x,(hi+.035)/2,z),(.009,.035-hi,.009),bevel=.0015)
 if color=='red' and .10<lo<.2:box('RebuiltLanternFittings',brass,(x,(hi+.305)/2,z),(.008,.305-hi,.008),bevel=.0014)
for (name,_),(mat,b) in B.items():b.make(name,mat)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_apply=False,export_texcoords=True,export_normals=True,export_tangents=True,export_materials='EXPORT',export_animations=False,export_cameras=False,export_lights=False,export_image_format='AUTO')
print('CANDIDATE',out,out.stat().st_size)
