#!/usr/bin/env python3
"""The monks: Stiffles and Larry with everything they carry taken off and a robe put on ("just strip them of their clothes and put robes over top", the owner, Dec 30).

Finds what's hat, goggles, straps, bags, blanket and mug on the painted models, takes it off and stretches skin over what was under it, grows hair where a hat was; cuts a shirt and a robe
round the body, lets the robe really hang (cloth on a solid body), sews and dyes it, bakes the folds into a skin, strings a set of prayer beads round the neck, and ties it all to the old bones.

    godot --headless --path . --script res://tools/art/dress_monks.gd -- DIR take          the two models, as plain numbers, into DIR
    python3 -B tools/art/dress_monks.py DIR [stiffles] [larry]                             DIR/{goat,llama}.bin and assets/models/monks/*_robe*.webp    (about 40 s each)
    godot --headless --path . --script res://tools/art/dress_monks.gd -- DIR               assets/models/monks/{goat,llama}.res

Needs numpy, scipy, numba, scikit-image, trimesh, pyfqmr, xatlas, Pillow. Another cut, another colour: HOW, dye_outer, dye_inner. scripts/visual/monk_wear.gd puts it on.
"""
import os, struct, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, trimesh, pyfqmr
from numba import njit
from PIL import Image
from scipy.ndimage import distance_transform_edt, label, gaussian_filter, map_coordinates
from scipy.sparse import coo_matrix, diags, eye
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from refine_model import bake
S = os.path.join(sys.argv[1], '') if len(sys.argv) > 1 else './'; R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'models', '')

# ------------------------------------------------- the models
SKIN={'stiffles':R+'stiffles_Meshy_AI_Goofy_Goat_with_Bell_20261214_texture.jpg','larry':R+'larry_Meshy_AI_Llama_Squad_Adventurer_20261214_texture.jpg'}
def load(who):
    b=open(S+who+'.bin','rb').read(); nv,ni,nb=np.frombuffer(b,np.int32,3); o=12; r=[]
    for dt,n,sh in [(np.float32,nv*3,(nv,3)),(np.float32,nv*3,(nv,3)),(np.float32,nv*2,(nv,2)),(np.int32,ni,(ni//3,3)),(np.int32,nv*nb,(nv,nb)),(np.float32,nv*nb,(nv,nb))]:
        r.append(np.frombuffer(b,dt,n,o).reshape(sh).copy()); o+=n*4
    return r
def skin(who): return np.asarray(Image.open(SKIN[who]).convert('RGB'),np.float64)/255
def look(img,uv):
    h,w=img.shape[:2]; return img[np.clip((uv[...,1]%1*h).astype(int),0,h-1),np.clip((uv[...,0]%1*w).astype(int),0,w-1)]
def weld(V):
    u,i,b=np.unique(np.round(V*2e5).astype(np.int64),axis=0,return_index=True,return_inverse=True); return i,b.ravel()
def more(who):
    b=open(S+who+'_more.bin','rb').read(); nv,ni=np.frombuffer(b,np.int32,2); return np.frombuffer(b,np.float32,nv*3,8).reshape(-1,3).astype(float),np.frombuffer(b,np.int32,ni,8+nv*12).reshape(-1,3)

# ------------------------------------------------- what are clothes
MUG=27; EARS=[28,29,30,31]
def tri_colour(img,T,F):
    c=[]
    for a,b in [(1/3,1/3),(.6,.2),(.2,.6),(.2,.2),(.45,.1),(.1,.45),(.45,.45)]:
        c.append(look(img,T[F[:,0]]*(1-a-b)+T[F[:,1]]*a+T[F[:,2]]*b))
    return np.median(np.stack(c),0)
def neighbours(G):
    e=np.sort(np.concatenate([G[:,[0,1]],G[:,[1,2]],G[:,[2,0]]]),1); t=np.tile(np.arange(len(G)),3); o=np.lexsort((e[:,1],e[:,0])); e=e[o]; t=t[o]; s=np.where((e[1:]==e[:-1]).all(1))[0]
    a=np.concatenate([t[s],t[s+1]]); b=np.concatenate([t[s+1],t[s]]); return a,b
def vote(m,a,b,area,times):
    m=m.astype(float)
    for _ in range(times):
        num=np.zeros(len(m)); den=np.zeros(len(m)); np.add.at(num,a,m[b]*area[b]); np.add.at(den,a,area[b]); m=((num+m*area*1.2)/(den+area*1.2)>.5).astype(float)
    return m>.5
def pieces(m,a,b,least):
    """Only those bits of the mask that hang together and are at least so many triangles; and no small holes in it either."""
    for want in [True,False]:
        k=(m[a]==want)&(m[b]==want); n,l=connected_components(coo_matrix((np.ones(k.sum()),(a[k],b[k])),shape=(len(m),len(m))),directed=False); c=np.bincount(l); small=(c[l]<least)&(m==want); m=np.where(small,~m,m)
    return m
def segment(who):
    V,N,T,F,B,W=load(who); img=skin(who); i,back=weld(V); G=back[F]; P=V[i].astype(float); c=tri_colour(img,T,F); mid=P[G].mean(1); area=np.linalg.norm(np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]),axis=1)/2; a,b=neighbours(G)
    r,g,bl=c.T; sat=(c.max(1)-c.min(1))/np.maximum(c.max(1),1e-3); x,y,z=mid.T
    if who=='stiffles':
        near=(z>.2)&(y>.235); m=near&(r<g*1.16)&(bl<g*.86)&(r<.8)&~((y>.36)&(z<.3)&(r>g*1.1)); m|=near&(r<g*1.25)&(c.max(1)<.32)&(y>.33); m=vote(m,a,b,area,8); m=pieces(m,a,b,60)
        fn=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); fn/=np.maximum(np.linalg.norm(fn,axis=1,keepdims=True),1e-12); horn=(r>.5)&(r>g*1.13)&(sat>.4)
        for _ in range(6):
            near_=np.zeros(len(m),bool); near_[a[m[b]]]=True; m|=near_&(y>.3)&(z>.22)&~horn&((fn[:,1]<-.05)|(r<g*1.2)|(c.max(1)<.36))
        m=pieces(m,a,b,60)
    else:
        head=(y>.28)&(z>.1); brown=(sat>.42)&(c.max(1)<.85)&(g>=bl*1.02); lens=(bl>r*1.05)&(g>r*.98)&(c.max(1)<.8); ear=(W*(np.isin(B,EARS))).sum(1)[F].mean(1)>.25; dark=(c.max(1)<.36)&(bl<r)&(z<.42)&(y>.3)
        inside=(y<.47)&(z>.4)&((r>g*2.1)|(abs(x+.04)<.09)|(z>.47)); m=np.where(head,(brown|lens|dark)&~ear&~inside,((sat>.36)|(c.max(1)<.36))&(y>-.42)&~((y>-.1)&(z>.05)&(y>.02)&(sat<.5)))
        mug=(W*(B==MUG)).sum(1)[F].mean(1)>.4; m=vote(m|mug,a,b,area,6)|mug; m=pieces(m,a,b,14); m|=mug; m[ear]=False
        # what's fastened to the bags goes with the bags
        e=m[a]==m[b]; n,l=connected_components(coo_matrix((np.ones(e.sum()),(a[e],b[e])),shape=(len(m),len(m))),directed=False); cnt=np.bincount(l)
        for k in np.where(cnt<400)[0]:
            q=l==k
            if not m[q][0] and abs(mid[q,0].mean())>.15 and -.2<mid[q,1].mean()<.15 and mid[q,2].mean()<.1: m[q]=True
            if not m[q][0] and cnt[k]<60 and mid[q,1].mean()>.3 and mid[q,2].mean()<.4 and not ear[q].any(): m[q]=True
    if who=='larry':
        for _ in range(5):
            near_=np.zeros(len(m),bool); near_[a[m[b]]]=True; purple=(bl>g*1.12)&(bl>=r*.95); m|=near_&~purple&~ear&(((sat>.3)&(c.max(1)<.8))|(c.max(1)<.42))&~((z>.44)&(y<.5))&~((y>.28)&(z>.47))
        m=pieces(m,a,b,14)
    # shreds that only the clothes held on to
    e=~m[a]&~m[b]; n,l=connected_components(coo_matrix((np.ones(e.sum()),(a[e],b[e])),shape=(len(m),len(m))),directed=False); cnt=np.bincount(l,weights=(~m).astype(float)); hem=np.zeros(len(m),bool); hem[a[m[b]]]=True
    for k in np.unique(l[hem&~m]):
        if cnt[k]<150: q=l==k; print('  shred',who,int(cnt[k]),np.round(mid[q].mean(0),2)); m[q]=True
    return V,N,T,F,B,W,P,G,back,c,m,a,b,area

# ------------------------------------------------- taking them off
# take it all off, and close what was under it
def membrane(P,G,m,stiff=1.0):
    """The corners inside the mask go where a skin stretched over the hole would have them."""
    n=len(P); rim=np.zeros(n,bool); rim[G[~m].ravel()]=True; use=np.zeros(n,bool); use[G[m].ravel()]=True; free=use&~rim
    e=np.concatenate([G[:,[0,1]],G[:,[1,2]],G[:,[2,0]]]); A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(n,n)).tocsr(); A.data[:]=1
    d=np.maximum(np.asarray(A.sum(1)).ravel(),1); L=eye(n)-diags(1/d)@A
    # pieces that aren't fastened to anything go altogether
    k,l=connected_components(A[free][:,free],directed=False); ids=np.where(free)[0]; tied=np.zeros(k,bool); near=np.asarray(A[free][:,~free&use].sum(1)).ravel()>0; tied[np.unique(l[near])]=True; loose=np.zeros(n,bool); loose[ids[~tied[l]]]=True
    free&=~loose
    return free,loose,L
def solve(L,free,X,order):
    M=L if order==1 else (L.T@L); M=M.tocsr(); X=X.copy(); X[free]=spsolve(M[free][:,free].tocsc(),-(M[free][:,~free]@X[~free])).reshape(free.sum(),-1); return X

def sample(P,G,many,rng):
    e=np.cross(P[G[:,1]]-P[G[:,0]],P[G[:,2]]-P[G[:,0]]); A=np.linalg.norm(e,axis=1); t=rng.choice(len(G),many,p=A/A.sum()); u=rng.random((many,2)); f=u.sum(1)>1; u[f]=1-u[f]; q=P[G[t]]
    return q[:,0]*(1-u.sum(1))[:,None]+q[:,1]*u[:,:1]+q[:,2]*u[:,1:], e[t]/np.maximum(A[t],1e-12)[:,None], t

# ------------------------------------------------- a solid body, and cloth on it
# a monk's robe: cut round the body, then really hung on it
STEP=.006
HOW={'stiffles':dict(lo=(-.36,-.6,-.68),hi=(.36,.42,.5),neck=((0,.035,.165),(0,.60,.80)),open=((-.045,-.055,.03),(-.60,.42,.68)),back=-.425,hem=-.355,leg=(.1,-.38),wide=1.0,plug=[((.032,.226,.4),.062),((-.10,.219,.36),.062)]),
     'larry':dict(lo=(-.42,-.78,-.62),hi=(.42,.5,.62),neck=((0,.13,.25),(0,.90,.43)),open=((-.05,-.03,.13),(-.62,.52,.58)),back=-.385,hem=-.475,leg=(.24,-.28),wide=1.1,plug=[((0,.035,.245),.112),((0,.10,.26),.104),((0,.15,.275),.1)])}
class Field:
    def __init__(s,a,lo): s.a=a.astype(np.float64); s.lo=np.array(lo,float)
    def at(s,p): return map_coordinates(s.a,((p-s.lo)/STEP).T,order=1,mode='nearest')
def solid(who,Q,G):
    h=HOW[who]; lo=np.array(h['lo']); hi=np.array(h['hi']); n=np.ceil((hi-lo)/STEP).astype(int)+1; rng=np.random.default_rng(1); A=np.linalg.norm(np.cross(Q[G[:,1]]-Q[G[:,0]],Q[G[:,2]]-Q[G[:,0]]),axis=1).sum()/2
    q,_,_=sample(Q,G,int(A/STEP**2*8),rng); e,i=more(who); q=np.r_[q,sample(e,i,150000,rng)[0]];
    for p,r in h['plug']: d=rng.normal(size=(60000,3)); q=np.r_[q,np.array(p)+d/np.linalg.norm(d,axis=1,keepdims=True)*r]
    k=np.round((q-lo)/STEP).astype(int); ok=((k>=0)&(k<n)).all(1); k=k[ok]; g=np.zeros(n,bool); g[tuple(k.T)]=True
    r=5; far=distance_transform_edt(~g)>r; l,_=label(far); out=l==l[0,0,-1] if far[0,0,-1] else l==np.argmax(np.bincount(l[far]))
    body=distance_transform_edt(~out)>r+.5; return body,lo,n
def grid(lo,n): return np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*STEP for i in range(3)],indexing='ij'),-1)
def signed(b): return (distance_transform_edt(~b)-distance_transform_edt(b))*STEP
def side(p,plane): return (p-np.array(plane[0]))@(np.array(plane[1])/np.linalg.norm(plane[1]))
def edges(F):
    e=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); o=np.concatenate([F[:,2],F[:,0],F[:,1]]); k=np.lexsort((e[:,1],e[:,0])); e=e[k]; o=o[k]; first=np.r_[True,(e[1:]!=e[:-1]).any(1)]; i=np.where(first)[0]; n=np.diff(np.r_[i,len(e)])
    return e[i],n,np.stack([o[i[n==2]],o[i[n==2]+1]],1)
def compact(V,F,*more):
    u,i=np.unique(F,return_inverse=True); return (V[u],i.reshape(F.shape))+tuple(x[u] for x in more)
def vnormals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); o=np.zeros_like(V)
    for k in range(3): np.add.at(o,F[:,k],n)
    return o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-12)
def even(V,F,times,hold,field=None,want=0.0,pull=.5):
    """Slides the corners along the cloth until the triangles are about the same size."""
    e,n,_=edges(F); N=len(V); A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(N,N)).tocsr(); d=np.asarray(A.sum(1)).ravel(); rim=np.zeros(N,bool); rim[e[n==1].ravel()]=True
    R=coo_matrix((np.ones((n==1).sum()*2),(np.r_[e[n==1][:,0],e[n==1][:,1]],np.r_[e[n==1][:,1],e[n==1][:,0]])),shape=(N,N)).tocsr(); dr=np.maximum(np.asarray(R.sum(1)).ravel(),1)
    for _ in range(times):
        q=np.where(rim[:,None],(R@V)/dr[:,None],(A@V)/d[:,None])-V; nn=vnormals(V,F); q-=np.where(rim[:,None],0,nn*(q*nn).sum(1,keepdims=True)); V=V+q*pull
        if field is not None: g=np.stack([field.at(V+np.eye(3)[k]*STEP)-field.at(V-np.eye(3)[k]*STEP) for k in range(3)],1)/(2*STEP); g/=np.maximum((g*g).sum(1,keepdims=True),.05); V=V-g*(field.at(V)-want)[:,None]
    return V
def cut(V,F,rule):
    """Trims along rule(p) = 0, moving the corners nearest the line onto it."""
    for _ in range(3):
        c=rule(V); t=(c[F].min(1)<0)&(c[F].max(1)>0); near=np.zeros(len(V),bool)
        for k in range(3):
            i,j=F[t,k],F[t,(k+1)%3]; x=c[i]*c[j]<0; near[np.where(abs(c[i[x]])<abs(c[j[x]]),i[x],j[x])]=True
        g=np.stack([rule(V+np.eye(3)[k]*1e-4)-rule(V-np.eye(3)[k]*1e-4) for k in range(3)],1)/2e-4; g/=np.maximum((g*g).sum(1,keepdims=True),.2); V=np.where(near[:,None],V-g*c[:,None],V)
    c=rule(V); keep=c[F].max(1)<1.5e-3; F=F[keep]; 
    # the biggest piece only
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]]]); k,l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(V),len(V))),directed=False); F=F[l[F[:,0]]==np.argmax(np.bincount(l[F[:,0]]))]; return compact(V,unear(F))
def unear(F):
    """Without the triangles that hang on by one side only: they'd flap."""
    for _ in range(4):
        e=np.sort(np.stack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]],1),2); k=e[...,0].astype(np.int64)*(F.max()+1)+e[...,1]; u,i,c=np.unique(k.ravel(),return_inverse=True,return_counts=True); lone=(c[i].reshape(-1,3)==1).sum(1)
        if not (lone>1).any(): break
        F=F[lone<2]
    return F
@njit(cache=True)
def tri(a,x,y,z):
    i=min(max(int(x),0),a.shape[0]-2);j=min(max(int(y),0),a.shape[1]-2);k=min(max(int(z),0),a.shape[2]-2);u=x-i;v=y-j;w=z-k
    return ((a[i,j,k]*(1-u)+a[i+1,j,k]*u)*(1-v)+(a[i,j+1,k]*(1-u)+a[i+1,j+1,k]*u)*v)*(1-w)+((a[i,j,k+1]*(1-u)+a[i+1,j,k+1]*u)*(1-v)+(a[i,j+1,k+1]*(1-u)+a[i+1,j+1,k+1]*u)*v)*w
@njit(cache=True)
def hang(X,E,R,Bn,RB,pin,sdf,lo,step,frames,subs,soft,bend,thick,grip,g,damp):
    n=len(X); V=np.zeros_like(X); h=1/60/subs; P=X.copy()
    for fr in range(frames):
        for s in range(subs):
            for i in range(n):
                P[i]=X[i]
                if pin[i]>0: continue
                V[i,1]-=g*h; V[i]*=damp; X[i]+=V[i]*h
            for pas,(EE,RR,al) in enumerate(((E,R,soft/h/h),(Bn,RB,bend/h/h))):
                for q in range(len(EE)):
                    a=EE[q,0];b=EE[q,1]; wa=0. if pin[a]>0 else 1.; wb=0. if pin[b]>0 else 1.
                    if wa+wb==0: continue
                    d=X[a]-X[b]; l=np.sqrt((d*d).sum())+1e-12; c=l-RR[q]
                    if pas==1 and c>0: continue
                    k=c/(wa+wb+al)/l; X[a]-=d*(k*wa); X[b]+=d*(k*wb)
            for i in range(n):
                if pin[i]>0: continue
                x=(X[i,0]-lo[0])/step;y=(X[i,1]-lo[1])/step;z=(X[i,2]-lo[2])/step; d=tri(sdf,x,y,z)
                if d<thick:
                    gx=tri(sdf,x+1,y,z)-tri(sdf,x-1,y,z);gy=tri(sdf,x,y+1,z)-tri(sdf,x,y-1,z);gz=tri(sdf,x,y,z+1)-tri(sdf,x,y,z-1); l=np.sqrt(gx*gx+gy*gy+gz*gz)+1e-9; m=min(thick-d,.02)/l
                    X[i,0]+=gx*m;X[i,1]+=gy*m;X[i,2]+=gz*m; gx/=l;gy/=l;gz/=l; mx=X[i,0]-P[i,0];my=X[i,1]-P[i,1];mz=X[i,2]-P[i,2]; o=mx*gx+my*gy+mz*gz
                    X[i,0]-=(mx-o*gx)*grip;X[i,1]-=(my-o*gy)*grip;X[i,2]-=(mz-o*gz)*grip
            for i in range(n): V[i]=(X[i]-P[i])/h
    return X
def tailor(who,Q,G):
    h=HOW[who]; body,lo,n=solid(who,Q,G); p=grid(lo,n); sn=side(p,h['neck']); leg=np.zeros_like(body)
    trunk=body&(sn<.05)&(p[...,2]>h['back']-.12)&~((p[...,2]<h['back']-.01)&(p[...,1]>-.12)&(abs(p[...,0])<.09))&(p[...,1]<.2)
    # room for the legs to swing
    low=trunk&(p[...,1]<-.2); r=int(.035/STEP); wide=low.copy()
    for k in range(1,r+1): wide[:,:,k:]|=low[:,:,:-k]; wide[:,:,:-k]|=low[:,:,k:]
    trunk=trunk|wide; trunk=gaussian_filter(trunk.astype(float),2.2 if who=='stiffles' else 3.4)>.5; under=np.maximum.accumulate(trunk[:,::-1,:],1)[:,::-1,:]
    s=gaussian_filter(signed(under),2.0); return body,lo,n,p,s,trunk

def settle(X,t,rim):
    e,k,_=edges(t); q=e[k==1]; A=coo_matrix((np.ones(len(q)*2),(np.r_[q[:,0],q[:,1]],np.r_[q[:,1],q[:,0]])),shape=(len(X),)*2).tocsr(); d=np.maximum(np.asarray(A.sum(1)).ravel(),1)[:,None]
    for _ in range(4): X=np.where(rim[:,None],X*.4+(A@X)/d*.6,X)
    return X
def hung_robe(who,Q,G):
    t0=time.time(); h=HOW[who]; body,lo,n,p,s,trunk=tailor(who,Q,G); f=Field(s,lo); off=.02
    v,t,_,_=marching_cubes(s,off,spacing=(STEP*1.0,)*3,step_size=2); v=v+lo; t=t[:,::-1]
    front=h['neck'][0][2]
    def rule(q):
        z=np.clip((q[:,2]-h['back'])/(front-h['back']),0,1); hem=h['hem']+.045*z**3+.03*(1-z)**6; return np.maximum.reduce([side(q,h['open']),side(q,h['neck'])+.004,h['back']+.35*np.clip(-.02-q[:,1],0,.3)**1.0*0-q[:,2],hem-q[:,1]])
    v,t=cut(v,t,rule); v=even(v,t,25,None,f,off); v,t=cut(v,t,rule); v=even(v,t,10,None,f,off); e,k,o=edges(t); 
    # what it lies on: the smooth body, legs and all
    coll=gaussian_filter(signed(body|trunk),1.6); nn=vnormals(v,t); ee=v[e[:,0]]-v[e[:,1]]; m=nn[e[:,0]]+nn[e[:,1]]; m/=np.linalg.norm(m,axis=1,keepdims=True)+1e-9; flat=abs(m[:,1])>.75; tx=np.stack([m[:,2],0*m[:,0],-m[:,0]],1); tx/=np.linalg.norm(tx,axis=1,keepdims=True)+1e-9; tx[flat]=[0,0,1]
    big=1.17; R=np.sqrt((ee**2).sum(1)+(big*big-1)*(ee*tx).sum(1)**2); RB=np.linalg.norm(v[o[:,0]]-v[o[:,1]],axis=1)*1.02
    pin=np.zeros(len(v)); rim=np.unique(e[k==1]); top=np.maximum(side(v[rim],h['open']),side(v[rim],h['neck'])+.004)>-3e-3; pin[rim[top]]=1; rng=np.random.default_rng(5); X=v.copy(); X+=nn*(rng.normal(size=(len(v),1))*.0015)*(pin==0)[:,None]
    g=Field(coll,lo); q=X[pin>0]; gr=np.stack([g.at(q+np.eye(3)[i]*STEP)-g.at(q-np.eye(3)[i]*STEP) for i in range(3)],1)/(2*STEP); gr/=np.maximum((gr*gr).sum(1,keepdims=True),.1); X[pin>0]=q-gr*(g.at(q)-(.0125 if who=='stiffles' else .0185))[:,None]
    X=hang(X,e.astype(np.int64),R,o.astype(np.int64),RB,pin,coll,lo,STEP,220,10,2e-7,3e-6,.0125 if who=='stiffles' else .0185,.35,9.8*1.0,.9985); rim_=np.zeros(len(v),bool); rim_[rim]=True; X=settle(X,t,rim_); return v,X,t

# ------------------------------------------------- colours, weights
# colours, weights, beads: everything that makes a robe out of a hung cloth
def finer(V,times,F):
    a,b=V,F
    for _ in range(times): a,b=trimesh.remesh.subdivide_loop(a,b,iterations=1)
    return np.asarray(a),np.asarray(b)
def from_rim(V,F,reach):
    e,k,_=edges(F); w=np.linalg.norm(V[e[:,0]]-V[e[:,1]],axis=1); A=coo_matrix((w,(e[:,0],e[:,1])),shape=(len(V),)*2).tocsr(); r=np.unique(e[k==1]); d=dijkstra(A,directed=False,indices=r,min_only=True,limit=reach); return np.minimum(d,reach)
def hollow(V,F,times=6):
    """How far down in a fold every corner is: + on the ridges, - in the valleys."""
    e,_,_=edges(F); A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(V),)*2).tocsr(); d=np.asarray(A.sum(1)).ravel()[:,None]; U=V.copy(); n=vnormals(V,F)
    for _ in range(times): U=(A@U)/d
    return ((V-U)*n).sum(1)
def noise(p,cell,seed):
    q=p/cell; i=np.floor(q).astype(np.int64); f=q-i; f=f*f*(3-2*f); o=0
    for k in range(8):
        c=i+np.array([k&1,k>>1&1,k>>2&1]); h=(c*np.array([73856093,19349663,83492791])).sum(1)+seed*2654435761; h=(h^(h>>13))*1274126177; r=((h^(h>>16))&0xffff)/65535.; o=o+r*np.prod(np.where([k&1,k>>1&1,k>>2&1],f,1-f),1)
    return o
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a+(np.asarray(b)-a)*np.asarray(t)[:,None]
SAFFRON=np.array([.93,.50,.075]); DEEP=np.array([.60,.20,.045]); LIGHT=np.array([1.0,.70,.22]); GOLD=np.array([.98,.80,.34]); WINE=np.array([.47,.075,.085]); WINE_D=np.array([.23,.03,.05]); WINE_L=np.array([.66,.17,.15])
def dye_outer(who,rest,V,F):
    """Colour for every corner of the fine cloth, and how far it stands out."""
    k=1.0 if who=='stiffles' else 1.22; n=vnormals(rest,F); h=hollow(V,F,8); h=h/(np.std(h)*1.6+1e-9); C=np.tile(SAFFRON,(len(V),1)); C=mix(C,DEEP,smooth(.1,-1.5,h)*.75); C=mix(C,LIGHT,smooth(.2,1.6,h)*.6); up=np.zeros(len(V))
    z=rest[:,2]+(noise(rest,.07,3)-.5)*.007; down=np.where(rest[:,1]<.0,-rest[:,1],0)+(noise(rest,.06,4)-.5)*.007
    # sewn together out of strips, the way such robes are
    cell=.105*k; a=abs((z/cell)%1-.5)*cell; row=np.floor(z/cell); lvl=.125*k; b=abs(((down+row%2*lvl*.5)/lvl)%1-.5)*lvl; seam=np.minimum(np.where(a>cell/2-.5*0-1,cell/2-a,9),np.where(rest[:,1]<-.01,lvl/2-b,9)); piece=row*7+np.floor((down+row%2*lvl*.5)/lvl); tone=np.sin(piece*12.9898)*43758.5453; tone=tone-np.floor(tone); C=C*(0.93+.13*tone)[:,None]
    C=mix(C,DEEP,smooth(.0032*k,.0010*k,seam)*.5); up-=smooth(.005*k,.0,seam)*.0016; C=mix(C,LIGHT,smooth(.004*k,.006*k,seam)*smooth(.0085*k,.0065*k,seam)*.28)
    # the border
    d=from_rim(V,F,.06); w=.021*k; wide=smooth(w+.0015,w-.0015,d); C=mix(C,mix(np.tile(WINE,(len(V),1)),WINE_L,smooth(0,1.6,h)*.6),wide*.93); C=mix(C,GOLD,smooth(.0022*k,.0012*k,abs(d-w))*.95); C=mix(C,GOLD,smooth(.0014*k,.0006*k,abs(d-w*.45))*.8); up+=wide*.0012+smooth(.004*k,.0,d)*.0025
    # honeycomb, stitched in gold on both flanks
    for s in (1,-1):
        mid=np.array([0,-.115,-.215]) if who=='stiffles' else np.array([0,-.15,-.09]); q=np.stack([(rest[:,2]-mid[2])*s,rest[:,1]-mid[1]],1); on=(rest[:,0]*s>0)&(abs(n[:,1])<.8)
        for cx,cy,r in [(0,0,1),(1.5,.866,1),(-1.5,.866,1),(0,1.732,1),(0,-1.732,.0),(1.5,-.866,.0)]:
            if r==0: continue
            R=.0235*k; x=q[:,0]-cx*R*1.12; y=q[:,1]-cy*R*1.12; hx=np.maximum(abs(y),abs(y)*.5+abs(x)*.866)/.866; line=smooth(.0026*k,.0012*k,abs(hx-R))*on; C=mix(C,GOLD,line); up+=line*.0012; fill=smooth(R*.62,R*.5,hx)*on*(.75 if (cx,cy)!=(0,0) else .95); C=mix(C,GOLD if (cx,cy)==(0,0) else LIGHT,fill*.8)
    # washed often, and mud along the bottom
    C=C*(.93+.14*noise(V,.0045,7)*1.0)[:,None]; C=C*(.94+.12*noise(V,.05,8))[:,None]; low=rest[:,1]-rest[:,1].min(); C=mix(C,[.33,.22,.14],smooth(.05*k,0,low+(noise(rest,.02,9)-.5)*.05)*.45); return np.clip(C,0,1),up
def dye_inner(who,V,F):
    k=1.0 if who=='stiffles' else 1.22; h=hollow(V,F,8); h=h/(np.std(h)*1.6+1e-9); C=np.tile(WINE,(len(V),1)); C=mix(C,WINE_D,smooth(.1,-1.5,h)*.7); C=mix(C,WINE_L,smooth(.2,1.6,h)*.5); d=from_rim(V,F,.05); C=mix(C,GOLD,smooth(.0018*k,.0008*k,abs(d-.014*k))*.9); up=smooth(.012*k,.004*k,d)*.003; C=C*(.9+.2*noise(V,.0045,17))[:,None]; return np.clip(C*(.93+.14*noise(V,.05,18))[:,None],0,1),up
def weights(who,P,Q,G,m,B,W,Bi,Wi,V,F,legs,times):
    """The cloth moves with what's under it; the skirt only half follows the legs."""
    names=dict(stiffles=(range(16,19),range(19,22),range(23,26),range(26,29),[22,9,29,30]),larry=(range(13,16),range(16,19),range(21,24),range(24,27),[20,19,27,28,29,30,31]))[who]; full=np.zeros((len(P),32)); np.add.at(full,(np.arange(len(P))[:,None],Bi),Wi)
    for r,to in [(names[0],2),(names[1],2),(names[2],1),(names[3],1)]:
        for j in r: full[:,to]+=full[:,j]*(1-legs); full[:,j]*=legs
    for j in names[4]: full[:,1 if j in (20,22,27) else 2]+=full[:,j]; full[:,j]=0
    ok=np.zeros(len(P),bool); ok[G[~m].ravel()]=True; d,i=cKDTree(P[ok]).query(V,k=24); s=.02+d[:,:1]; w=np.exp(-(d/s)**2); o=np.einsum('ij,ijk->ik',w,full[ok][i]); o/=o.sum(1,keepdims=True); e,_,_=edges(F); A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(V),)*2).tocsr(); c=np.asarray(A.sum(1)).ravel()[:,None]
    for _ in range(times): o=o*.5+(A@o)/c*.5
    return o
def four(o):
    i=np.argsort(-o,1)[:,:4]; w=np.take_along_axis(o,i,1); w/=w.sum(1,keepdims=True); return i.astype(np.int32),w.astype(np.float32)
def fewer(V,F,many):
    s=pyfqmr.Simplify(); s.setMesh(V,F); s.simplify_mesh(target_count=many,aggressiveness=3,preserve_border=True,verbose=0); v,f,_=s.getMesh(); return np.asarray(v,float),np.asarray(f,np.int64)


# ------------------------------------------------- one monk
def monk(who):
    """Undresses one of them, and dresses him again."""
    name={'stiffles':'goat','larry':'llama'}[who]; t0=time.time(); say=lambda *a: print('%5.1f'%(time.time()-t0),name,*a,flush=True); size=1.0 if who=='stiffles' else 1.25; V,N,T,F,B,W,P,G,back,c,m,a,b,area=segment(who); h=HOW[who]; out=[]
    free,loose,L=membrane(P,G,m); Q=solve(L,free,P,1); Q=solve(L,free,Q,2); body,lo,n=solid(who,Q,G); rest,X,t=hung_robe(who,Q,G); say('hung',len(t))
    # the shirt under it
    s=gaussian_filter(signed(body),1.5 if who=='stiffles' else 2.4); f=Field(s,lo); off=.0065 if who=='stiffles' else .011; iv,it,_,_=marching_cubes(s,off,spacing=(STEP,)*3,step_size=2); iv=iv+lo; it=it[:,::-1]; k=1 if who=='stiffles' else 1.3; sl=-.245 if who=='stiffles' else -.30
    def rule(q): return np.maximum.reduce([side(q,h['neck']),-.075-side(q,h['open']),sl+.35*np.clip(q[:,2]-.02,0,.1)*0-q[:,1]])
    iv,it=cut(iv,it,rule); iv=even(iv,it,25,None,f,off); iv,it=cut(iv,it,rule); iv=even(iv,it,8,None,f,off); nn=vnormals(iv,it); wr=(np.sin(iv[:,1]/.0075+noise(iv,.05,31)*9)*noise(iv,.045,32)**2)*.0028; iv=iv+nn*wr[:,None]
    say('shirt',len(it))
    # fine versions, dyed
    r1,ft=finer(rest,2,t); X1,ft=finer(X,2,t); c1,up=dye_outer(who,r1,X1,ft); X1=X1+vnormals(X1,ft)*up[:,None]; i1,fi=finer(iv,2,it); c2,up2=dye_inner(who,i1,fi); i1=i1+vnormals(i1,fi)*up2[:,None]; say('dyed',len(ft),len(fi))

    Bi=np.zeros((len(P),B.shape[1]),int); Wi=np.zeros((len(P),W.shape[1])); Bi[back]=B; Wi[back]=W; NW=np.zeros_like(P); NW[back]=N
    W_=lambda q,f,legs,times: four(weights(who,P,Q,G,m,B,W,Bi,Wi,q,f,legs,times))
    # --- the cloth, light
    v1,f1=fewer(X,t,3400 if who=='stiffles' else 3800); v2,f2=fewer(iv,it,900 if who=='stiffles' else 1100); say('cloth',len(f1),len(f2))
    def lipped(v,f,wide):
        """The edge turned in, so that it's as thick as cloth."""
        e,k,_=edges(f); half=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); rimset=set(map(tuple,e[k==1])); r=np.array([x for x in half if (min(x),max(x)) in rimset]); n=vnormals(v,f); ids=np.unique(r); new=np.full(len(v),-1); new[ids]=np.arange(len(ids))+len(v)
        A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(v),)*2).tocsr(); inw=(A@v)/np.asarray(A.sum(1)).ravel()[:,None]-v; inw-=n*(inw*n).sum(1,keepdims=True); inw/=np.maximum(np.linalg.norm(inw,axis=1,keepdims=True),1e-9)
        w=np.r_[v,v[ids]-n[ids]*wide+inw[ids]*wide*.6]; q=np.r_[f,np.stack([r[:,1],r[:,0],new[r[:,0]]],1),np.stack([r[:,1],new[r[:,0]],new[r[:,1]]],1)]; return w,q
    q1,g1=lipped(v1,f1,.008*size); q2,g2=lipped(v2,f2,.006*size); lv=np.r_[q1,q2]; lf=np.r_[g1,g2+len(q1)]; HV=np.r_[X1,i1]; HF=np.r_[ft,fi+len(X1)]; HC=np.r_[c1,c2]*255
    away=np.array([10.,0,0]); HV[len(X1):]+=away; lv[len(q1):]+=away; v,f,n,tan,uv,skin_,nm=bake(HV,HF,lambda hit,w:(HC[HF[hit]]*w[:,:,None]).sum(1),lv,lf,1024,say); v=np.where(v[:,:1]>5,v-away,v); lv[len(q1):]-=away
    outer=cKDTree(q1).query(v)[0]<cKDTree(q2).query(v)[0]; bo=np.zeros((len(v),4),np.int32); wo=np.zeros((len(v),4),np.float32)
    b1,w1=W_(q1,g1,.45,26); b2,w2=W_(q2,g2,.8,6); i=cKDTree(q1).query(v)[1]; j=cKDTree(q2).query(v)[1]; bo=np.where(outer[:,None],b1[i],b2[j]); wo=np.where(outer[:,None],w1[i],w2[j])
    D=R+'monks/'; os.makedirs(D,exist_ok=True); skin_.save(D+name+'_robe.webp',quality=93,method=6); nm.save(D+name+'_robe_n.webp',quality=95,method=6); hem=lv[:,1].min(); loose=np.where(outer,smooth(-.10*size,hem,v[:,1]),0.0); lc=np.stack([loose,outer*1.0,noise(v,.09,41)],1); out.append(('Robe','robe',v,n,uv,lc,bo,wo,f))
    # --- what's left of the body to see
    cv=np.r_[X,iv]; cf=np.r_[t,it+len(X)]; cn=vnormals(cv,cf); rim=np.r_[from_rim(X,t,.2),from_rim(iv,it,.2)]; nq=vnormals(Q,G); dist,i=cKDTree(cv).query(Q); gap=((cv[i]-Q)*cn[i]).sum(1); shirt_=i>=len(X); hid=np.where(shirt_,dist<.085*size,dist<.06*size)&np.where(shirt_,(gap>-.075*size)&(rim[i]>.030*size),(gap>-.02*size)&(rim[i]>.05*size)&((nq*cn[i]).sum(1)>-.2));
    gone=hid[G].all(1); skinny=~m&~gone; say('body',len(G),'->',skinny.sum(),'patched',(m&~gone).sum())
    u,ix=np.unique(F[skinny],return_inverse=True); out.append(('Body','body',V[u],N[u],T[u],None,B[u][:,:4],W[u][:,:4],ix.reshape(-1,3)))
    # --- new skin where the clothes were
    pm=m&~gone; vc=np.zeros((len(P),3)); vn=np.zeros(len(P)); [np.add.at(vc,G[~m][:,k],c[~m]) for k in range(3)]; [np.add.at(vn,G[~m][:,k],1) for k in range(3)]; vc/=np.maximum(vn,1)[:,None]; wool=np.array([.83,.76,.66]) if who=='larry' else np.array([.55,.43,.34]); vc=np.where((vn>0)[:,None],vc,wool)
    if who=='larry': k=(vn>0)&((vc.max(1)<.6)|((vc.max(1)-vc.min(1))/np.maximum(vc.max(1),.01)>.4)); vc[k]=wool
    free,loose,L=membrane(P,G,m); vc=solve(L,free,vc,1); ns=np.where((free)[:,None],nq,NW); ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),1e-9); pv,pf,pc,pn,pid=compact(Q,G[pm],vc,ns,np.arange(len(P)))
    pw=weights(who,P,Q,G,m,B,W,Bi,Wi,pv,pf,1.0,3); pb,pwt=four(pw)
    # --- hair
    rng=np.random.default_rng(11); hv=[];hf=[];hc=[];hn=[];at_=[]
    def lock(p,n,d,long,wide,lift,droop,cols,ridge=.35):
        s=np.cross(n,d); s/=np.linalg.norm(s)+1e-9; k=sum(len(x) for x in hv); rows=[]; q=p-n*.006*size; dr=d*(1-lift)+n*lift; dr/=np.linalg.norm(dr)
        prof=[(.0,.72),(.3,1.0),(.62,.8),(.86,.4)]; last=0; nn=n
        for (tt,w) in prof:
            q=q+dr*long*(tt-last); last=tt; nn=np.cross(dr,s)*-1; nn=nn if (nn@n)>0 else -nn; rows+= [q-s*wide*w*.5,q+nn*wide*ridge*w,q+s*wide*w*.5]; dr=dr-n*droop*.45-np.array([0,1,0])*droop*.25; dr/=np.linalg.norm(dr)
        rows.append(q+dr*long*(1-last)); r=np.array(rows); f_=[]
        for a_ in range(3):
            for b_ in range(2): i0=a_*3+b_; f_+=[(i0,i0+3,i0+1),(i0+1,i0+3,i0+4)]
        f_+=[(9,12,10),(10,12,11)]; f_=np.array(f_); ce=np.cross(r[f_[0][1]]-r[f_[0][0]],r[f_[0][2]]-r[f_[0][0]]); f_=f_ if ce@n<0 else f_[:,::-1]
        tone=rng.uniform(.9,1.08); cc=[]
        for a_,(tt,_) in enumerate(prof): base=cols[0]*(1-tt)+cols[1]*tt if tt<.5 else cols[1]*(1-(tt-.5)*2)+cols[2]*(tt-.5)*2; cc+=[base*.88*tone,base*1.06*tone,base*.88*tone]
        cc.append(cols[2]*tone); hv.append(r); hf.append(f_+k); hc.append(np.array(cc)); o=np.tile(nn*.4+n*.6,(13,1)); o[0::3][:5]-=s*.5; o[2::3]+=s*.5; hn.append(o/np.linalg.norm(o,axis=1,keepdims=True)); at_.append(p)
    head=(pv[pf][:,:,1].mean(1)>.25); q,nn,tt=sample(pv,pf[head],4000,rng); nn*=-1 if ((nn*pn[pf[head]][tt].mean(1)).sum(1)<0).mean()>.5 else 1; got=[]
    if who=='stiffles':
        o=np.array([-.005,.375,.255]); cols=(np.array([.27,.19,.14]),np.array([.52,.39,.29]),np.array([.80,.68,.53]))
        for p,n0 in zip(q,nn):
            if len(got)>=74: break
            if got and np.linalg.norm(np.array(got)-p,axis=1).min()<.0125: continue
            got.append(p); d=(p-o)*np.array([1.5,.2,1]); d/=np.linalg.norm(d)+1e-6; d=d*.75+np.array([0,-.15,.75])+rng.normal(size=3)*.38; n1=n0*.6+np.array([0,.8,.2]); n1/=np.linalg.norm(n1); d-=n1*(d@n1); d/=np.linalg.norm(d); front=smooth(.33,.38,p[2]); lock(p,n1,d,rng.uniform(.055,.085)*(1-.35*front),rng.uniform(.020,.028),rng.uniform(.35,.62),rng.uniform(.25,.5),cols)
    else:
        cols=(np.array([.60,.52,.43]),np.array([.80,.74,.65]),np.array([.95,.91,.84]))
        for p,n0 in zip(q,nn):
            if len(got)>=150: break
            if p[2]>.405 and p[1]<.555 and -.15<p[0]<.06: continue   # the face itself is smooth
            if got and np.linalg.norm(np.array(got)-p,axis=1).min()<.021: continue
            got.append(p); d=np.array([0,-1,0])+rng.normal(size=3)*.22; 
            if p[1]>.555: d=np.array([(p[0]+.045)*3,-.35,.8])+rng.normal(size=3)*.3
            d-=n0*(d@n0); d/=np.linalg.norm(d)+1e-9; lock(p-n0*.004,n0,d,rng.uniform(.045,.062),rng.uniform(.030,.040),rng.uniform(.16,.34),rng.uniform(.3,.6),cols)
    hv=np.concatenate(hv);hf=np.concatenate(hf);hc=np.concatenate(hc);hn=np.concatenate(hn); say('locks',len(got),len(hf))
    hb=np.tile([[4,0,0,0]],(len(hv),1)).astype(np.int32); hw=np.tile([[1,0,0,0]],(len(hv),1)).astype(np.float32)
    # --- prayer beads: a string of them, let go round the neck
    many=30 if who=='stiffles' else 34; coll=gaussian_filter(signed(body),1.5 if who=='stiffles' else 2.2); fld=Field(coll,lo); ax=np.array(h['neck'][1])/np.linalg.norm(h['neck'][1]); ce=np.array(h['neck'][0])-ax*(.035 if who=='stiffles' else .055); s1=np.array([1.,0,0]); s2=np.cross(ax,s1); ang=np.arange(many*2)/(many*2)*2*np.pi; ring=[]
    for a_ in ang:
        dr=s1*np.cos(a_)+s2*np.sin(a_); r=.02
        while fld.at((ce+dr*r)[None])[0]<.03*size and r<.4: r+=.004
        ring.append(ce+dr*r)
    ring=np.array(ring); topi=int(np.argmax(ring[:,1]-ring[:,2]*.6)); ring=np.roll(ring,-topi,0); n_=len(ring); E=np.stack([np.arange(n_),(np.arange(n_)+1)%n_],1); per=np.linalg.norm(ring[E[:,0]]-ring[E[:,1]],axis=1).sum()*1.16; rad=per/many*.47; pin=np.zeros(n_); pin[[0,1,n_-1]]=1
    ring=hang(ring.copy(),E.astype(np.int64),np.full(n_,per/n_),np.zeros((0,2),np.int64),np.zeros(0),pin,coll,lo,STEP,260,10,1e-9,1e-6,.0125*size+rad*.8+.004,.15,9.8,.995); say('beads r %.4f'%rad)
    def ball(p,r,col,sq=1.0,ax_=None):
        t_=trimesh.creation.icosphere(subdivisions=1,radius=1.0); q_=np.asarray(t_.vertices); n0=q_.copy(); v_=q_*r*np.array([1,sq,1]); sh=.75+.25*q_[:,1:2]; return v_+p,np.asarray(t_.faces)[:,::-1],np.clip(np.array(col)*sh,0,1),n0
    bv=[];bf=[];bc=[];bn=[]
    low=int(np.argmin(ring[:,1]))//2*2
    def add(x): k=sum(len(y) for y in bv); bv.append(x[0]);bf.append(x[1]+k);bc.append(x[2]);bn.append(x[3])
    for i_ in range(0,n_,2): add(ball(ring[i_],rad*(1.0 if i_!=low else 1.65),[.36,.15,.07] if i_!=low else [.20,.66,.42]) if i_!=low and (i_//2)%8 else ball(ring[i_],rad*(1.65 if i_==low else 1.12),[.20,.66,.42] if i_==low else [.93,.66,.22]))
    pl=ring[low]; g_=np.array([fld.at((pl+np.eye(3)[k_]*STEP)[None])[0]-fld.at((pl-np.eye(3)[k_]*STEP)[None])[0] for k_ in range(3)]); g_/=np.linalg.norm(g_)
    for k_ in range(9):   # the tassel
        a_=k_/9*2*np.pi; top_=pl-np.array([0,rad*1.5,0])+g_*.004; o_=np.array([np.cos(a_),0,np.sin(a_)])*rad*.75; q_=np.array([top_+o_*.4,top_+o_*1.0-np.array([0,rad*2.2,0]),top_+o_*1.25-np.array([0,rad*4.6,0]),top_+np.array([-o_[2],0,o_[0]])*.8+o_*.6-np.array([0,rad*4.4,0]),top_+np.array([-o_[2],0,o_[0]])*.6+o_*.5-np.array([0,rad*2.2,0])]); f_=np.array([[0,1,4],[1,2,3],[1,3,4]]); add((q_,f_,np.array([[.62,.12,.08]]*2+[[.85,.22,.12]]*2+[[.62,.12,.08]]),np.tile(o_/np.linalg.norm(o_),(5,1))))
    bv=np.concatenate(bv);bf=np.concatenate(bf);bc=np.concatenate(bc);bn=np.concatenate(bn); fb=np.stack([np.arange(n_),(np.arange(n_)+1)%n_,(np.arange(n_)+2)%n_],1); rb=weights(who,P,Q,G,m,B,W,Bi,Wi,ring,fb,.3,3)
    near=cKDTree(ring[::2]).query(bv)[1]*2; bb,bw=four(rb[near]); say('beads',len(bf))
    q_=np.r_[pv,hv]; out.append(('Fur','fur',q_,np.r_[pn,hn],None,np.r_[pc,np.clip(hc,0,1)],np.r_[pb,hb],np.r_[pwt,hw],np.r_[pf,hf+len(pv)])); out.append(('Beads','beads',bv,bn,None,bc,bb,bw,bf))
    with open(S+name+'.bin','wb') as o:
        o.write(struct.pack('<i',len(out)))
        for nm_,mat,v_,n_1,uv_,c_,b_,w_,f_ in out:
            for s_ in (nm_,mat): e_=s_.encode(); o.write(struct.pack('<i',len(e_))+e_)
            o.write(struct.pack('<4i',len(v_),len(f_)*3,uv_ is not None,c_ is not None)); o.write(np.asarray(v_,np.float32).tobytes()+np.asarray(n_1,np.float32).tobytes())
            if uv_ is not None: u_=np.asarray(uv_,np.float32).copy(); u_[:,1]=1-u_[:,1] if mat=='robe' else u_[:,1]; o.write(u_.tobytes())
            if c_ is not None: o.write(np.c_[np.asarray(c_,np.float32),np.ones(len(c_),np.float32)].astype(np.float32).tobytes())
            o.write(np.asarray(b_,np.int32).tobytes()+np.asarray(w_,np.float32).tobytes()+np.asarray(f_,np.int32).tobytes())
    say('triangles',{x[0]:len(x[8]) for x in out})


if __name__ == '__main__':
    for who in sys.argv[2:] or ['stiffles', 'larry']: monk(who)
