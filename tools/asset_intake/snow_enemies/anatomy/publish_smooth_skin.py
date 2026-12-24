import json,pathlib,numpy as np
p=pathlib.Path('general_rig_structural/candidate');F=p/'general_pom_kai.gltf';d=json.load(open(F));D=np.load(p/'general_anatomy_data_panel_smooth.npz');j=D['ids'];w=D['w'];names=list(D['names']);a=d['meshes'][0]['primitives'][0]['attributes'];oldbi=len(d['buffers'])-1;oldbuf=(p/d['buffers'][oldbi]['uri']).read_bytes()
# Split standard glTF bufferViews into two independently small standard binary skin buffers (no runtime concatenation).
bufs=[bytearray(),bytearray()]
def set_view(i,which,content):
 ac=d['accessors'][i];view=d['bufferViews'][ac['bufferView']];bb=bufs[which]
 while len(bb)%4:bb.append(0)
 off=len(bb);bb.extend(content);view.update({'buffer':oldbi+which,'byteOffset':off,'byteLength':len(content)})
set_view(a['JOINTS_0'],0,np.asarray(j[:,:4],dtype='<u2').tobytes())
set_view(a['WEIGHTS_0'],0,np.asarray(w[:,:4],dtype='<f4').tobytes())
set_view(a['JOINTS_1'],1,np.asarray(j[:,4:],dtype='<u2').tobytes())
set_view(a['WEIGHTS_1'],1,np.asarray(w[:,4:],dtype='<f4').tobytes())
i=d['skins'][0]['inverseBindMatrices'];view=d['bufferViews'][d['accessors'][i]['bufferView']];set_view(i,1,oldbuf[view.get('byteOffset',0):view.get('byteOffset',0)+view['byteLength']])
d['buffers'].pop()
for k,bb in enumerate(bufs):
 n='general_pom_kai_anatomy_v2_skin_%02d.bin'%k;(p/n).write_bytes(bb);d['buffers'].append({'uri':n,'byteLength':len(bb)})
d['extras']['anatomy_revision']='fitted_source_children_v3_smooth_panels';F.write_text(json.dumps(d,separators=(',',':')))
labels=json.load(open(p/'general_pom_kai_anatomy_labels.json'))
for item in labels['controls']:
 i=names.index(item['name']);ww=np.sum(np.where(j==i,w,0),axis=1);item.update({'weighted_vertices':int((ww>.005).sum()),'strong_vertices':int((ww>.20).sum()),'max_weight':float(ww.max()),'total_weight':float(ww.sum())})
(p/'general_pom_kai_anatomy_labels.json').write_text(json.dumps(labels,indent=2))
(p/'general_anatomy_control_audit.json').write_text((p/'general_anatomy_control_audit_panel_smooth.json').read_text())
