import numpy as np,json,pathlib
from scipy.spatial.transform import Rotation
p=pathlib.Path('general_rig_structural/candidate');D=np.load(p/'general_anatomy_data_panel_smooth.npz');v=D['v'];j=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];rest=D['rest'];edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
spec=json.load(open(p/'general_pom_kai_anatomy_labels.json'));res={}
# Single new joint rotation, with all true descendants inherited. Actual dense source edge lengths and point displacements.
def descendants(i):
 out=[i]
 for k in range(i+1,len(names)):
  if parents[k] in out:out.append(k)
 return out
for item in spec['controls']:
 name=item['name'];i=names.index(name);sub=descendants(i)
 influence=np.sum(np.where(np.isin(j,sub),w,0),axis=1)
 changed=influence>1e-6;sel=changed[edges[:,0]]|changed[edges[:,1]];ee=edges[sel];ll=L[sel]
 # Work on actual affected edge vertices; no approximated joint positions used for deformation.
 inds,inv=np.unique(ee.ravel(),return_inverse=True);ee=inv.reshape(-1,2);vv=v[inds];weight=influence[inds];pivot=rest[i,:3,3];offset=vv-pivot
 target=20.
 if name.startswith('claw_'):target=27.
 if name.startswith('finger_'):target=24.
 if name.startswith('grip_'):target=13.
 if name.startswith('toe_'):target=20.
 if name.startswith('cape_'):target=16.
 if name.startswith('pauldron') or name.startswith('fauld') or name=='apron_front':target=15.
 if name=='eye_gaze':target=6.
 if name=='jaw_lower':target=12.
 if name.startswith('brow'):target=12.
 axes=[]
 for axis in range(3):
  def audit(a):
   peak=0.;bad=0;delta=0.
   for sign in [-1,1]:
    M=Rotation.from_rotvec(rest[i,:3,axis]*np.deg2rad(a*sign)).as_matrix();pos=vv+weight[:,None]*(offset@M.T-offset);ratio=np.linalg.norm(pos[ee[:,0]]-pos[ee[:,1]],axis=1)/ll
    peak=max(peak,float(ratio.max()));bad+=int(np.sum(ratio>1.6));delta=max(delta,float(np.max(np.linalg.norm(pos-vv,axis=1))))
   return peak,bad,delta
  low=0.;hi=target
  if audit(hi)[0]<1.53:low=hi
  else:
   for k in range(11):
    mid=(low+hi)/2
    if audit(mid)[0]<1.53:low=mid
    else:hi=mid
  safe=low*.91;peak,bad,delta=audit(safe);axes.append({'axis':axis,'degrees':safe,'peak':peak,'severe':bad,'max_vertex_displacement':delta})
 best=max((axes[0],axes[2]),key=lambda q:q['max_vertex_displacement'])
 res[name]={'all_axes':axes,'bend_axis':best['axis'],'bend_degrees':best['degrees'],'max_surface_displacement':best['max_vertex_displacement'],'peak':best['peak'],'weighted_raw':int(changed.sum())}
 print(name,'bend',best['axis'],round(best['degrees'],2),'actual motion',round(best['max_vertex_displacement'],4),'max strain',round(best['peak'],3),'limits',[(round(q['degrees'],1),round(q['peak'],2)) for q in axes],flush=True)
json.dump(res,open(p/'general_anatomy_control_audit_panel_smooth.json','w'),indent=2)
print('CONTROL_AUDIT',len(res),'all source points measured',flush=True)
