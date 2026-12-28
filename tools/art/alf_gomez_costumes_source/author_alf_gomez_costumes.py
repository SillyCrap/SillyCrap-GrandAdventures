"""Original decorative accessory masters for exact Alf/Gomez native model mounts.
Run: blender -b --python author_lantern_jade_dock_cosmetics.py -- OUTPUT_DIRECTORY
Blender +Z up, -Y forward. Mesh component origins are Godot rest-model mount
points; no character model, skin, pose, rig or body physics is edited.
All image maps are original material-directed procedural paintings.
"""
import bpy, math, sys
from mathutils import Vector, Matrix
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

def box(name,loc,half,m,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=2,location=loc);o=bpy.context.object;o.name=name;o.scale=half
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(m);v=o.modifiers.new('Rounded material edge','BEVEL');v.width=bevel;v.segments=3
 bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def side_profile(name,outline,x1,x2,m):
 vs=[(x,y,z) for x in (x1,x2) for y,z in outline];n=len(outline)
 faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 ys=[p[0] for p in outline];zs=[p[1] for p in outline]
 uvp=[((y-min(ys))/(max(ys)-min(ys)),(z-min(zs))/(max(zs)-min(zs))) for y,z in outline]
 uv=[list(reversed(uvp)),uvp]+[[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)] for i in range(n)]
 o=mesh(name,vs,faces,m,uv);bpy.context.view_layer.objects.active=o
 v=o.modifiers.new('Hand rounded edge','BEVEL');v.width=.003;v.segments=3;bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def scale_all(f):
 for o in bpy.context.scene.objects:
  if o.type=="MESH":
   o.location*=f;o.scale*=f

def festival_quilt():
 reset()
 # Distinct muted handwoven patchwork from individually colored cloth panels.
 colors=[(.11,.31,.29),(.59,.34,.09),(.30,.13,.25),(.48,.11,.08),(.68,.54,.30)]
 mats=[mat('Festival woven panel '+str(i),c,.88,pattern='cloth',seed=10+i*7) for i,c in enumerate(colors)]
 lining=mat('Rust bottom quilt backing',(.28,.08,.035),.94,pattern='cloth')
 binding=mat('Warm oatmeal stitched border',(.77,.55,.31),.87,pattern='cloth')
 fringe=mat('Red muted festival tassel',(.43,.09,.06),.85,pattern='cloth',seed=27)
 # Rest-model shape across rear rump, centered y=.52,z=-.24.
 # Slight asymmetric corrugation, curved draping and actual edge thickness.
 nx,ny=24,16
 def surface(u,v):
  # x across body; positive Blender y aft. Front leaves saddle/pack exposed;
  # rear is tapered short of tail base.
  y=-.020+.139*v
  width=.175*(1-.22*v)+.010*math.sin(math.pi*v)
  x=u*width
  z=.053-.139*(abs(u)**2.8)-.030*v+.005*math.sin(4*math.pi*u+v*3)*math.sin(math.pi*v)
  y+=.010*(abs(u)**1.7)*math.sin(2*math.pi*v+.7*u)
  return (x,y,z)
 vs=[];faces=[];uv=[];mi=[]
 for i in range(ny+1):
  for j in range(nx+1):vs.append(surface(j/nx*2-1,i/ny))
 for i in range(ny):
  for j in range(nx):
   a=i*(nx+1)+j;faces.append((a,a+1,a+nx+2,a+nx+1));uv.append([(j/nx,i/ny),((j+1)/nx,i/ny),((j+1)/nx,(i+1)/ny),(j/nx,(i+1)/ny)])
   # Quilt squares, two diagonal panels per motif; no baked generic prop.
   mi.append((j//4+2*(i//4)+(1 if (i//4)%2 else 0))%len(mats))
 o=mesh('Curved patchwork festival rump blanket',vs,faces,mats[0],uv)
 for m in mats[1:]:o.data.materials.append(m)
 o.data.materials.append(lining)
 for p,k in zip(o.data.polygons,mi):p.material_index=k
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Actual padded woven backing shell','SOLIDIFY');mod.thickness=.007;mod.material_offset=len(mats);bpy.ops.object.modifier_apply(modifier=mod.name)
 # Quilt seam threads across patch borders with restrained geometric relief.
 for j in range(0,nx+1,4):
  u=j/nx*2-1;pts=[]
  for i in range(ny+1):
   x,y,z=surface(u,i/ny);pts.append((x,y,z+.004))
  tube('Fine quilt vertical seam',pts,.0018,binding,6)
 for i in range(0,ny+1,4):
  v=i/ny;pts=[]
  for j in range(nx+1):
   x,y,z=surface(j/nx*2-1,v);pts.append((x,y,z+.004))
  tube('Fine quilt transverse seam',pts,.0018,binding,6)
 for side in [-1,1]:
  pts=[surface(side,i/ny) for i in range(ny+1)]
  tube('Hand hemmed blanket side piping',pts,.004,binding,8)
  for j in range(9):
   x,y,z=surface(side,(j+.5)/9)
   tube('Short woven side fringe',[(x,y,z),(x+.007*side,y,z-.016),(x+.009*side,y+.003*math.sin(j),z-.026)],.003,fringe,6)
 for v in [0,1]:
  tube('Hand hemmed blanket transverse edge',[surface(j/nx*2-1,v) for j in range(nx+1)],.004,binding,8)
 # Two small leather loops physically attach beneath the front edge, keeping
 # blanket away from original guitar sling and rear tail.
 leather=mat('Soft old saddle edge ties',(.24,.088,.039),.79,pattern='leather')
 for side in [-1,1]:
  x,y,z=surface(side*.84,0)
  tube('Festival blanket saddle tie',[(x,y,z),(x+.008*side,y-.018,z-.023),(x-.015*side,y-.024,z-.045)],.006,leather,8)
 export('alf_spires_festival_quilt')
def paw_gaiter(side):
 reset()
 cloth=mat('Sled-dog faded olive wool',(.24,.29,.16),.9,pattern='cloth',seed=16)
 denim=mat('Old indigo mismatched cloth patch',(.12,.20,.30),.87,pattern='cloth',seed=8)
 red=mat('Worn burgundy patch',(.37,.10,.077),.89,pattern='cloth',seed=21)
 cream=mat('Oat blanket stitches edging',(.66,.49,.27),.94,pattern='cloth')
 brass=mat('Scratched small brass fastener',(.51,.29,.08),.54,.58,'metal')
 # Open paw gaiters; silhouette above the actual sole with visible toes.
 if side=='left':
  rows=[(-.035,.064,.073,0,-.031),(-.012,.060,.065,0,-.017),(.020,.049,.052,.007,.005),(.041,.035,.035,.016,.012)]
 else:
  rows=[(-.035,.072,.070,.033,-.027),(-.012,.065,.059,.017,-.012),(.020,.048,.047,.004,.006),(.041,.035,.035,.006,.014)]
 n=32;vs=[];faces=[];uv=[]
 for z,rx,ry,dx,dy in rows:
  for j in range(n):
   a=j*2*pi/n;vs.append((dx+rx*math.cos(a),dy+ry*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/3),((j+1)/n,i/3),((j+1)/n,(i+1)/3),(j/n,(i+1)/3)])
 o=mesh('Patched open-toe gaiter padded sleeve',vs,faces,cloth,uv);bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Real rough wool shell thickness','SOLIDIFY');mod.thickness=.004;bpy.ops.object.modifier_apply(modifier=mod.name)
 # Different colors per leg, actual rough-edged sewn patch mesh.
 outer=-1 if side=='left' else 1
 for i in [0,3]:
  z,rx,ry,dx,dy=rows[i]
  tube('Frayed wrapped binding',[(dx+rx*math.cos(2*pi*j/n),dy+ry*math.sin(2*pi*j/n),z) for j in range(n+1)],.0047,cream,8)
 pts=[]
 for i,(z,rx,ry,dx,dy) in enumerate(rows):
  pts.append((dx+outer*(rx+.003),dy,z))
 tube('Stitched old side seam',pts,.0027,cream,8)
 # Plaid colored patch with irregular corners follows outer circumference.
 for k,(cy,zlo,zhi,m) in enumerate([(-.15,-.020,.017,denim),(.018,.018,.039,red)]):
  # shell side should track local row interpolation vs rigid flat plaque.
  vs2=[]
  for iz,z in enumerate([zlo,(zlo+zhi)/2,zhi]):
   t=(z+.035)/.076;row_index=min(2,int(t*3));f=t*3-row_index;a=rows[row_index];b=rows[row_index+1]
   rx=a[1]*(1-f)+b[1]*f;ry=a[2]*(1-f)+b[2]*f;dx=a[3]*(1-f)+b[3]*f;dy=a[4]*(1-f)+b[4]*f
   for j in range(7):
    q=-.37+.74*j/6+cy*5
    vs2.append((dx+outer*(rx+.003)*math.cos(q),dy+(ry+.003)*math.sin(q),z+.0015*math.sin(j*2.1+iz)))
  fs=[];u=[]
  for i in range(2):
   for j in range(6):
    a=i*7+j;fs.append((a,a+1,a+8,a+7));u.append([(j/6,i/2),((j+1)/6,i/2),((j+1)/6,(i+1)/2),(j/6,(i+1)/2)])
  patch=mesh('Visible mismatched rectangular wool patch '+str(k),vs2,fs,m,u);bpy.context.view_layer.objects.active=patch
  q=patch.modifiers.new('Actual patch thickness','SOLIDIFY');q.thickness=.002;bpy.ops.object.modifier_apply(modifier=q.name)
  for iz in [0,2]:
   tube('Short darning thread patch edge',[vs2[iz*7+j] for j in range(7)],.0015,cream,6)
 # A tiny brass clasp on rear ankle, no active hardware.
 x,y,z=pts[-1]
 torus('Old gaiter brass clasp',(x,y+.016,z-.004),.007,.0021,brass,rot=(0,pi/2,0),major=16)
 export('gomez_jade_paw_gaiter_'+side)
festival_quilt();paw_gaiter('left');paw_gaiter('right')
