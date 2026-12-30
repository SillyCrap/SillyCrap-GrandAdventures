import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Matrix,Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/chef_takeout_pack_source/chef_lantern_emergency_takeout_pack_master.blend'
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
 if kind=='rubber':h=.28*noise+.27*np.sin(2*np.pi*23*u)*np.sin(2*np.pi*21*v)
 elif kind=='grip':h=.32*np.sin(2*np.pi*18*u)+.20*np.sin(2*np.pi*8*v)+.16*noise
 elif kind=='stitch':h=.50*np.sin(2*np.pi*27*u)*np.sin(2*np.pi*22*v)+.16*noise
 else:h=.26*np.sin(2*np.pi*19*v)+.19*noise
 base=np.clip(np.array(col)[None,None,:]*(1+.10*h[:,:,None])+.012*noise[:,:,None],0,1)
 dx=-.20*(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1));dy=-.20*(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))
 norm=np.dstack([dx,dy,np.ones_like(dx)]);norm/=np.linalg.norm(norm,axis=2,keepdims=True);norm=norm*.5+.5
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*col,1)
 ns=m.node_tree.nodes;links=m.node_tree.links;bs=ns.get("Principled BSDF");bs.inputs['Metallic'].default_value=metal
 for k,im in [('Albedo',image(name+' Albedo',base)),('Roughness',image(name+' Roughness',np.clip(rough+.09*h,.02,.95),True)),('Normal',image(name+' Normal',norm,True))]:
  t=ns.new('ShaderNodeTexImage');t.image=im;t.name=k
  if k=='Albedo':links.new(t.outputs['Color'],bs.inputs['Base Color'])
  elif k=='Roughness':links.new(t.outputs['Color'],bs.inputs['Roughness'])
  else:
   nm=ns.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.8;links.new(t.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m



paper=material("Warm greaseproof folded paper carton",(.81,.72,.48),.87,0.,'stitch',101)
red=material("Chili-red printed stripe ink",(.65,.21,.13),.77,0.,'rubber',102)
teal=material("Dark sage woven harness",(.19,.36,.30),.84,0.,'stitch',103)
ink=material("Dark printed noodle and receipt lettering",(.16,.13,.11),.85,0.,'rubber',104)
receipt=material("Pale curled receipt paper",(.91,.85,.67),.91,0.,'stitch',105)
parts=[]
# Godot back -Z -> Blender positive Y. Authored mount is the front of back box.
center=Vector((.055,.185,.470))
def loc(x,y,z):return Vector((x,z,y))
def box(name,xyz,dims,mat,bevel=.002):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc(*xyz));o=bpy.context.object;o.name=name;o.scale=(dims[0],dims[2],dims[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  m=o.modifiers.new('Fold edge','BEVEL');m.width=bevel;m.segments=2;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=m.name)
 o.data.materials.append(mat);parts.append(o);return o
def tube(name,pts,r,mat,closed=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=1;c.use_fill_caps=not closed
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*loc(*co),1)
 sp.use_cyclic_u=closed;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def mesh(name,verts,faces,mat):
 me=bpy.data.meshes.new(name);me.from_pydata([loc(*p) for p in verts],[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 uv=me.uv_layers.new(name='UVMap')
 for p in me.polygons:
  for i,li in enumerate(p.loop_indices):uv.data[li].uv=((i%2),i//2)
 return o
# Carton cross-section tapers at base and folded top, depth sits just off coat.
verts=[(-.060,-.055,-.026),(.060,-.055,-.026),(.060,-.055,.037),(-.060,-.055,.037),(-.074,.050,-.033),(.074,.050,-.033),(.074,.050,.058),(-.074,.050,.058)]
mesh("Tapered folded takeout carton",verts,[(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],paper)
# Distinct folded flaps and locking tabs on top.
mesh("Folded takeout front closure", [(-.073,.051,.059),(.073,.051,.059),(.042,.076,.014),(-.042,.076,.014)],[(0,1,2,3)],paper)
mesh("Folded opposite closure", [(-.073,.051,-.034),(.073,.051,-.034),(.042,.076,.012),(-.042,.076,.012)],[(0,3,2,1)],paper)
mesh("Triangle right gusset",[(.074,.050,-.034),(.074,.050,.059),(.042,.077,.013)],[(0,1,2)],red)
mesh("Triangle left gusset",[(-.074,.050,-.034),(-.042,.077,.013),(-.074,.050,.059)],[(0,1,2)],red)
box("Fold and locking flap", (0,.078,.013),(.083,.008,.015),paper,.002)
# Greaseproof printed stripes and noodles icon following front plane.
for y in [-.040,.034]:
 tube("Printed chili border",[(-.062,y,.042+(y+.055)*.19),(.062,y,.042+(y+.055)*.19)],.0026,red)
# Raised friendly noodle bowl as embossed decorative motif, no commercial logos.
z=.061
tube("Printed noodle bowl",[(-.035,.004,z),(-.028,-.013,z),(-.018,-.020,z),(.018,-.020,z),(.028,-.013,z),(.035,.004,z),(-.035,.004,z)],.0024,red)
for x in [-.017,0.,.017]:
 tube("Steaming noodle curl",[(x+.004*math.sin(i*math.pi/3),.008+.020*i/6,z) for i in range(7)],.0017,red)
# Webbing harness rests on coat and embraces both sides of carton; no torso-crossing protrusions.
box("Back contact strap pad", (0,-.004,-.037),(.119,.100,.014),teal,.004)
for x in [-.049,.049]:
 tube("Canvas carton harness strip",[(x,-.053,-.035),(x,-.059,.012),(x,-.055,.041),(x,.045,.061),(x,.061,.031),(x,.052,-.032)],.0047,teal)
# Twisted cord handle, restrained and attached to top rather than floating.
tube("Sage folded carrying handle",[(-.025,.077,.015),(-.020,.098,.014),(-.009,.106,.015),(.010,.106,.015),(.021,.098,.014),(.025,.077,.015)],.0034,teal)
# Curled receipt peeking through lid on one side.
v=[]
for k in range(8):
 y=.074+.010*k;zz=.014+.020*math.sin(k/7*math.pi*.68)
 v.extend([(.032,y,zz),(.053,y,zz)])
mesh("Folded curling receipt",v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(7)],receipt)
for k in range(2,6):
 y=.074+.010*k;zz=.015+.020*math.sin(k/7*math.pi*.68)
 tube("Receipt printed item rule",[(.035,y,zz),(.049,y,zz)],.0008,ink)
for o in parts:o.location+=center
bpy.context.scene['fit_model']='cat_frantic.glb exact 9bc453625f877f30099ed202eea0196bfa880440'
bpy.context.scene['fit_chest']='chest Vector3(.055,.470,-.185)'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.location-=center;o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;o.name='ChefEmergencyTakeoutPack'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
p=dest/'chef_lantern_emergency_takeout_pack.glb';bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print('CHEF TAKEOUT PACK',len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
