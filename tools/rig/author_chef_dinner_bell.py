# -*- coding: utf-8 -*-
"""Original Ring for Seconds lapel dinner bell. Blender 4.3+.
blender -b --python author_chef_dinner_bell.py -- <stage-root>
Author axes Blender X right, -Y front, Z up; glTF/Godot X right,Y up,+Z front.
"""
import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-1]).resolve()
glb=root/'assets/models/cosmetics/chef_lantern_dinner_bell.glb'
master=root/'tools/art/chef_dinner_bell_source/chef_lantern_dinner_bell_master.blend'
glb.parent.mkdir(parents=True,exist_ok=True);master.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
N=128;y,x=np.mgrid[0:N,0:N];u=x/N;v=y/N
def image(name,a,linear=False):
 a=np.asarray(a,np.float32)
 if a.ndim==2:a=np.dstack([a,a,a])
 a=np.dstack([a,np.ones((N,N),np.float32)])
 im=bpy.data.images.new(name,width=N,height=N,alpha=False)
 if linear:im.colorspace_settings.name='Non-Color'
 im.pixels.foreach_set(np.clip(a,0,1).ravel());im.pack();return im
def mat(name,col,rough,met,kind,seed):
 rng=np.random.default_rng(seed);n=rng.random((N,N))-.5
 if kind=='weave':h=.50*np.sin(2*np.pi*25*u)*np.sin(2*np.pi*25*v)+.13*n
 elif kind=='brass':h=.30*np.sin(2*np.pi*19*v)+.23*np.sin(2*np.pi*3*u+5*v)+.22*n
 elif kind=='oxidized':h=.35*np.sin(2*np.pi*10*u)*np.sin(2*np.pi*14*v)+.27*n
 else:h=.22*np.sin(2*np.pi*23*u)*np.sin(2*np.pi*18*v)+.18*n
 rgb=np.clip(np.asarray(col)[None,None,:]*(1+.12*h[:,:,None])+.012*n[:,:,None],0,1)
 dx=-.22*(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))
 dy=-.22*(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))
 norm=np.dstack([dx,dy,np.ones_like(dx)]);norm/=np.linalg.norm(norm,axis=2,keepdims=True);norm=norm*.5+.5
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*col,1)
 nodes=m.node_tree.nodes;links=m.node_tree.links;bs=nodes.get('Principled BSDF');bs.inputs['Metallic'].default_value=met
 for k,im in [('Albedo',image(name+' Albedo',rgb)),('Roughness',image(name+' Roughness',np.clip(rough+.10*h,.02,.95),True)),('Normal',image(name+' Normal',norm,True))]:
  t=nodes.new('ShaderNodeTexImage');t.name=k;t.image=im
  if k=='Albedo':links.new(t.outputs['Color'],bs.inputs['Base Color'])
  elif k=='Roughness':links.new(t.outputs['Color'],bs.inputs['Roughness'])
  else:
   nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.88;links.new(t.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
bronze=mat('Warm brushed brass',(.70,.46,.18),.34,.86,'brass',50)
gilt=mat('Polished gold edge and relief',(.88,.65,.29),.25,.94,'brass',51)
patina=mat('Dark oxidized inner brass',(.26,.20,.13),.58,.72,'oxidized',52)
ribbon=mat('Dark teal woven apron ribbon',(.09,.28,.25),.83,0.,'weave',53)
thread=mat('Cream embroidery and thread',(.86,.73,.47),.80,0.,'thread',54)
parts=[]
def mesh(name,v,f,m,uv=None):
 me=bpy.data.meshes.new(name);me.from_pydata(v,[],f);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(m)
 if uv:
  layer=me.uv_layers.new(name='UVMap')
  for p in me.polygons:
   for li in p.loop_indices:layer.data[li].uv=uv[(p.index,me.loops[li].vertex_index)]
 parts.append(o);return o
def box(name,pos,dim,m,bev=.002,rot=(0.,0.,0.)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos,rotation=rot);o=bpy.context.object;o.name=name;o.dimensions=dim
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 b=o.modifiers.new('Rounded crafted edge','BEVEL');b.width=bev;b.segments=2
 bpy.ops.object.modifier_apply(modifier=b.name);o.data.materials.append(m);parts.append(o);return o
def tube(name,points,rad,m,closed=False,res=1):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=rad;c.bevel_resolution=res
 s=c.splines.new('POLY');s.points.add(len(points)-1)
 for p,co in zip(s.points,points):p.co=(*co,1)
 s.use_cyclic_u=closed;c.use_fill_caps=not closed
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(m);parts.append(o);return o
def lathe(name,origin,profile,m,seg=28,closed=False):
 v=[];fs=[];uv={}
 for z,r in profile:
  for i in range(seg):
   a=2*math.pi*i/seg;v.append((origin[0]+math.cos(a)*r,origin[1]+math.sin(a)*r,origin[2]+z))
 for j in range(len(profile)-1+(1 if closed else 0)):
  a=j%len(profile);b=(j+1)%len(profile)
  for i in range(seg):
   face=(a*seg+i,a*seg+(i+1)%seg,b*seg+(i+1)%seg,b*seg+i);fs.append(face)
   for jx,idx in enumerate(face):
    row=idx//seg;uu=(i+(1 if jx in (1,2) else 0))/seg
    uv[(len(fs)-1,idx)]=(uu,(row/max(1,len(profile)-1)))
 o=mesh(name,v,fs,m,uv)
 for p in o.data.polygons:p.use_smooth=True
 return o
def bead(name,pos,scale,m):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=pos)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for p in o.data.polygons:p.use_smooth=True
 o.data.materials.append(m);parts.append(o);return o
def folded_ribbon(name,rows,width,m):
 # A stitched cloth ribbon with both faces and side thickness.
 vs=[];fs=[];uv={};th=.002
 for j,(px,py,pz,spread) in enumerate(rows):
  w=width*spread*.5
  vs.extend([(px-w,py-th/2,pz),(px+w,py-th/2,pz),(px+w,py+th/2,pz),(px-w,py+th/2,pz)])
 for j in range(len(rows)-1):
  for k in range(4):
   face=(j*4+k,j*4+(k+1)%4,(j+1)*4+(k+1)%4,(j+1)*4+k);fs.append(face)
   for n,i in enumerate(face):uv[(len(fs)-1,i)]=(n%2,(j+(1 if n>=2 else 0))/(len(rows)-1))
 return mesh(name,vs,fs,m,uv)
# Bell presentation has a true hollow interior, open rim and visible moving-style
# clapper (static decorative mesh, no active sound or item behaviour).
center=(0,-.034,0)
outer=[(-.039,.035),(-.033,.0355),(-.025,.029),(-.006,.020),(.009,.014),(.017,.012),(.021,.011),(.022,.006)]
inner=[(.019,.006),(.017,.009),(.010,.0105),(.006,.0115),(-.006,.017),(-.025,.026),(-.034,.032),(-.039,.032)]
shell=lathe('Hollow lathed dinner bell shell',center,outer+inner,bronze,36,True)
# Inner profile has its own darkened appearance without discarding brass shell.
shell.data.materials.append(patina)
for p in shell.data.polygons:
 if p.index//36>=len(outer)-1:p.material_index=1
lathe('Heavy rolled rim',center,[(-.041,.0315),(-.041,.0356),(-.038,.037),(-.035,.0356),(-.034,.032)],gilt,36,True)
lathe('Two stepped bronze collar rings',center,[(.011,.013),(.013,.0145),(.016,.0145),(.019,.012)],gilt,28,True)
lathe('Mid-filigree ring',center,[(-.018,.0258),(-.017,.0268),(-.015,.0258),(-.015,.0248)],gilt,32,True)
# Actual metal clapper with suspended shaft, visible below rim.
lathe('Clapper suspension shaft',center,[(-.039,.002),(-.006,.002),(-.001,.0015)],patina,12,True)
bead('Hollow bell clapper', (0,-.034,-.0415),(.008,.008,.010),patina)
# Tiny top eye in X/Z plane.
tube('Bell hanging eye',[(.008*math.cos(t*2*math.pi/24),-.034,.024+.008*math.sin(t*2*math.pi/24)) for t in range(24)],.0023,gilt,True,2)
# Ribbon has actual folds, attached with a metal lapel hook which tucks into coat.
# Back tab reaches the measured coat front without penetrating the paw.
box('Narrow lapel spring plate',(.004,.005,.035),(.026,.007,.022),patina,.002,rot=(0,0,-.18))
tube('Bent rear spring clip',[(.009,.008,.042),(.010,.024,.046),(.010,.040,.040),(.010,.035,.029),(.009,.012,.024)],.0027,patina,False,2)
box('Lapel clasp front',(.004,-.012,.039),(.032,.007,.018),gilt,.002,rot=(0,0,-.09))
folded_ribbon('Woven folded keeper',[(.004,-.021,.057,1.),(.003,-.026,.044,.88),(-.002,-.037,.035,.75),(0,-.037,.027,.54)],.038,ribbon)
for side in [-1,1]:
 tube('Hand sewn ribbon piping '+str(side),[(.004+side*.018,-.023,.056),(.003+side*.016,-.028,.044),(-.002+side*.013,-.039,.035),(side*.009,-.039,.027)],.0011,thread)
 # separate small scarf-like pointed short tail, folded away from bell.
 folded_ribbon('Ribbon tail '+str(side),[(side*.009,-.019,.044,1.),(side*.015,-.022,.029,.92),(side*.019,-.026,.020,.56)],.016,ribbon)
 for j in range(3):
  x=side*(.008+j*.004);z=.048-j*.007;tube('Mini sewing stitch '+str(side)+str(j),[(x,-.031-j*.002,z),(x+.002,-.032-j*.002,z-.003)],.0007,thread)
bead('Small clasp rivet',(.004,-.021,.046),(.004,.002,.004),gilt)
# Relief fork and spoon crossed on the front bell surface. Not a printed
# generic recolor; each utensil is modeled and follows the flared bronze.
# The front of the curved bell is y negative.
tube('Embossed fork handle',[(-.013,-.055,-.021),(.001,-.056,-.011),(.009,-.054,-.004)],.0016,gilt,False,1)
for dx in [-.004,0,.004]:
 tube('Fork tine '+str(dx),[(.008+dx,-.054,-.006),(.011+dx,-.052,-.001)],.0011,gilt,False,1)
tube('Embossed spoon handle',[(.013,-.055,-.021),(.001,-.056,-.011),(-.009,-.054,-.004)],.0015,gilt)
bead('Embossed spoon bowl',(-.012,-.054,-.002),(.005,.0015,.007),gilt)
# master remains a fully editable authored object collection and packed maps
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.context.scene['fit_model']='cat_frantic.glb exact 9bc453625f877f30099ed202eea0196bfa880440'
bpy.context.scene['fit_bone']='chest';bpy.context.scene['fit_godot_rest_anchor']=(.175,.435,.205)
bpy.ops.wm.save_as_mainfile(filepath=str(master),compress=True)
bpy.ops.object.join();o=bpy.context.object;o.name='RingForSecondsDinnerBell'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print('DINNER BELL',len(o.data.vertices),sum(len(p.vertices)-2 for p in o.data.polygons),'triangles',len(o.data.materials),'materials',glb.stat().st_size,'bytes')
