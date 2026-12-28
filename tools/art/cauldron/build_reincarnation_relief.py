"""Original additional dragon/demon bronze bas-relief. Unchanged existing vessel."""
import bpy,sys,math
from mathutils import Vector
from math import sin,cos,pi
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,c,rough):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=.78;p.inputs['Roughness'].default_value=rough;return m
gold=mat('Gilt sculpted relief',(.38,.20,.047),.42);bronze=mat('Patinated inset',(.11,.075,.036),.59);eye=mat('Amber inset',(.7,.31,.035),.30)
def ell(name,p,s,m):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=p);o=bpy.context.object;o.name=name;o.scale=s;o.data.materials.append(m)
 for f in o.data.polygons:f.use_smooth=True
 return o
def pipe(name,pts,r,m):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=4;c.bevel_depth=r;c.bevel_resolution=2;s=c.splines.new('NURBS');s.points.add(len(pts)-1)
 for pt,p in zip(s.points,pts):pt.co=(*p,1)
 s.order_u=min(3,len(pts));s.use_endpoint_u=True;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.data.materials.append(m)
for i in range(3):
 a=pi/2+2*pi*i/3
 rad=Vector((cos(a),sin(a),0));tan=Vector((-sin(a),cos(a),0))
 def p(r,t,z):return tuple(rad*r+tan*t+Vector((0,0,z)))
 # broad cheek/forehead and muzzle remain low-relief on the cauldron shell.
 ell('Dragon forehead',p(2.30,0,2.10),(.22,.22,.22),gold)
 ell('Open recessed mouth',p(2.36,0,1.77),(.15,.15,.20),bronze)
 ell('Nose bridge',p(2.46,0,1.96),(.15,.15,.12),gold)
 for side in [-1,1]:
  s=side
  ell('Deep eye socket',p(2.43,s*.14,2.10),(.105,.105,.10),bronze)
  ell('Inset amber eye',p(2.51,s*.14,2.10),(.064,.064,.052),eye)
  pipe('Arch brows',[p(2.48,s*.025,2.15),p(2.50,s*.12,2.23),p(2.42,s*.27,2.20),p(2.36,s*.36,2.04)],.065,gold)
  pipe('Curled horn',[p(2.32,s*.17,2.22),p(2.31,s*.25,2.39),p(2.27,s*.40,2.44),p(2.25,s*.47,2.35)],.065,gold)
  pipe('Cheek jaw crest',[p(2.32,s*.31,2.08),p(2.42,s*.30,1.94),p(2.42,s*.23,1.76),p(2.36,s*.18,1.65),p(2.32,s*.05,1.59)],.067,gold)
  ell('Nostril',p(2.57,s*.065,1.95),(.042,.042,.042),bronze)
  pipe('Long curled whisker',[p(2.46,s*.16,1.95),p(2.39,s*.34,1.99),p(2.28,s*.56,1.91),p(2.24,s*.72,1.77),p(2.27,s*.66,1.69)],.035,gold)
  for j in range(3):
   x=s*(.05+.06*j);pipe('Ivory-style cast fang',[p(2.48,x,1.87),p(2.48,x,1.76-.015*j)],.023,gold)
  for j in range(6):
   t=s*(.34+.075*j);z=1.69+.05*j
   pipe('Layered cheek scale',[p(2.27,t-.03,z),p(2.30,t,z+.07),p(2.27,t+.035,z)],.023,gold)
 for j in range(5):
  pipe('Mane notch',[p(2.27,-.22+.11*j,2.29),p(2.31,-.22+.11*j,2.40),p(2.25,-.22+.11*j,2.47)],.028,gold)
 # arm-length cloud scrolls and relief scales across curved body between masks.
 for side in [-1,1]:
  for j in range(3):
   theta=a+side*(.39+.19*j)
   points=[]
   for k in range(17):
    t=k/16;angle=theta+side*.10*sin(t*pi*1.6);z=1.38+.80*t
    r=2.29-.13*((z-1.92)/.52)**2
    points.append((r*cos(angle),r*sin(angle),z))
   pipe('Cloud tendril',points,.04,gold)
   for k in range(4):
    z=1.46+.16*k;an=theta+side*.055*sin(k*1.5);r=2.26-.10*((z-1.92)/.5)**2
    ell('Cast cloud scale',(r*cos(an),r*sin(an),z),(.044,.044,.055),bronze)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
for m in [gold,bronze,eye]:
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.data.materials[0]==m]
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();bpy.context.object.name=m.name
bpy.ops.object.select_all(action='SELECT');bpy.ops.export_scene.gltf(filepath=sys.argv[sys.argv.index('--')+1],export_format='GLB')
