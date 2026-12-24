import json,numpy as np,pathlib,copy,shutil
P=pathlib.Path('narrator_daughter_rig');out=P/'face_final_candidate';f=out/'narrator_daughter_motion.gltf';g=json.load(open(f));B=json.load(open(P/'bones.json'));head=next(i for i,b in enumerate(B)if b['name']=='head');A=np.load(P/'eyelids.npz');buf=bytearray();bi=len(g['buffers'])
def app(array,comp,typ,target=None,minmax=False):
 a=np.ascontiguousarray(array);off=len(buf)
 while len(buf)%4:buf.extend(b'\0')
 off=len(buf);buf.extend(a.tobytes());view={'buffer':bi,'byteOffset':off,'byteLength':a.nbytes}
 if target:view['target']=target
 vi=len(g['bufferViews']);g['bufferViews'].append(view);acc={'bufferView':vi,'componentType':comp,'count':len(a),'type':typ}
 if minmax:acc['min']=a.reshape(len(a),-1).min(0).tolist();acc['max']=a.reshape(len(a),-1).max(0).tolist()
 i=len(g['accessors']);g['accessors'].append(acc);return i
n=len(A['pos']);ids=np.ascontiguousarray(A['joints'],dtype='<u2');weights=np.ascontiguousarray(A['weights'],dtype='<f4')
attrs={'POSITION':app(A['pos'].astype('<f4'),5126,'VEC3',34962,True),'NORMAL':app(A['normal'].astype('<f4'),5126,'VEC3',34962),'TEXCOORD_0':app(A['uv'].astype('<f4'),5126,'VEC2',34962),'JOINTS_0':app(ids[:,:4],5123,'VEC4',34962),'WEIGHTS_0':app(weights[:,:4],5126,'VEC4',34962),'JOINTS_1':app(ids[:,4:],5123,'VEC4',34962),'WEIGHTS_1':app(weights[:,4:],5126,'VEC4',34962)}
targets=[]
for k in ['half','closed']:
 targets.append({'POSITION':app(A[k+'_pos'].astype('<f4'),5126,'VEC3',34962,True),'NORMAL':app(A[k+'_norm'].astype('<f4'),5126,'VEC3',34962)})
idx=app(A['tri'].reshape(-1).astype('<u2'),5123,'SCALAR',34963)
name_atlas='narrator_daughter_source_eyelid_atlas.png';shutil.copyfile(P/'source_eyelid_atlas.png',out/name_atlas);image_idx=len(g['images']);g['images'].append({'uri':name_atlas,'name':'Authentic source-sampled eyelid patch atlas'});texture_idx=len(g['textures']);g['textures'].append({'source':image_idx,'sampler':0});mat=copy.deepcopy(g['materials'][0]);mat['name']='Original source skin-derived eyelid patch';mat['alphaMode']='BLEND';mat['pbrMetallicRoughness']['baseColorTexture']['index']=texture_idx;mi_material=len(g['materials']);g['materials'].append(mat)
mesh={'name':'SourceFittedEyelids','weights':[0.,0.],'extras':{'targetNames':['blink_half','blink_closed'],'source_role':'actual face fitted thin upper/lower lids; original face untouched; open tucked behind source'},'primitives':[{'attributes':attrs,'indices':idx,'material':mi_material,'targets':targets}]}
mi=len(g['meshes']);g['meshes'].append(mesh);node=len(g['nodes']);g['nodes'].append({'name':'NarratorDaughter_SourceEyelids','mesh':mi,'skin':0,'weights':[0.,0.]});g['scenes'][0]['nodes'].append(node)
def add_blink(a,times,values):
 ta=app(np.array(times,dtype='<f4'),5126,'SCALAR',minmax=True);va=app(np.array(values,dtype='<f4').reshape(-1),5126,'SCALAR');i=len(a['samplers']);a['samplers'].append({'input':ta,'output':va,'interpolation':'LINEAR'});a['channels'].append({'sampler':i,'target':{'node':node,'path':'weights'}})
for a in g['animations']:
 nm=a['name']
 if nm=='idle':add_blink(a,[0,1.43,1.49,1.54,1.59,1.65,3.2],[[0,0],[0,0],[1,0],[0,1],[1,0],[0,0],[0,0]])
 elif nm=='salute':add_blink(a,[0,.96,1.02,1.06,1.11,1.17,2.1],[[0,0],[0,0],[1,0],[0,1],[1,0],[0,0],[0,0]])
 elif nm=='shadow_react':add_blink(a,[0,.27,.32,.37,.42,.48,1.35],[[0,0],[0,0],[1,0],[0,1],[1,0],[0,0],[0,0]])
 elif nm=='walk':add_blink(a,[0,1.1],[[0,0],[0,0]])
# independent actual source lid-only preview clip for future AnimationTree/independent face controller. Not looped walking blink.
a={'name':'blink_preview','channels':[],'samplers':[],'extras':{'source_role':'source surface eyelids isolated preview','loop':False}}
add_blink(a,[0,.05,.10,.15,.20,.27],[[0,0],[1,0],[0,1],[1,0],[0,0],[0,0]]);g['animations'].append(a)
name='narrator_daughter_source_eyelids.bin';(out/name).write_bytes(buf);g['buffers'].append({'uri':name,'byteLength':len(buf)});g['asset']['extras']['rig_revision']='narrator-daughter-anatomical-v5-source-eyelids';g['extras']['eyelids']='new source-fitted anatomical surface overlays; original facial texture and source geometry unchanged';f.write_text(json.dumps(g,separators=(',',':')))
print('source fitted eyelids',n,len(A['tri']),'buffer',len(buf))
