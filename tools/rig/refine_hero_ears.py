"""Fit real ear cartilage controls to the asymmetric scanned hero ears.
Never touch eyelid/brow/eyes, horns, goggles, scarf, bell/mug, jaw/tongue,
existing animation tracks or original bind frames. This is articulation
readiness only; no generic ear replacement geometry.
"""
import json,struct,hashlib,sys,numpy as np
from pathlib import Path
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
name=sys.argv[1];src,out=map(Path,sys.argv[2:4]);raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=={
"stiffles":"4a2e3c31e924f497476378a1e5be0cd332802df6","larry":"0e996ea8466bc8e5c27bf88bdb627d059815adf6"}[name]
ln=struct.unpack_from("<I",raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g["accessors"];B=g["bufferViews"];skin=g["skins"][0]
def read(i):
 a=A[i];b=B[a["bufferView"]];k={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];t=np.dtype({5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]])
 return np.ndarray((a["count"],k),dtype=t,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0),strides=(b.get("byteStride",k*t.itemsize),t.itemsize))
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
pr=g["meshes"][0]["primitives"][0];at=pr["attributes"];p,j,w=map(read,[at["POSITION"],at["JOINTS_0"],at["WEIGHTS_0"]]);oj,ow=j.copy(),w.copy()
tri0=read(pr["indices"]).reshape(-1,3);v,ix=np.unique(np.round(p,5),axis=0,return_inverse=True);tri=ix[tri0]
edge=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0)
def group(mask,seedaxis,sign):
 e=edge[np.all(mask[edge],axis=1)]
 _,labels=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(v),len(v))).tocsr(),directed=False)
 cand=np.flatnonzero(mask);tip=cand[np.argmax(v[cand,seedaxis]*sign)]
 return labels[ix]==labels[tip],int((labels==labels[tip]).sum())
ns=[g["nodes"][i]["name"] for i in skin["joints"]];old_n=len(ns);inv=read(skin["inverseBindMatrices"]).copy()
vals=np.zeros((len(p),old_n),float)
for k in range(j.shape[1]):np.add.at(vals,(np.arange(len(p)),j[:,k]),w[:,k])
orig=vals.copy()
def add(parent,n,pivot):
 global inv,vals
 id=ns.index(parent); n0=skin["joints"][id]; m=inv[id].reshape(4,4).T;delta=(m@np.array([*pivot,1]))[:3];shift=np.eye(4);shift[:3,3]=-delta
 inv=np.vstack([inv,(shift@m).T.reshape(1,16)]);g["nodes"][n0].setdefault("children",[]).append(len(g["nodes"]));skin["joints"].append(len(g["nodes"]));g["nodes"].append({"name":n,"translation":delta.tolist()});ns.append(n);vals=np.column_stack([vals,np.zeros(len(p))])
def move(src,dst,amt):
 a,b=map(ns.index,[src,dst]);d=vals[:,a]*amt;vals[:,a]-=d;vals[:,b]+=d
def pin(n,amt):
 vals[:]*=(1-amt[:,None]);vals[:,ns.index(n)]+=amt
if name=="stiffles":
 for side,sign,pivot in [("L",1.,(.174,.416,.492)),("R",-1.,(-.207,.421,.388))]:
  if sign>0:
   mask=(v[:,0]>.145)&(v[:,1]>.337)&(v[:,1]<.51)&(v[:,2]>.38)&(v[:,2]<.59)
   own,n=group(mask,0,1)
   amt=own*smooth(.157,.275,p[:,0])*smooth(.337,.365,p[:,1])*(1-smooth(.486,.51,p[:,1]))*smooth(.38,.405,p[:,2])*(1-smooth(.565,.59,p[:,2]))
  else:
   mask=(v[:,0]<-.190)&(v[:,1]>.326)&(v[:,1]<.505)&(v[:,2]>.20)&(v[:,2]<.465)
   own,n=group(mask,0,-1)
   amt=own*smooth(.195,.279,-p[:,0])*smooth(.326,.353,p[:,1])*(1-smooth(.472,.505,p[:,1]))*smooth(.20,.25,p[:,2])*(1-smooth(.443,.465,p[:,2]))
  key="ear."+side;add("head",key,pivot)
  # Only original head/neck authority inside the physically connected ear.
  # Remove stray neck authority on flexible cartilage because it must turn
  # with the head. Leave jaw, eyelid, eye and other prop authority untouched.
  move("head",key,amt);move("neck",key,amt)
  print(name,key,"connected originals",n,"skin points",(vals[:,ns.index(key)]>.04).sum())
  assert n>40 and (vals[:,ns.index(key)]>.04).sum()>40
else:
 for side,pivot,tip in [("L",(.055,.759,.512),(.102,.855,.525)),("R",(-.185,.752,.424),(-.228,.852,.415))]:
  if side=="L":
   mask=(v[:,0]>.005)&(v[:,1]>.731)&(v[:,2]>.414)&(v[:,2]<.61)
  else:
   mask=(v[:,0]<-.126)&(v[:,1]>.731)&(v[:,2]>.335)&(v[:,2]<.49)
  own,n=group(mask,1,1)
  amt=own*smooth(.746,.82,p[:,1])
  key="ear."+side;keytip="ear_tip."+side;add("head",key,pivot);add(key,keytip,tip)
  move("head",key,amt);move("neck",key,amt)
  move(key,keytip,own*smooth(.815,.912,p[:,1]))
  print(name,key,"connected originals",n,"root weighted",(vals[:,ns.index(key)]>.04).sum(),"tip weighted",(vals[:,ns.index(keytip)]>.04).sum())
  assert n>40 and (vals[:,ns.index(key)]>.04).sum()>40 and (vals[:,ns.index(keytip)]>.04).sum()>25
expanded=np.pad(orig,((0,0),(0,len(ns)-old_n)));changed=np.max(abs(vals-expanded),axis=1)>1e-7
for i in np.flatnonzero(changed):
 top=np.argsort(-vals[i],kind="stable")[:4];j[i]=top;w[i]=vals[i,top]/vals[i,top].sum()
assert np.max(abs(w.sum(1)-1.))<2.e-5
assert np.array_equal(j[~changed],oj[~changed]) and np.array_equal(w[~changed],ow[~changed])
final=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(final,(np.arange(len(p)),j[:,k]),w[:,k])
protected=[i for i,n in enumerate(ns[:old_n]) if n not in ["head","neck"]]
assert np.max(abs(final[:,protected]-orig[:,protected]))<2.e-6,"Existing non-ear anatomical/prop control changed"
dat=inv.astype("<f4").tobytes();assert len(buf)%4==0
B.append({"buffer":0,"byteOffset":len(buf),"byteLength":len(dat)});buf.extend(dat)
A.append({"bufferView":len(B)-1,"componentType":5126,"count":len(inv),"type":"MAT4"});skin["inverseBindMatrices"]=len(A)-1;g["buffers"][0]["byteLength"]=len(buf)
js=json.dumps(g,separators=(",",":")).encode();js+=b" "*((-len(js))%4)
out.write_bytes(struct.pack("<4sII",b"glTF",2,12+8+len(js)+8+len(buf))+struct.pack("<I4s",len(js),b"JSON")+js+struct.pack("<I4s",len(buf),b"BIN\0")+buf)
print(name,"source",old_n,"→",len(ns),"changed",changed.sum(),"rows")
