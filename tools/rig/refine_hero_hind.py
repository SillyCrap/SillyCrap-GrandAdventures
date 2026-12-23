"""Repair Stiffles/Larry hind hip–thigh transitions without replacing their existing specialized rigs.
Transfer misplaced distal authority high above actual hock toward its own upper
limb, preserving the summed whole-leg influence and all lower-hoof/face/scarf paths.
"""
import hashlib,json,struct,sys
from pathlib import Path
import numpy as np
model=sys.argv[1];source,out=map(Path,sys.argv[2:4]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=={"larry":"af0dfbcceb52c763f77665a47c580d47f23bab21","stiffles":"c677ab767fde6ffd0c9d49de6aba37aae5fde241"}[model]
lo,hi,zlo,zhi=(-.60,-.535,-.22,-.13) if model=="larry" else (-.55,-.46,-.43,-.36)
ln=struct.unpack_from("<I",raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g["accessors"];B=g["bufferViews"]
def read(i):
 a=A[i];b=B[a["bufferView"]];k={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];t=np.dtype({5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]])
 return np.ndarray((a["count"],k),dtype=t,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0),strides=(b.get("byteStride",k*t.itemsize),t.itemsize))
pr=g["meshes"][0]["primitives"][0];at=pr["attributes"]
names=[g["nodes"][i]["name"] for i in g["skins"][0]["joints"]]
p,j,w=map(read,[at["POSITION"],at["JOINTS_0"],at["WEIGHTS_0"]]);original_j,original_w=j.copy(),w.copy()
vals=np.zeros((len(p),len(names)),float)
for k in range(j.shape[1]):np.add.at(vals,(np.arange(len(p)),j[:,k]),w[:,k])
original=vals.copy()
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0.,1.);return t*t*(3-2*t)
# The hock bind is y=-.655; existing calf authority on belly/thigh fur
# at y=-.45 causes 7 short body edges to elongate at +25° lower-leg flex.
# Raise only their own upstream blend; distal calf/hoof weights remain exact.
for side,sign in [("BL",1.),("BR",-1.)]:
 upper,lower,hoof=[names.index(side+k) for k in ["_upper","_lower","_hoof"]]
 region=smooth(lo,hi,p[:,1])*(1.-smooth(zlo,zhi,p[:,2]))*smooth(.005,.043,p[:,0]*sign)
 for donor in [lower,hoof]:
  delta=vals[:,donor]*region;vals[:,donor]-=delta;vals[:,upper]+=delta
 assert np.max(abs(vals[:,[upper,lower,hoof]].sum(1)-original[:,[upper,lower,hoof]].sum(1)))<1e-8
 print(side,"reweighted upper-hind vertices",int(np.sum(np.max(abs(vals[:,[upper,lower,hoof]]-original[:,[upper,lower,hoof]]),axis=1)>.0001)))
changed=np.max(abs(vals-original),axis=1)>1e-7
for i in np.flatnonzero(changed):
 top=np.argsort(-vals[i],kind="stable")[:4];j[i]=top;w[i]=vals[i,top]/vals[i,top].sum()
assert changed.sum()>15 and np.max(abs(w.sum(1)-1.))<2.e-5
assert np.array_equal(j[p[:,1]<=lo],original_j[p[:,1]<=lo]) and np.array_equal(w[p[:,1]<=lo],original_w[p[:,1]<=lo])
out.write_bytes(raw[:28+ln]+buf)
print(model,"hind transition rows",int(changed.sum()),"of",len(p),"all other mesh data untouched")
