import json,numpy as np,pathlib,copy,hashlib,sys
from scipy.spatial.transform import Rotation
base=pathlib.Path('narrator_daughter_rig');S=pathlib.Path('new-cast-source/narrator-daughter/native');out=base/'acting_native';out.mkdir(exist_ok=True)
G=json.load(open(S/'narrator_daughter.gltf'));B=json.load(open(base/'bones.json'));M=np.load(base/'motion_frames_acting.npz');D=np.load(base/'source_data.npz');W=np.load(base/'fitted_weights.npz');rev=D['raw'];joint=W['ids'][rev];weights=W['w'][rev];n=len(B)
# keep original source exact glTF geometry buffers and PNG references: unchanged source files consumed alongside motion derivative.
g=copy.deepcopy(G);g['asset']['generator']='Dot actual source anatomical bind; original native static buffers unchanged';g['asset']['extras']={'source_alias':'Crystal Ram Explorer','rig_revision':'narrator-daughter-anatomical-v4-acting-staff-clearance','source_static':'narrator_daughter.gltf','source_buffer_parity':'exact original positions normals UV indices and PNG'}
g['nodes'][0]['name']='NarratorDaughter_SourceSkin';g['nodes'][0]['extras']={'source_alias':'Crystal Ram Explorer','role':'narrator_daughter','rig_status':'source_fitted_T_pose_and_role_clips','source_neutral':'narrator_daughter.gltf'}
g['nodes'][0]['skin']=0
p=M['parents'];L=M['L0'];R=Rotation.from_matrix(L[:,:3,:3]).as_quat()
for i,b in enumerate(B):
 node={'name':b['name'],'translation':L[i,:3,3].tolist(),'rotation':R[i].tolist(),'extras':{'anatomy_role':b['kind'],'source_joint_control':True}}
 child=[int(j+1) for j in np.flatnonzero(p==i)]
 if child:node['children']=child
 g['nodes'].append(node)
g['scenes'][0]['nodes']=[0,1]
def buf(name,data):
 j=len(g['buffers']);g['buffers'].append({'uri':name,'byteLength':len(data)});(out/name).write_bytes(data);return j
def accessor(buffer,offset,data,ctype,typ,target=None,minmax=False):
 ar=np.asarray(data);v={'buffer':buffer,'byteOffset':int(offset),'byteLength':int(ar.nbytes)}
 if target:v['target']=target
 bv=len(g['bufferViews']);g['bufferViews'].append(v);a={'bufferView':bv,'componentType':ctype,'count':len(ar),'type':typ}
 if minmax:a['min']=np.asarray(ar).reshape(len(ar),-1).min(0).tolist();a['max']=np.asarray(ar).reshape(len(ar),-1).max(0).tolist()
 idx=len(g['accessors']);g['accessors'].append(a);return idx
attrs=g['meshes'][0]['primitives'][0]['attributes']
for j in range(2):
 ja=np.ascontiguousarray(joint[:,j*4:j*4+4],dtype='<u2');wa=np.ascontiguousarray(weights[:,j*4:j*4+4],dtype='<f4')
 data=ja.tobytes()+wa.tobytes();bi=buf('narrator_daughter_motion_skin_%d.bin'%j,data)
 attrs['JOINTS_'+str(j)]=accessor(bi,0,ja,5123,'VEC4',34962)
 attrs['WEIGHTS_'+str(j)]=accessor(bi,ja.nbytes,wa,5126,'VEC4',34962)
# Standard matrix column-major inverse bind, all joints exact source bind positions.
inv=np.ascontiguousarray(np.linalg.inv(M['G0']).transpose(0,2,1),dtype='<f4')
data=bytearray(inv.tobytes());bi=len(g['buffers']);inv_a=accessor(bi,0,inv,5126,'MAT4');g['skins']=[{'name':'Narrator Daughter T-pose fitted anatomical skin','inverseBindMatrices':inv_a,'skeleton':1,'joints':list(range(1,n+1))}]
def append(a,typ,minmax=False):
 ar=np.ascontiguousarray(a,dtype='<f4');off=len(data);data.extend(ar.tobytes());return accessor(bi,off,ar,5126,typ,minmax=minmax)
g['animations']=[]
for clip in ['idle','walk','salute','shadow_react']:
 times=M[clip+'_t'];q=M[clip+'_q'];tr=M[clip+'_tr'];ta=append(times,'SCALAR',True);a={'name':clip,'channels':[],'samplers':[],'extras':{'source_role':clip,'loop':clip in ['idle','walk']}}
 for i in range(n):
  for kind,array in [('rotation',q[:,i]),('translation',tr[:,i])]:
   if kind=='translation' and np.max(np.abs(array-L[i,:3,3]))<1.e-7:continue
   out_a=append(array,'VEC4' if kind=='rotation' else 'VEC3')
   sidx=len(a['samplers']);a['samplers'].append({'input':ta,'output':out_a,'interpolation':'LINEAR'});a['channels'].append({'sampler':sidx,'target':{'node':i+1,'path':kind}})
 g['animations'].append(a)
buf('narrator_daughter_motion_clips.bin',bytes(data))
g['extras']={'source_authentic':True,'geometry_buffer_sha256':[hashlib.sha256((S/x['uri']).read_bytes()).hexdigest() for x in G['buffers']],'texture_sha256':hashlib.sha256((S/G['images'][0]['uri']).read_bytes()).hexdigest(),'rigged_source':True,'source_role':'narrator_daughter','bone_count':n,'motion_source':'native fitted arm and leg IK, rooted actual source joints'}
(out/'narrator_daughter_motion.gltf').write_text(json.dumps(g,separators=(',',':')))
print('Rig',n,'nodes',len(g['nodes']),'original source triangle',D['F'].shape[0],'clips',[(x['name'],len(x['channels']))for x in g['animations']]);print('buffers',[(x['uri'],x['byteLength']) for x in g['buffers']])
