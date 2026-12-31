"""Original full silhouette heavy Panzer-inspired Sky Scout mecha suit, fitted to Larry's real rig. blender -b -P this.py -- <output root>."""
import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/larry_sky_scout_full_source/larry_cloud_dock_sky_scout_full_master.blend'
dest.mkdir(parents=True,exist_ok=True);mp.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
N=128;y,x=np.mgrid[0:N,0:N];u=x/N;v=y/N
def image(name,c,nc=False):
 a=np.asarray(c,np.float32)
 if a.ndim==2:a=np.dstack([a,a,a])
 a=np.dstack([a,np.ones((N,N),np.float32)])
 im=bpy.data.images.new(name,width=N,height=N,alpha=False)
 if nc:im.colorspace_settings.name="Non-Color"
 im.pixels.foreach_set(np.clip(a,0,1).ravel());im.pack();return im
def material(name,col,rough,metal,kind,seed):
 rng=np.random.default_rng(seed);noise=rng.random((N,N))-.5
 if kind=='canvas':h=.37*np.sin(2*np.pi*19*u)*np.sin(2*np.pi*21*v)+.20*noise
 elif kind=='fleece':h=.50*noise+.22*np.sin(2*np.pi*12*u)*np.sin(2*np.pi*17*v)
 elif kind=='leather':h=.27*np.sin(2*np.pi*11*u)*np.sin(2*np.pi*13*v)+.33*noise
 else:h=.12*np.sin(2*np.pi*31*v)+.12*noise
 base=np.clip(np.array(col)[None,None,:]*(1+.22*h[:,:,None])+.024*noise[:,:,None],0,1)
 if kind=='metal':
  scuffs=np.clip((rng.random((N,N))-.987)*30,0,.26)
  for _ in range(7):
   iy=int(rng.integers(0,N));ix=int(rng.integers(0,N));length=int(rng.integers(3,15));scuffs[iy,ix:min(N,ix+length)]+=.11
  base=np.clip(base+scuffs[:,:,None]*(.42-.2*np.array(col)[None,None,:]),0,1)
 dx=-.24*(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1));dy=-.24*(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))
 norm=np.dstack([dx,dy,np.ones_like(dx)]);norm/=np.linalg.norm(norm,axis=2,keepdims=True);norm=norm*.5+.5
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*col,1)
 ns=m.node_tree.nodes;links=m.node_tree.links;bs=ns.get("Principled BSDF");bs.inputs['Metallic'].default_value=metal
 for k,im in [('Albedo',image(name+' Albedo',base)),('Roughness',image(name+' Roughness',np.clip(rough+.09*h,.02,.95),True)),('Normal',image(name+' Normal',norm,True))]:
  t=ns.new('ShaderNodeTexImage');t.image=im;t.name=k
  if k=='Albedo':links.new(t.outputs['Color'],bs.inputs['Base Color'])
  elif k=='Roughness':links.new(t.outputs['Color'],bs.inputs['Roughness'])
  else:
   nm=ns.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.8;links.new(t.outputs['Color'],nm.inputs['Normal'] if 'Normal' in nm.inputs else nm.inputs['Color']);links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
# All design details are original. Blue/graphite mechanically segmented silhouette,
# open animal face/ears and dark joint chassis. No modeled armaments.
blue=material("Weathered olive-drab armor ceramic",(.44,.53,.29),.55,.22,'metal',601)
azure=material("Deep forest-green articulated armor",(.13,.23,.11),.49,.31,'metal',602)
dark=material("Charcoal gunmetal chassis and flexible joints",(.055,.070,.064),.70,.28,'leather',603)
steel=material("Satin gunmetal joint rings and hard edges",(.32,.36,.31),.43,.65,'metal',604)
ivory=material('Warm ivory ceramic accent',(.77,.73,.52),.49,.18,'metal',606)
amber=material("Muted brass gold accent and shock fitting",(.72,.49,.13),.39,.58,'metal',605)
parts=[]
def loc(p):return Vector((p[0],-p[2],p[1]))
def mesh(name,verts,faces,mat,smooth=False):
 me=bpy.data.meshes.new(name);me.from_pydata([loc(p) for p in verts],[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 uv=me.uv_layers.new(name='UVMap')
 for poly in me.polygons:
  poly.use_smooth=smooth
  for li in poly.loop_indices:
   p=me.vertices[me.loops[li].vertex_index].co
   uv.data[li].uv=(p.y*.9+p.x*.7+.5,p.z*1.3+.5)
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
 return o
def bevel(o,r=.006):
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Molded precision shell fillets','BEVEL');mod.width=r;mod.segments=2;mod.limit_method='ANGLE';bpy.ops.object.modifier_apply(modifier=mod.name)
 return o
def plate(name,points,normal,thick,mat,r=.004):
 v=np.asarray(points,float);n=np.array(normal,float);n/=np.linalg.norm(n);back=v-thick*n
 vs=[*v,*back];l=len(v);faces=[tuple(range(l)),tuple(reversed(range(l,2*l)))]
 for i in range(l):j=(i+1)%l;faces.append((i,j,l+j,l+i))
 return bevel(mesh(name,vs,faces,mat),r)
def tube(name,pts,r,mat,cyclic=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=1;c.use_fill_caps=not cyclic
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*loc(co),1)
 sp.use_cyclic_u=cyclic;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH');o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def bolt(name,pt,normal,rad=.008,depth=.006,mat=steel,sides=10):
 bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=rad,depth=depth,location=loc(pt));o=bpy.context.object;o.name=name
 o.rotation_euler=loc(normal).to_track_quat('Z','Y').to_euler()
 o.data.materials.append(mat);parts.append(o);return o
def box(name,xyz,dims,mat,r=.006):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc(xyz));o=bpy.context.object;o.name=name;o.scale=(dims[0],dims[2],dims[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(mat);parts.append(o);return bevel(o,r)
def shell(name,sections,mat,thick=.016):
 # open underbody, each z cross-section as ordered left→top→right contour.
 N=len(sections[0][1]);outer=[]
 for z,prof in sections:outer.extend([(x,y,z) for x,y in prof])
 inner=[]
 for x,y,z in outer:inner.append((x-math.copysign(thick,x) if abs(x)>.018 else x,y-thick if y>0 else y+thick,z))
 V=outer+inner;L=len(outer);F=[]
 for s in range(len(sections)-1):
  for j in range(N-1):
   i=s*N+j;q=(i,i+1,i+N+1,i+N);F.extend([q,tuple(L+k for k in reversed(q))])
 for s in range(len(sections)-1):
  for j in [0,N-1]:
   i=s*N+j;F.append((i,i+N,L+i+N,L+i))
 for s in [0,len(sections)-1]:
  for j in range(N-1):
   i=s*N+j;F.append((i,i+1,L+i+1,L+i))
 return bevel(mesh(name,V,F,mat),.004)
def profile(x,top,bottom):
 # armored shoulders wider high, taper away from actual limb bends.
 left=[(-x*.77,bottom),(-x,bottom+.09),(-x,.06),(-x*.89,.15),(-x*.60,top-.012),(0,top)]
 return left+[(abs(x),y) for x,y in left[-2::-1]]
def side_plate(sign,z0,z1,xhi,xlo,yhi,ylo,mat=blue):
 def P(x,y,z):return sign*x,y,z
 points=[P(xlo,yhi,z0+.025),P(xhi,yhi-.035,z0+.009),P(xhi+.010,ylo+.047,z0+.020),P(xlo+.005,ylo,z0+.065),P(xhi+.004,ylo+.035,z1-.018),P(xhi+.008,yhi-.044,z1-.014),P(xlo,yhi,z1-.035)]
 return plate("Layered polygon armor side carapace",points,(sign,0,0),.032,mat,.008)
def build_hips():
 # Substantial body coverage over actual original packs; no floating saddle strips.
 sections=[(-.49,profile(.285,.205,-.23)),(-.40,profile(.375,.273,-.27)),(-.25,profile(.408,.29,-.30)),(-.08,profile(.389,.254,-.28)),(-.038,profile(.340,.208,-.24))]
 shell("Continuous armored graphite rear chassis",sections,dark,.019)
 # Upper broad continuous central cover, sculpted faceted shoulder silhouette.
 shell("Cobalt broad dorsal carapace", [(-.477,profile(.29,.226,.078)),(-.39,profile(.375,.292,.103)),(-.25,profile(.403,.319,.116)),(-.105,profile(.384,.276,.105)),(-.055,profile(.339,.225,.085))],blue,.023)
 # large hex trapezoid sides and inset teal vent sections; mostly overlap seams.
 for s in [-1,1]:
  def P(x,y,z):return s*x,y,z
  side_plate(s,-.457,-.23,.420,.327,.143,-.225)
  side_plate(s,-.231,-.074,.415,.385,.145,-.255)
  # polygon lateral joint cover with physical layered ring.
  bolt("Hip mechanical bearing dark",P(.421,-.122,-.345),(s,0,0),.086,.028,dark,12)
  bolt("Hip brushed steel joint cover",P(.439,-.122,-.345),(s,0,0),.061,.014,steel,12)
  bolt("Hip amber lock center",P(.451,-.122,-.345),(s,0,0),.031,.008,amber,8)
  # dark inset vent channels, not weapon barrels.
  for i in range(3):
   y=.052-i*.039
   poly=[P(.437,y,-.229),P(.437,y+.018,-.219),P(.437,y+.027,-.105),P(.437,y+.009,-.115)]
   plate("Graphite recessed rear cooling channel",poly,(s,0,0),.012,dark,.003)
   poly=[(x+s*.009,y,z) for x,y,z in poly]
   plate("Cobalt bevel cooling vane",poly,(s,0,0),.009,azure,.003)
  for y,z in [(0.085,-.305),(-.184,-.205),(.077,-.12)]:
   bolt("Decorative steel armor rivet",P(.432,y,z),(s,0,0),.008,.007,steel,8)
  plate("Pale rear carapace inset accent", [P(.426,.125,-.379),P(.435,.119,-.345),P(.435,.087,-.269),P(.429,.094,-.255),P(.426,.105,-.287)],(s,0,0),.007,ivory,.002)
  plate("Pale lower armored side streak", [P(.433,-.165,-.215),P(.433,-.182,-.195),P(.433,-.160,-.112),P(.433,-.147,-.123)],(s,0,0),.007,ivory,.002)
  # rear shell angular colored shoulder ridge, distinct original zig-zag instead of exact kit.
  plate("Dorsal jade accent facet",[P(.18,.316,-.34),P(.235,.293,-.30),P(.24,.293,-.20),P(.18,.322,-.18)],(s*.4,.9,0),.014,azure,.004)
 # Heavy protected utility cooling bay. Two compact bulky beveled housings are
 # sculpted as sealed radiator boxes, with closed panel ends and cooling fins:
 # no projectile, aperture, nozzle, launcher, weapon or copied branded part.
 for sign in [-1,1]:
  x=sign*.16
  box("Dark dorsal utility housing mount",(x,.327,-.268),(.217,.068,.267),dark,.010)
  box("Heavy olive armored utility cooling housing",(x,.385,-.268),(.205,.100,.244),blue,.018)
  box("Inset olive cap",(x,.442,-.271),(.180,.024,.212),azure,.009)
  for i in range(4):
   z=-.35+i*.052
   box("Raised transverse solid cooling fin",(x,.468,z),(.165,.024,.019),steel,.004)
  for z in [-.362,-.174]:
   bolt("Bronze inset radiator panel fastener",(x,.456,z),(0,1,0),.010,.005,amber,8)
  # heavy dorsal side flanges augment body contour without changing native legs.
  def P(x,y,z):return (sign*x,y,z)
  p=[P(.389,.173,-.419),P(.455,.155,-.379),P(.461,.048,-.34),P(.439,-.032,-.29),P(.409,.027,-.225),P(.416,.152,-.249)]
  plate("Chunky broad rear heavy flank armor cap",p,(sign,.18,0),.047,blue,.013)
  for j in range(3):
   z=-.375+j*.034
   box("Heavy flank solid reinforcing lug",(sign*.455,.101,z),(.025,.057,.022),azure,.006)
 # prominent central spine cap with low-profile optical strip.
 plate("Graphite dorsal joint seam",[(-.098,.331,-.27),(.098,.331,-.27),(.132,.314,-.19),(-.132,.314,-.19)],(0,1,0),.025,dark,.006)
 for z in [-.248,-.222,-.196]:
  box("Raised bronze optical dash",(0,.332,z),(.052,.012,.010),amber,.002)
def build_chest():
 sections=[(-.052,profile(.356,.233,-.28)),(.022,profile(.334,.195,-.29)),(.108,profile(.307,.146,-.27)),(.198,profile(.277,.12,-.24)),(.235,profile(.245,.075,-.18))]
 shell("Front torso overlapping dark chassis",sections,dark,.021)
 # Front shoulders are proud protective fins angling away from scarf; face open.
 shell("Front top blue mechanical shoulder shell",[(-.035,profile(.365,.254,.04)),(.06,profile(.342,.216,.035)),(.16,profile(.295,.167,.025)),(.223,profile(.252,.097,.025))],blue,.018)
 for s in [-1,1]:
  def P(x,y,z):return s*x,y,z
  p=[P(.360,.127,-.043),P(.392,.084,-.018),P(.385,-.148,-.045),P(.333,-.268,.004),P(.325,-.213,.163),P(.319,-.082,.220),P(.288,.079,.181),P(.307,.170,.045)]
  plate("Huge faceted forward shoulder armor",p,(s,.04,0),.026,blue,.009)
  # additional broad armored shoulder shoulder block, visually heavy rather than aerodynamic.
  pts=[P(.362,.137,-.045),P(.438,.099,-.025),P(.455,.034,.008),P(.440,-.035,.109),P(.369,-.006,.175),P(.367,.114,.144)]
  plate("Heavy shoulder outer layered armor block",pts,(s,.13,0),.044,blue,.013)
  for j in range(3):box("Shoulder solid reinforcing lug",(s*.437,.064,.012+j*.042),(.024,.043,.025),azure,.006)
  bolt("Shoulder mechanical bearing gasket",P(.397,-.145,.032),(s,0,0),.095,.031,dark,12)
  bolt("Shoulder titanium articulated bearing cover",P(.418,-.145,.032),(s,0,0),.067,.014,steel,12)
  bolt("Shoulder turquoise center disk",P(.43,-.145,.032),(s,0,0),.048,.012,azure,10)
  bolt("Shoulder amber center pin",P(.439,-.145,.032),(s,0,0),.023,.008,amber,8)
  for i in range(3):
   y=.057-i*.041
   plate("Inset cobalt shoulder fin", [P(.403,y,-.013),P(.410,y+.017,.005),P(.361,y+.026,.15),P(.359,y+.006,.137)],(s,0,0),.014,azure,.004)
  plate("Pale angled shoulder armor stripe",[P(.415,.095,-.001),P(.39,.135,.048),P(.36,.110,.141),P(.371,.089,.114),P(.405,.071,.035)],(s,0,0),.008,ivory,.003)
  for z in [.012,.146]:bolt("Shoulder bright titanium fastener",P(.379,.094,z),(s,0,0),.008,.007)
 # Actual furry chest projects to z .57 at center; split front plates wrap
 # its left/right contours instead of burying a flat plate inside the model.
 # Keep the red scarf's center channel open and place plate edges under it.
 for sign in [-1,1]:
  def P(x,y,z):return (sign*x,y,z)
  p=[P(.090,-.125,.584),P(.198,-.099,.563),P(.269,-.151,.498),P(.303,-.238,.437),P(.286,-.350,.437),P(.176,-.425,.465),P(.093,-.390,.542)]
  plate("Dark fitted split chest chassis",p,(sign*.38,.04,.92),.024,dark,.01)
  p2=[P(.101,-.140,.601),P(.193,-.111,.579),P(.276,-.165,.518),P(.320,-.239,.454),P(.30,-.338,.456),P(.181,-.414,.487),P(.104,-.375,.558)]
  plate("Large cobalt wraparound upper breastplate",p2,(sign*.38,0,.92),.023,blue,.010)
  p3=[P(.136,-.196,.587),P(.186,-.161,.571),P(.251,-.216,.528),P(.276,-.259,.482),P(.225,-.286,.511),P(.155,-.275,.567)]
  plate("Pale ceramic chest flare",p3,(sign*.38,0,.92),.008,ivory,.004)
  p4=[P(.147,-.294,.564),P(.214,-.31,.525),P(.208,-.344,.523),P(.153,-.332,.554)]
  plate("Jade lower breastplate inlay",p4,(sign*.38,0,.92),.008,azure,.003)
  bolt("Chest shield fastening pin",P(.282,-.268,.497),(sign*.5,0,.7),.009,.008,steel)
  # Coverage joins the native chest shoulder plate with a graphite side panel.
  p5=[P(.292,-.143,.205),P(.319,-.168,.375),P(.307,-.24,.45),P(.299,-.352,.418),P(.263,-.365,.245)]
  plate("Graphite front lateral rib shield",p5,(sign,0,0),.018,dark,.008)
  p6=[P(.314,-.17,.216),P(.336,-.184,.372),P(.325,-.249,.426),P(.314,-.328,.392),P(.287,-.34,.253)]
  plate("Cobalt front lateral faceted rib armor",p6,(sign,0,0),.019,blue,.008)
def build_neck():
 # Neck sides and rear reinforcement, deliberately no complete scarf-front ring.
 # Measured asymmetric head/neck; side guards extend to positive z <.48.
 for s in [-1,1]:
  centerx=.203 if s>0 else .262
  def P(x,y,z):return s*x,y,z
  for idx,(y0,y1,z0,z1) in enumerate([(0.11,.245,.17,.43),(.25,.38,.21,.448),(.385,.49,.255,.465)]):
   x=centerx-.022*idx
   pts=[P(x-.033,y0+.023,z0),P(x+.024,y0,z0+.06),P(x+.025,y1-.021,z0+.045),P(x+.006,y1,z1-.051),P(x-.008,y0+.028,z1),P(x-.029,y0,z1-.072)]
   plate("Neck black flexible armor collar segment",[(a+s*.008,b,c) for a,b,c in pts],(s,0,0),.032,dark,.008)
   pts2=[(a+s*.022,b+.008,c+.005) for a,b,c in pts]
   plate("Neck cobalt angular collar segment",pts2,(s,0,0),.023,blue,.009)
   # Original circular hinge caps between bands not projected into scarf/mouth.
   bolt("Neck collar titanium hinge",P(x+.043,y0+.043,z0+.086),(s,0,0),.025,.01,steel,10)
   plate("Neck jade inlay",[(a+s*.030,b+.010,c+.005) for a,b,c in pts2[1:4]],(s,0,0),.004,azure,.003)
 # Rear low-profile angular spine bar linking the visible collar bands.
 tube("Rear neck chassis spine",[(0,.12,.14),(0,.24,.18),(0,.39,.23),(0,.475,.25)],.038,dark)
def build_head():
 # Forehead rail and rear hood, not around muzzle or eyes. Original asymmetrical head:
 # x left -.28, right +.19; ears rise to y .95; visible mouth projects z to .907.
 cx=-.058
 # Rear helmet face angular segmented carapace, covers skull behind ear roots.
 p=[(-.255,.48,.294),(.12,.48,.294),(.16,.66,.269),(.10,.786,.291),(-.218,.809,.284),(-.296,.647,.263)]
 plate("Angular rear helmet chassis",p,(0,0,-1),.028,dark,.010)
 p2=[(-.246,.51,.264),(.112,.513,.264),(.145,.665,.24),(.09,.784,.26),(-.209,.801,.249),(-.283,.647,.24)]
 plate("Broad cobalt rear helmet shell",p2,(0,0,-1),.021,blue,.010)
 for s,x in [(1,.215),(-1,-.317)]:
  def P(off,y,z):return x+s*off,y,z
  # face opening follows forward sweep, bounded before eyes; lower front edge well behind muzzle.
  pts=[P(-.014,.45,.325),P(.016,.49,.276),P(.01,.719,.27),P(-.015,.805,.329),P(.008,.797,.553),P(.026,.701,.595),P(.014,.62,.552),P(.005,.54,.525)]
  plate("Helmet extended graphite cheek chassis",pts,(s,0,0),.023,dark,.009)
  pts2=[P(.016,.49,.332),P(.028,.51,.298),P(.030,.71,.284),P(.006,.79,.349),P(.024,.779,.545),P(.038,.702,.575),P(.038,.637,.532),P(.024,.56,.503)]
  plate("Cobalt helmet faceted cheek guard",pts2,(s,0,0),.021,blue,.011)
  bolt("Helmet ear root round optical pivot",P(.048,.735,.376),(s,0,0),.053,.016,steel,12)
  bolt("Helmet dark pivot gasket",P(.058,.735,.376),(s,0,0),.036,.009,dark,12)
  bolt("Amber temple accent",P(.065,.735,.376),(s,0,0),.023,.009,amber,8)
  for i in range(3):
   y=.605-i*.035
   pts3=[P(.05,y,.321),P(.05,y+.014,.327),P(.05,y+.036,.485),P(.05,y+.021,.48)]
   plate("Helmet angular cooling cheek fins",pts3,(s,0,0),.014,azure,.003)
  # Swept outer brow segment stops before existing eye, preserving exposed pupil.
  p=[P(.016,.796,.535),P(-.014,.851,.554),P(-.054,.852,.684),P(-.018,.82,.715),P(.023,.775,.656)]
  plate("Helmet swept forehead brow panel",p,(s*.5,.7,.4),.021,blue,.008)
 # Attach forehead to sides and close top rear into a real armored hood, not a suspended brow.
 # Separate side rails along the outside of ears preserve actual moving ear volume.
 for sign,xx in [(1,.190),(-1,-.293)]:
  def Q(dx,y,z):return xx+sign*dx,y,z
  pts=[Q(.018,.780,.313),Q(.010,.842,.345),Q(-.012,.861,.549),Q(.005,.839,.646),Q(.020,.810,.654),Q(.033,.777,.526)]
  plate("Connected cobalt helmet crown side rail",pts,(sign*.6,.8,0),.028,blue,.007)
  pts=[Q(.010,.784,.568),Q(.008,.794,.676),Q(-.015,.754,.735),Q(.018,.726,.683),Q(.034,.70,.592)]
  plate("Helmet front angular face frame",pts,(sign*.9,.2,.3),.020,blue,.005)
  # Lower cheek temple guard visually covers goggle strap, stops behind eye/muzzle.
  pts=[Q(.023,.694,.536),Q(.026,.655,.620),Q(.003,.597,.674),Q(.017,.552,.60),Q(.036,.555,.490)]
  plate("Extra angular lower helmet cheek flange",pts,(sign,0,0),.021,blue,.007)
  plate("Pale helmet ridge accent",[Q(.024,.769,.362),Q(.010,.820,.42),Q(.014,.822,.502),Q(.028,.775,.533)],(sign,.35,0),.006,ivory,.002)
  tube("Silver crown side trim",[Q(.022,.835,.365),Q(.002,.852,.535),Q(.016,.829,.622)],.006,steel)
 # Rear cap is behind moving ears and bridges the side shields.
 plate("Solid cobalt cranial rear roof",[(-.286,.805,.279),(.157,.805,.279),(.16,.842,.328),(.09,.855,.359),(-.218,.855,.355),(-.282,.837,.322)],(0,1,0),.029,blue,.008)
 # Lower-profile front brow optical cap above existing goggles; ear tips remain free.
 pts=[(cx-.145,.842,.568),(cx-.185,.815,.628),(cx-.125,.795,.724),(cx+.128,.795,.724),(cx+.187,.815,.628),(cx+.142,.842,.568)]
 plate("Open face blue helmet brow crest",pts,(0,.7,.5),.023,blue,.006)
 # Panzer-like broad hood ridge, a solid armored decorative cap with no optical obstruction.
 plate("Heavy olive armored brow cap",[(cx-.137,.871,.563),(cx-.161,.842,.629),(cx-.102,.822,.731),(cx+.108,.822,.731),(cx+.159,.843,.629),(cx+.135,.872,.563)],(0,.75,.4),.024,blue,.009)
 for k in range(3):
  x=cx+(k-1)*.078
  box("Forehead molded reinforcing rib",(x,.874,.604),(.023,.018,.072),azure,.005)
 # amber decorative visor stripe along the upper brow, not before original pupils.
 pts=[(cx-.102,.829,.682),(cx-.068,.845,.648),(cx+.069,.845,.648),(cx+.103,.829,.682),(cx+.072,.816,.71),(cx-.074,.816,.71)]
 plate("Amber forehead optical insert",pts,(0,.7,.6),.008,amber,.003)
 # rear center is open for both ears; side helmet shields hold a small capped rear bridge.
 tube("Helmet rear titanium bridge",[(-.205,.812,.305),(-.134,.835,.295),(.03,.835,.295),(.102,.812,.305)],.014,steel)
def build_shin(sign,cx,cz,fore):
 # Open tubular robotic greave in actual lower-leg narrow segment. No sole under hoof.
 # Actual lower bones center on these sculpted lower-front/upper-back envelopes.
 def p(x,y,z):return (cx+sign*x,y,cz+z)
 # shell coverage outboard and front, preserves fur through rear opening and actual foot joint.
 pts=[p(.046,-.687,-.047),p(.082,-.696,-.027),p(.085,-.718,.032),p(.075,-.817,.032),p(.050,-.831,.009),p(.047,-.810,-.04)]
 plate("Dark mechanical shin chassis",pts,(sign,0,0),.022,dark,.007)
 pts=[p(.080,-.701,-.038),p(.105,-.713,-.018),p(.102,-.747,.044),p(.081,-.817,.033),p(.075,-.825,-.012),p(.075,-.778,-.045)]
 plate("Blue angular armored shin guard",pts,(sign,0,0),.032,blue,.007)
 # dark shin front guard across true foreleg center, ends before hoof.
 pts=[p(-.049,-.710,.058),p(.046,-.696,.066),p(.065,-.796,.057),p(.040,-.830,.052),p(-.043,-.811,.05)]
 plate("Graphite front shin plate",pts,(0,0,1),.010,dark,.004)
 pts=[p(-.028,-.718,.070),p(.029,-.713,.073),p(.047,-.799,.067),p(.027,-.814,.067),p(-.028,-.793,.064)]
 plate("Jade shin detail insert",pts,(0,0,1),.008,azure,.003)
 plate("Pale angular shin trim",[p(.108,-.723,-.006),p(.110,-.738,.005),p(.096,-.801,.017),p(.095,-.804,-.010)],(sign,0,0),.006,ivory,.002)
 bolt("Shin upper axle dark ring",p(.105,-.706,-.018),(sign,0,0),.048,.018,dark,12)
 bolt("Shin titanium rotational joint",p(.119,-.706,-.018),(sign,0,0),.035,.010,steel,12)
 bolt("Shin amber rotational center",p(.126,-.706,-.018),(sign,0,0),.019,.005,amber,8)
 tube("Exposed bronze compression brace",[p(.094,-.744,-.031),p(.095,-.778,-.027),p(.088,-.806,-.022)],.011,amber)
 tube("Exposed titanium compression rod",[p(.079,-.752,-.047),p(.078,-.81,-.044)],.007,steel)
def build_upper(sign,cx,cz):
 def P(dx,y,z):return (cx+sign*dx,y,cz+z)
 # Chassis covers the fleshy upper thigh on the outer side, retaining flexible inner gap.
 pts=[P(.105,-.425,-.090),P(.148,-.447,-.055),P(.152,-.517,.075),P(.135,-.608,.061),P(.088,-.646,-.014),P(.091,-.601,-.095),P(.105,-.477,-.105)]
 plate("Dark upper-leg mechanical thigh sleeve",pts,(sign,0,0),.027,dark,.010)
 pts2=[P(.136,-.434,-.076),P(.174,-.463,-.035),P(.172,-.517,.062),P(.145,-.604,.054),P(.112,-.629,-.010),P(.115,-.585,-.083),P(.132,-.476,-.087)]
 plate("Large cobalt thigh shell armor",pts2,(sign,0,0),.035,blue,.012)
 plate("Jade angled thigh insert",[P(.172,-.488,-.047),P(.175,-.501,-.026),P(.149,-.579,.025),P(.143,-.564,.044)],(sign,0,0),.008,azure,.003)
 plate("Pale thigh angular secondary armor",[P(.180,-.463,-.035),P(.181,-.483,-.017),P(.159,-.565,.016),P(.150,-.581,-.002)],(sign,0,0),.006,ivory,.002)
 bolt("Large dark knee joint gasket",P(.133,-.624,-.015),(sign,0,0),.047,.022,dark,12)
 bolt("Upper armored knee titanium ring",P(.150,-.624,-.015),(sign,0,0),.034,.012,steel,12)
 bolt("Upper armored knee pin",P(.158,-.624,-.015),(sign,0,0),.017,.009,amber,8)
 # Front armor cap bridges visible furry edges but stays well above original hoof.
 pts=[P(-.057,-.443,.111),P(.058,-.426,.106),P(.11,-.533,.090),P(.072,-.606,.079),P(-.040,-.613,.08)]
 plate("Dark forward upper thigh protective cap",pts,(0,0,1),.016,dark,.006)
 plate("Cobalt front upper leg shield",[P(-.042,-.453,.126),P(.049,-.440,.123),P(.085,-.533,.107),P(.054,-.59,.101),P(-.023,-.591,.101)],(0,0,1),.015,blue,.007)
jobs=[]
def collect(name,anchor,fn):
 global parts
 parts=[];fn();jobs.append((name,anchor,parts.copy()))
collect('body',(0,.02,-.27),build_hips)
collect('chest',(0,-.02,.09),build_chest)
collect('neck',(0,.30,.32),build_neck)
collect('helmet',(-.058,.67,.47),build_head)
for sign,side,cx,cz,front in [(1,'front_left',.156,.266,True),(-1,'front_right',-.157,.265,True),(1,'rear_left',.151,-.415,False),(-1,'rear_right',-.151,-.417,False)]:
 collect('shin_'+side,(cx,-.765,cz),lambda s=sign,x=cx,z=cz,f=front:build_shin(s,x,z,f))
for sign,side,cx,cz in [(1,'front_left',.148,.278),(-1,'front_right',-.149,.28),(1,'rear_left',.148,-.365),(-1,'rear_right',-.149,-.366)]:
 collect('upper_'+side,(cx,-.52,cz),lambda s=sign,x=cx,z=cz:build_upper(s,x,z))
bpy.context.scene['hero_source']='Larry original GLB 3dbefb8110b444f445e3a84041fe0ce721f129b8'
bpy.context.scene['design_note']='Original olive/graphite heavy animal-mecha cosplay; body and head are continuous armor, not external equipment. No weapons.'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
for name,center,objects in jobs:
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.location-=loc(center);o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object;o.name="LarrySkyScoutFull_"+name
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 p=dest/('larry_cloud_dock_sky_scout_'+name+'.glb')
 bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
 print('SKY SCOUT',name,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
