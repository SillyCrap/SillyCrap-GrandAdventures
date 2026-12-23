"""Original historical-style game prop, open woven Chinese bamboo fish basket.
Actual geometry, not a woven texture masquerading as open basket. Based on
the historical Chinese exhibition descriptions of horizontal elliptical basket
and a funnel, with visual reference to Yin Kong heritage museum and Asian
Civilisations Museum. Not a museum replica or working fishing device.
Usage blender -b -t 2 --python build_bamboo_trap.py -- SOURCE_DIRECTORY.
"""
import bpy,math,random,sys
from mathutils import Vector
from pathlib import Path
P=Path(sys.argv[sys.argv.index('--')+1]);rng=random.Random(4927);pi=math.pi
bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new('Photographed split bamboo • CC0');mat.use_nodes=True
nodes=mat.node_tree.nodes;links=mat.node_tree.links;bs=nodes.get('Principled BSDF')
bs.inputs['Metallic'].default_value=0
def imgfile(name,colorspace):
 n=nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(P/name));n.image.colorspace_settings.name=colorspace;n.image.pack();n.extension='REPEAT';return n
col=imgfile('bamboo_trap_color.jpg','sRGB');nor=imgfile('bamboo_trap_normal.png','Non-Color');rough=imgfile('bamboo_trap_rough.jpg','Non-Color');norm=nodes.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.56
links.new(col.outputs['Color'],bs.inputs['Base Color']);links.new(nor.outputs['Color'],norm.inputs['Color']);links.new(norm.outputs['Normal'],bs.inputs['Normal']);links.new(rough.outputs['Color'],bs.inputs['Roughness'])
groups={}
# rounded rectangular profile, with visible broad flat bamboo faces and rounded edges
profile=[(-.88,-.5),(-.5,-1),(.5,-1),(.88,-.5),(.88,.5),(.5,1),(-.5,1),(-.88,.5)]
def group(name):
 return groups.setdefault(name,{'V':[],'F':[],'UV':[]})
def sweep(name,path,normal,width,thick,shade,closed=False,phase=None,shape=profile):
 g=group(name);points=[Vector(x) for x in path];normals=[Vector(x) for x in normal];n=len(points);k=len(shape);o=len(g['V'])
 uu=rng.random()*.4 if phase is None else phase;vv=(3-shade+.12+rng.random()*.52)/4;dist=[0.]
 for i in range(1,n):dist.append(dist[-1]+(points[i]-points[i-1]).length)
 total=dist[-1]+((points[0]-points[-1]).length if closed else 0)
 for i,p in enumerate(points):
  t=(points[(i+1)%n]-points[(i-1)%n] if closed else (points[min(n-1,i+1)]-points[max(0,i-1)])).normalized()
  side=t.cross(normals[i]).normalized();rad=side.cross(t).normalized()
  for j,(s,r) in enumerate(shape):
   g['V'].append(tuple(p+side*s*width*.5+rad*r*thick*.5))
 for i in range(n if closed else n-1):
  ni=(i+1)%n;u0=uu+dist[i]/.65;u1=uu+(total if ni==0 else dist[ni])/.65
  for j in range(k):
   nj=(j+1)%k;v0=vv+j/k*.045;v1=vv+(j+1)/k*.045
   # orientation verified by radial normal for tube path
   g['F'].append((o+i*k+j,o+ni*k+j,o+ni*k+nj,o+i*k+nj))
   g['UV'].append([(u0,v0),(u1,v0),(u1,v1),(u0,v1)])
 if not closed:
  g['F'].append(tuple(o+j for j in reversed(range(k))));g['UV'].append([(uu,vv+j/k*.045) for j in reversed(range(k))])
  g['F'].append(tuple(o+(n-1)*k+j for j in range(k)));g['UV'].append([(uu+total/.65,vv+j/k*.045) for j in range(k)])
def blend(a,b,t):return a+(b-a)*t
# variable ellipse profile with rounded shoulders, asymmetry deliberately subtle
Y0,Y1=-.53,.53;CY=.263
ribs=48;rings=35
def profile_at(y):
 marks=[(-.53,.181,.171),(-.39,.232,.218),(-.16,.258,.241),(.10,.265,.242),(.30,.239,.224),(.44,.192,.189),(.53,.146,.151)]
 for a,b in zip(marks,marks[1:]):
  if y<=b[0]+1e-8:
   t=max(0,min(1,(y-a[0])/(b[0]-a[0]))); t=t*t*(3-2*t)
   return blend(a[1],b[1],t),blend(a[2],b[2],t)
 return marks[-1][1:]
def xyz(y,theta,shift=0):
 rx,rz=profile_at(y);w=1+.013*math.cos(3*theta+2*y)+.008*math.sin(5*theta-4*y)
 return ((rx*w+shift)*math.cos(theta)+.006*math.sin(y*4),y,CY+(rz*w+shift)*math.sin(theta)+.003*math.sin(y*5))
def rad(theta):return (math.cos(theta),0,math.sin(theta))
# each axial reed bends over/under each transverse strip, keeping visible openings
for i in range(ribs):
 theta=2*pi*i/ribs;ys=[Y0+(Y1-Y0)*j/(2*(rings-1)) for j in range(2*(rings-1)+1)]
 path=[xyz(y,theta,.0033*math.cos(pi*(i+j/2))) for j,y in enumerate(ys)]
 shade=rng.choices([0,1,2],[.45,.45,.10])[0]
 sweep('Split_bamboo_longitudinals',path,[rad(theta)]*len(path),.0122+rng.uniform(-.0014,.0014),.0047,shade)
# true alternating width radial woven hoops; not solid wall or decal.
for j in range(rings):
 y=Y0+(Y1-Y0)*j/(rings-1);ts=[2*pi*i/(2*ribs) for i in range(2*ribs)]
 off=lambda i:-.0033*math.cos(pi*(j+i/2))
 path=[xyz(y+.0011*math.sin(t*3+j),t,off(i)) for i,t in enumerate(ts)]
 sweep('Interwoven_transverse_bamboo',path,[rad(t) for t in ts],.0128+rng.uniform(-.001,.001),.0042,rng.choices([0,1,2],[.28,.58,.14])[0],True)
# Reinforced lashings at the entrance, shoulder, and lid end.
for j,y in enumerate([-.53,-.51,-.46,-.30,.03,.32,.49,.53]):
 for off in [-.004,.004]:
  ts=[2*pi*i/144 for i in range(144)]
  sweep('Bound_rim_rattan_hoops',[xyz(y+off,t,.009) for t in ts],[rad(t) for t in ts],.0095,.0065,3,True)
# Visible recessed tapered funnel, mounted to front rim, small open throat.
fn=36;fy0=-.527;fy1=-.125
def funnel(y,t,off=0):
 s=(y-fy0)/(fy1-fy0);rx=.168*(1-s)+.044*s;rz=.157*(1-s)+.042*s
 return ((rx+off)*math.cos(t),y,CY+(rz+off)*math.sin(t)+.004*s)
for i in range(fn):
 t=2*pi*i/fn;ys=[fy0+(fy1-fy0)*j/18 for j in range(19)]
 path=[funnel(y,t,.0020*math.cos(pi*(i+j/2))) for j,y in enumerate(ys)]
 sweep('Inner_funnel_staves',path,[rad(t)]*len(path),.0094,.0039,rng.choice([0,1]))
for j in range(10):
 y=fy0+(fy1-fy0)*j/9;ts=[2*pi*i/(2*fn) for i in range(2*fn)]
 sweep('Funnel_cross_bindings',[funnel(y,t,-.0020*math.cos(pi*(j+i/2))) for i,t in enumerate(ts)],[rad(t) for t in ts],.006,.0035,1,True)
for yy in [fy0,fy1]:
 ts=[2*pi*i/112 for i in range(112)]
 sweep('Funnel_throat_rim',[funnel(yy,t,.0035) for t in ts],[rad(t) for t in ts],.008,.004,3,True)
# Removable woven elliptical tail lid; grid lies in X/Z, truly crossed reeds.
ly=.540;rx=.154;rz=.158;step=.017
for j in range(-8,9):
 z=j*step;half=rx*math.sqrt(max(.001,1-(z/rz)**2));n=max(3,int(half*2/.007))
 pts=[];ns=[]
 for i in range(n+1):
  x=-half+2*half*i/n
  y=ly+.0025*math.cos(pi*(x/step+j))
  pts.append((x,y,CY+z));ns.append((0,1,0))
 sweep('Rear_lid_warp',pts,ns,.0125,.003,1)
for j in range(-8,9):
 x=j*step;half=rz*math.sqrt(max(.001,1-(x/rx)**2));n=max(3,int(half*2/.007))
 pts=[];ns=[]
 for i in range(n+1):
  z=-half+2*half*i/n
  y=ly-.0025*math.cos(pi*(z/step+j))
  pts.append((x,y,CY+z));ns.append((0,1,0))
 sweep('Rear_lid_weft',pts,ns,.0125,.003,0)
for k in range(2):
 ts=[2*pi*i/120 for i in range(120)]
 sweep('Rear_lid_bound_edge',[(rx*math.cos(t),ly+.0067*k,CY+rz*math.sin(t)) for t in ts],[(0,1,0)]*len(ts),.0105,.006,3,True)
# Rattan carrying loop and lid latch flexibly attached rather than invented metalware.
for k in [-.005,.005]:
 ts=[pi*i/40 for i in range(41)]
 path=[(.007+k,-.10+.16*math.cos(t),.492+.115*math.sin(t)) for t in ts]
 sweep('Woven_carrying_loop',path,[(1,0,0)]*len(ts),.0085,.007,3)
for sign in [-1,1]:
 ts=[2*pi*i/56 for i in range(56)]
 path=[(sign*.10+.012*math.cos(t),.527+.013*math.sin(t),CY+.114) for t in ts]
 sweep('Lid_tie_loops',path,[(0,0,1)]*len(ts),.006,.006,3,True)
# build actual distinct editable mesh groups; set correct face normals, UV loops.
from mathutils import Vector
from collections import Counter
zmin=min(v[2] for g in groups.values() for v in g['V'])
for name,g in groups.items():
 V=[(x,y,z-zmin) for x,y,z in g['V']]
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(V,[],g['F']);mesh.update()
 obj=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(obj);obj.data.materials.append(mat)
 uv=mesh.uv_layers.new(name='Bamboo fibre UV')
 for poly,coords in zip(mesh.polygons,g['UV']):
  for k,(u,v) in zip(poly.loop_indices,coords):uv.data[k].uv=(u,v)
  poly.use_smooth=True
 # force outward normal consistency separately per closed component
 bpy.context.view_layer.objects.active=obj;obj.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');obj.select_set(False)
 # smooth body of each strand, retain closed end faces.
 print(name,len(mesh.vertices),len(mesh.polygons),flush=True)
bpy.ops.object.select_all(action='SELECT')
bpy.context.preferences.filepaths.save_version=0;bpy.ops.wm.save_as_mainfile(filepath=str(P/'bamboo_fishing_trap.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(P/'bamboo_fishing_trap.glb'),export_format='GLB',export_texcoords=True,export_normals=True,export_materials='EXPORT',use_selection=True)
print('COMPONENTS',len(groups), 'triangles',sum(sum(len(q)-2 for q in g['F']) for g in groups.values()))
