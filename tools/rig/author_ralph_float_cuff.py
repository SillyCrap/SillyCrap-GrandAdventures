import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Matrix,Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/ralph_float_cuff_source/ralph_cloud_dock_fishing_float_cuff_master.blend'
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

canvas=material("Weathered dock teal woven wrist strap",(.16,.36,.37),.78,0.,'stitch',71)
ivory=material("Salt-weathered cream fishing float paint",(.86,.77,.56),.56,0.,'rubber',72)
red=material("Buoy orange-red lacquer",(.73,.23,.11),.42,0.,'rubber',73)
brass=material("Dulled brass clasp and beads",(.64,.43,.21),.38,.75,'metal',74)
parts=[]
# Build ring in orthogonal wrist axis. Godot rest-model directions -> Blender.
axis=Vector((-.30,-.50,.80)).normalized();u=Vector((-.936,0.,-.351)).normalized()
u=(u-axis*u.dot(axis)).normalized();v=axis.cross(u).normalized()
# Anchor world at exposed gesture wrist, not finger or in-pocket hand.
center=Vector((-.300,-.110,.645));shift=v*.013+u*.002
def xyz(x,y,z):return shift+u*x+v*y+axis*z
def mesh(name,verts,faces,mat,uvs=None):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 if uvs:
  uv=me.uv_layers.new(name='UVMap')
  for p in me.polygons:
   for li in p.loop_indices:uv.data[li].uv=uvs[(p.index,me.loops[li].vertex_index)]
 for p in me.polygons:p.use_smooth=True
 return o
def ring(name,rx,ry,half,thick,mat,t=0):
 n=32;vertices=[];faces=[];uv={}
 for k in range(n):
  a=2*math.pi*k/n
  # Contour wraps the measured tapered posterior wrist rather than leaving a round gap.
  factor=1.-.28*max(0.,math.cos(a+math.pi/3))**4
  for r,z in [(0,-half),(.001,-half+.002),(.001,half-.002),(0,half),(-thick,half),(-thick,-half)]:
   vertices.append(xyz((rx*factor+r)*math.cos(a),(ry*factor+r)*math.sin(a),z+t))
 for k in range(n):
  for j in range(6):
   q=(k*6+j,k*6+(j+1)%6,((k+1)%n)*6+(j+1)%6,((k+1)%n)*6+j);faces.append(q)
   for f,idx in enumerate(q):uv[(len(faces)-1,idx)]=((k+(1 if f>1 else 0))/n,(j+(1 if f in (1,2) else 0))/6)
 return mesh(name,vertices,faces,mat,uv)
ring("Rounded woven wrist cuff",.043,.052,.013,.005,canvas)
ring("Ivory stitched cuff piping proximal",.044,.053,.0015,.002,ivory,-.010)
ring("Ivory stitched cuff piping distal",.044,.053,.0015,.002,ivory,.010)
def sph(name,loc,scale,mat,ax=axis):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=loc)
 o=bpy.context.object;o.name=name;o.scale=scale;o.rotation_mode='QUATERNION';o.rotation_quaternion=ax.to_track_quat('Z','Y');bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(mat)
 for p in o.data.polygons:p.use_smooth=True
 parts.append(o);return o
# decorative bobber secured on the external side, flush clasp and no dangling hook
# Outer u is mostly negative X of visible hand. Compact enough for pocket motion.
fbase=xyz(.042,.007,0)
sph("Brass riveted fixture",fbase,(.015,.014,.012),brass)
floatpos=xyz(.055,.007,-.003)
sph("Painted vintage cream float body",floatpos,(.019,.019,.035),ivory)
sph("Vermilion raised float cap",floatpos+axis*.014,(.0195,.0195,.019),red)
sph("Brass float eye cap",floatpos+axis*.035,(.006,.006,.006),brass)
sph("Tiny sealed bobber base",floatpos-axis*.033,(.006,.006,.008),brass)
for zz in [-.009,.009]:sph("Cuff clasp brass rivet",xyz(.037,-.015,zz),(.004,.004,.004),brass)
for o in parts:o.location+=center
bpy.context.scene['fit_model']='ralph.glb 9a41d55eb76d0580077f69d1ef5d8f096fae80e7'
bpy.context.scene['fit_wrist']='wrist.L Vector3(-.300,.645,.110)'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.location-=center;o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join()
o=bpy.context.object;o.name='RalphEmergencyFishingFloatCuff';bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
p=dest/'ralph_cloud_dock_fishing_float_cuff.glb'
bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print('RALPH CUFF',len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
