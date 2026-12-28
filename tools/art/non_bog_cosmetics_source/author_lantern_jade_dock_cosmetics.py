"""Original decorative accessory masters for exact Stiffles/Larry native model mounts.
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

def noodle_sling():
 reset()
 glaze=mat('Blue porcelain hand-glazed',(.16,.34,.44),.22,pattern='glaze')
 rim=mat('Ivory slip and white rim',(.80,.75,.58),.36,pattern='glaze',seed=13)
 bamboo=mat('Gently weathered bamboo',(.47,.24,.075),.64,pattern='bamboo')
 leather=mat('Lantern rust dyed woven sling',(.39,.075,.035),.87,pattern='cloth')
 brass=mat('Worked brass fastenings',(.61,.31,.075),.34,.75,'metal')
 noodles=mat('Warm curled wheat noodles',(.84,.58,.22),.49,pattern='glaze')
 green=mat('Green scallion garnish',(.18,.43,.09),.61)
 # Thick real bowl walls, waist and rim. Pelvis side anchor follows the goat.
 cx=.040;cy=0.
 loft('Thick porcelain bowl',[(.00,.055,cx,cy),(.022,.077,cx,cy),(.035,.103,cx,cy),(.081,.137,cx,cy),(.115,.142,cx,cy),(.125,.136,cx,cy),(.122,.124,cx,cy),(.090,.119,cx,cy),(.045,.071,cx,cy),(.024,.04,cx,cy)],glaze)
 torus('White lip bead',(cx,cy,.122),.138,.006,rim)
 torus('Bamboo cradle rim',(cx,cy,.043),.112,.010,bamboo)
 torus('Bamboo bottom foot',(cx,cy,.002),.067,.010,bamboo)
 # Actual cafe ornament stripes and small engraved wave ring, not a sticker.
 for j in range(12):
  pts=[]
  for k in range(9):
   a=2*pi*(j+(k/8-.5)*.72)/12;pts.append((cx+.131*math.cos(a),cy+.131*math.sin(a),.092+.012*math.sin(k*pi/8)))
  tube('Ivory hand painted wave '+str(j),pts,.0025,rim,6)
 # Visible noodles held beneath the bowl rim; not solid yellow upper disk.
 for j in range(13):
  phase=j*2.4;rad=.028+.006*j;pts=[]
  for k in range(35):
   q=k/34*2*pi;rr=rad*(1+.13*math.sin(q*3+phase));pts.append((cx+rr*math.cos(q+phase),rr*math.sin(q+phase),.097+.007*math.sin(q*2+phase)))
  tube('Curled noodle '+str(j),pts,.0044,noodles,7)
 for j in range(3):
  a=j*2.17;sphere('Scallion ring',(cx+.062*math.cos(a),.062*math.sin(a),.109),(.016,.012,.006),green,12,8)
 # Paired actual wooden chopsticks held at side and tethered so they remain above bowl.
 for k in [-1,1]:
  pts=[(cx-.112,.055+k*.014,.117),(cx+.125,-.087+k*.014,.154)]
  tube('Chopstick',pts,.0065,bamboo,10)
 # Authentic visual carrier strap crossing around the body side at real packed contact.
 strap('Broad shoulder sling',[(cx-.106,0.,.025),(-.105,-.006,.084),(-.185,-.007,.175),(-.345,-.012,.193),(-.44,-.009,.15),(-.54,-.002,.038)],.055,leather)
 for j in [0,1]:
  strap('Sling cradle rib',[(cx-.096,-.075+j*.15,.073),(cx-.102,-.075+j*.15,.015),(cx+.007,-.075+j*.15,-.015),(cx+.120,-.075+j*.15,.025),(cx+.124,-.075+j*.15,.083)],.027,leather)
 for y in [-.075,.075]:torus('Brass ring',(cx-.10,y,.07),.014,.004,brass,rot=(pi/2,0,0),major=20)
 export('stiffles_lantern_noodle_sling')

def jade_tag():
 reset()
 jade=mat('Natural jadeite polished celadon',(.16,.50,.36),.24,pattern='jade')
 darkjade=mat('Jade carved dark valley',(.055,.20,.136),.44,pattern='jade',seed=16)
 gold=mat('Warm chased bronze',(.61,.34,.105),.4,.7,'metal')
 silk=mat('Red silk brocade',(.48,.072,.052),.84,pattern='cloth')
 cord=mat('Woven golden thread',(.78,.44,.12),.77,pattern='cloth',seed=17)
 # In Blender x outward to collar side; disc front faces outward x, +z up.
 # Sculpt overall round cloud plate, rounded thickness, raised ring and recessed cloud pattern.
 o=sphere('Carved jadeite cloud plaque',(.026,0.,0.),(.023,.063,.077),jade,40,24)
 # oval raised rim built as a swept actual bead
 pts=[(.048,.053*math.cos(2*pi*j/48),.066*math.sin(2*pi*j/48)) for j in range(49)]
 tube('Bronze rim',pts,.0043,gold,9)
 for i in range(3):
  cy=-.026+.026*i;z=.013+.005*math.sin(i*1.63)
  pts=[(.049,cy+.017*math.cos(j*pi/16),z+.016*math.sin(j*pi/16)) for j in range(17)]
  tube('Carved cloud ridge',pts,.0048,darkjade,10)
 tube('Curved cloud bottom',[(.049,-.044,-.006),(.049,-.02,-.017),(.049,.020,-.019),(.049,.041,-.006)],.0043,darkjade)
 torus('Top tag eyelet',(.015,0,.076),.016,.004,gold,rot=(0,pi/2,0),major=22)
 tube('Short doubled cord loop',[(.005,-.009,.083),(-.032,-.012,.119),(-.041,.010,.111),(.005,.011,.083)],.0055,cord,10)
 torus('Tassel eyelet',(.025,0,-.075),.012,.0035,gold,rot=(0,pi/2,0),major=20)
 sphere('Red woven tassel knot',(.028,0,-.10),(.018,.021,.016),silk,18,12)
 for j in range(25):
  a=2*pi*j/25;x=.026+.012*math.cos(a);y=.015*math.sin(a)
  tube('Brocade individual silk fiber',[(x,y,-.102),(x+.006*math.cos(a),y*1.25,-.127),(x+.011*math.cos(a),y*1.50,-.157-.005*math.sin(j*2.3))],.0018,silk,5)
 export('larry_jade_cloud_tag')

def spyglass():
 reset()
 leather=mat('Deep russet telescope scabbard',(.18,.074,.03),.78,pattern='leather')
 wood=mat('Red-brown rosewood tube',(.27,.103,.048),.53,pattern='bamboo',seed=22)
 brass=mat('Polished dock brass',(.58,.30,.068),.29,.87,'metal',seed=24)
 black=mat('Dark glass housing',(.045,.06,.065),.36,.40,'metal')
 lens=mat('Blue optical lens',(.04,.20,.27),.15,.21,'glaze')
 thread=mat('Buff saddle stitch',(.66,.42,.19),.72,pattern='cloth')
 # Longitudinal along original Godot forward Z (Blender Y); create every
 # coaxial tube and ring with smoothly curved, real mesh cross sections.
 def axis_loft(name,rows,m):
  o=loft(name,rows,m,40);o.rotation_euler=(pi/2,0,0);o.location=(.047,0,.012);return o
 axis_loft('Turned wood barrel',[(-.17,.040,0,0),(-.15,.053,0,0),(-.11,.057,0,0),(.084,.057,0,0),(.10,.048,0,0),(.12,.038,0,0)],wood)
 axis_loft('Brass telescoping inner section',[(.10,.039,0,0),(.112,.039,0,0),(.175,.030,0,0),(.21,.030,0,0)],brass)
 axis_loft('Rolled objective lip',[(-.195,.046,0,0),(-.192,.061,0,0),(-.165,.061,0,0),(-.156,.053,0,0)],brass)
 axis_loft('Raised aft eye cup',[(.196,.03,0,0),(.202,.041,0,0),(.227,.041,0,0),(.234,.032,0,0)],black)
 for y in [-.157,-.05,.047,.135]:
  torus('Chased brass band',(.047,y,.012),.052 if abs(y)<.1 else .042,.0055,brass,rot=(pi/2,0,0))
 # Native convex lens faces the spyglass end, no emission or gameplay optics.
 sphere('Convex tinted objective',(.047,.189,.012),(.045,.011,.045),lens,32,16)
 sphere('Protected ocular',(.047,-.224,.012),(.025,.009,.025),lens,28,16)
 # Slim leather cradle on top of Larry's real saddle; no invasive added rig.
 strap('Saddle clip cross strap',[(-.022,0.,-.07),(-.023,0,.012),(.004,0,.064),(.046,0,.072),(.088,0,.049),(.102,0,.012)],.047,leather)
 strap('Second tether strap',[(-.022,.11,-.07),(-.022,.11,.015),(.003,.11,.065),(.047,.11,.072),(.086,.11,.050)],.042,leather)
 for y in [-.022,.022,.09,.13]:
  for j in range(5):
   sphere('Small saddle stitching',(.034+.012*j,y,.066-.001*j*j),(.003,.002,.002),thread,10,6)
 for y in [0,.11]:torus('Saddle brass clip',(-.023,y,-.05),.019,.004,brass,rot=(0,pi/2,0),major=20)
 export('larry_cloud_dock_spyglass')
noodle_sling();jade_tag();spyglass()
