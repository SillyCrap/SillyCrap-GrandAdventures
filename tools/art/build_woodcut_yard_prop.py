"""Original decorative digital scenery; combines CC0 axe scan with authored solid log using photogrammetric end grain/bark.
No gameplay or functional weapon. Run in Blender with -- /tmp/woodcut-prop output.glb."""
import bpy,math,json,os,sys,random
from mathutils import Vector,Matrix
from pathlib import Path
base=Path(sys.argv[sys.argv.index('--')+1]); out=Path(sys.argv[sys.argv.index('--')+2]);random.seed(803)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
profile=json.load(open(base/'ring.json'));N=len(profile['radii']);u0=profile['cx']/4096;v0=1-profile['cy']/4096
# reusable surface materials with original photogrammetric color/normal/roughness.
def mat(name,prefix):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n.get("Principled BSDF")
 for s,inp in [('Color','Base Color'),('Roughness','Roughness')]:
  tx=n.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(str(base/'runtime'/f'{prefix}_{s}.jpg'),check_existing=True)
  if s!='Color':tx.image.colorspace_settings.name='Non-Color'
  l.new(tx.outputs["Color"],bs.inputs[inp])
 tx=n.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(str(base/'runtime'/f'{prefix}_NormalGL.jpg'),check_existing=True);tx.image.colorspace_settings.name='Non-Color'
 normal=n.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.35 if prefix=='end' else .72
 l.new(tx.outputs["Color"],normal.inputs['Color']);l.new(normal.outputs["Normal"],bs.inputs["Normal"])
 return m
bark=mat('Cut log • real fir bark','bark');end=mat('Cut log • real growth-ring end grain','end')
# source end-grain UV silhouette, scaled to a ~.55m irregular chopping block.
radius_scale=.28/max(profile['radii'])
H=42;R=22;h=.43
verts=[];faces=[];uvs=[];mi=[]
def t(i):return 2*math.pi*(i%N)/N
def add_face(f,uv,mat):faces.append(f);uvs.append(uv);mi.append(mat)
# Side rings share vertices with top/ bottom. Exterior real shallow ridges, slight root flare.
for j in range(H+1):
 z=j/H
 for i in range(N):
  a=t(i);rad=profile['radii'][i]*radius_scale
  side_variation=(.010*math.sin(a*13+.8*z)+.004*math.sin(a*43+z)+.006*math.sin(a*7-2*z))*math.sin(math.pi*z)
  flare=1+.11*(1-z)**5+.035*math.sin(a*3+.4)*(1-z)
  rr=rad*flare+side_variation
  zz=h*z+(.003*math.sin(a*4)+.002*math.cos(a*11))*z**7
  verts.append((rr*math.cos(a)+.008*(1-z),rr*math.sin(a),zz))
for j in range(H):
 for i in range(N):
  k=(i+1)%N
  add_face([j*N+i,j*N+k,(j+1)*N+k,(j+1)*N+i],[(i/N*1.45,j/H*.40),((i+1)/N*1.45,j/H*.40),((i+1)/N*1.45,(j+1)/H*.40),(i/N*1.45,(j+1)/H*.40)],0)
def enduv(i,r):
 a=t(i);rad=profile['radii'][i]/4096*.997
 return (u0+rad*r*math.cos(a),v0+rad*r*math.sin(a))
# kept original scanned end-grain distribution, inset a fraction and add subtle layered cut surface.
prev=list(range(H*N,(H+1)*N))
for rid in range(R-1,0,-1):
 r=rid/R;now=[]
 for i in range(N):
  a=t(i);outer=Vector(verts[H*N+i]);z=h+(.003*math.sin(a*4)+.002*math.cos(a*11))*r+.0013*math.sin(22*r+2*a)*(1-r)
  now.append(len(verts));verts.append((outer.x*r,outer.y*r,z))
 for i in range(N):
  k=(i+1)%N
  add_face([prev[i],prev[k],now[k],now[i]],[enduv(i,(rid+1)/R),enduv(k,(rid+1)/R),enduv(k,r),enduv(i,r)],1)
 prev=now
center=len(verts);verts.append((0,0,h+.0008))
for i in range(N):
 k=(i+1)%N;add_face([prev[i],prev[k],center],[enduv(i,1/R),enduv(k,1/R),(u0,v0)],1)
bottom=len(verts);verts.append((.008,0,0))
for i in range(N):
 k=(i+1)%N;add_face([k,i,bottom],[enduv(k,1),enduv(i,1),(u0,v0)],1)
mesh=bpy.data.meshes.new('Closed cut timber');mesh.from_pydata(verts,[],faces);mesh.update();obj=bpy.data.objects.new('Solid_cut_log',mesh);bpy.context.collection.objects.link(obj);mesh.materials.append(bark);mesh.materials.append(end)
uv=mesh.uv_layers.new()
for f,co,idx in zip(mesh.polygons,uvs,mi):
 f.material_index=idx;f.use_smooth=(idx==0)
 for loop,xy in zip(f.loop_indices,co):uv.data[loop].uv=xy
# Import intact stock scan. 2K runtime derivative of source map with all original model triangles preserved.
bpy.ops.import_scene.gltf(filepath=str(base/'axe'/'wooden_axe_03_4k.gltf'))
axe=[o for o in bpy.context.selected_objects if o.type=='MESH'][0];axe.name='Weathered_woodcutting_axe_scan'
for m in axe.data.materials:
 for nd in m.node_tree.nodes:
  if nd.type=='TEX_IMAGE' and nd.image:
   old=nd.image;name=Path(bpy.path.abspath(old.filepath)).name.replace('4k','2k');new=base/'runtime'/name
   if new.exists():
    cs=old.colorspace_settings.name;nd.image=bpy.data.images.load(str(new),check_existing=True);nd.image.colorspace_settings.name=cs
# Place the decorative scan at a jaunty angle, head slightly intersecting the sawn surface.
axe.rotation_mode='XYZ';axe.rotation_euler=(math.radians(153),math.radians(13),math.radians(-20))
bpy.context.view_layer.update()
w=[axe.matrix_world@v.co for v in axe.data.vertices]
minz=min(v.z for v in w);low=min(w,key=lambda x:x.z)
axe.location+=Vector((-.035-low.x,.025-low.y,h-.027-minz))
bpy.context.view_layer.update()
# Export only art, retain exact source scale and a separate mesh for scene dressing.
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);axe.select_set(True);bpy.context.view_layer.objects.active=obj
bpy.ops.wm.save_as_mainfile(filepath=str(out.with_suffix('.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_yup=True,export_apply=False,export_image_format='AUTO')
# Pack original runtime maps in editable master (outside standard Godot import).
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out.with_suffix('.blend')),compress=True)
print('SOURCE_VERTICES',len(verts),'FACE_COUNT',len(faces),'AXE_VERTICES',len(axe.data.vertices),'AXE_FACE_COUNT',len(axe.data.polygons))
