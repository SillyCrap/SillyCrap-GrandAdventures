import numpy as np,json
from render_field import *
w=np.load(W/'learned_implicit_field.npz');r=w['residual'].astype('f');scale=np.float32(max(abs(r.min()),abs(r.max()))/127);q=np.rint(r/scale).astype('i1')
np.savez_compressed(W/'learned_implicit_field_int8.npz',base=w['base'],residual=q,residual_scale=scale,lo=w['lo'],hi=w['hi'])
print('max quant error',abs(r-q.astype('f')*scale).max());f=Field(True);vals=[]
for i,(az,el) in enumerate(json.loads((W/'teacher_meta.json').read_text())['angles'][1:],1):
 p=render(f,az,el);d=np.load(W/f'teacher_{i:02d}.npz')['depth'];a=p['mask'];b=np.isfinite(d);c=a&b
 v={'view':i,'iou':float(c.sum()/(a|b).sum()),'depth_mae_meters_source_units':float(abs(p['depth'][c]-d[c]).mean()*.620891273021698)};vals.append(v);print(v,flush=True)
(W/'quantized_metrics.json').write_text(json.dumps({'mean_iou':float(np.mean([v['iou'] for v in vals])),'mean_depth_mae_meters_source_units':float(np.mean([v['depth_mae_meters_source_units'] for v in vals])),'views':vals},indent=2))
