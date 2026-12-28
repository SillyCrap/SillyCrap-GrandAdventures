"""Original concept-driven bronze vessel. Run blender -b -t 2 -P this.py -- output.glb."""
import bpy, math, sys
from mathutils import Vector
from math import pi,sin,cos
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,c,rough=.45):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True;p=m.node_tree.nodes.get("Principled BSDF");p.inputs['Base Color'].default_value=(*c,1);p.inputs['Metallic'].default_value=.8;p.inputs['Roughness'].default_value=rough;return m
bronze=mat("Patinated bronze",(.18,.135,.075));gold=mat("Worn gilt relief",(.53,.31,.085),.34);dark=mat("Deep patina",(.057,.078,.065),.66)
def finish(obj,m):
 obj.data.materials.append(m)
 for p in obj.data.polygons:p.use_smooth=True
 return obj
def lathe(name,profile,m,n=96):
 v=[(r*cos(a*2*pi/n),r*sin(a*2*pi/n),z) for r,z in profile for a in range(n)]
 f=[(i*n+a,i*n+(a+1)%n,(i+1)*n+(a+1)%n,(i+1)*n+a) for i in range(len(profile)-1) for a in range(n)]
 me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);return finish(o,m)
def sphere(name,pos,scale,m):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=pos);o=bpy.context.object;o.name=name;o.scale=scale;return finish(o,m)
def tube(name,p,r,m):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=4;c.bevel_depth=r;c.bevel_resolution=2;s=c.splines.new('NURBS');s.points.add(len(p)-1)
 for q,co in zip(s.points,p):q.co=(*co,1)
 s.order_u=min(3,len(p));s.use_endpoint_u=True;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);o.data.materials.append(m);return o
# Thick closed rim, open bowl and subtle lobed body.
lathe("Cast body",[(.05,.73),(.80,.73),(1.35,.83),(1.88,1.1),(2.17,1.52),(2.27,1.95),(2.22,2.34),(2.08,2.68),(2.02,2.87),(2.05,3.02),(2.28,3.11),(2.3,3.22),(2.12,3.28),(1.98,3.18),(1.91,2.91),(2.0,2.47),(2.09,1.96),(1.98,1.47),(1.58,1.05),(.05,.92)],bronze)
for z,r in [(1.08,1.91),(1.34,2.08),(2.57,2.13),(2.82,2.02),(3.13,2.29),(3.22,2.26)]:
 lathe("Cast collar",[(r-.04,z-.055),(r+.025,z-.045),(r+.058,z),(r+.025,z+.045),(r-.04,z+.055)],gold)
# Meander fret band, radial studs, embossed cloud curls.
for i in range(24):
 a=i*2*pi/24;radius=2.13
 def az(d,z,r=radius):return (r*cos(a+d),r*sin(a+d),z)
 tube("Thunder pattern",[az(-.105,2.78),az(-.105,2.61),az(.082,2.61),az(.082,2.73),az(-.045,2.73),az(-.045,2.67),az(.025,2.67)],.025,gold)
 sphere("Rim rivet",az(0,2.96,2.07),(.065,.065,.065),gold)
 for side in [-1,1]:
  pts=[]
  for j in range(20):
   t=j/19;ang=a+side*(.08+.09*t*sin(t*pi*2));z=1.46+.83*t;rad=2.26-.10*((z-1.92)/.5)**2
   pts.append((rad*cos(ang),rad*sin(ang),z))
  tube("Body cloud engraving",pts,.042,gold)
# 3 cast beast paws, curved handles, lion masks with eyebrows, nostrils and fangs around belly.
for i in range(3):
 a=2*pi*i/3+pi/2;rad=Vector((cos(a),sin(a),0));tan=Vector((-sin(a),cos(a),0))
 def p(r,t,z):return tuple(rad*r+tan*t+Vector((0,0,z)))
 tube("Curved cast leg",[p(1.32,0,1.27),p(1.61,0,.96),p(1.58,0,.61),p(1.43,0,.32),p(1.71,0,.12)],.23,bronze)
 sphere("Foot boss",p(1.72,0,.21),(.31,.31,.22),gold)
 for t in [-.14,0,.14]:sphere("Paw toe",p(1.91,t,.13),(.105,.105,.12),bronze)
 sphere("Beast mask",p(2.22,0,1.97),(.25,.25,.36),gold)
 for s in [-1,1]:
  sphere("Eye",p(2.43,s*.12,2.05),(.085,.085,.085),dark)
  tube("Brow",[p(2.46,s*.03,2.16),p(2.44,s*.13,2.22),p(2.27,s*.25,2.13),p(2.24,s*.27,2.01)],.065,bronze)
  tube("Horn",[p(2.23,s*.16,2.16),p(2.23,s*.27,2.36),p(2.18,s*.35,2.42)],.055,gold)
  tube("Fang",[p(2.43,s*.10,1.92),p(2.43,s*.11,1.77)],.04,dark)
 sphere("Nose",p(2.47,0,1.96),(.09,.09,.08),bronze)
for side in [-1,1]:
 p=[(side*2.05,0,2.58),(side*2.66,0,2.70),(side*2.77,0,3.34),(side*2.92,0,3.79),(side*2.65,0,3.97),(side*2.39,0,3.46),(side*2.27,0,3.19)]
 tube("Massive scroll handle",p,.195,bronze);tube("Gilt handle lip",[(x,y-.15,z) for x,y,z in p],.047,gold)
# Make all curves real glTF geometry.
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
# Join exact generated surfaces by material: three baked draw groups, no lost geometry.
for material in (bronze,gold,dark):
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH' and len(o.data.materials) and o.data.materials[0]==material]
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();bpy.context.object.name=material.name
bpy.ops.object.select_all(action='SELECT')
out=sys.argv[sys.argv.index('--')+1]
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB')
# Separate original ornate hand bell; this is the visible trial receipt, not a recipe unlock.
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
lathe("Handbell body",[(.38,0),(.44,.03),(.44,.08),(.34,.12),(.28,.25),(.24,.57),(.19,.68),(.11,.74),(.07,.74),(.08,.70),(.16,.63),(.19,.48),(.25,.20),(.32,.09),(.37,.04),(.38,0)],bronze)
for z,r in [(0.075,.44),(.33,.27),(.59,.23),(.68,.18)]:
 lathe("Gilt ring",[(r-.012,z-.02),(r+.018,z-.02),(r+.024,z+.012),(r-.01,z+.027)],gold)
for i in range(12):
 a=i*2*pi/12
 def az(t,z,r=.265):return (r*cos(a+t),r*sin(a+t),z)
 tube("Bell thunder band",[az(-.18,.32),az(-.18,.45),az(.13,.45),az(.13,.36),az(-.05,.36),az(-.05,.41)],.011,gold)
tube("Loop grip",[(0,0,.72),(.12,0,.79),(.15,0,.91),(.06,0,1.0),(-.06,0,1.0),(-.15,0,.91),(-.12,0,.79),(0,0,.72)],.047,gold)
sphere("Clapper",(0,0,-.015),(.085,.085,.11),gold)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.convert(target='MESH')
for material in (bronze,gold):
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH' and len(o.data.materials) and o.data.materials[0]==material]
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();bpy.context.object.name="Trial bell "+material.name
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=out.replace('reincarnation_cauldron','reincarnation_trial_bell'),export_format='GLB')
