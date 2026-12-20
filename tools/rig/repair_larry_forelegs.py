"""Remove localized left foreleg calf/hoof leakage from the proximal shoulder."""
from pathlib import Path
import sys, numpy as np
sys.path.append(str(Path(__file__).resolve().parents[2]/"casey-neck-audit"))
from withers_probe import mesh
source,output=sys.argv[1:3]
g,bones,header,buf,read=mesh(source)
prim=g["meshes"][0]["primitives"][0]["attributes"]
xyz=read(prim["POSITION"])
j,w=[read(prim[k]) for k in ("JOINTS_0","WEIGHTS_0")]
for prefix in sys.argv[3:] or ["FL"]:
 lower,hoof,upper=[bones.index(s) for s in (prefix+"_lower",prefix+"_hoof",prefix+"_upper")]
 acc=g["accessors"][g["skins"][0]["inverseBindMatrices"]]
 view=g["bufferViews"][acc["bufferView"]]
 inverse=np.frombuffer(buf,dtype="<f4",count=16,offset=view.get("byteOffset",0)+acc.get("byteOffset",0)+lower*64).reshape(4,4).T
 pivot=np.linalg.inv(inverse)[:3,3]
 # In GLTF model-space the calf axis travels downwards and slightly back.
 # Leave all weighting in the first 4 cm above the pivot intact, including
 # the distal shin/toe pads. Reduce calf/hoof contamination above that,
 # to zero 18 cm up, without altering total influence of the left foreleg.
 t=np.clip(((xyz[:,1]-pivot[1])-.078*(xyz[:,2]-pivot[2])-.04)/.14,0.,1.)
 r=t*t*(3-2*t)
 delta=0
 for i in np.flatnonzero(r>.000001):
  profile={int(key):float(amount) for key,amount in zip(j[i],w[i]) if amount>0}
  loss=(profile.get(lower,0.)+profile.get(hoof,0.))*r[i]
  if loss<1e-6:continue
  if upper not in profile and len(profile)==4:
   # Do not erase an unrelated fourth influence to force the correction.
   continue
  for key in [lower,hoof]:
   if key in profile:profile[key]*=1-r[i]
  if upper in profile:profile[upper]+=loss
  else:profile[upper]=loss
  s=sorted([(key,val) for key,val in profile.items() if val>1e-7],key=lambda item:-item[1])
  j[i]=[key for key,_ in s]+[0]*(4-len(s))
  w[i]=[val/sum(a for _,a in s) for _,val in s]+[0]*(4-len(s))
  delta+=1
 print("LARRY repaired",prefix,delta,"of",len(j),"knee pivot",pivot)
Path(output).write_bytes(header+buf)
