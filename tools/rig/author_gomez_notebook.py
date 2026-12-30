import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Matrix,Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/gomez_notebook_source/gomez_spires_evidence_notebook_master.blend'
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


leather=material("Weathered moss-ink leather cover",(.17,.27,.24),.75,0.,'stitch',82)
paper=material("Warm stacked evidence-paper pages",(.80,.74,.55),.87,0.,'grip',83)
tan=material("Tobacco brown sleeve strap",(.39,.24,.13),.81,0.,'stitch',84)
brass=material("Antique brass evidence clasp",(.66,.46,.21),.42,.7,'metal',85)
wood=material("Ochre pencil and blunt body",(.69,.43,.16),.63,0.,'rubber',86)
ink=material("Graphite worn tip",(.105,.12,.11),.77,0.,'rubber',87)
parts=[]
# GLB coordinate orientation transformed to Blender, book face outside right sleeve.
normal=Vector((.82,-.56,.12)).normalized();up=Vector((0.,0.,1.));up=(up-normal*up.dot(normal)).normalized();right=up.cross(normal).normalized()
basis=Matrix((right,up,normal)).transposed().to_4x4()
center=Vector((.337,-.079,.505))
def loc(x,y,z):return right*x+up*y+normal*z
def box(name,xyz,dims,mat,bevel=.002):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc(*xyz))
 o=bpy.context.object;o.name=name;o.rotation_mode='QUATERNION';o.rotation_quaternion=basis.to_quaternion();o.scale=dims
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  m=o.modifiers.new('Soft worn edges','BEVEL');m.width=bevel;m.segments=3;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=m.name)
 o.data.materials.append(mat);parts.append(o);return o
def tube(name,xyz,r,mat,closed=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=1;c.use_fill_caps=not closed
 sp=c.splines.new('POLY');sp.points.add(len(xyz)-1)
 for p,co in zip(sp.points,xyz):p.co=(*loc(*co),1)
 sp.use_cyclic_u=closed;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def bead(name,xyz,rad,mat):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=loc(*xyz));o=bpy.context.object;o.name=name;o.scale=rad;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(mat);parts.append(o);return o
# Compact backed book: low-profile outer sleeve clip, no gripping or blade.
box("Leather sleeve backing clip",(.0,.0,-.006),(.076,.097,.008),tan,.006)
# Side loops curve toward original sleeve; not floating rings around entire arm.
for y in [-.024,.021]:
 tube("Curved leather sleeve clip loop", [(-.047,y,-.020),(-.040,y,-.011),(-.032,y,-.007),(.032,y,-.007),(.043,y,-.013),(.048,y,-.024)],.0047,tan)
box("Back leather cover",(-.005,0,.001),(.073,.092,.006),leather,.003)
box("Bound rectangular page block",(-.003,0,.007),(.065,.083,.012),paper,.002)
box("Front embossed closed cover",(-.005,0,.014),(.073,.092,.0055),leather,.003)
box("Rounded stitched spine strip",(-.0385,0,.007),(.008,.087,.017),leather,.003)
# Fine page grooves, cover inset seam, raised little brass magnifier medallion.
for y in [-.034,-.025,-.016,-.007,.002,.011,.020,.029,.038]:
 tube("Short visible page rule",[(.032,y,.002),(.032,y,.012)],.00045,tan)
tube("Embossed border",[(-.031,-.038,.018),(.024,-.038,.018),(.024,.038,.018),(-.031,.038,.018)],.0011,tan,True)
for i in range(10):
 y=-.035+i*.0077
 tube("Decorative saddle stitch "+str(i),[(-.034,y,.0185),(-.030,y+.002,.0185)],.0007,paper)
# Pin badge shape: circular magnifying glass, clearly detective mark rather than weapon.
pts=[(-.008+.011*math.cos(2*math.pi*i/24),.010+.011*math.sin(2*math.pi*i/24),.0195) for i in range(24)]
tube("Brass raised magnifier symbol",pts,.0019,brass,True)
tube("Magnifier badge tiny handle",[(.000,.001,.0197),(.010,-.012,.0197)],.0022,brass)
# Slim elastic closure and genuine tiny pencil clipped to outer book edge.
box("Transverse elastic closure",(-.004,-.025,.018),(.069,.007,.004),tan,.001)
for s in [-1,1]:bead("Small brass clip rivet",(s*.033,-.026,.020),(.003,.003,.002),brass)
tube("Tiny blunt ochre pencil",[(.039,-.031,.009),(.039,.035,.009)],.0037,wood)
tube("Unsharpened graphite tip",[(.039,.035,.009),(.039,.039,.009)],.0024,ink)
tube("Pencil brass keeper",[(.035,-.010,.012),(.039,-.011,.014),(.043,-.010,.012)],.002,brass)
tube("Pencil brass keeper second",[(.035,.016,.012),(.039,.015,.014),(.043,.016,.012)],.002,brass)
for o in parts:
 o.location*=.84;o.scale*=.84;o.location+=center
bpy.context.scene['fit_model']='gomez.glb exact 078df06011b56dbcce0129ce4eaa53e37e9df506'
bpy.context.scene['fit_forearm']='forearm.R Vector3(.337,.505,.079)'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.location-=center;o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;o.name='GomezPocketEvidenceNotebook'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
p=dest/'gomez_spires_evidence_notebook.glb'
bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print('GOMEZ NOTEBOOK',len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
