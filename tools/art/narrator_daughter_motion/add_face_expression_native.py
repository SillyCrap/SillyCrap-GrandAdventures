import numpy as np,json,pathlib,sys
P=pathlib.Path('narrator_daughter_rig');out=P/sys.argv[1];f=out/'narrator_daughter_motion.gltf';g=json.load(open(f));D=np.load(P/'source_data.npz');M=np.load(P/'face_expression.npz');v=D['V'].astype(np.float64);tri=D['faces'];rev=D['raw'];raw_n=D['N'];N=len(rev);buf=bytearray();bi=len(g['buffers'])
def append_view(a):
 a=np.ascontiguousarray(a)
 while len(buf)%4:buf.extend(b'\0')
 off=len(buf);buf.extend(a.tobytes());i=len(g['bufferViews']);g['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':a.nbytes});return i
def sparse(a):
 a=np.asarray(a,dtype='<f4');ix=np.flatnonzero(np.linalg.norm(a,axis=1)>.000025).astype('<u4');vals=a[ix];ivs=append_view(ix);vvs=append_view(vals);acc={'componentType':5126,'count':len(a),'type':'VEC3','sparse':{'count':len(ix),'indices':{'bufferView':ivs,'componentType':5125},'values':{'bufferView':vvs}}};j=len(g['accessors']);g['accessors'].append(acc);return j
def normals(vv):
 out=np.zeros_like(vv);n=np.cross(vv[tri[:,1]]-vv[tri[:,0]],vv[tri[:,2]]-vv[tri[:,0]])
 for i in range(3):np.add.at(out,tri[:,i],n)
 out/=np.maximum(np.linalg.norm(out,axis=1,keepdims=True),1e-12);return out
n0=normals(v);targets=[]
for k in ['smile','alert','quip']:
 d=M[k];nd=normals(v+d)-n0
 # Only morph local actual source face. Geometry normals are additive on existing source exact imported normals.
 nd[np.linalg.norm(nd,axis=1)<.001]=0
 targets.append({'POSITION':sparse(d[rev]),'NORMAL':sparse(nd[rev])})
prim=g['meshes'][0]['primitives'][0];assert 'targets'not in prim;prim['targets']=targets
g['meshes'][0]['weights']=[0.,0.,0.];g['meshes'][0].setdefault('extras',{})['targetNames']=['expression_smile','expression_alert','expression_quip'];g['nodes'][0]['weights']=[0.,0.,0.]
def app(a,minmax=False):
 a=np.ascontiguousarray(a,dtype='<f4');vi=append_view(a);acc={'bufferView':vi,'componentType':5126,'count':len(a),'type':'SCALAR'}
 if minmax:acc['min']=[float(a.min())];acc['max']=[float(a.max())]
 i=len(g['accessors']);g['accessors'].append(acc);return i
def add(a,times,vals):
 ta=app(times,True);va=app(np.array([list(v)+[0.] if len(v)==2 else v for v in vals]).reshape(-1));i=len(a['samplers']);a['samplers'].append({'input':ta,'output':va,'interpolation':'LINEAR'});a['channels'].append({'sampler':i,'target':{'node':0,'path':'weights'}})
for a in g['animations']:
 nm=a['name']
 if nm=='idle':add(a,[0,.5,1.1,1.5,2.3,3.2],[[0,0],[0,0],[.35,0],[.35,0],[0,0],[0,0]])
 elif nm=='walk':add(a,[0,1.1],[[0,0],[0,0]])
 elif nm=='salute':add(a,[0,.35,.74,1.24,1.88,2.10],[[0,0],[0,0],[.80,0],[1.0,0],[0,0],[0,0]])
 elif nm=='shadow_react':add(a,[0,.12,.42,.92,1.35],[[0,0],[0,.3],[0,1],[0,1],[0,.7]])
a={'name':'quip_preview','channels':[],'samplers':[],'extras':{'source_role':'isolated source quip expression preview; use independent blendshape control in story','loop':False}}
add(a,[0,.18,.48,.73,1.05],[[0,0,0],[0,0,.65],[0,0,1],[0,0,.75],[0,0,0]]);g['animations'].append(a)
name='narrator_daughter_face_expression.bin';(out/name).write_bytes(buf);g['buffers'].append({'uri':name,'byteLength':len(buf)})
g['asset']['extras']['rig_revision']='narrator-daughter-anatomical-v6-expressive-face-quip';g['extras']['face_expression']='actual original fused lip-corner/cheek and eyebrow delta targets; no fabricated open mouth; neutral original exact'
f.write_text(json.dumps(g,separators=(',',':')));print('source face additive',len(buf),'bytes')
