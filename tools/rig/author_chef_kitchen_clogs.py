# -*- coding: utf-8 -*-
"""Original Kitchen Crash Clogs pair, Blender 4.3+.
blender -b --python author_chef_kitchen_clogs.py -- <stage-root>
Each independently measured foot has open front and side-only rubber grip.
No material or geometry under the actual planted paw. Editable paired master;
runtime GLBs in fitted rest-model axes about their own foot anchors.
"""
import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Matrix,Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/chef_kitchen_clogs_source/chef_jade_kitchen_clogs_master.blend'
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
red=material("Sauce-red molded kitchen rubber",(.67,.21,.145),.68,0.,'rubber',61)
sage=material("Sage molded kitchen rubber",(.23,.47,.34),.68,0.,'rubber',62)
dark=material("Charcoal side grip rubber",(.12,.135,.12),.82,0.,'grip',63)
ivory=material("Ivory apron trim",(.83,.72,.48),.78,0.,'stitch',64)
brass=material("Brass novelty cook-clog fasteners",(.70,.45,.18),.34,.8,'metal',65)
parts=[]
def pt(u,f,z):return (u,-f,z-.040)
def mesh(name,vs,fs,mat,uvs=None):
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 if uvs:
  layer=me.uv_layers.new(name='UVMap')
  for p in me.polygons:
   for li in p.loop_indices:
    layer.data[li].uv=uvs[(p.index,me.loops[li].vertex_index)]
 return o
def tube(name,pts,r,mat,closed=False,res=1):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=res;c.use_fill_caps=not closed
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*co,1)
 sp.use_cyclic_u=closed
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o)
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def bead(name,pos,scale,mat):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=pos)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for p in o.data.polygons:p.use_smooth=True
 o.data.materials.append(mat);parts.append(o);return o
def rounded_strip(name,path,mat):
 # path left front -> heel -> right front; cross-section molded side wall
 # rests well above planted toe/pad. No bottom connecting left/right walls.
 vs=[];fs=[];uv={}
 for j,(u,f,hi) in enumerate(path):
  a=Vector(path[max(0,j-1)][:2]);b=Vector(path[min(len(path)-1,j+1)][:2]);t=(b-a).normalized();n=Vector((-t.y,t.x))
  # inside toward foot; smooth lip shape at each section
  for off,z in [(-.004,.031),(-.007,.039),(-.007,hi-.003),(-.002,hi),(.005,hi-.002),(.007,.039),(.003,.031)]:
   vs.append(pt(u+n.x*off,f+n.y*off,z))
 for j in range(len(path)-1):
  for k in range(7):
   face=(7*j+k,7*j+(k+1)%7,7*(j+1)+(k+1)%7,7*(j+1)+k);fs.append(face)
   for li,idx in enumerate(face):uv[(len(fs)-1,idx)]=(idx//7/(len(path)-1),(k+(1 if li in [1,2] else 0))/7)
 fs+=[tuple(range(6,-1,-1)),tuple((len(path)-1)*7+k for k in range(7))]
 for i in range(len(fs)-2,len(fs)):
  for j,idx in enumerate(fs[i]):uv[(i,idx)]=(j/6,.5)
 o=mesh(name,vs,fs,mat,uv)
 for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
 # Narrow grip stripe and stitched pale rolled edge follow continuous curve.
 outer=[]
 for j,(u,f,hi) in enumerate(path):
  a=Vector(path[max(0,j-1)][:2]);b=Vector(path[min(len(path)-1,j+1)][:2]);t=(b-a).normalized();n=Vector((-t.y,t.x))
  outer.append((u-n.x*.007,f-n.y*.007,hi))
 tube(name+' dark raised grip side seam',[pt(u,f,.037) for u,f,z in outer],.004,dark)
 tube(name+' ivory rolled lip',[pt(u,f,hi-.004) for u,f,hi in outer],.0024,ivory)
 # Molded side grips, not floor/tread or additional contact.
 for j in range(1,len(outer)-1):
  u,f,z=outer[j]
  if z>.051:
   tube(name+' small raised side rib '+str(j),[pt(u,f,.033),pt(u,f,z-.011)],.003,dark)
def arch(name,profile,f,w,mat):
 # Two narrow arch bridges leave a genuine open vent gap and exposed toe;
 # each bridge clears its asymmetric weighted source upper paw.
 verts=[];faces=[];uv={}
 for x,z in profile:
  verts += [pt(x,f-w/2,z),pt(x,f+w/2,z),pt(x,f+w/2,z-.006),pt(x,f-w/2,z-.006)]
 for j in range(len(profile)-1):
  for k in range(4):
   face=(4*j+k,4*j+(k+1)%4,4*(j+1)+(k+1)%4,4*(j+1)+k);faces.append(face)
   for v,idx in enumerate(face):uv[(len(faces)-1,idx)]=(idx//4/(len(profile)-1),(k+(1 if v in [1,2] else 0))/4)
 faces+=[(3,2,1,0),tuple((len(profile)-1)*4+i for i in range(4))]
 for i in range(len(faces)-2,len(faces)):
  for j,idx in enumerate(faces[i]):uv[(i,idx)]=(j/3,.5)
 o=mesh(name,verts,faces,mat,uv)
 for p in o.data.polygons:p.use_smooth=len(p.vertices)==4
 tube(name+' cream seam',[pt(x,f+w*.40,z+.001) for x,z in profile],.0019,ivory)
 # tiny brass fasteners along the side, not added soles.
 for k in [0,-1]:
  x,z=profile[k];bead(name+' rivet '+str(k),pt(x,f,z+.002),(.006,.006,.0035),brass)
# Native weighted source measured independently. Right paw is sideways
# (+X in world), and its heel, width, instep and toe are not a mirrored left.
spec={
'L':{
 'mat':red,'angle':0.,'anchor':(-.106,-.042,.040),
 'rail':[(-.063,.046,.044),(-.066,.033,.058),(-.066,.012,.065),(-.065,-.012,.068),(-.065,-.038,.070),(-.061,-.062,.073),(-.051,-.083,.068),(-.030,-.094,.066),(.003,-.089,.067),(.025,-.074,.068),(.041,-.053,.070),(.047,-.028,.068),(.056,-.006,.064),(.063,.015,.059),(.069,.039,.050),(.066,.046,.043)],
 'arch':[(-.067,.066),(-.062,.113),(-.045,.118),(-.025,.103),(-.004,.092),(.019,.092),(.041,.100),(.059,.084),(.065,.060)]
},
'R':{
 'mat':sage,'angle':math.pi/2,'anchor':(.165,.025,.040),
 'rail':[(-.088,.045,.042),(-.098,.021,.058),(-.095,-.003,.065),(-.076,-.022,.068),(-.047,-.043,.070),(-.030,-.063,.073),(-.018,-.080,.069),(.012,-.091,.067),(.046,-.085,.067),(.072,-.073,.070),(.093,-.053,.070),(.099,-.033,.066),(.093,-.012,.064),(.083,.013,.059),(.055,.035,.051),(.040,.045,.043)],
 'arch':[(-.092,.067),(-.080,.115),(-.062,.118),(-.039,.101),(-.016,.095),(.009,.095),(.033,.108),(.056,.120),(.074,.111),(.087,.063)]
}}
sets={}
for side,data in spec.items():
 start=len(parts);m=data['mat']
 rounded_strip(side+' open-toe molded side and heel cradle',data['rail'],m)
 arch(side+' first flexible ventilated instep strap',data['arch'],.006,.015,m)
 arch(side+' second flexible ventilated instep strap',data['arch'],.030,.015,m)
 # Pair of small checkerboard accent badges across arch, formed rubber squares.
 # Contrast pattern has real geometry and is not a generic recolor.
 for j,(xx,zz) in enumerate(data['arch'][2:-2]):
  if j%2==0:bead(side+' ivory chef apron badge '+str(j),pt(xx,.029,zz+.004),(.004,.003,.002),ivory)
 chosen=parts[start:];rot=Matrix.Rotation(data['angle'],4,'Z')
 trans=Matrix.Translation(Vector(data['anchor']))@rot
 coll=bpy.data.collections.new('LEFT sauce red' if side=='L' else 'RIGHT sage green');bpy.context.scene.collection.children.link(coll)
 for o in chosen:
  old=list(o.users_collection)
  coll.objects.link(o)
  for c in old:c.objects.unlink(o)
  o.matrix_world=trans@o.matrix_world
 sets[side]=chosen
# editable source in actual Chef model rest axes, no original body asset embedded
bpy.context.scene['fit_model']='cat_frantic.glb exact 9bc453625f877f30099ed202eea0196bfa880440'
bpy.context.scene['fit_left']='foot.L Vector3(-.106,.040,.042)'
bpy.context.scene['fit_right']='foot.R Vector3(.165,.040,-.025)'
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
for side,objs in sets.items():
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:
  o.matrix_world=Matrix.Translation(-Vector(spec[side]['anchor']))@o.matrix_world
  o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0]
 bpy.ops.object.join();o=bpy.context.object;o.name='KitchenCrashClog_'+side
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 p=dest/('chef_jade_kitchen_clog_left.glb' if side=='L' else 'chef_jade_kitchen_clog_right.glb')
 bpy.ops.export_scene.gltf(filepath=str(p),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
 print('KITCHEN CLOG',side,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),p.stat().st_size)
