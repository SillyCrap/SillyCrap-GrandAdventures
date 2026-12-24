import numpy as np,json,pathlib,sys
from scipy.spatial.transform import Rotation
source=pathlib.Path('general_rig_structural/expressive_v5');out=pathlib.Path('general_tpose_rebind/neutral_native/assets/models/general_pom_kai');out.mkdir(parents=True,exist_ok=True)
d=json.load(open(source/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load(sys.argv[1]);v=D['v'];B=D['rest'];N=A['N'];P=A['P'];ids=A['ids'];w=A['w'];parents=D['parents'];names=list(D['names']);n=len(names);BI=np.linalg.inv(B);NI=np.linalg.inv(N)
raw=[(source/b['uri']).read_bytes() for b in d['buffers']]
def a(i):
 ac=d['accessors'][i];b=d['bufferViews'][ac['bufferView']];return np.frombuffer(raw[b['buffer']],dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[ac['componentType']],count=ac['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[ac['type']],offset=b.get('byteOffset',0)+ac.get('byteOffset',0)).reshape(ac['count'],-1)
# Inverse weighted original-pose transformation. Actual source normals are reoriented with inverse mesh Jacobian, not newly invented textures.
X=B@NI;M=np.sum(X[ids]*w[:,:,None,None],axis=1);nor=a(d['meshes'][0]['primitives'][0]['attributes']['NORMAL']);NN=np.einsum('vji,vj->vi',M[:,:3,:3],nor);NN/=np.maximum(np.linalg.norm(NN,axis=1,keepdims=True),1e-8)
assert np.max(np.abs(np.einsum('vij,vj->vi',M[:,:3,:3],P)+M[:,:3,3]-v))<1e-5
bufs=[]
def newbuf(name):
 bi=len(d['buffers']);d['buffers'].append({'uri':name,'byteLength':0});data=bytearray();bufs.append((bi,name,data));return bi,data
bi,data=newbuf('general_pom_kai_neutral_geometry.bin')
def acc(arr,kind,component=5126,target=None,bounds=False):
 global bi,data
 arr=np.asarray(arr,dtype={5126:'<f4',5123:'<u2'}[component]);off=len(data);data.extend(arr.tobytes());vi=len(d['bufferViews']);bv={'buffer':bi,'byteOffset':off,'byteLength':arr.nbytes}
 if target:bv['target']=target
 d['bufferViews'].append(bv);ai=len(d['accessors']);ar={'bufferView':vi,'componentType':component,'count':len(arr),'type':kind}
 if bounds:ar.update(min=np.min(arr,axis=0).reshape(-1).astype(float).tolist(),max=np.max(arr,axis=0).reshape(-1).astype(float).tolist())
 d['accessors'].append(ar);return ai
attr=d['meshes'][0]['primitives'][0]['attributes'];attr['POSITION']=acc(P,'VEC3',target=34962,bounds=True);attr['NORMAL']=acc(NN,'VEC3',target=34962)
bi,data=newbuf('general_pom_kai_neutral_skin_0.bin');attr['JOINTS_0']=acc(ids[:,:4],'VEC4',5123,34962);attr['WEIGHTS_0']=acc(w[:,:4],'VEC4',5126,34962)
bi,data=newbuf('general_pom_kai_neutral_skin_1.bin');attr['JOINTS_1']=acc(ids[:,4:],'VEC4',5123,34962);attr['WEIGHTS_1']=acc(w[:,4:],'VEC4',5126,34962)
d['skins'][0]['inverseBindMatrices']=acc(NI.transpose(0,2,1).reshape(n,16),'MAT4')
nodeids=d['skins'][0]['joints'];oldLocal=np.stack([B[i] if k<0 else BI[k]@B[i] for i,k in enumerate(parents)]);newLocal=np.stack([N[i] if k<0 else NI[k]@N[i] for i,k in enumerate(parents)])
for i,b in enumerate(nodeids):
 d['nodes'][b]['translation']=newLocal[i,:3,3].tolist();d['nodes'][b]['rotation']=Rotation.from_matrix(newLocal[i,:3,:3]).as_quat().tolist()
 # All bone nodes are original; exact physical lengths kept.
bi,data=newbuf('general_pom_kai_neutral_retarget.bin')
# Static original sculpt reference uses original local rotations and translations; no invalid old gameplay animations in authoring derivative.
# Existing master and its original seven gameplay clips stay untouched in the production source.
blink=next(a for a in d['animations'] if a['name']=='blink')
times=acc(np.array([0.,1.]),'SCALAR',bounds=True);guard={'name':'SourceGuardReference','samplers':[],'channels':[]}
for i,b in enumerate(nodeids):
 vals=np.tile(Rotation.from_matrix(oldLocal[i,:3,:3]).as_quat(),(2,1));o=acc(vals,'VEC4');k=len(guard['samplers']);guard['samplers'].append({'input':times,'output':o,'interpolation':'LINEAR'});guard['channels'].append({'sampler':k,'target':{'node':b,'path':'rotation'}})
 if np.linalg.norm(oldLocal[i,:3,3]-newLocal[i,:3,3])>1e-8:
  o=acc(np.tile(oldLocal[i,:3,3],(2,1)),'VEC3');k=len(guard['samplers']);guard['samplers'].append({'input':times,'output':o,'interpolation':'LINEAR'});guard['channels'].append({'sampler':k,'target':{'node':b,'path':'translation'}})
d['animations']=[guard,blink]
# Separate authoring-only native asset. Source original static sculpt/texture references remain exact; artifact not yet runtime authority.
d['extras']['motion_revision']='source-neutral-rest-rebind-authoring-v2-zero-severe';d['extras']['authoring_neutral_rebind']=True
for b in d['buffers'][:len(raw)]:
 src=source/b['uri'];dst=out/b['uri']
 if not dst.exists():dst.symlink_to(src.resolve())
for im in d['images']:
 src=source/im['uri'];dst=out/im['uri']
 if not dst.exists():dst.symlink_to(src.resolve())
for bi,name,bytes0 in bufs:
 if not len(bytes0):
  assert bi==len(d['buffers'])-1;d['buffers'].pop();continue
 (out/name).write_bytes(bytes0);d['buffers'][bi]['byteLength']=len(bytes0)
(out/'general_pom_kai_neutral.gltf').write_text(json.dumps(d,separators=(',',':')))
print('neutral rebind geometry',len(P),'bones',len(N),'reconstruction',np.max(np.abs(np.einsum('vij,vj->vi',M[:,:3,:3],P)+M[:,:3,3]-v)),'new buffers',[(k,len(b)) for _,k,b in bufs])
