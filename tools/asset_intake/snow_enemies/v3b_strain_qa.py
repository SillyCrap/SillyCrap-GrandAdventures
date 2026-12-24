import bpy, sys, numpy as np, json
from pathlib import Path
key=sys.argv[sys.argv.index('--')+1];root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_anatomy_v3b.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
for t in r.animation_data.nla_tracks:t.mute=True
rest=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3)
E=np.empty(len(o.data.edges)*2,np.int32);o.data.edges.foreach_get('vertices',E);E=E.reshape(-1,2)
L=np.linalg.norm(rest[E[:,0]]-rest[E[:,1]],axis=1);mid=(rest[E[:,0]]+rest[E[:,1]])*.5
names=[g.name for g in o.vertex_groups];W=np.zeros((len(rest),len(names)),np.float32)
for v in o.data.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
scene=bpy.context.scene;out={}
for mode in ['attack','run','walk']:
 r.animation_data.action=bpy.data.actions[mode]
 lo,hi=r.animation_data.action.frame_range
 R=np.zeros(len(E));D=np.zeros(len(E));F=np.zeros(len(E),np.int32)
 for f in np.linspace(lo,hi,17).astype(int):
  scene.frame_set(int(f));bpy.context.view_layer.update();m=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
  C=np.empty(rest.size,np.float32);m.data.vertices.foreach_get('co',C);C=C.reshape(-1,3)
  H=np.linalg.norm(C[E[:,0]]-C[E[:,1]],axis=1).astype(float)
  strain=H/np.maximum(L,1e-8)
  mx=strain>R;R[mx]=strain[mx];F[mx]=f
  D=np.maximum(D,H-L)
 valid=L>.001
 # Important physical distortion, not only ratios on almost-zero edges.
 print(mode,'severe',np.sum((R>1.6)&valid),'over 1cm',np.sum((R>1.6)&(D>.01)&valid),'over 2cm',np.sum((R>1.6)&(D>.02)&valid),flush=True)
 bucket={}
 for edgei in np.where((R>1.6)&(D>.01)&valid)[0]:
  a,b=E[edgei];region=' / '.join(sorted([names[np.argmax(W[a])],names[np.argmax(W[b])]]));bucket[region]=bucket.get(region,0)+1
 print('LOCATIONS',sorted(bucket.items(),key=lambda a:-a[1])[:15],flush=True)
 rows=[]
 for i in np.argsort(D)[-20:][::-1]:
  a,b=E[i];rows.append([int(i),round(float(R[i]),3),round(float(L[i]),4),round(float(D[i]),4),mid[i].tolist(),[(names[j],round(float(W[a,j]),3)) for j in np.argsort(W[a])[-4:]],[(names[j],round(float(W[b,j]),3)) for j in np.argsort(W[b])[-4:]]])
 out[mode]={'top_physical':rows,'severe_by_region':bucket}
np.savez_compressed(root/(key+'_surface_weights_v3b.npz'),positions=rest,edges=E,weights=W,labels=np.array(names))
(root/(key+'_strain_audit_v3b.json')).write_text(json.dumps(out,indent=2))
