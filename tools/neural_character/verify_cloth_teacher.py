"""Compress authentic native scarf solver state and independently validate skin motion.
Not a trained physics solver. All samples have known actual prior-state history."""
import json,numpy as np
from pathlib import Path
w=Path(__file__).parent;src=w/'native_cloth/cloth_teacher.json'
d=json.loads(src.read_text());v=np.asarray(d['rest_vertices'],dtype='f');weights=np.asarray(d['weights'],dtype='f').reshape(-1,8);ids=np.asarray(d['bone_ids'],np.int32).reshape(-1,8)
assert v.shape==(1488,3) and weights.shape==(1488,8)
assert np.max(np.abs(weights.sum(1)-1))<.0002
assert len(d['cage_rest'])==42 and len(d['transport_bind_rest'])==44
def affine(t):
 t=np.asarray(t,dtype=np.float32);m=np.broadcast_to(np.eye(4,dtype=np.float32),(len(t),4,4)).copy();m[:,:3,:3]=t[:,:3,:].transpose(0,2,1);m[:,:3,3]=t[:,3,:];return m
bindinv=np.linalg.inv(affine(d['transport_bind_rest']));p=np.concatenate([v,np.ones((len(v),1),np.float32)],axis=1)[:,None,:,None]
data={k:[] for k in ['input_current','input_previous','targets','output_current','transport_pose','actor_transform','source_transform','neck_pose','chest_pose','phase','time','tick','action','take','heldout']}
movement=[]
for take in d['recordings']:
 rows=take['records']
 for row in rows:
  for k in data:
   if k=='take':data[k].append(take['take'])
   elif k=='heldout':data[k].append(take['heldout'])
   elif k=='action':data[k].append(0 if row[k]=='idle' else 1)
   else:data[k].append(row[k])
  transform=affine(row['transport_pose'])@bindinv
  deformed=((transform[ids]@p)[...,:3,0]*weights[...,None]).sum(1)
  movement.append(float(np.linalg.norm(deformed-v,axis=1).max()))
out={k:np.asarray(val,dtype=np.float32) for k,val in data.items()}
out.update(rest_vertices=v,uv=np.asarray(d['uv'],dtype=np.float32),indices=np.asarray(d['indices'],np.int32),bone_ids=ids,weights=weights,bind_rest=np.asarray(d['transport_bind_rest'],dtype='f'),cage_rest=np.asarray(d['cage_rest'],dtype='f'),edge_rest_lengths=np.asarray(d['edge_rest_lengths'],dtype='f'),edges=np.asarray(d['edges'],np.int32),cage_weight=np.asarray(d['cage_weight'],dtype='f'))
assert all(np.isfinite(val).all() for val in out.values())
assert len(out['action'])==540 and int(np.sum(out['heldout']))==180
np.savez_compressed(w/'cloth_teacher_states.npz',**out)
m=dict(samples=540,training=360,heldout=180,transport_bones=44,cage_particles=42,authored_scarf_vertices=1488,max_skin_displacement=max(movement),max_weight_normalization_error=float(np.max(np.abs(weights.sum(1)-1))),max_solver_displacement=d['peak_displacement'],max_structural_strain=d['max_structural_strain'],source_sha256=d['source_sha256'],note='Native solver data only, not replacement physics; heldout third trajectory.')
(w/'cloth_teacher_metrics.json').write_text(json.dumps(m,indent=2));print(m)
