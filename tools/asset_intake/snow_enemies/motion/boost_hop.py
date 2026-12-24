import pathlib,sys,json,numpy as np
p=pathlib.Path(sys.argv[1]);d=json.load(open(p));stem=p.stem;eye=stem=='pom_eye';root=p.parent;bb=bytearray((root/d['buffers'][-1]['uri']).read_bytes())
an=next(x for x in d['animations'] if x['name']=='attack');cs=next(c for c in an['channels'] if c['target']['path']=='translation');a=d['accessors'][an['samplers'][cs['sampler']]['output']];view=d['bufferViews'][a['bufferView']];tr=np.frombuffer(bb,dtype='<f4',count=a['count']*3,offset=view.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
metric_file=root/(stem+'_motion_metrics.json');metrics=json.load(open(metric_file))
def arc(t,start,end,height):
 if t<=start or t>=end:return 0.
 return height*np.sin(np.pi*(t-start)/(end-start))**2
for row in metrics['attack']['samples']:
 f=row['frame'];t=row['time'];delta=arc(t,.26,.47,.055) if eye else arc(t,.40,.72,.055);tr[f,1]+=delta;row['whole_model_floor']+=delta;row['target_hop']+=delta
metrics['attack']['max_visual_hop']=max(r['whole_model_floor'] for r in metrics['attack']['samples']);marker=metrics['attack']['damage_marker'];metrics['attack']['max_hop_near_hit']=max(r['whole_model_floor'] for r in metrics['attack']['samples'] if abs(r['time']-marker)<1/30)
(root/d['buffers'][-1]['uri']).write_bytes(bb);metric_file.write_text(json.dumps(metrics,indent=2));d['extras']['motion_revision']='spring-claw-attack-v5' if eye else 'heavy-bounce-polearm-v5';p.write_text(json.dumps(d,separators=(',',':')));print(stem,metrics['attack']['max_visual_hop'],metrics['attack']['max_hop_near_hit'])
