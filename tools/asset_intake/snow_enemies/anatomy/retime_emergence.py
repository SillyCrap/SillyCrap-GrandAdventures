# Retime the existing normalized heavyweight dig-and-pull pose sequence to exact source .1.50s without changing deformation.
import pathlib,json,numpy as np
p=pathlib.Path('general_rig_structural/candidate');F=p/'general_pom_kai.gltf';d=json.load(open(F));a=next(x for x in d['animations'] if x['name']=='emerge');inputs=set(s['input'] for s in a['samplers']);assert len(inputs)==1
ix=next(iter(inputs));ac=d['accessors'][ix];view=d['bufferViews'][ac['bufferView']];bi=view['buffer'];path=p/d['buffers'][bi]['uri'];bb=bytearray(path.read_bytes());t=np.frombuffer(bb,dtype='<f4',count=ac['count'],offset=view.get('byteOffset',0)+ac.get('byteOffset',0));old=float(t[-1]);t*=1.5/old;ac['max']=[1.5];ac['min']=[0.0];path.write_bytes(bb);F.write_text(json.dumps(d,separators=(',',':')))
metric_file=p/'general_pom_kai_dynamic_metrics.json';m=json.load(open(metric_file));m['emerge']['duration_seconds']=1.5;m['emerge']['original_normalized_pose_duration']=old
for row in m['emerge']['samples']:row['seconds']=row['time']*1.5
metric_file.write_text(json.dumps(m,indent=2));print('Retimed heavyweight emerge',old,'->',float(t[-1]),'source keys',len(t))
