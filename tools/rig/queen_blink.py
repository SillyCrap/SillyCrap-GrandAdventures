from rig_slug import *
from scipy.interpolate import PchipInterpolator
# Draw the sculpted half-open eye aperture into a very narrow horizontal
# crease; taper smoothly into fur. Retain every old target and all bind data.
def sparse_vec3(d,b,i):
 a=d['accessors'][i]
 result=read_accessor(d,b,i) if 'bufferView' in a else np.zeros((a['count'],3),np.float32)
 if 'sparse' in a:
  st=a['sparse'];i0=st['indices'];v0=st['values'];typ={5121:'u1',5123:'<u2',5125:'<u4'}[i0['componentType']]
  ib=d['bufferViews'][i0['bufferView']];vb=d['bufferViews'][v0['bufferView']]
  ix=np.frombuffer(b,dtype=typ,count=st['count'],offset=ib.get('byteOffset',0)+i0.get('byteOffset',0))
  values=np.frombuffer(b,dtype='<f4',count=3*st['count'],offset=vb.get('byteOffset',0)+v0.get('byteOffset',0)).reshape(-1,3)
  result[ix]=values
 return result

def run(src,dst):
 d,b=read_glb(src)
 for mesh in d['meshes']:
  target_names=mesh['extras']['targetNames'];assert target_names==['SoftSag','SeatedSpread','SpoonAndGrip','JarAndGrip']
  for j,p in enumerate(mesh['primitives']):
   A=p['attributes'];P=read_accessor(d,b,A['POSITION']);x,y,z=P.T;D=np.zeros_like(P)
   if j==0:
    for cx,cy in [(-.115,.653),(.092,.653)]:
     dx=x-cx
     # Source front scan. Outer corner follows the original slightly slanted eyelid.
     # Monotone profile avoids inverted triangles as the exposed eye strip closes.
     yref=y-cy-.045*dx
     a=np.array([-.072,-.044,-.027,.036,.060,.085])
     v=np.array([-.072,-.044,-.006,-.003,.036,.085])
     curve=PchipInterpolator(a,v,extrapolate=False)
     masked=(yref>a[0])&(yref<a[-1])
     warp=np.zeros(len(P));warp[masked]=curve(yref[masked])-yref[masked]
     influence=(1-ss(.061,.088,np.abs(dx)))*ss(.140,.195,z)
     D[:,1]+=warp*influence
    # Average only coincident position rows, not across different material/shape.
    Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
    S=np.zeros_like(Q);np.add.at(S,inv,D);D=S[inv]/np.bincount(inv)[inv,None]
    # Attenuate only true surface neighborhoods implicated in a foldover or
    # extreme stretch. Never allow a blink to turn an original face inside out.
    F=read_accessor(d,b,p['indices']).reshape(-1,3)
    T=inv[F]
    edge=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),axis=1),axis=0)
    vi,vj=edge.T;L=np.linalg.norm(Q[vi]-Q[vj],axis=1)
    A0=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]])
    A0len=np.linalg.norm(A0,axis=1)
    U=S/np.bincount(inv)[:,None];gain=np.ones(len(Q),np.float32)
    for iteration in range(32):
     V=Q+U*gain[:,None]
     e=np.linalg.norm(V[vi]-V[vj],axis=1)/np.maximum(L,1e-9)
     A1=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])
     cosine=np.sum(A0*A1,axis=1)/np.maximum(A0len*np.linalg.norm(A1,axis=1),1e-12)
     affected=(np.linalg.norm(U[T],axis=2)>1e-6).any(1)
     bface=affected&(A0len>1e-10)&(cosine<.10)
     bedge=(L>.0003)&(e>1.66)&((np.linalg.norm(U[vi],axis=1)>1e-6)|(np.linalg.norm(U[vj],axis=1)>1e-6))
     if not bface.any() and not bedge.any():break
     bad=np.unique(np.r_[T[bface].reshape(-1),edge[bedge].reshape(-1)])
     nextgain=gain.copy();nextgain[bad]*=.88
     nb=np.unique(np.r_[vj[np.isin(vi,bad)],vi[np.isin(vj,bad)]])
     nextgain[nb]*=.965;gain=np.minimum(gain,nextgain)
    assert not bface.any() and not bedge.any(),(bface.sum(),bedge.sum())
    D=(U*gain[:,None])[inv]
    print("blink local fold/strain guard iterations",iteration,"min cosine",cosine[affected].min(),"max edge",e[(L>.0003)].max(),"attenuated",sum(gain<.999))
    # Independently sample the complete animation interpolation, including
    # the old SpoonAndGrip mouth movement (the other three are disjoint
    # from the eye region). This preserves all original honey/seat shapes.
    M=np.linalg.norm(D,axis=1)>1e-5
    for k in [0,1,3]:
     assert np.max(np.linalg.norm(sparse_vec3(d,b,p['targets'][k]['POSITION'])[M],axis=1))<1e-6
    spoon=sparse_vec3(d,b,p['targets'][2]['POSITION'])
    faces=M[F].any(1)
    edges=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);i,j=edges.T
    for old_shape in (0.,.5,1.):
     original=P+spoon*old_shape;length=np.linalg.norm(original[i]-original[j],axis=1)
     measured=(M[i]|M[j])&(length>.0003)
     original_normals=np.cross(original[F[:,1]]-original[F[:,0]],original[F[:,2]]-original[F[:,0]])
     for frame in np.linspace(0.,1.,11):
      pos=original+D*frame
      stretch=np.linalg.norm(pos[i]-pos[j],axis=1)/np.maximum(length,1e-9)
      new_normals=np.cross(pos[F[:,1]]-pos[F[:,0]],pos[F[:,2]]-pos[F[:,0]])
      cosine=np.sum(original_normals*new_normals,axis=1)/np.maximum(np.linalg.norm(original_normals,axis=1)*np.linalg.norm(new_normals,axis=1),1e-12)
      assert stretch[measured].max()<1.67 and cosine[faces].min()>.10,(old_shape,frame,stretch[measured].max(),cosine[faces].min())
    print('blink changed',sum(np.linalg.norm(D,axis=1)>.0001),'max',np.max(abs(D[:,1])))
   # target values are independent and additive; leave original normal target
   # intact. New morph uses position-only so no unrelated normal overwrite.
   ac=add_accessor(d,b,D.astype('<f4'),5126,'VEC3',34962)
   p['targets'].append({'POSITION':ac})
  target_names.append('QueenBlink');mesh['weights'].append(0.)
 save_glb(dst,d,b)
if __name__=='__main__':
 import sys
 run(sys.argv[1],sys.argv[2])
