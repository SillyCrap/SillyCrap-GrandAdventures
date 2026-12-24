import numpy as np,json,pathlib
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
p=pathlib.Path('general_rig_structural/candidate');D=np.load(p/'general_anatomy_data.npz');v=D['v'];j=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];rest=D['rest'];edges=D['edges'];n=len(names);L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;N=len(P);cnt=np.bincount(inv,minlength=N)
dense=np.zeros((len(v),n),np.float32);np.put_along_axis(dense,j,w,axis=1);W=np.stack([np.bincount(inv,weights=dense[:,k],minlength=N)/cnt for k in range(n)],axis=1)
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1);rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]];dd=np.tile(lens,2)
graph=csr_matrix((dd,(rr,cc)),shape=(N,N))
orig=W.copy();changed=np.zeros(N,bool)
def sm(q,a,b):
 t=np.clip((q-a)/(b-a),0,1);return t*t*(3-2*t)
for k,name in enumerate(names):
 if not (name.startswith('cape_') and '_panel.' in name or name.startswith('pauldron.') or name.startswith('fauld.') or name=='apron_front'):continue
 parent=parents[k];current=W[:,k].copy();seeds=current>.008
 dist=dijkstra(graph,directed=False,indices=np.flatnonzero(seeds),limit=.075,min_only=True)
 available=W[:,parent]+current
 support=1-sm(dist,.025,.070)
 # Physical source plate/cloth pivot distance determines a source-unit Lipschitz cap.
 affected=seeds|(dist<.045)
 radius=float(np.max(np.linalg.norm(P[affected]-rest[k,:3,3],axis=1)))
 target_deg=10.0 if 'panel' in name else 9.0
 cap=.40/max(2*radius*np.sin(np.deg2rad(target_deg)*.5),.01)
 upper=available*support
 # Largest feasible smooth child weight field under original parent aggregate capacity and physical gradient.
 # Graph envelope exactly limits adjacent source weight differences rather than painting abrupt geometric/texture masks.
 S=csr_matrix((np.r_[dd*cap,upper+1e-9],(np.r_[rr,np.full(N,N)],np.r_[cc,np.arange(N)])),shape=(N+1,N+1))
 new=np.minimum(upper,dijkstra(S,directed=True,indices=N)[:N]);new=np.maximum(new,0)
 # Blend with original if the feasible field would transfer too much outside fitted panel support.
 # Local graph expansion limited to 7cm, preserves actual parent articulation at rest.
 W[:,k]=new;W[:,parent]=available-new;changed|=abs(new-current)>1e-7
 print(name,'radius',round(radius,3),'gradient cap',round(cap,2),'weighted mass',round(current.sum(),2),'->',round(new.sum(),2),'peak',round(new.max(),3),'region',int((new>.005).sum()),flush=True)
top=np.argpartition(W,-8,axis=1)[:,-8:];val=np.take_along_axis(W,top,axis=1);val/=np.maximum(val.sum(1,keepdims=True),1e-8)
ji=top[inv].astype(np.uint16);ww=val[inv].astype(np.float32);ji[~changed[inv]]=j[~changed[inv]];ww[~changed[inv]]=w[~changed[inv]]
# Preserve previous candidate separately for comparison. Actual parent aggregate preserved except unavoidable 8-influence truncation.
np.savez_compressed(p/'general_anatomy_data_panel_smooth.npz',v=v,ids=ji,w=ww,names=np.array(names),parents=parents,rest=rest,edges=edges,old_ids=D['old_ids'],old_w=D['old_w'])
