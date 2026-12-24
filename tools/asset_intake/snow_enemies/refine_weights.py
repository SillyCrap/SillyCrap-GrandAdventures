import bpy,sys,numpy as np
from pathlib import Path
key=sys.argv[sys.argv.index('--')+1];root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_rigged.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
n=len(o.data.vertices); names=[g.name for g in o.vertex_groups]; W=np.zeros((n,len(names)),np.float32)
for v in o.data.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
E=np.empty(len(o.data.edges)*2,np.int32);o.data.edges.foreach_get('vertices',E);E=E.reshape(-1,2)
P=np.empty(n*3,np.float32);o.data.vertices.foreach_get('co',P);P=P.reshape(-1,3)
L=np.linalg.norm(P[E[:,1]]-P[E[:,0]],axis=1)
# Smooth local surface masks consistently, with stronger pull across very short surface edges.
K=np.clip(.004/(L+1e-5),.15,3.).astype(np.float32)
degree=np.zeros(n,np.float32);np.add.at(degree,E[:,0],K);np.add.at(degree,E[:,1],K)
rigid=np.zeros(n,dtype=bool)
if 'staff' in names:rigid=(W[:,names.index('staff')]>.99)&((P[:,2]<.55)|(P[:,2]>1.18))
for i in range(12):
 total=np.zeros_like(W);np.add.at(total,E[:,0],W[E[:,1]]*K[:,None]);np.add.at(total,E[:,1],W[E[:,0]]*K[:,None]);avg=total/np.maximum(degree[:,None],1e-7)
 m=(degree>0)&(~rigid);W[m]=.35*W[m]+.65*avg[m]
 # Keep exact rigid spear section.
 W/=np.maximum(W.sum(axis=1,keepdims=True),1.e-8)
I=np.argsort(W,axis=1)[:,-4:];vals=np.take_along_axis(W,I,axis=1);vals/=np.maximum(vals.sum(axis=1,keepdims=True),1e-8)
for v in o.data.vertices:
 for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
 for g,w in zip(I[v.index],vals[v.index]):
  if w>1e-6:o.vertex_groups[int(g)].add([v.index],float(w),'REPLACE')
bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'_rigged_refined.blend')),compress=True)
bpy.ops.object.select_all(action='DESELECT');r.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=r
bpy.ops.export_scene.gltf(filepath=str(root/(key+'_rigged_refined.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animation_mode='NLA_TRACKS',export_all_influences=False)
