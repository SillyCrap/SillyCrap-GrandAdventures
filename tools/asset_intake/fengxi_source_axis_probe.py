"""Independent full weighted-vertex/edge original Fengxi local-axis motion survey.
No generated clip, source overwrite, physics contact or campaign activation.
"""
from pathlib import Path
import runpy
import sys
import numpy as np
from scipy.spatial.transform import Rotation

# Reuse exact source parsing, interpolation and real weighted contact patches.
# The companion script reads the same provided glTF path and logs original
# skin evidence. Its numeric helper has no writes or model mutation.
src=runpy.run_path(str(Path(__file__).with_name("fengxi_source_contact_probe.py")))
g=src["g"];base=src["base"];pos=src["pos"];j0=src["j0"];j1=src["j1"];w0=src["w0"];w1=src["w1"];joints=src["joints"];by_name=src["by_name"];world=src["world"];patch_pose=src["patch_pose"]
accessor=src["accessor"];pr=src["pr"]
inds=accessor(pr["indices"]).reshape(-1,3).astype(np.int32)
edges=np.concatenate((inds[:,[0,1]],inds[:,[1,2]],inds[:,[2,0]]),axis=0)
before=np.linalg.norm(pos[edges[:,0]]-pos[edges[:,1]],axis=1)
mask=before>.002;edges=edges[mask];before=before[mask]
# Full actual weighted vertices, allocated in bounded chunks.
def all_vertices(mat):
    out=np.empty_like(pos,dtype=np.float64)
    for a in range(0,len(pos),8192):
        b=min(a+8192,len(pos));h=np.concatenate((pos[a:b],np.ones((b-a,1))),axis=1)
        ji=np.concatenate((j0[a:b],j1[a:b]),axis=1).astype(np.int32)
        we=np.concatenate((w0[a:b],w1[a:b]),axis=1).astype(np.float64)
        out[a:b]=np.einsum("nkjl,nl,nk->nj",mat[ji],h,we)[:,:3]
    return out
def influence(names):
    val=np.zeros(len(pos),dtype=np.float32)
    for name in names:
        i=by_name[name]
        val+=np.sum(np.where(j0==i,w0,0),axis=1)+np.sum(np.where(j1==i,w1,0),axis=1)
    return val
head_idx=np.flatnonzero(influence(["head","jaw","ear.L","ear.R","tusk.L","tusk.R"])>=.6)
tusk_idx=np.flatnonzero(influence(["tusk.L","tusk.R"])>=.55)
assert len(head_idx)>200 and len(tusk_idx)>200
ref=all_vertices(world(base))
def metrics(local):
    m=world(local);now=all_vertices(m)
    ratio=np.linalg.norm(now[edges[:,0]]-now[edges[:,1]],axis=1)/before
    foot=patch_pose(m)
    return {"max_edge":float(np.max(ratio)),"distorted_edges_over_1.6":int(np.count_nonzero(ratio>1.6)),"edge_count":len(ratio),"head_q95_motion":float(np.quantile(np.linalg.norm(now[head_idx]-ref[head_idx],axis=1),.95)),"tusk_q95_motion":float(np.quantile(np.linalg.norm(now[tusk_idx]-ref[tusk_idx],axis=1),.95)),"max_contact_band":max(v["relative_lowest"] for v in foot.values()),"contact":foot}
if __name__=="__main__":
    print("FENGXI GENUINE FULL WEIGHTED BIND",metrics(base))
    # Find safe local-axis evidence first. Exact boar articulation/orientation
    # is distinct from Niuhu, so do not reuse old bull angles blindly.
    for name in ["neck","head","jaw","spine","chest"]:
        for axis in range(3):
            for amount in (-.05,.05,-.10,.10):
                local={i:{k:v.copy() for k,v in row.items()} for i,row in base.items()}
                bone_id=joints[by_name[name]]
                rot=Rotation.from_quat(local[bone_id]["rotation"])
                vec=np.zeros(3);vec[axis]=amount
                local[bone_id]["rotation"]=(rot*Rotation.from_rotvec(vec)).as_quat()
                print("FENGXI ORIGINAL AXIS REVIEW",name,axis,amount,metrics(local))
