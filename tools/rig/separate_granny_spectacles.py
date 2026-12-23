#!/usr/bin/env python3
"""Separate the real spectacle rings and temples fused into Granny Ram's
face, reconstruct four covered cheek/nose/temple contacts, and rig the
accessory independently. Keep all original exterior triangle topology, preserving positions and
normals outside eight reconstructed nose-contact points; repair only proven pale skin/cloth atlas
bleed on extracted frames. Embedded original PBR texture bytes unchanged.
Usage: python separate_granny_spectacles.py SOURCE.glb OUT.glb
"""
import sys,json,struct,hashlib,copy,io
from pathlib import Path
from collections import Counter,defaultdict
import numpy as np
from PIL import Image
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="bf0c6375bc2d07866ef0a907db1d77f8b66ed870"
nl=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+nl]);oldbin=raw[28+nl:];blob=bytearray(oldbin)
pr=copy.deepcopy(d['meshes'][0]['primitives'][0])
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.frombuffer(oldbin,dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*k).reshape(-1,k)
def append(srcidx,val):
 while len(blob)%4:blob.append(0)
 orig=copy.deepcopy(d['accessors'][srcidx]);cfg=copy.deepcopy(d['bufferViews'][orig['bufferView']]);cfg['byteOffset']=len(blob);cfg['byteLength']=val.nbytes;orig['bufferView']=len(d['bufferViews']);d['bufferViews'].append(cfg)
 orig['count']=len(val);orig.pop('byteOffset',None)
 if 'min' in orig:orig['min']=val.min(axis=0).tolist()
 if 'max' in orig:orig['max']=val.max(axis=0).tolist()
 d['accessors'].append(orig);blob.extend(val.tobytes());return len(d['accessors'])-1
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);uv=attrs['TEXCOORD_0'];C=P[F].mean(1);Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);faces=iv[F]
# Identify actual frame geometry by surveyed 3D frame envelope plus texture
# color. Explicit exact-source contact face overrides were visually reviewed
# from front/side isolated native renders to keep adjacent eyes and scarf.
view=d['bufferViews'][d['images'][0]['bufferView']];o=view.get('byteOffset',0);tex=np.array(Image.open(io.BytesIO(oldbin[o:o+view['byteLength']])).convert('RGB'))
def tex_at(points):
 return tex[np.clip((points[...,1]*tex.shape[0]).astype(int),0,tex.shape[0]-1),np.clip((points[...,0]*tex.shape[1]).astype(int),0,tex.shape[1]-1)].astype(float)
uc=uv[F].mean(1);col=tex_at(uc);x,y,z=C.T;r,g,b=col.T
roi=((x<-.057)&(x>-.132)&(z>.255)&(y>.775)&(y<.846))|((x>-.022)&(x<.052)&(z>.298)&(y>.775)&(y<.846))|((x>-.073)&(x<-.007)&(z>.291)&(y>.81)&(y<.832))|((x<-.096)&(x>-.129)&(y>.814)&(y<.855)&(z>.185))|((x>.047)&(x<.087)&(y>.81)&(y<.856)&(z>.193))
mask=roi&(col.mean(1)<151)&((r-b)>16)&((g-b)>8)
mask[[1369,1400,1416,1440,1447,1455,3832,3914,3992,4126,4294,4073,4082,4105,4286]]=False
mask[[1298,1349,3776]]=True
assert mask.sum()==114
loops=[[666,678,697,715],[872,924,931,955,1066,928],[1066,1199,1284,1342,1344,1256],[1984,1986,2023,2020]]
def E(fs):return Counter(tuple(sorted(e)) for e in fs[:,[0,1,1,2,2,0]].reshape(-1,2) if e[0]!=e[1])
seam=set(E(faces[mask]))&set(E(faces[~mask]))
assert seam=={tuple(sorted((a,b))) for lst in loops for a,b in zip(lst,np.roll(lst,-1))}
# Verify cap winding is opposite original boundary direction in frame.
directions={(int(a),int(b)) for f in faces[mask] for a,b in zip(f,np.roll(f,-1))}
assert all((b,a) in directions for ring in loops for a,b in zip(ring,np.roll(ring,-1)))
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];head=names.index('head');newb=len(names)
pivot=np.array([-.033,.825,.303],np.float64);oldibm=read(skin['inverseBindMatrices']);world_to_bone=oldibm.reshape(-1,4,4).transpose(0,2,1);parent_world=np.linalg.inv(world_to_bone[head]);local=(world_to_bone[head]@np.r_[pivot,1])[:3]
newnode=len(d['nodes']);d['nodes'].append({'name':'spectacles.prop','translation':local.tolist()});d['nodes'][skin['joints'][head]].setdefault('children',[]).append(newnode);skin['joints'].append(newnode)
newrest=parent_world.copy();newrest[:3,3]=pivot;ibm=np.linalg.inv(newrest).astype(np.float32);skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.concatenate([oldibm,ibm.T.reshape(1,16)]))
# Preserve exterior data exactly; new faces use known period-correct frame or
# adjacent original wool texture, never cross unrelated atlas islands.
def build(mask):
 rows=np.unique(F[mask]);reindex=np.full(len(P),-1,dtype=int);reindex[rows]=np.arange(len(rows));fs=reindex[F[mask]];assert np.array_equal(rows[fs],F[mask]);vs={k:np.array(v[rows]) for k,v in attrs.items()}
 return rows,vs,fs.tolist()
def unit(v):return v/max(np.linalg.norm(v),1e-10)
def add(vs,p,n,uv,j,w):
 at=len(vs['POSITION']);vals={'POSITION':p,'NORMAL':n,'TEXCOORD_0':uv,'JOINTS_0':j,'WEIGHTS_0':w}
 for k in vs:vs[k]=np.concatenate([vs[k],np.asarray(vals[k],dtype=vs[k].dtype).reshape(1,-1)])
 return at
br,bv,bf=build(~mask);gr,gv,gf=build(mask)
# The source fused brow/nose contacts include real protruding frame-root
# points. Reconstruct only their body-side copies against the adjacent
# front-facing wool surface; never move eyes, mouth, horns or frame geometry.
nose=sorted(set(loops[1]+loops[2]))
point_colors=tex_at(uv)
p=P[br];norm=attrs['NORMAL'][br];rgb=point_colors[br]
near=(~np.isin(iv[br],nose))&(p[:,2]>.245)&(p[:,1]>.75)&(p[:,1]<.865)&(p[:,0]>-.105)&(p[:,0]<.035)&(norm[:,2]>.12)&(rgb.mean(1)>145)
sample=np.unique(np.round(p[near],6),axis=0);moved={}
for v in nose:
 at=Q[v];nr=unit(attrs['NORMAL'][br[iv[br]==v]].mean(0));dist=np.linalg.norm(sample-at,axis=1);ids=np.argsort(dist)[:22];delta=sample[ids]-at
 t0=unit(np.cross(nr,[0,1,0]));t1=np.cross(nr,t0);dx=np.c_[delta@t0,delta@t1]/.04;rr=delta@nr
 fit=np.c_[np.ones(len(ids)),dx[:,0],dx[:,1],dx[:,0]**2,dx[:,0]*dx[:,1],dx[:,1]**2]
 ww=np.exp(-.5*(dist[ids]/.026)**2)
 co=np.linalg.solve(fit.T@(ww[:,None]*fit)+np.diag([.001,.01,.01,.06,.06,.06]),fit.T@(ww*rr))
 shift=float(np.clip(co[0],-.009,0))
 if shift<-.00005:
  bv['POSITION'][iv[br]==v]+=nr*shift;moved[v]=shift
print('localized original face bridge body-side vertices reconstructed',len(moved),'max inward correction',max(-s for s in moved.values()))
# Recompute only moved contact normals from neighboring preserved wool
# triangles. Blend with the original authored normal to retain furry faceting.
bfxyz=np.asarray(bf);tri=bv['POSITION'][bfxyz];gn=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
for v in moved:
 ids=np.flatnonzero(iv[br]==v);incident=np.isin(bfxyz,ids).any(1);n=unit(gn[incident].sum(0))
 for i in ids:
  if np.dot(bv['NORMAL'][i],n)<0:n2=-n
  else:n2=n
  bv['NORMAL'][i]=unit(.6*bv['NORMAL'][i]+.4*n2)
# Four adjacent cream wool triangles retain dark edge bleed from the now
# removed frame in their source UV. Reproject only these proven marks to
# immediate neighboring authentic wool islands, never paint the whole face.
body_ord={int(f):i for i,f in enumerate(np.flatnonzero(~mask))}
body_uv_repair={1796:1821,1950:1923,2915:2918,2932:2723}
for fidx,cleanidx in body_uv_repair.items():
 fi=body_ord[fidx];oldf=bf[fi];u0=uv[F[cleanidx]];mapping=.80*u0+.20*u0.mean(0)
 bf[fi]=[add(bv,bv['POSITION'][v],bv['NORMAL'][v],mapping[k],bv['JOINTS_0'][v],bv['WEIGHTS_0'][v]) for k,v in enumerate(oldf)]
print('localized body wool UV marks repaired',body_uv_repair)

gv['JOINTS_0'][:]=[newb,0,0,0];gv['WEIGHTS_0'][:]=[1,0,0,0]
# Texture contamination analysis: preserve intentionally aged brown frame
# all over; only reproject 15 triangle UVs with >=20% pale wool/pink skin bleed.
uvtri=uv[F];coef=np.array([(a/12,b/12,1-(a+b)/12) for a in range(1,11) for b in range(1,12-a)])
pix=tex_at(np.einsum('sj,fjk->fsk',coef,uvtri));white=(pix.mean(2)>160);pink=((pix[:,:,0]-pix[:,:,1])>32)&((pix[:,:,1]-pix[:,:,2])<12)
bad=(white|pink).mean(1);med=np.median(pix,axis=1);delta=uvtri[:,1]-uvtri[:,0];delta2=uvtri[:,2]-uvtri[:,0];area=np.abs(delta[:,0]*delta2[:,1]-delta[:,1]*delta2[:,0])
clean=np.flatnonzero(mask&(bad<.02)&(med.mean(1)<135)&(area>5e-6));dirty=np.flatnonzero(mask&(bad>=.20));assert len(dirty)==15 and len(clean)==76
source_rows={v:i for i,v in enumerate(np.flatnonzero(mask))};repairmap={}
for fidx in dirty:
 # Use physically nearest clean authentic frame texture; shrink into safe
 # interior to avoid bilinear bleed from neighboring UV islands.
 choice=int(clean[np.argmin(np.linalg.norm(C[clean]-C[fidx],axis=1)+.0004*np.linalg.norm(med[clean]-med[fidx],axis=1))])
 u0=uvtri[choice];mapping=.75*u0+.25*u0.mean(0);fi=source_rows[fidx];idx=gf[fi]
 gf[fi]=[add(gv,gv['POSITION'][v],gv['NORMAL'][v],mapping[k],[newb,0,0,0],[1,0,0,0]) for k,v in enumerate(idx)]
 repairmap[int(fidx)]=choice
# Cap four contact boundaries on both accessories and skin. Use a concave-safe
# fan around the loop's averaged center, map texture into surveyed source face
# island, preserve duplicate source boundary joints exactly.
def uvpatch(points,uv_triangle):
 center=points.mean(0);_,_,v=np.linalg.svd(points-center,full_matrices=False)
 xy=(points-center)@v[:2].T;xy/=max(np.abs(xy).max(),1e-7)
 bary=np.c_[1/3+.12*xy[:,0],1/3+.12*xy[:,1],1/3-.12*(xy[:,0]+xy[:,1])]
 return bary@uv_triangle
def cap(vs,fs,rows,ring,srcface,body):
 loop=list(reversed(ring)) if body else ring
 ids=[int(np.flatnonzero(iv[rows]==v)[0]) for v in loop]
 p=vs['POSITION'][ids];center=p.mean(0)
 n=unit(np.sum([np.cross(p[i]-center,p[(i+1)%len(p)]-center) for i in range(len(p))],axis=0))
 # Face under bridge stays continuous just under old glasses contact skin.
 # Keep border exact; slight center bulge matches adjacent wool silhouette.
 center-=n*(.0010 if body else .0007)
 allp=np.vstack([p,center]);t=uvpatch(allp,uvtri[srcface]);allidx=[]
 if body:
  ww=np.zeros(newb+1);np.add.at(ww,vs['JOINTS_0'][ids].ravel(),vs['WEIGHTS_0'][ids].ravel());js=np.argsort(-ww)[:4];weights=ww[js]/ww[js].sum()
 else:js=[newb,0,0,0];weights=[1,0,0,0]
 for k,i in enumerate(ids):
  normal=vs['NORMAL'][i] if body else n
  allidx.append(add(vs,p[k],normal,t[k],vs['JOINTS_0'][i],vs['WEIGHTS_0'][i]))
 cn=unit(vs['NORMAL'][ids].mean(0)) if body else n
 ci=add(vs,center,cn,t[-1],js,weights)
 fs.extend([[allidx[i],allidx[(i+1)%len(allidx)],ci] for i in range(len(allidx))])
for ring,bface,gface in zip(loops,[1364,2002,2243,3992],[1227,1878,3460,4208]):
 cap(bv,bf,br,ring,bface,True);cap(gv,gf,gr,ring,gface,False)
# Average cap + preserved adjacent surface normals across just the local
# covered nose border, so the remeshed wool does not retain a hard frame ridge.
f=np.array(bf);tri=bv['POSITION'][f];gn=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]);origrows=len(br)
for v in nose:
 at=bv['POSITION'][np.flatnonzero(iv[br]==v)[0]]
 ids=np.flatnonzero(np.linalg.norm(bv['POSITION']-at,axis=1)<1e-7)
 incident=np.isin(f,ids).any(1);n=unit(gn[incident].sum(0))
 for i in ids:
  if np.dot(bv['NORMAL'][i],n)<0:n2=-n
  else:n2=n
  bv['NORMAL'][i]=unit(.25*bv['NORMAL'][i]+.75*n2)
# Retain two originally distinct rim shells, each now closed through its real
# narrow nose/temple contacts; coherent fitted control moves them together.
_,gmap=np.unique(np.round(gv['POSITION'],6),axis=0,return_inverse=True)
assert set(E(gmap[np.array(gf)]).values())=={2},Counter(E(gmap[np.array(gf)]).values())
# Both original eyeglass halves meet at a single source bridge-point. Add a
# discreet real closed bridge rib behind that point for a visually continuous
# underside. It is a separate closed shell, shares the same rigid prop bone.
a=np.array([-.063,.824,.2965]);b=np.array([-.031,.824,.303]);axis=unit(b-a);normal=unit(np.cross(axis,[0,1,0]));up=unit(np.cross(normal,axis));rib=[]
nseg=8
for k,c in enumerate([a,b]):
 ring=[]
 for i in range(nseg):
  t=2*np.pi*i/nseg;rad=np.cos(t)*normal+np.sin(t)*up;v=c+.0027*rad
  u=uvtri[1878].mean(0)+.15*(uvtri[1878][i%3]-uvtri[1878].mean(0))
  ring.append(add(gv,v,rad,u,[newb,0,0,0],[1,0,0,0]))
 rib.append(ring)
for i in range(nseg):
 j=(i+1)%nseg;gf.extend([[rib[0][i],rib[0][j],rib[1][j]],[rib[0][i],rib[1][j],rib[1][i]]])
for i in range(1,nseg-1):gf.extend([[rib[0][0],rib[0][i+1],rib[0][i]],[rib[1][0],rib[1][i],rib[1][i+1]]])
def prim(v,fs):
 p=copy.deepcopy(pr);p['attributes']={k:append(pr['attributes'][k],vs) for k,vs in v.items()};p['indices']=append(pr['indices'],np.array(fs,dtype=F.dtype).reshape(-1,1));return p
d['meshes'][0]['primitives']=[prim(bv,bf)];d['meshes'].append({'name':'GrannyRam_Spectacles','primitives':[prim(gv,gf)]})
body=next(i for i,n in enumerate(d['nodes']) if n.get('mesh')==0);node=len(d['nodes']);d['nodes'].append({'mesh':len(d['meshes'])-1,'name':'GrannyRam_Spectacles','skin':d['nodes'][body]['skin']})
par=next((n for n in d['nodes'] if body in n.get('children',[])),None)
if par is not None:par['children'].append(node)
else:d['scenes'][d['scene']]['nodes'].append(node)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob)
print('authored spectacle exterior',mask.sum(),'genuine capped face contacts',len(loops),'face cap faces',len(bf)-(len(F)-mask.sum()),'spectacle added faces',len(gf)-mask.sum(),'cleaned UV-only faces',repairmap)
