import numpy as np,json,pathlib,shutil
from scipy.spatial.transform import Rotation
src=pathlib.Path('general_tpose_rebind/runtime_leg');out=pathlib.Path('general_tpose_rebind/runtime_arm');out.mkdir(exist_ok=True)
d=json.load(open(src/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/arm_local_polished.npz');B=np.load('general_tpose_rebind/jump_local_weights_32.npz');M=np.load('general_tpose_rebind/arm_push_polished.npz');ids=A['ids'];w=A['w'];names=list(D['names']);idx={n:i for i,n in enumerate(names)};nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)}
for b in d['buffers']:
 dest=out/b['uri']
 if not dest.exists():dest.symlink_to((src/b['uri']).resolve())
for im in d['images']:
 dest=out/im['uri']
 if not dest.exists():dest.symlink_to((src/im['uri']).resolve())
changed=np.flatnonzero(np.any(ids!=B['ids'],axis=1)|np.any(w!=B['w'],axis=1));assert len(changed)==11789
data=bytearray();bi=len(d['buffers']);d['buffers'].append({'uri':'general_pom_kai_arm_reach_sparse.bin','byteLength':0})
def view(a,dtype):
 a=np.asarray(a,dtype=dtype);off=len(data);data.extend(a.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':a.nbytes});return vi
iv=view(changed,'<u4');attr=d['meshes'][0]['primitives'][0]['attributes']
for name,arr,dtype in [('JOINTS_0',ids[:,:4],'<u2'),('JOINTS_1',ids[:,4:],'<u2'),('WEIGHTS_0',w[:,:4],'<f4'),('WEIGHTS_1',w[:,4:],'<f4')]:
 orig=d['accessors'][attr[name]].copy();orig['sparse']={'count':len(changed),'indices':{'bufferView':iv,'componentType':5125},'values':{'bufferView':view(arr[changed],dtype)}};attr[name]=len(d['accessors']);d['accessors'].append(orig)
an=next(x for x in d['animations'] if x['name']=='attack')
for ch in an['channels']:
 j=nmap.get(ch['target']['node'],-1)
 if j not in [idx[k] for k in ['upper_arm.L','forearm.L','hand.L']] or ch['target']['path']!='rotation':continue
 vals=Rotation.from_matrix(M['Q'][:,j]).as_quat();a={'bufferView':view(vals,'<f4'),'componentType':5126,'count':len(vals),'type':'VEC4'};an['samplers'][ch['sampler']]['output']=len(d['accessors']);d['accessors'].append(a)
d['buffers'][bi]['byteLength']=len(data);(out/'general_pom_kai_arm_reach_sparse.bin').write_bytes(data);d['extras']['motion_revision']='commander-physical-leg-push-and-neutral-axis-shoulder-reach-v2';(out/'general_pom_kai.gltf').write_text(json.dumps(d,separators=(',',':')))
for f in ['general_pom_kai_motion_contact.json','general_pom_kai_dynamic_metrics.json']:shutil.copyfile(src/f,out/f)
print('actual standard sparse source rows',len(changed),'new bytes',len(data),'all original leg/source buffers preserved')
