"""Exact numeric candidate choreography source strain/support audit. No runtime grant."""
from pathlib import Path
import runpy
import numpy as np
from scipy.spatial.transform import Rotation
src=runpy.run_path(str(Path(__file__).with_name("fengxi_source_axis_probe.py")))
base=src["base"];world=src["world"];metrics=src["metrics"];all_vertices=src["all_vertices"];joints=src["joints"];by_name=src["by_name"];tusk_idx=src["tusk_idx"]
curves={
 "attack":{
   ("neck",2):[(0,0),(.15,-.02),(.60,-.05),(.72,-.05),(.88,.085),(1.02,.10),(1.18,.055),(1.64,0)],
   ("chest",2):[(0,0),(.50,.012),(.72,.02),(.88,.034),(1.02,.03),(1.64,0)]},
 "recoil":{
   ("head",0):[(0,0),(.13,-.075),(.27,-.045),(.59,-.012),(.90,0)],
   ("neck",0):[(0,0),(.13,.018),(.27,.012),(.90,0)]},
 "yield":{
   ("neck",0):[(0,0),(.22,.025),(.73,.065),(1.30,.10),(1.50,.10)],
   ("head",0):[(0,0),(.30,-.012),(.75,-.025),(1.30,-.025),(1.50,-.025)]},
 "stabilize":{
   ("neck",0):[(0,.10),(.33,.074),(.66,.062),(.91,.082),(1.28,.10)],
   ("head",0):[(0,-.025),(.33,-.015),(.66,-.012),(.91,-.018),(1.28,-.025)]}}
def curve(t,keys):
    for (at0,v0),(at1,v1) in zip(keys,keys[1:]):
        if t<=at1:
            q=np.clip((t-at0)/(at1-at0),0,1);q=q*q*(3-2*q)
            return v0+(v1-v0)*q
    return keys[-1][1]
def pose(role,t):
    out={i:{k:v.copy() for k,v in row.items()} for i,row in base.items()}
    for (bone,axis),keys in curves[role].items():
        idx=joints[by_name[bone]];v=np.zeros(3);v[axis]=curve(t,keys)
        out[idx]["rotation"]=(Rotation.from_quat(out[idx]["rotation"])*Rotation.from_rotvec(v)).as_quat()
    return out
fail=0
for role,s in curves.items():
    duration=max(x[-1][0] for x in s.values())
    times=sorted(set(np.linspace(0,duration,int(np.ceil(duration/.08))+1)).union({t for keys in s.values() for t,v in keys}))
    result=[]
    for t in times:
        m=metrics(pose(role,t));result.append(m)
        if m["distorted_edges_over_1.6"] or m["max_contact_band"]>.018:fail+=1
        print("FENGXI ORIGINAL COMBINED CHOREOGRAPHY",role,round(t,5),m)
    print("FENGXI ROLE SUMMARY",role,"samples",len(times),"peak edge",max(m["max_edge"] for m in result),"peak contact",max(m["max_contact_band"] for m in result),"max tusk motion",max(m["tusk_q95_motion"] for m in result))
pre=all_vertices(world(pose("attack",.72)));impact=all_vertices(world(pose("attack",1.02)))
sweep=float(np.quantile(np.linalg.norm(impact[tusk_idx]-pre[tusk_idx],axis=1),.95))
print("FENGXI AUTHORED TUSK WINDUP TO CONTACT q95 swept native surface distance",sweep)
if sweep<.07:fail+=1
print("FENGXI NUMERIC COMBINED FAIL COUNT",fail)
raise SystemExit(int(fail>0))
