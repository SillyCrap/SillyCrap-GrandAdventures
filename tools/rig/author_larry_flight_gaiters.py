"""Original paired aviator gaiters, fitted to Larry's exact rest mesh. blender -b -P this.py -- <output root>."""
import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/larry_flight_gaiters_source/larry_cloud_dock_shearling_flight_gaiters_master.blend'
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
 base=np.clip(np.array(col)[None,None,:]*(1+.18*h[:,:,None])+.015*noise[:,:,None],0,1)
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
canvas=material("Weathered aviator teal canvas",(.17,.32,.36),.82,0.,'canvas',201)
fleece=material("Warm ivory shearling lining",(.78,.66,.47),.94,0.,'fleece',202)
leather=material("Russet flight leather",(.34,.18,.10),.71,0.,'leather',203)
brass=material("Brushed flight buckle brass",(.66,.45,.20),.41,.72,'metal',204)
thread=material("Golden topstitch thread",(.70,.50,.27),.85,0.,'canvas',205)
parts=[]
def loc(p):return Vector((p[0],-p[2],p[1]))
def pt(theta,y,rx,rz):return (math.cos(theta)*rx, y, math.sin(theta)*rz)
def mesh(name,verts,faces,mat,uvs=None):
 me=bpy.data.meshes.new(name);me.from_pydata([loc(p) for p in verts],[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 uv=me.uv_layers.new(name='UVMap')
 for poly in me.polygons:
  poly.use_smooth=True
  for li in poly.loop_indices:
   v=me.vertices[me.loops[li].vertex_index]
   uv.data[li].uv=(math.atan2(-v.co.y,v.co.x)/(2*math.pi)+.5,v.co.z/.08+.5)
 return o
def tube(name,pts,r,mat,cyclic=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=1;c.use_fill_caps=not cyclic
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*loc(co),1)
 sp.use_cyclic_u=cyclic;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def sleeve(name,profile,mat,fluff=0):
 # Profile is a closed cross-section spun into a hollow garment; no end cap under hoof.
 n=40;verts=[];faces=[]
 for yi,rx,rz in profile:
  for i in range(n):
   a=2*math.pi*i/n;w=1+fluff*(math.sin(a*11)+.65*math.sin(a*17+yi*50))
   verts.append(pt(a,yi,rx*w,rz*w))
 for j in range(len(profile)):
  n1=(j+1)%len(profile)
  for i in range(n):
   i1=(i+1)%n
   faces.append((j*n+i,n1*n+i,n1*n+i1,j*n+i1))
 o=mesh(name,verts,faces,mat)
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
 return o
def build(sign):
 global parts
 parts=[]
 # Exact left/right geometry differs 2mm. Garment length 72mm, upper/lower margin outside hoof/knee.
 rx=.047;rz=.053
 sleeve("Quilted hollow canvas gaiter", [(-.035,rx-.002,rz-.002),(-.029,rx,rz),(-.009,rx+.002,rz+.001),(.015,rx+.001,rz),(.028,rx-.001,rz-.001),(.025,rx-.007,rz-.007),(-.028,rx-.008,rz-.008)],canvas)
 sleeve("Rolled shearling boot top",[(.018,rx+.001,rz+.001),(.02,rx+.004,rz+.004),(.027,rx+.004,rz+.004),(.034,rx+.001,rz+.001),(.033,rx-.005,rz-.005),(.020,rx-.005,rz-.005)],fleece,.022)
 sleeve("Russet leather hem", [(-.035,rx-.001,rz),(-.031,rx+.003,rz+.003),(-.019,rx+.003,rz+.003),(-.017,rx-.001,rz-.001),(-.019,rx-.005,rz-.005),(-.033,rx-.005,rz-.005)],leather)
 # Raised diamond quilting on front/outside panels and contrasting stitch dashes.
 for yi in [-.012,.008]:
  for idx in range(8):
   a=idx*math.pi/4
   pts=[pt(a-.26,yi,rx+.002,rz+.002),pt(a,yi+.009,rx+.002,rz+.002),pt(a+.26,yi,rx+.002,rz+.002),pt(a,yi-.009,rx+.002,rz+.002),pt(a-.26,yi,rx+.002,rz+.002)]
   tube("Padded diamond canvas seam",pts,.0008,thread)
 for yi in [-.033,-.02]:
  for idx in range(24):
   a=idx*math.tau/24
   tube("Saddle stitched hem", [pt(a-.047,yi,rx+.0038,rz+.004),pt(a+.047,yi,rx+.0038,rz+.004)],.00075,thread)
 # Side buckle at each outside face. Signed opposite sides, never sticks between legs.
 xs=sign*(rx+.004)
 def p(y,z):return (xs,y,z)
 tube("Solid rectangular aviation buckle", [p(-.033,-.013),p(-.033,.013),p(-.016,.013),p(-.016,-.013)],.0023,brass,True)
 tube("Buckle center tongue",[p(-.032,0),p(-.017,0)],.0013,brass)
 tube("Short leather strap tongue",[(xs-sign*.003,-.025,-.019),(xs,-.025,-.014),(xs+sign*.001,-.025,.008)],.0025,leather)
 # Original feathered flight emblem on outer canvas panel, not a commercial logo.
 xs=sign*(rx+.004)
 tube("Flight feather stem",[(xs,-.009,-.019),(xs,.002,-.003),(xs,.015,.017)],.00115,brass)
 for t in range(3):
  yy=-.006+t*.008;zz=-.011+t*.009
  tube("Wing pin vane",[(xs,yy,zz),(xs,yy+.003,zz+.012),(xs,yy+.006,zz+.017)],.0010,brass)
 return list(parts)
centers=[(.156,-.775,.266),(-.157,-.775,.265)]
allparts=[]
for sign,center in zip([1,-1],centers):
 objects=build(sign)
 for o in objects:o.location+=loc(center)
 allparts.append(objects)
bpy.context.scene['hero_source']='Larry exact GLB blob 3dbefb8110b444f445e3a84041fe0ce721f129b8'
bpy.context.scene['fit_note']='FL_lower Vector3(.156,-.775,.266), FR_lower Vector3(-.157,-.775,.265); world-rest origin, feet slot'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
for objects,center,side in zip(allparts,centers,["left","right"]):
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.location-=loc(center);o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join();o=bpy.context.object;o.name="LarryShearlingFlightGaiter_"+side
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 p=dest/("larry_cloud_dock_shearling_flight_gaiter_"+side+".glb")
 bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
 print("FLIGHT GAITER",side,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
