import numpy as np,json,pathlib,shutil
src=pathlib.Path('general_tpose_rebind/runtime_arm');out=pathlib.Path('general_tpose_rebind/runtime_heavy');out.mkdir(exist_ok=True);d=json.load(open(src/'general_pom_kai.gltf'));F=json.load(open('general_tpose_rebind/heavy_native/heavy_bake_cloth_supported.json'));n=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];order=[F['names'].index(k) for k in n];nodeids=d['skins'][0]['joints'];nmap={b:i for i,b in enumerate(nodeids)};frames=F['frames'];Q=np.array([x['q'] for x in frames])[:,order];tr=np.array([x['tr'] for x in frames])[:,order];oldtr=np.array([x['old_tr'] for x in frames])[:,order]
A=np.load('general_tpose_rebind/heavy_local_polished.npz');BASE=np.load('general_tpose_rebind/jump_local_weights_32.npz');ids=A['ids'];w=A['w'];changed=np.flatnonzero(np.any(ids!=BASE['ids'],axis=1)|np.any(w!=BASE['w'],axis=1));metrics=json.load(open('general_tpose_rebind/heavy_template_metrics.json'))
# Correct visual model floor to the original actual source support envelope; never changes actor collision or damage marker.
for f,m in enumerate(metrics):tr[f,n.index('root'),1]+=max(0.,m['oldfloor'])-m['floor']
for b in d['buffers']:
 dest=out/b['uri']
 if not dest.exists():dest.symlink_to((src/b['uri']).resolve())
for b in d['images']:
 dest=out/b['uri']
 if not dest.exists():dest.symlink_to((src/b['uri']).resolve())
data=bytearray();bi=len(d['buffers']);d['buffers'].append({'uri':'general_pom_kai_heavy_template_sparse.bin','byteLength':0})
def view(a,dtype):
 a=np.asarray(a,dtype=dtype);off=len(data);data.extend(a.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':bi,'byteOffset':off,'byteLength':a.nbytes});return vi
iv=view(changed,'<u4');attr=d['meshes'][0]['primitives'][0]['attributes']
for name,arr,dtype in [('JOINTS_0',ids[:,:4],'<u2'),('JOINTS_1',ids[:,4:],'<u2'),('WEIGHTS_0',w[:,:4],'<f4'),('WEIGHTS_1',w[:,4:],'<f4')]:
 orig=d['accessors'][attr[name]].copy();orig.pop('sparse',None);orig['sparse']={'count':len(changed),'indices':{'bufferView':iv,'componentType':5125},'values':{'bufferView':view(arr[changed],dtype)}};attr[name]=len(d['accessors']);d['accessors'].append(orig)
def acc(a,kind,bounds=False):
 a=np.asarray(a,dtype='<f4');vi=view(a,'<f4');ai=len(d['accessors']);rec={'bufferView':vi,'componentType':5126,'count':len(a),'type':kind}
 if bounds:rec.update(min=a.min(0).reshape(-1).astype(float).tolist(),max=a.max(0).reshape(-1).astype(float).tolist())
 d['accessors'].append(rec);return ai
an=next(x for x in d['animations'] if x['name']=='attack');times=acc(np.linspace(0,1,len(frames)),'SCALAR',True);trans=set()
for ch in an['channels']:
 j=nmap.get(ch['target']['node'],-1);path=ch['target']['path']
 if j<0:continue
 s=an['samplers'][ch['sampler']];s['input']=times
 if path=='rotation':s['output']=acc(Q[:,j],'VEC4')
 elif path=='translation':s['output']=acc(tr[:,j],'VEC3');trans.add(j)
new_trans=[]
for j in range(len(n)):
 if j in trans or np.max(np.abs(tr[:,j]-oldtr[:,j]))<1e-7:continue
 s=len(an['samplers']);an['samplers'].append({'input':times,'output':acc(tr[:,j],'VEC3'),'interpolation':'LINEAR'});an['channels'].append({'sampler':s,'target':{'node':nodeids[j],'path':'translation'}});new_trans.append(j)
# Explicitly reset only newly animated model-relative positions to the original source rest on all other imported role clips.
for clip in d['animations']:
 if clip['name'] in ['attack','blink']:continue
 input_id=clip['samplers'][0]['input'];count=d['accessors'][input_id]['count']
 for j in new_trans:
  if any(c['target']['node']==nodeids[j] and c['target']['path']=='translation' for c in clip['channels']):continue
  t0=np.array(d['nodes'][nodeids[j]].get('translation',[0,0,0]));s=len(clip['samplers']);clip['samplers'].append({'input':input_id,'output':acc(np.tile(t0,(count,1)),'VEC3'),'interpolation':'LINEAR'});clip['channels'].append({'sampler':s,'target':{'node':nodeids[j],'path':'translation'}})
d['buffers'][bi]['byteLength']=len(data);(out/'general_pom_kai_heavy_template_sparse.bin').write_bytes(data);d['extras']['motion_revision']='commander-template-planted-hips-knees-and-physical-cape-v1';d['extras']['heavy_template_ik']='scripts/visual/frog_dog_gait.gd';d['extras']['heavy_template_cloth']='scripts/queen_cape_cloth.gd';(out/'general_pom_kai.gltf').write_text(json.dumps(d,separators=(',',':')))
for f in ['general_pom_kai_motion_contact.json','general_pom_kai_dynamic_metrics.json']:shutil.copyfile(src/f,out/f)
print('heavy actual source override rows',len(changed),'bytes',len(data),'new explicit translation controls',[n[j] for j in new_trans])
