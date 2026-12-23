"""Original one-piece hand-carved double-sided washboard, Blender 4.x. +Y-up glTF, +Z front."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,sqrt
root=Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
mat=bpy.data.materials.new('Worn hardwood · wet foot and scrubbed crests');mat.use_nodes=True
nodes=mat.node_tree.nodes; links=mat.node_tree.links;p=nodes.get('Principled BSDF')
p.inputs['Specular IOR Level'].default_value=.32
for label,filename,target,space in [('Real CC0 hardwood grain','washboard_color.jpg','Base Color','sRGB'),('Authored grain relief','washboard_normal.png','Normal','Non-Color'),('Authored wet wear','washboard_roughness.jpg','Roughness','Non-Color')]:
 t=nodes.new('ShaderNodeTexImage');t.label=label;t.image=bpy.data.images.load(str(root/filename));t.image.colorspace_settings.name=space
 if target=='Normal':
  n=nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.45;links.new(t.outputs['Color'],n.inputs['Color']);links.new(n.outputs['Normal'],p.inputs['Normal'])
 else: links.new(t.outputs['Color'],p.inputs[target])
N,M=44,396
vertices=[];uvs=[];faces=[]
def edge_weight(u,v):
 return min(1,max(0,min(u,1-u)*15),max(0,min(v,1-v)*30))
def smooth(t): return max(0,min(1,t))**2*(3-2*max(0,min(1,t)))
for side in (1,-1):
 for j in range(M+1):
  v=j/M
  for i in range(N+1):
   u=i/N; q=u*2-1
   width=.132*(1-.055*v +.012*sin(v*13)+.006*sin(v*47))
   # Rounded corners with a slightly irregular, hand-cut perimeter.
   roundin=max(0,1-min(v,1-v)*27)
   x=width*q*(1-.073*roundin**2)
   z=.54*v+.003*sin(pi*v)*sin(4*u+3*v)+.0018*(1-q*q)*(1-2*v)
   rim=min(u,1-u)
   window=smooth((rim-.045)/.062)*smooth((v-.10)/.025)*smooth((.83-v)/.025)
   phase=2*pi*((v-.10)/.73*24 + .041*sin(7*u+v*20)+.011*sin(v*100+u*4))
   rib=(.5+.5*cos(phase))**1.4
   # Chisel-cut grooves are actual geometry, never glued-on bars.
   relief=window*(.0085*rib-.0074)
   if side==-1: relief*=.78
   thickness=.017+relief+.0006*sin(u*31+v*17)*window
   thickness-=.0048*(1-smooth(min(u,1-u)*28))* (1-.35*window)
   thickness-=.0040*(1-smooth(min(v,1-v)*45))
   # Shallow natural finger-grip depression near the head (not a fused extra object).
   grip=math.exp(-((u-.5)/.32)**4-((v-.915)/.035)**2)
   thickness-=.0032*grip
   y=-side*thickness+.0015*sin(v*pi*2)*sin(pi*u)
   vertices.append((x,y,z));uvs.append((u,v))
L=(N+1)*(M+1)
def index(i,j,s):return s*L+j*(N+1)+i
for s in range(2):
 for j in range(M):
  for i in range(N):
   a,b,c,d=index(i,j,s),index(i+1,j,s),index(i+1,j+1,s),index(i,j+1,s)
   f=(a,b,c,d)
   faces.append(f if s==0 else f[::-1])
# Boundary strips join front and rear into one closed slab.
perim=[(i,0) for i in range(N+1)]+[(N,j) for j in range(1,M+1)]+[(i,M) for i in range(N-1,-1,-1)]+[(0,j) for j in range(M-1,0,-1)]
for k,(i,j) in enumerate(perim):
 a,b=perim[(k+1)%len(perim)]
 faces.append((index(a,b,0),index(i,j,0),index(i,j,1),index(a,b,1)))
mesh=bpy.data.meshes.new('Continuous carved hardwood slab');mesh.from_pydata(vertices,[],faces);mesh.update()
o=bpy.data.objects.new('Washboard · 24 double-sided carved ribs',mesh);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
uv=mesh.uv_layers.new(name='Grain UV')
for f in mesh.polygons:
 f.use_smooth=True
 for lid in f.loop_indices:
  idx=mesh.loops[lid].vertex_index;u,v=uvs[idx];uv.data[lid].uv=(u,v)
# side strips use continuous narrow grain ranges, not zero-area UVs
for k,f in enumerate(mesh.polygons[-len(perim):]):
 i,j=perim[k];a,b=perim[(k+1)%len(perim)]
 if i==a:
  coords=((.03,b/M),(.03,j/M),(.10,j/M),(.10,b/M))
 else:
  coords=((a/N,.03),(i/N,.03),(i/N,.085),(a/N,.085))
 for lid,coord in zip(f.loop_indices,coords):uv.data[lid].uv=coord
# Ground center exact.
lo=min(v.co.z for v in mesh.vertices)
for v in mesh.vertices:v.co.z-=lo
bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(root/'washboard.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'washboard.glb'),export_format='GLB',export_image_format='AUTO',export_yup=True,export_apply=True)
mesh.calc_loop_triangles();print('MESH',len(mesh.vertices),len(mesh.loop_triangles))
