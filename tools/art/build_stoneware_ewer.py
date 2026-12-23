"""Original hand-shaped Chinese stoneware ewer, inspired by CC0 CMA Tang 2017.17.
Blender z-up, glTF +Y up, spout front +Z, metre scale."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
root=Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
mat=bpy.data.materials.new('Glazed stoneware · ash-run over black-brown and exposed clay');mat.use_nodes=True
nodes=mat.node_tree.nodes;links=mat.node_tree.links;p=nodes.get('Principled BSDF')
p.inputs['Specular IOR Level'].default_value=.42
for filename,target,space in [('stoneware_color.jpg','Base Color','sRGB'),('stoneware_roughness.jpg','Roughness','Non-Color'),('stoneware_normal.png','Normal','Non-Color')]:
 t=nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(root/filename));t.image.colorspace_settings.name=space
 if target=='Normal':
  n=nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.32;links.new(t.outputs['Color'],n.inputs['Color']);links.new(n.outputs['Normal'],p.inputs['Normal'])
 else:links.new(t.outputs['Color'],p.inputs[target])

def cat(points, subdivisions=3):
 a=[Vector(p) for p in points];result=[]
 for i in range(len(a)-1):
  p0=a[max(i-1,0)];p1=a[i];p2=a[i+1];p3=a[min(i+2,len(a)-1)]
  for j in range(subdivisions):
   t=j/subdivisions
   result.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t))
 result.append(a[-1]);return result
def object_mesh(name,verts,faces,uv_coords):
 me=bpy.data.meshes.new(name+' mesh');me.from_pydata(verts,[],faces);me.update()
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat)
 uv=me.uv_layers.new(name='Ceramic UV')
 for face,coords in zip(me.polygons,uv_coords):
  face.use_smooth=True
  for l,coord in zip(face.loop_indices,coords):uv.data[l].uv=coord
 bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
 bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
 return o
# Full wheel-thrown solid shell: actual closed bottom, flared rim, hollow cavity and inner floor.
outer=[(.041,.003),(.055,.002),(.061,.002),(.062,.004),(.062,.009),(.059,.012),(.070,.019),(.083,.036),(.092,.059),(.097,.090),(.098,.12),(.094,.147),(.086,.172),(.073,.192),(.057,.207),(.045,.223),(.043,.239),(.046,.252),(.054,.256),(.058,.259),(.059,.263),(.057,.267),(.052,.269)]
inner=[(.048,.269),(.045,.266),(.044,.259),(.040,.250),(.036,.238),(.037,.224),(.05,.208),(.066,.192),(.079,.172),(.087,.147),(.091,.120),(.090,.090),(.085,.060),(.074,.036),(.059,.021),(.038,.016)]
prof=cat(outer+inner,3);N=112
verts=[];faces=[];uvs=[]
for k,(r,z) in enumerate(prof):
 for i in range(N):
  t=2*pi*i/N
  wobble=1+.009*sin(3*t+z*29)+.004*cos(7*t-z*41)
  # Fine physical throw lines and subtle fired asymmetry, not melted silhouette.
  rr=r*wobble+.00020*sin(z*2*pi*122+sin(t*3)*.4)
  verts.append((rr*cos(t),rr*sin(t),z+.0004*sin(t*3)*sin(pi*z/.269)))
def body_v(k):
 z=prof[k].y
 return z/.269 if k < 3*(len(outer)-1)+3 else .865+.07*(z/.269)
for k in range(len(prof)-1):
 for i in range(N):
  ni=(i+1)%N;u=i/N;u2=(i+1)/N
  faces.append((k*N+i,k*N+ni,(k+1)*N+ni,(k+1)*N+i))
  uvs.append(((u,body_v(k)),(u2,body_v(k)),(u2,body_v(k+1)),(u,body_v(k+1))))
for k in [0,len(prof)-1]:
 c=len(verts);verts.append((0,0,prof[k].y))
 for i in range(N):
  ni=(i+1)%N;faces.append((c,k*N+i,k*N+ni))
  v=.045 if k==0 else .90
  uvs.append(((.5,v),(i/N,v),((i+1)/N,v+.003)))
body=object_mesh('Ewer · hollow wheel-thrown stoneware body',verts,faces,uvs)
# Tube helper. Use parallel planar frame, nonzero outer wall, optional actual bore.
def tube(name,points,radii,ref_axis,ellip=1.,hollow=False):
 samples=cat(points,5);rads=cat([(r,0) for r in radii],5)
 S=36;verts=[];faces=[];uvs=[]
 paths= [(samples,rads)]
 if hollow: paths += [(list(reversed(samples)),[Vector((max(.0054,r.x-.0045),0)) for r in reversed(rads)])]
 rings=[]
 for pth,rad in paths:
  for j,(c,rr) in enumerate(zip(pth,rad)):
   tangent=(pth[min(j+1,len(pth)-1)]-pth[max(j-1,0)]).normalized()
   e=Vector(ref_axis).cross(tangent).normalized()
   q=tangent.cross(e).normalized()
   # Inner path reversed: using same physical winding is achieved by normal correction.
   ring=[]
   for i in range(S):
    t=2*pi*i/S; v=c+e*(rr.x*cos(t))+q*(rr.x*ellip*sin(t));ring.append(len(verts));verts.append(v)
   rings.append(ring)
 def connect(k,k2):
  for i in range(S):
   j=(i+1)%S;faces.append((rings[k][i],rings[k][j],rings[k2][j],rings[k2][i]))
   a=i/S;b=(i+1)/S;v=.865+.07*k/max(1,len(rings)-1);v2=.865+.07*k2/max(1,len(rings)-1)
   uvs.append(((a,v),(b,v),(b,v2),(a,v2)))
 if hollow:
  # Reversed tangent around the interior changes the local ring orientation.
  # Align inner rings with the corresponding outer geometric directions.
  half=len(samples)
  for k in range(half,len(rings)):rings[k]=[rings[k][(S//2-i)%S] for i in range(S)]
  for k in range(len(rings)-1):connect(k,k+1)
  connect(len(rings)-1,0)
 else:
  for k in range(len(rings)-1):connect(k,k+1)
  for k in [0,len(rings)-1]:
   c=len(verts);verts.append(samples[k])
   for i in range(S):
    j=(i+1)%S;faces.append((c,rings[k][i],rings[k][j]));uvs.append(((.5,.89),(i/S,.89),((i+1)/S,.90)))
 return object_mesh(name,verts,faces,uvs)
handle=tube('Rear broad pulled loop handle',[(0,.051,.260),(0,.072,.258),(0,.091,.246),(0,.094,.226),(0,.087,.205),(0,.069,.183)],[.011,.011,.012,.011,.011,.013],(1,0,0),1.16)
loop=tube('Single shoulder lug · open rope loop',[(.054,.002,.200),(.062,.002,.219),(.074,.002,.231),(.084,.002,.226),(.082,.002,.213),(.063,.002,.195)],[.008,.007,.0067,.0067,.007,.008],(0,1,0),1.02)
spout_pts=[(0,-.067,.193),(0,-.082,.203),(0,-.097,.217),(0,-.102,.225)]
spout=tube('Short open pouring spout',spout_pts,[.018,.016,.013,.014],(1,0,0),.91,hollow=True)
# Carve a communicating opening through the body wall behind the real spout bore.
a=Vector((0,-.036,.166));b=Vector((0,-.110,.234));d=b-a
bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.008,depth=d.length,location=(a+b)*.5)
cutter=bpy.context.object;cutter.rotation_euler=d.to_track_quat('Z','Y').to_euler()
bpy.context.view_layer.objects.active=body;m=body.modifiers.new('Open bore to vessel interior','BOOLEAN');m.operation='DIFFERENCE';m.solver='EXACT';m.object=cutter
bpy.ops.object.modifier_apply(modifier=m.name);bpy.data.objects.remove(cutter,do_unlink=True)
# Solid ceramic components share exact grounded origin, preserving body center.
foot=min(v.co.z for o in [body,handle,loop,spout] for v in o.data.vertices)
for o in [body,handle,loop,spout]:
 for v in o.data.vertices:v.co.z-=foot
# All texture files packed for editability.
bpy.ops.object.select_all(action='SELECT')
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(root/'stoneware_ewer.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'stoneware_ewer.glb'),export_format='GLB',export_image_format='AUTO',export_yup=True,export_apply=True)
for o in [body,handle,loop,spout]:
 o.data.calc_loop_triangles();print('COMPONENT',o.name,'verts',len(o.data.vertices),'triangles',len(o.data.loop_triangles))
