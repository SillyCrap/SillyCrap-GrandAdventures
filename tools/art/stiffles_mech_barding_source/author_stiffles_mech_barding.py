"""Original cosmetic Storm-Ram Mech Barding, fitted to current Stiffles source rest axes.
Run Blender -b --python author_stiffles_mech_barding.py -- OUTPUT_DIRECTORY
Two independent hard shell sections; no rig, mechanical attack or gameplay changes.
"""
import bpy, math, sys
import numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index('--')+1]).resolve();out.mkdir(parents=True,exist_ok=True)
NAME='stiffles_wind_bell_storm_ram_barding'

# Authored original procedural painted-metal maps; no external model or brand mark.
def img(name,rgb,kind):
 n=192;Y,X=np.mgrid[:n,:n].astype('float32')/n
 scratch=np.sin(2*pi*(24*Y+X*2))*.5+np.sin(2*pi*(51*Y-X))*.25
 rng=np.random.default_rng(1701);noise=rng.uniform(-1,1,(n,n)).astype('float32')
 a=np.ones((n,n,4),dtype='float32')
 if kind=='color':a[:,:,:3]=np.clip(np.array(rgb)[None,None,:]*(1+.035*scratch[:,:,None]+.035*noise[:,:,None]),0,1)
 elif kind=='rough':a[:,:,:3]=np.clip(.38+.07*scratch[:,:,None]+.04*noise[:,:,None],0,1)
 else:a[:,:,0]=.5+.014*np.cos(2*pi*24*X);a[:,:,1]=.5+.055*np.cos(2*pi*51*Y);a[:,:,2]=.999
 im=bpy.data.images.new(name,width=n,height=n,alpha=True)
 if kind!='color':im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(a.flatten());im.pack();return im

def mat(name,rgb,rough,metal=0,mapped=False,emission=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
 n=m.node_tree.nodes;p=n.get('Principled BSDF');p.inputs['Base Color'].default_value=(*rgb,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if emission:p.inputs['Emission Color'].default_value=(*rgb,1);p.inputs['Emission Strength'].default_value=emission
 if mapped:
  for k in ['color','rough','normal']:
   t=n.new('ShaderNodeTexImage');t.image=img(name+' '+k,rgb,k)
   if k=='normal':
    nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.5;m.node_tree.links.new(t.outputs['Color'],nm.inputs['Color']);m.node_tree.links.new(nm.outputs['Normal'],p.inputs['Normal'])
   else:m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color' if k=='color' else 'Roughness'])
 return m

def mesh(name,vs,fs,m,bevel=.0):
 d=bpy.data.meshes.new(name);d.from_pydata(vs,[],fs);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.data.materials.append(m)
 uv=d.uv_layers.new(name='ArmorFinish')
 for p in d.polygons:
  for i,li in enumerate(p.loop_indices):
   uv.data[li].uv=((0,0),(1,0),(1,1),(0,1),(0.5,0.8),(0.2,0.7))[i%6]
 if bevel:
  mod=o.modifiers.new('Machined edge radius','BEVEL');mod.width=bevel;mod.segments=2
  mod=o.modifiers.new('Machined flat normals','WEIGHTED_NORMAL')
 return o

def B(p,origin):
 return Vector((p[0]-origin[0],-(p[2]-origin[2]),p[1]-origin[1]))

def polyplate(name,pts,m,origin,thick=.017,bevel=.004):
 p=[B(v,origin) for v in pts]
 c=sum(p,Vector())/len(p)
 normal=(p[1]-p[0]).cross(p[2]-p[0]).normalized()
 # orient outward/up from animal rest model centre
 outward=Vector((c.x,0,max(c.z,.02)))
 if normal.dot(outward)<0:normal=-normal;p.reverse()
 v=[tuple(v+normal*thick) for v in p]+[tuple(v) for v in p]
 n=len(p);f=[tuple(range(n)),tuple(reversed(range(n,n*2)))]
 for i in range(n):j=(i+1)%n;f.append((i+n,j+n,j,i))
 return mesh(name,v,f,m,bevel),normal

def lerp(a,b,t): return tuple((1-t)*a[i]+t*b[i] for i in range(3))
def scale_poly(pts,s):
 c=tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))
 return [lerp(c,p,s) for p in pts]
def move_world(pts,x=0,y=0,z=0):return [(p[0]+x,p[1]+y,p[2]+z) for p in pts]
def lift_poly(pts,amt):
 c=sum((Vector(p) for p in pts),Vector())/len(pts)
 # outward radial in authored Y-up cross section
 q=Vector((c.x,max(c.y+.10,.06),0)).normalized()*amt
 return [tuple(Vector(p)+q) for p in pts]

def tube(name,pts,r,m,origin,res=8):
 P=[B(v,origin) for v in pts];v=[];f=[]
 for i,p in enumerate(P):
  tangent=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized()
  ref=Vector((0,0,1)) if abs(tangent.z)<.9 else Vector((1,0,0))
  u=tangent.cross(ref).normalized();w=tangent.cross(u).normalized()
  v.extend(tuple(p+r*(cos(2*pi*j/res)*u+sin(2*pi*j/res)*w)) for j in range(res))
 for i in range(len(P)-1):
  for j in range(res):q=(j+1)%res;f.append((i*res+j,i*res+q,(i+1)*res+q,(i+1)*res+j))
 f.extend([tuple(reversed(range(res))),tuple(range((len(P)-1)*res,len(P)*res))])
 return mesh(name,v,f,m)

def rivet(name,world,r,m,origin):
 p=B(world,origin)
 outward=Vector((p.x,0,max(.07,p.z))).normalized()
 bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=r,depth=.006,location=p+outward*.003)
 o=bpy.context.object;o.name=name;o.rotation_mode='QUATERNION';o.rotation_quaternion=outward.to_track_quat('Z','Y');o.data.materials.append(m)
 return o

def section(spec,label):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 ivory=mat('Ivory powdercoat with brushed edge wear',(.77,.75,.63),.43,.36,True)
 gun=mat('Blued gunmetal chassis',(.065,.09,.115),.4,.82,True)
 red=mat('Vermilion armor enamel',(.53,.045,.027),.38,.35,True)
 bronze=mat('Aged machined warm brass',(.59,.32,.07),.37,.84)
 cyan=mat('Jade coolant sight glass',(.04,.56,.49),.26,.35,False,.10)
 rubber=mat('Charcoal resilient saddle liner',(.035,.042,.045),.89)
 origin=spec['origin']
 # 7 rails over each measured torso cross-section. No belly plate; exposed real legs and fur.
 rows=[]
 for z,width,top,low in spec['rows']:
  rows.append([(-width,low,z),(-width*.93,top*.28,z),(-width*.58,top*.83+.025,z),(-.085,top+.026,z),(width*.78+.039,-.055,z),(width*.94+.039,-.083,z),(width+.042,-.125,z),(width+.040,-.150,z)])
  if label=='haunch':
   rows[-1][2]=(-width*.89,top*.60+.016,z)
   rows[-1][3]=(-max(width*.73,.156),top*.72+.025,z)
 for i in range(len(rows)-1):
  for j in [0,1,2,4,5,6]:
   ps=[rows[i][j],rows[i][j+1],rows[i+1][j+1],rows[i+1][j]]
   polyplate('Angular chassis panel',ps,gun,origin,.012,.003)
 # layered face panels: larger oblique ivory plates over base with individual dark borders and strong panel lines.
 for i in range(len(rows)-1):
  for j in [0,1,2,4,5,6]:
   ps=[rows[i][j],rows[i][j+1],rows[i+1][j+1],rows[i+1][j]]
   ps=lift_poly(scale_poly(ps,.83),.014)
   panelmat=red if j in (2,4) and i==0 else ivory
   polyplate('Raised armored shell '+str(i)+'-'+str(j),ps,panelmat,origin,.019,.005)
   # Subtle manufactured seam fasteners, only outer panels.
   if j in (0,2,4,6):
    for edge in [0,2]:
     q=lerp(ps[edge],ps[(edge+1)%4],.18)
     q=lift_poly([q],.022)[0]
     rivet('Hex service bolt',q,.009,bronze,origin)
 # Central dorsal raised retention fin is a blunt low spine cover; not a cannon.
 a=spec['rows'][0];b=spec['rows'][-1];z0=a[0]+.022;z1=b[0]-.022
 # row convention always rear->front (increasing z). Keep low apex.
 spine=[(-.130,a[2]+.048,z0),(-.086,a[2]+.048,z0),(-.086,b[2]+.046,z1),(-.133,b[2]+.046,z1)]
 if label=='shoulder': polyplate('Central segmented spine guard',spine,gun,origin,.025,.006)
 for k in range(3) if label=='shoulder' else []:
  z=z0+(z1-z0)*(.22+.27*k);y=(a[2]+(b[2]-a[2])*((z-z0)/(z1-z0)))+.082
  polyplate('Jade dorsal status inlay',[(-.122,y,z-.009),(-.092,y,z-.009),(-.092,y,z+.008),(-.122,y,z+.008)],cyan,origin,.005,.003)
 # Substantial flank cheek plates cover upper ribs with distinctive chamfered triangular armored silhouette.
 for sign in (-1,1):
  rear=spec['flank']
  x,yy,z=rear
  if sign==1: yy=-.125;x+=.027
  ps=[(sign*(x-.035),yy+.075,z-.076),(sign*x,yy+.038,z-.105),(sign*(x+.018),yy-.012,z-.067),(sign*(x+.013),yy-.024,z+.055),(sign*(x-.017),yy+.018,z+.084),(sign*(x-.048),yy+.063,z+.056)]
  # All flank plate hull above ordinary fore/hind limbs; lower edge remains above waist prop.
  polyplate('Beveled six-sided rib guard '+str(sign),ps,gun,origin,.018,.006)
  p2=lift_poly(scale_poly(ps,.83),.023)
  polyplate('Faceted ivory armor cheek',p2,ivory,origin,.022,.006)
  # Crimson three-panel chevron and recessed-looking rectangular vent under hood.
  # Detailed surfaces sit on upper outer shell, continuous side silhouette.
  xm=sign*(x+.043)
  for zz in [-.032,0,.032]:
   v=[(xm,yy+.034,z+zz-.011),(xm,yy+.052,z+zz-.019),(xm,yy+.052,z+zz-.005),(xm,yy+.034,z+zz+.004)]
   polyplate('Diagonal non-weapon cooling louver',v,gun,origin,.005,.002)
   tube('Jade recessed vent stripe',[(xm+sign*.007,yy+.037,z+zz-.006),(xm+sign*.007,yy+.048,z+zz-.012)],.0027,cyan,origin)
  tube('Vermilion mechanical cheek sweep',[(sign*(x+.046),yy-.006,z-.046),(sign*(x+.055),yy-.006,z-.012),(sign*(x+.041),yy+.014,z+.054)],.008,red,origin,8)
  for zz in [-.066,.066]:rivet('Side plate fastener',(sign*(x+.049),yy+.004,z+zz),.009,bronze,origin)
 # Dark soft binding flange running along lower lateral strip, not a dangling strap.
 for sign in [-1]:
  points=[(sign*(row[1]-.005),row[3]+.006 if sign<0 else -.155,row[0]) for row in spec['rows']]
  tube('Dark saddle liner hem',points,.008,rubber,origin,8)
 # Clearly visible padded harness brackets: flexible dark saddle web against fur,
 # underneath solid plates, off the bell's corridor. Broad copper buckles make
 # the costume read as strapped-on pieces rather than unsupported props.
 bw=.205 if label=='shoulder' else .271
 zc= -.25 if label=='shoulder' else -.54
 w=.247 if label=='shoulder' else .286
 for sign in [-1,1]:
  zc= -.25 if label=='shoulder' else (-.651 if sign<0 else -.54)
  # Four contour stations in source model axes; left high plate has a longer visible strap.
  wb=.246 if label=='haunch' and sign<0 else w
  bb=.212 if label=='haunch' and sign<0 else bw
  rail=[(sign*(wb+.013),-.025 if sign<0 else -.135,zc),
        (sign*(bb+.024),-.117 if sign<0 else -.181,zc),
        (sign*(bb+.011),-.215,zc),
        (sign*(bb-.007),-.267,zc)]
  # Webbing is the flexible contact layer; visible red piping outside each edge.
  for ii in range(len(rail)-1):
   a,b=rail[ii],rail[ii+1]
   ps=[(a[0],a[1],a[2]-.038),(a[0],a[1],a[2]+.038),(b[0],b[1],b[2]+.038),(b[0],b[1],b[2]-.038)]
   polyplate('Padded flexible saddle bracket',ps,rubber,origin,.012,.006)
  for offs in [-.034,.034]:
   tube('Copper-red harness edge',[(x+sign*.006,y,z+offs) for x,y,z in rail],.0045,red,origin,8)
  h=rail[1]
  # Bronze non-projectile buckle encloses harness, not an oversized weapon.
  xx=h[0]+sign*.015;yy=h[1];zz=h[2]
  tube('Rounded bronze harness buckle',[(xx,yy-.025,zz-.034),(xx,yy-.025,zz+.034),(xx,yy+.024,zz+.034),(xx,yy+.024,zz-.034),(xx,yy-.025,zz-.034)],.0058,bronze,origin,8)
  tube('Bronze harness buckle crossbar',[(xx,yy,zz-.034),(xx,yy,zz+.034)],.0042,bronze,origin,8)
 bpy.ops.wm.save_as_mainfile(filepath=str(out/(NAME+'_'+label+'_master.blend')))
 # Apply modifiers to intentionally separate editable plates, then batch static shell.
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:
  bpy.context.view_layer.objects.active=o
  o.select_set(True)
  for mod in list(o.modifiers):
   bpy.ops.object.modifier_apply(modifier=mod.name)
  o.select_set(False)
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object;o.name=NAME+'_'+label
 bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 bpy.ops.export_scene.gltf(filepath=str(out/(NAME+'_'+label+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
 print('AUTHORED',label,'faces',len(o.data.polygons))

# Chest and hips mount separate so articulated quadruped remains free to bend in two directions.
section({'origin':(0,.10,-.225),'rows':[(-.35,.235,.136,-.026),(-.285,.247,.172,-.022),(-.215,.245,.205,-.013),(-.145,.215,.224,.014)],'flank':(.244,.015,-.247)},'shoulder')
section({'origin':(0,.057,-.55),'rows':[(-.705,.19,.108,-.004),(-.625,.269,.145,-.025),(-.535,.286,.165,-.028),(-.417,.269,.163,-.024)],'flank':(.273,.009,-.555)},'haunch')
