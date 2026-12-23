"""Bird-only first pass: preserve the 16 stock bind frames and original clip
channels; add measured toe fans, chick wing tips and a rigid party blower mount.
Cheeks' held props, playable separated horn and runtime beak morph stay intact.
"""
import json,struct,hashlib,sys,numpy as np
from pathlib import Path
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
name=sys.argv[1];source,out=map(Path,sys.argv[2:4]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=={
"cheeks":"501162e822b97fab5ec3dee0e9c7624d7bc2dad0","cheeks_playable_airhorn":"9336f62a448cb52c96835aa20501ae10ca317b90","chick":"50149b20104bcc1b770b6c451ebaee494e58984b"}[name]
ln=struct.unpack_from("<I",raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g["accessors"];B=g["bufferViews"];skin=g["skins"][0]
def read(i):
 a=A[i];b=B[a["bufferView"]];k={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];t=np.dtype({5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]])
 return np.ndarray((a["count"],k),dtype=t,buffer=buf,offset=b.get("byteOffset",0)+a.get("byteOffset",0),strides=(b.get("byteStride",k*t.itemsize),t.itemsize))
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
prim=g["meshes"][0]["primitives"][0];at=prim["attributes"]
p,j,w=map(read,[at["POSITION"],at["JOINTS_0"],at["WEIGHTS_0"]]);oj,ow=j.copy(),w.copy()
idx=read(prim["indices"]).reshape(-1,3);v,ix=np.unique(np.round(p,5),axis=0,return_inverse=True);tri=ix[idx]
edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0)
def groups(mask):
 e=edges[np.all(mask[edges],axis=1)]
 return connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(v),len(v))).tocsr(),directed=False)[1]
ns=[g["nodes"][i]["name"] for i in skin["joints"]];assert len(ns)==16
inv=read(skin["inverseBindMatrices"]).copy()
vals=np.zeros((len(p),len(ns)))
for k in range(j.shape[1]):np.add.at(vals,(np.arange(len(p)),j[:,k]),w[:,k])
orig=vals.copy()
def add(parent,n,pivot):
 global inv,vals
 id=ns.index(parent); n0=skin["joints"][id]; m=inv[id].reshape(4,4).T;delta=(m@np.array([*pivot,1]))[:3];shift=np.eye(4);shift[:3,3]=-delta
 inv=np.vstack([inv,(shift@m).T.reshape(1,16)]);g["nodes"][n0].setdefault("children",[]).append(len(g["nodes"]));skin["joints"].append(len(g["nodes"]));g["nodes"].append({"name":n,"translation":delta.tolist()});ns.append(n);vals=np.column_stack([vals,np.zeros(len(p))])
def move(src,dst,amt):
 a,b=map(ns.index,[src,dst]);d=vals[:,a]*amt;vals[:,a]-=d;vals[:,b]+=d
def pin(n,amt):
 vals[:]*=1-amt[:,None];vals[:,ns.index(n)]+=amt
low=groups(v[:,1]<.10);ids,counts=np.unique(low[v[:,1]<.10],return_counts=True);feet=ids[np.argsort(-counts)[:2]]
# Fitted positions on the actual asymmetrical scanned foot/ankle, not an
# artificial mirrored skeleton. Distal toe fans pivot independently.
pivots={"cheeks":[(-.226,.039,-.043),(.060,.040,-.037)],"chick":[(-.133,.032,-.186),(.115,.031,-.101)]}["chick" if name=="chick" else "cheeks"]
for side,pivot in zip(["L","R"],pivots):
 group=min(feet,key=lambda c:np.linalg.norm(v[low==c].mean(0)[[0,2]]-np.array(pivot)[[0,2]]))
 own=low[ix]==group; foot="foot."+side;toe="toe_fan."+side
 add(foot,toe,pivot)
 # Existing stock sole/contact weighting stays intact; this first pass
 # transfers its existing foot authority to the accurately fitted toe fan.
 dist=np.linalg.norm(p[:,[0,2]]-np.array(pivot)[[0,2]],axis=1)
 amount=own*(1-smooth(.055,.090,p[:,1]))*smooth(.026,.070,dist)
 move(foot,toe,amount)
 print(name,toe,"weighted",(vals[:,ns.index(toe)]>.04).sum())
 assert (vals[:,ns.index(toe)]>.04).sum()>25
if name=="chick":
 # Party blower's deep protruding connected shell is detached from foot/tail
 # cross-influence. The sole new mount remains beneath the true head bone.
 add("head","chick_party_blower",(-.039,.633,.167))
 front=(v[:,1]>.44)&(v[:,2]>.15);fg=groups(front);fids,fc=np.unique(fg[front],return_counts=True)
 comp=fids[np.argmax(fc)];own=fg[ix]==comp;assert (own&(p[:,2]>.32)).sum()>40
 pin("head",own*smooth(.15,.23,p[:,2]))
 move("head","chick_party_blower",own*smooth(.235,.35,p[:,2]))
 for side,sgn in [("L",-1),("R",1)]:
  add("forearm."+side,"wing_tip."+side,(sgn*.35,.453,-.105))
  outer=smooth(.265,.368,p[:,0]*sgn)*smooth(.24,.32,p[:,1])*(1-smooth(.565,.66,p[:,1]))
  move("forearm."+side,"wing_tip."+side,outer)
 for n in ["chick_party_blower","wing_tip.L","wing_tip.R"]:print(n,"weighted",(vals[:,ns.index(n)]>.04).sum());assert (vals[:,ns.index(n)]>.04).sum()>25
expanded=np.pad(orig,((0,0),(0,len(ns)-16)));change=np.max(abs(vals-expanded),axis=1)>1e-7
for i in np.flatnonzero(change):
 top=np.argsort(-vals[i],kind="stable")[:4];j[i]=top;w[i]=vals[i,top]/vals[i,top].sum()
assert np.max(abs(w.sum(1)-1))<2.e-5
assert np.array_equal(j[~change],oj[~change]) and np.array_equal(w[~change],ow[~change])
# Appending joint bindings changes neither rest vertex/index/UV data nor
# any of the original sixteen binds, animation channels and horn mesh.
dat=inv.astype("<f4").tobytes();assert len(buf)%4==0
B.append({"buffer":0,"byteOffset":len(buf),"byteLength":len(dat)});buf.extend(dat)
A.append({"bufferView":len(B)-1,"componentType":5126,"count":len(inv),"type":"MAT4"});skin["inverseBindMatrices"]=len(A)-1
g["buffers"][0]["byteLength"]=len(buf);js=json.dumps(g,separators=(",",":")).encode();js+=b" "*((-len(js))%4)
out.write_bytes(struct.pack("<4sII",b"glTF",2,12+8+len(js)+8+len(buf))+struct.pack("<I4s",len(js),b"JSON")+js+struct.pack("<I4s",len(buf),b"BIN\0")+buf)
print(name,"source",len(ns),"joint controls; changed",change.sum(),"rows")
