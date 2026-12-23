"""Add six measured snake jaw controls to exact Medusa digit-repaired source. Usage: python refine_medusa_snake_jaws.py prior.glb candidate.glb. Requires NumPy/SciPy and existing rig helpers."""
from refine_boss_rigs import MultiRig, fall, ss
from rig_slug import read_accessor
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
import numpy as np
import sys
import hashlib
from pathlib import Path
raw=Path(sys.argv[1]).read_bytes()
assert hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()=='029eb03c5d0bc4daad723a1c80a3176fa8f6ead7', 'Expected exact Medusa digit-repaired source'
r=MultiRig(sys.argv[1]);p=r.parts[0];P=p['P']
I=read_accessor(r.d,r.b,p['pr']['indices']).ravel().reshape(-1,3)
U,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);F=iv[I];E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);L=np.linalg.norm(U[E[:,0]]-U[E[:,1]],axis=1);G=coo_matrix((L,(E[:,0],E[:,1])),shape=(len(U),len(U))).tocsr();G+=G.T
# Only clearly open original jaws: distal low jaw seed, anatomical cheek hinge, upper lip cutoff.
spec=[
('crown.R',(0.097,.949,.072),(.075,.965,.066),.969,.977,1),
('high.L',(-.179,.890,.043),(-.159,.912,.038),.918,.927,-1),
('middle.L',(-.225,.717,.067),(-.204,.736,.062),.741,.750,-1),
('outer.R',(.243,.716,.051),(.219,.735,.047),.739,.746,1),
('lower.L',(-.175,.649,.109),(-.162,.670,.102),.674,.683,-1),
('lower.R',(.184,.649,.097),(.165,.673,.091),.675,.682,1),
]
for n,seed,h,low,high,sign in spec:
 j=r.names.index('serpent_tip.'+n); k=r.names.index('serpent.'+n)
 seed=np.argmin(np.linalg.norm(U-seed,axis=1))
 dist=dijkstra(G,indices=seed)[iv]
 hx,hy,hz=h; xx,yy,zz=P.T
 # distal chin controls, no fang influence; original upper lip stays exactly fixed.
 gate=fall(low,high,yy)*ss(-.009,.012,sign*(xx-hx))
 q=fall(.015,.045,dist)*gate
 q*=ss(.10,.65,p['w'][:,j]+p['w'][:,k])
 name='SerpentJaw.'+n;r.add(name,'serpent_tip.'+n,h)
 r.paint(p,name,q)
 # Visible independent chatter, subtle asymmetric ripples, no exaggerated jaw clipping.
 r.clip(name,'fidget',[0,0,1],[0,sign*10,-sign*4,0])
 r.clip(name,'act',[0,0,1],[0,-sign*8,sign*12,0])
 print(n,'seed',U[seed],'mask',np.sum(q>.1),'fully',np.sum(q>.85),'bounds',P[q>.1].min(0),P[q>.1].max(0))
r.finish(sys.argv[2])
