"""Preserve specialized Casey rig while removing leaked limb influence on the
body behind the right elbow. Existing
groom, hat, eyes, bottle segments and source geometry stay intact."""
import json,struct,hashlib,sys,numpy as np
from pathlib import Path
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="8d96fa0f5604828b2565d83117ddf62ac5e52da0"
ln=struct.unpack_from("<I",raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g["accessors"];B=g["bufferViews"]
def read(i):
 a=A[i];b=B[a["bufferView"]];k={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];t=np.dtype({5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]])
 return np.ndarray((a["count"],k),dtype=t,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0),strides=(b.get("byteStride",k*t.itemsize),t.itemsize))
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
names=[g["nodes"][i]["name"] for i in g["skins"][0]["joints"]]
for pi,pr in enumerate(g["meshes"][0]["primitives"]):
 if pi != 0:continue
 at=pr["attributes"];p,j,w=map(read,[at["POSITION"],at["JOINTS_0"],at["WEIGHTS_0"]]);vals=np.zeros((len(p),len(names)))
 for k in range(j.shape[1]):np.add.at(vals,(np.arange(len(p)),j[:,k]),w[:,k])
 orig=vals.copy()
 def move(src,dst,region):
  a,b=map(names.index,[src,dst]);d=vals[:,a]*region;vals[:,a]-=d;vals[:,b]+=d
 if pi==0:
  # Lower forelimb should never drive the belly behind the elbow.
  mask=(1.-smooth(.032,.115,p[:,2]))*smooth(.245,.31,p[:,1])
  for donor in ["foreelbow.R","forefetlock.R","frontlower.R","forepastern.R","forecoffin.R"]:
   move(donor,"frontupper.R",mask)
 change=np.max(abs(vals-orig),axis=1)>1e-7
 for row in np.flatnonzero(change):
  ids=np.argsort(-vals[row],kind="stable")[:4];j[row]=ids;w[row]=vals[row,ids]/vals[row,ids].sum()
 assert np.max(abs(w.sum(1)-1))<2e-5
 print(pi,"changed",int(change.sum()))
out.write_bytes(raw[:28+ln]+buf)
