import numpy as np,json,pathlib,shutil
from scipy.spatial.transform import Rotation
src=pathlib.Path('general_rig_structural/expressive_v5');out=pathlib.Path('general_tpose_rebind/runtime_leg');out.mkdir(exist_ok=True);d=json.load(open(src/'general_pom_kai.gltf'));D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/jump_local_weights_32.npz');M=np.load('general_tpose_rebind/jump_repaired.npz');ids=A['ids'];w=A['w'];names=list(D['names']);idx={n:i for i,n in enumerate(names)};nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)}
for b in d['buffers']:
 dest=out/b['uri']
 if not dest.exists():dest.symlink_to((src/b['uri']).resolve())
for im in d['images']:
 dest=out/im['uri']
 if not dest.exists():dest.symlink_to((src/im['uri']).resolve())
bufs=[]
def addbuf(name):
 global bi,data
 bi=len(d['buffers']);d['buffers'].append({'uri':name,'byteLength':0});data=bytearray();bufs.append((bi,name,data))
def acc(a,kind,component=5126,target=None):
 a=np.asarray(a,dtype={5126:'<f4',5123:'<u2'}[component]);off=len(data);data.extend(a.tobytes());vi=len(d['bufferViews']);rec={'buffer':bi,'byteOffset':off,'byteLength':a.nbytes}
 if target:rec['target']=target
 d['bufferViews'].append(rec);ai=len(d['accessors']);d['accessors'].append({'bufferView':vi,'componentType':component,'count':len(a),'type':kind});return ai
attr=d['meshes'][0]['primitives'][0]['attributes'];addbuf('general_pom_kai_leg_push_skin_0.bin');attr['JOINTS_0']=acc(ids[:,:4],'VEC4',5123,34962);attr['WEIGHTS_0']=acc(w[:,:4],'VEC4',5126,34962)
addbuf('general_pom_kai_leg_push_skin_1.bin');attr['JOINTS_1']=acc(ids[:,4:],'VEC4',5123,34962);attr['WEIGHTS_1']=acc(w[:,4:],'VEC4',5126,34962)
addbuf('general_pom_kai_leg_push_attack.bin');an=next(a for a in d['animations'] if a['name']=='attack');affected=[idx[k] for k in names if k.startswith(('thigh.','shin.','foot.','toe_'))]
for ch in an['channels']:
 j=nmap.get(ch['target']['node'],-1)
 if j in affected and ch['target']['path']=='rotation':an['samplers'][ch['sampler']]['output']=acc(Rotation.from_matrix(M['Q'][:,j]).as_quat(),'VEC4')
 if j==0 and ch['target']['path']=='translation':an['samplers'][ch['sampler']]['output']=acc(M['tr'],'VEC3')
for bi,name,b in bufs:(out/name).write_bytes(b);d['buffers'][bi]['byteLength']=len(b)
d['extras']['motion_revision']='commander-real-leg-load-push-extension-v1'
(out/'general_pom_kai.gltf').write_text(json.dumps(d,separators=(',',':')))
for f in ['general_pom_kai_motion_contact.json','general_pom_kai_dynamic_metrics.json']:
 shutil.copyfile(src/f,out/f)
print('source runtime leg candidate: source position UV and bones exact; only lower skin rows and attack leg/root track updated')
