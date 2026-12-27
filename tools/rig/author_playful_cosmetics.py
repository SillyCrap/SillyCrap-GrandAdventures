"""Repeatable original cosmetic modelling in Blender.
Usage: blender -b --python author_playful_cosmetics.py -- /absolute/output/cosmetics
Blender Z-up / -Y forward; glTF exporter converts to Godot Y-up / +Z forward.
All item origins are rest-model attachment locations, not bone-local axes.
No existing hero model, rig, import cache or source is modified.
"""
import bpy, math, sys, os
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
def balloon():
 reset()
 crimson=material('Glossy lacquer-red latex',(.68,.046,.043),.24,0,.45)
 red=material('Warm red panel seams',(.38,.019,.021),.34,.0)
 cream=material('Honey silk stamped snowflake',(.94,.73,.29),.42,.12)
 gold=material('Brushed antique champagne brass',(.79,.42,.10),.32,.72)
 silk=material('Braided ivory tether',(.86,.78,.59),.72,.05)
 green=material('Deep pine tassel',(.025,.20,.15),.52,.0)
 # Slight asymmetric pear balloon, 32 smooth longitudinal panels subtly inflated.
 rings=[(.05,.075,.800,.014,.014,0),(.075,.075,.822,.043,.039,0),(.10,.076,.861,.108,.097,0),(.119,.078,.925,.196,.175,0),(.125,.078,1.02,.253,.224,0),(.123,.076,1.13,.273,.244,0),(.118,.072,1.24,.252,.228,0),(.112,.068,1.33,.201,.181,0),(.107,.065,1.39,.122,.113,0),(.104,.064,1.42,.035,.033,0),(.104,.064,1.425,.004,.004,0)]
 body=loft('Inflated Crimson Lantern',rings,crimson,n=48)
 # Fine gold snowflake-inspired warm star on the front; baked into the shiny surface as shallow linework.
 # Parametrize each decoration directly on the front-facing ellipsoid; all original ornament.
 def pos(u,v):
  z=1.14+v; x=.123+u; rad=.244*math.sqrt(max(0.01,1-(u/.275)**2-((z-1.13)/.296)**2))
  return (x,.075-rad-.003,z)
 for i in range(6):
  a=i*pi/3; d=Vector((cos(a),sin(a)));coords=[pos(*(d*k)) for k in (0,.045,.09,.137)]
  mesh_tube('Gold foil star ray %d'%i,coords,.0045,cream,8)
  for sign in (-1,1):
   end=d*.089+Vector((cos(a+sign*2*pi/3),sin(a+sign*2*pi/3)))*.032
   mesh_tube('Branch %d %d'%(i,sign),[pos(*(d*.089)),pos(*end)],.0035,cream,8)
 smooth_sphere('Foil centre',pos(0,0),(.014,.006,.014),gold,20,12)
 for a in range(8):
  ang=pi*a/4
  for z,rx,ry,cx,cy in [(1.025,.254,.225,.125,.078),(1.235,.255,.23,.118,.072)]:
   p=(cx+rx*cos(ang),cy+ry*sin(ang),z)
   smooth_sphere('Tiny gold rim foil',p,(.012,.012,.012),cream,12,8)
 # narrow pleated neck and tied knot.
 loft('Balloon neck',[(.055,.075,.765,.016,.014,0),(.054,.075,.784,.027,.020,0),(.05,.075,.800,.019,.017,0)],red,40)
 torus('Twisted neck tie',(.054,.075,.78),.022,.005,gold)
 mesh_tube('Tether natural S curve',[(.0,0,0),(.010,-.012,.10),(.039,-.016,.23),(.061,.008,.37),(.067,.041,.50),(.047,.057,.63),(.055,.075,.779)],.0062,silk,12)
 # Two short internal tether fibres at collar, brass harness eye and bow.
 torus('Harness anchor eye',(0,0,.007),.027,.008,gold,rot=(pi/2,0,0))
 for s in (-1,1):
  pts=[(0,0,.017),(s*.034,.012,.025),(s*.044,.021,.056),(s*.023,.003,.058),(0,0,.021)]
  mesh_tube('Braided knot loop',pts,.007,green,10)
  mesh_tube('Bunting end',[(0,0,.018),(s*.026,.025,-.001),(s*.04,.026,-.02)],.009,green,10)
 export('lantern_party_balloon')
def helmet():
 reset()
 navy=material('Deep midnight blue enamel',(.025,.092,.22),.27,.25,.40)
 gold=material('Brushed antique pilot brass',(.68,.39,.105),.31,.76)
 offwhite=material('Warm ivory finial paint',(.93,.87,.63),.34,.08)
 teal=material('Jade aviation accent',(.025,.39,.36),.32,.38)
 dark=material('Soft dark leather padding',(.039,.022,.014),.75)
 # Crown derived from measured Walter source head silhouette. Hollow open bottom, not solid cap cavity.
 cx,cy= -.005,-.089
 profile=[(cx,cy,.884,.198,.183,0),(cx,cy,.906,.213,.198,0),(cx,cy,.949,.215,.202,0),(cx,cy,.985,.205,.19,0),(cx,cy,1.018,.188,.171,0),(cx,cy,1.052,.152,.137,0),(cx,cy,1.076,.106,.094,0),(cx,cy,1.088,.055,.049,0),(cx,cy,1.092,.006,.006,0)]
 crown=loft('Cloud Courier domed flight shell',profile,navy,48,False)
 # open lower lip wall with internal edge; separate leather gasket fits below shell and leaves face unobstructed.
 oval_tube('Rolled padded flight rim',cx,cy,.896,.200,.186,.013,dark)
 oval_tube('Brass rim trim',cx,cy,.914,.214,.198,.0065,gold)
 oval_tube('Jade racing stripe',cx,cy,.948,.216,.201,.004,teal)
 # gold riveted detail around shell sides.
 for i in range(12):
  a=2*pi*i/12
  x=cx+.209*cos(a);y=cy+.197*sin(a);z=.929
  smooth_sphere('Hardware rivet %02d'%i,(x,y,z),(.008,.008,.007),gold,10,6)
 # warm decorative medallion on forehead (not eye-area).
 med=(cx,cy-.201,.969)
 smooth_sphere('Pilot medallion',med,(.048,.008,.035),gold)
 smooth_sphere('Jade enamel medallion', (med[0],med[1]-.008,med[2]),(.037,.004,.025),teal)
 # tiny brass wing relief. Kept above eyebrow line.
 mesh_tube('Pilot emblem left wing',[(cx,med[1]-.01,.967),(cx-.022,med[1]-.008,.977),(cx-.031,med[1]-.007,.984)],.0038,offwhite)
 mesh_tube('Pilot emblem right wing',[(cx,med[1]-.01,.967),(cx+.022,med[1]-.008,.977),(cx+.031,med[1]-.007,.984)],.0038,offwhite)
 # ridiculous tiny top propeller rooted in dome, all one wearable asset. Original curved blades.
 cylinder('Propeller crown brass hub seat',(cx,cy,1.10),.042,.027,gold)
 cylinder('Propeller axle',(cx,cy,1.137),.014,.063,gold)
 smooth_sphere('Ivory hub',(cx,cy,1.17),(.044,.044,.026),offwhite)
 for angle in (0,pi):
  # closed aerofoil-like elongated ellipsoid with slight pitch; color tip.
  c=Vector((cx,cy,1.163))+Vector((cos(angle),sin(angle),0))*.103
  blade=smooth_sphere('Comical ivory rotor blade',c,(.097,.028,.011),offwhite,24,10);blade.rotation_euler=(.13,0,angle)
  c2=Vector((cx,cy,1.164))+Vector((cos(angle),sin(angle),0))*.184
  tip=smooth_sphere('Jade propeller tip',c2,(.020,.023,.010),teal,16,8);tip.rotation_euler.z=angle
 smooth_sphere('Propeller button',(cx,cy,1.184),(.021,.021,.013),gold,16,8)
 export('walter_cloud_helmet',(0,0,.66),rotor_pivot=(cx,cy,1.163))
def boot(side):
 reset()
 yellow=material('Bog butter-yellow premium rain rubber',(.89,.58,.035),.33,.02,.31)
 dark=material('Wet deep olive-green rubber soles',(.035,.145,.083),.59,.02,.12)
 green=material('Jade green rim rubber',(.049,.31,.148),.46,.02,.20)
 cream=material('Warm guide-stripe',(.95,.82,.38),.43,.07,.10)
 metal=material('Small antique brass air-valve cap',(.73,.43,.13),.38,.65,.1)
 # Actual Ralph legs are asymmetric. Their existing webbed feet turn opposing directions.
 # Loft fits lower weighted foot silhouette and rounded protective cuff. Sole remains at rest ground.
 if side=='left':
  anchor=(-.16,-.02,.04);a=-.22
  rows=[(-.19,.082,.001,.122,.105,a),(-.19,.082,.008,.133,.115,a),(-.19,.088,.019,.132,.115,a),(-.187,.095,.032,.125,.114,a),(-.183,.116,.050,.112,.116,a),(-.167,.158,.077,.098,.137,a),(-.147,.19,.103,.069,.115,a),(-.144,.194,.127,.063,.105,a),(-.143,.183,.150,.060,.080,a),(-.14,.178,.157,.059,.075,a)]
 else:
  anchor=(.16,-.02,.04);a=-.36
  rows=[(.242,-.091,.001,.136,.148,a),(.245,-.093,.008,.145,.157,a),(.245,-.093,.021,.146,.160,a),(.245,-.097,.037,.142,.159,a),(.249,-.102,.06,.146,.161,a),(.249,-.105,.093,.146,.163,a),(.247,-.107,.125,.148,.164,a),(.243,-.103,.146,.144,.158,a),(.22,-.064,.156,.116,.128,a),(.190,-.029,.169,.075,.091,a),(.175,-.019,.176,.064,.075,a)]
 # smooth rubber envelope, separate sturdy patterned sole and rolled lip, hollow cuff.
 sole=loft('Cushioned squeaker outsole',rows[0:4],dark,40)
 body=loft('Glossy webbed-frog overshoe',rows[2:],yellow,48,False)
 cx,cy,z,rx,ry,ang=rows[-1]
 oval_tube('Rolled soft green cuff',cx,cy,z,rx,ry,.010,green,ang)
 cx,cy,z,rx,ry,ang=rows[3]
 oval_tube('Contrasting molded welting',cx,cy,z,rx,ry,.006,green,ang)
 # little rectangular-looking rounded tread bumps on sidewall; ground remains above zero.
 cx,cy,z,rx,ry,ang=rows[1]
 for i in range(16):
  a0=2*pi*i/16; x=rx*cos(a0);y=ry*sin(a0)
  x1=cx+x*cos(ang)-y*sin(ang);y1=cy+x*sin(ang)+y*cos(ang)
  p=smooth_sphere('Grippy rubber tread rib %02d'%i,(x1,y1,.012),(.016,.008,.010),green,8,6)
  p.rotation_euler.z=a0+ang+pi/2
 # Tiny front-top air squeaker, no audio embedded in glTF.
 cx,cy,z,rx,ry,ang=rows[4]
 toe_y=cy-ry*.62 if side=='right' else cy-ry*.62
 smooth_sphere('Visible circular squeaker bulb',(cx,toe_y,z+.015),(.043,.039,.017),green,16,8)
 smooth_sphere('Little yellow squeaker cap',(cx,toe_y,z+.027),(.030,.027,.012),cream,16,8)
 torus('Squeaker brass air valve',(cx,toe_y,z+.038),.010,.004,metal)
 # Distinct playful flower/silly squeak dots near toe.
 for j in [-1,1]:
  smooth_sphere('Squeak accent', (cx+j*.051,toe_y+.012,z+.010),(.009,.009,.005),cream,10,6)
 export('ralph_squeak_boot_'+side,anchor)
if __name__=='__main__':
 balloon();helmet();boot('left');boot('right')
