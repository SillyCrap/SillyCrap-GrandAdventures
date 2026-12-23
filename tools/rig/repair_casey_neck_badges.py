#!/usr/bin/env python3
"""Restore Casey's actual intentional bottle-cap neck badges, as shown in
owner's Dec15 standing/seated art. The source has one intact blue-white circle
on the right neck and a severely stretched corresponding source motif on the
left, plus disconnected lower texture fragments. Fit two small source-derived
physical caps to the exact measured source mark centers; remove only the baked
neck badge/ghost pixels from these fourteen coat triangles using neighboring actual
brown horse coat samples. Preserve all original artwork and geometry elsewhere,
the original rig, eyes, hat, nine mane locks, saddle jug and chest medals.
Usage: python repair_casey_neck_badges.py SOURCE.glb OUT.glb
"""
import json,struct,sys,copy,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import binary_dilation,gaussian_filter,distance_transform_edt
from scipy.spatial import cKDTree
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='8f297afd2a04a5c550d6b8550fadaee3ece1e833'
nl=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+nl]);oldbin=raw[28+nl:];blob=bytearray(oldbin);pr=copy.deepcopy(d['meshes'][0]['primitives'][0])
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=oldbin,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
def append(srcidx,val):
 val=np.ascontiguousarray(val)
 while len(blob)%4:blob.append(0)
 orig=copy.deepcopy(d['accessors'][srcidx]);cfg=copy.deepcopy(d['bufferViews'][orig['bufferView']]);cfg['byteOffset']=len(blob);cfg['byteLength']=val.nbytes;cfg.pop('byteStride',None);orig['bufferView']=len(d['bufferViews']);d['bufferViews'].append(cfg);orig['count']=len(val);orig.pop('byteOffset',None)
 if 'min' in orig:orig['min']=val.min(axis=0).tolist()
 if 'max' in orig:orig['max']=val.max(axis=0).tolist()
 d['accessors'].append(orig);blob.extend(val.tobytes());return len(d['accessors'])-1
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);uv=attrs['TEXCOORD_0'];N=attrs['NORMAL'];C=P[F].mean(1)
# Exact source diagnosis from native pixel→source ray checks. Include
# underlying edge faces and the disconnected lower blue rim on face2878.
groups=[[5377,5491,5521,5530],[2641,2646],[4947,5407],[2544,2878,2665,3162]]
side_faces={1:groups[0]+groups[2]+[5201,5515],-1:groups[1]+groups[3]}
ids=sum(side_faces.values(),[]);mask=np.isin(np.arange(len(F)),ids);assert mask.sum()==14
origimgs=[]
for image in d['images'][:3]:
 v=d['bufferViews'][image['bufferView']];o=v.get('byteOffset',0);origimgs.append(np.array(Image.open(io.BytesIO(oldbin[o:o+v['byteLength']])).convert('RGB')))
al=origimgs[0];H,W=al.shape[:2];assert (H,W)==(1024,1024)
from scipy.ndimage import map_coordinates
# The previous UV-island-only inpaint left a large visible polygon. Retain
# exact underlying geometry but project actual coat in its physical side
# plane so neighboring source coat colors can be blended across atlas seams.
res=512;lo=np.array([.16,.53]);hi=np.array([.36,.79])
XX,YY=np.meshgrid(np.linspace(lo[0],hi[0],res),np.linspace(hi[1],lo[1],res))
def raster(fs,side):
 depth=np.full(XX.shape,-np.inf);UV=np.zeros(XX.shape+(2,));valid=np.zeros(XX.shape,bool)
 for fi in fs:
  pt=P[F[fi]];q=pt[:,[2,1]];a,b,c=q;den=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
  if abs(den)<1e-10:continue
  u=((XX-a[0])*(c[1]-a[1])-(YY-a[1])*(c[0]-a[0]))/den
  v=((b[0]-a[0])*(YY-a[1])-(b[1]-a[1])*(XX-a[0]))/den
  z=(pt[0,0]+u*(pt[1,0]-pt[0,0])+v*(pt[2,0]-pt[0,0]))*side
  m=(u>=-1e-7)&(v>=-1e-7)&(u+v<=1+1e-7)&(z>depth)
  depth[m]=z[m];valid[m]=True;UV[m]=uv[F[fi,0]]+u[m,None]*(uv[F[fi,1]]-uv[F[fi,0]])+v[m,None]*(uv[F[fi,2]]-uv[F[fi,0]])
 nearest=distance_transform_edt(~valid,return_distances=False,return_indices=True)
 UV[~valid]=UV[nearest[0][~valid],nearest[1][~valid]]
 return UV,valid
def sample(im,UV):
 xx=UV[...,0]*(im.shape[1]-1);yy=UV[...,1]*(im.shape[0]-1)
 return np.stack([map_coordinates(im[:,:,k].astype(float),[yy,xx],order=1,mode='nearest') for k in range(3)],axis=-1)
def append_image(a,name):
 im=Image.fromarray(np.uint8(np.clip(a,0,255)+.5));data=io.BytesIO();im.save(data,format='PNG');bb=data.getvalue()
 while len(blob)%4:blob.append(0)
 view=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':len(bb)});blob.extend(bb);ii=len(d['images']);d['images'].append({'name':name,'bufferView':view,'mimeType':'image/png'});ti=len(d['textures']);d['textures'].append({'name':name,'sampler':0,'source':ii});return ti
def makeprim(vs,f,material):
 pp=copy.deepcopy(pr);pp['material']=material
 for k,ai in pr['attributes'].items():pp['attributes'][k]=append(ai,np.asarray(vs[k],dtype=attrs[k].dtype))
 pp['indices']=append(pr['indices'],np.asarray(f,dtype=F.dtype).reshape(-1,1));return pp
def extract(f):
 rows=np.unique(f);reindex=np.full(len(P),-1,int);reindex[rows]=np.arange(len(rows));return {k:v[rows] for k,v in attrs.items()},reindex[f]
body,bf=extract(F[~mask]);d['meshes'][0]['primitives'][0]=makeprim(body,bf,0)
for side,fs0 in side_faces.items():
 fs=np.array(fs0)
 # All actual nearby outer source coat faces in this area, not chest medals
 # or muzzle. Reject metal, mane and strap colors for replacement samples.
 normal=N[F].mean(1);c=P[F].mean(1)
 surround=np.flatnonzero((side*c[:,0]>.02)&(c[:,1]>.52)&(c[:,1]<.80)&(c[:,2]>.15)&(c[:,2]<.37)&(side*normal[:,0]>.10))
 pUV,region=raster(fs,side);sUV,around=raster(surround,side)
 patch=sample(al,pUV);near=sample(al,sUV);r,g,b=near.transpose(2,0,1)
 safe=around&(~region)&(r>g+19)&(g>b+18)&(r>65)&(r<205)&(r-b>45)
 # Source actual coat pixels near the material boundary preserve color and
 # natural hue; include original selected texels that are brown and within
 # 1.5mm of the boundary, but never the old cap/blue ring.
 distance=distance_transform_edt(region);rp,gp,bp=patch.transpose(2,0,1)
 coat=(rp>gp+19)&(gp>bp+18)&(rp>65)&(rp<205)&(rp-bp>45)
 keep=region&coat&(distance<4.0)
 near[keep]=patch[keep];safe|=keep
 ys,xs=np.where(safe);q=np.c_[ys,xs];targets=np.c_[np.where(region)[0],np.where(region)[1]]
 assert len(q)>100
 dist,idx=cKDTree(q).query(targets,k=160);weights=1/np.maximum(dist,3.0)**1.0;weights/=weights.sum(1,keepdims=True)
 vals=near[q[idx][:,:,0],q[idx][:,:,1]]
 replacement=np.einsum('ij,ijk->ik',weights,vals)
 field=np.zeros_like(patch);field[region]=replacement
 denom=gaussian_filter(region.astype(float),4.0)
 for k in range(3):field[:,:,k]=gaussian_filter(field[:,:,k],4.0)/np.maximum(denom,1e-9)
 replacement=field[region]
 # Blend with authentic source boundary only; never preserve blue, white,
 # or dark cap rim/printed artifacts. Feather over 2mm where original
 # surrounding skin is verified brown rather than source badge paint.
 alpha=np.clip(distance[region]/3.5,0,1);alpha=alpha*alpha*(3-2*alpha)
 alpha[~coat[region]]=1
 patch[region]=patch[region]*(1-alpha[:,None])+replacement*alpha[:,None]
 # Pad outside selected polygons with actual reconstructed edge texels to
 # avoid mip filtering across unrelated atlas islands. Source geometry is
 # unchanged, UV only differs in explicitly repaired coat material surfaces.
 near_idx=distance_transform_edt(~region,return_distances=False,return_indices=True)
 patch[~region]=patch[near_idx[0][~region],near_idx[1][~region]]
 # Source roughness projected through same actual UV mapping, fill with
 # genuine nearby brown coat roughness. Smooth material normals preserve
 # geometry; subtle source-derived coat micro-normal from local luminance.
 rough=sample(origimgs[2],pUV);sur_rough=sample(origimgs[2],sUV);v=sur_rough[q[idx][:,:,0],q[idx][:,:,1]];rough[region]=rough[region]*(1-alpha[:,None])+np.einsum('ij,ijk->ik',weights,v)*alpha[:,None];rough[~region]=rough[near_idx[0][~region],near_idx[1][~region]]
 lum=patch.mean(2)/255.;detail=lum-gaussian_filter(lum,1.4);dy,dx=np.gradient(gaussian_filter(detail,.6));gn=np.stack([-dx*1.8,-dy*1.8,np.ones_like(dx)],axis=-1);gn/=np.linalg.norm(gn,axis=-1,keepdims=True);normaltex=(gn*.5+.5)*255.
 label='R' if side>0 else 'L';ti=[append_image(x,'Casey_'+label+'_neck_coat_'+name) for x,name in [(patch,'albedo'),(normaltex,'normal'),(rough,'roughness')]]
 mat=copy.deepcopy(d['materials'][0]);mat['name']='Casey_Neck_Coat_Only_Badge_Repair_'+label;mat['pbrMetallicRoughness']['baseColorTexture']['index']=ti[0];mat['pbrMetallicRoughness']['metallicRoughnessTexture']['index']=ti[2];mat['normalTexture']['index']=ti[1];mi=len(d['materials']);d['materials'].append(mat)
 repair,rf=extract(F[fs]);xyz=repair['POSITION'];repair['TEXCOORD_0']=np.c_[(xyz[:,2]-lo[0])/(hi[0]-lo[0]),(hi[1]-xyz[:,1])/(hi[1]-lo[1])].astype(np.float32)
 d['meshes'][0]['primitives'].append(makeprim(repair,rf,mi))
 print('3D side coat repair',label,'faces',fs.tolist(),'pixels',int(region.sum()),'neighboring actual coat source pixels',len(q))
# Real source center/normal from badge-color area on exact source triangles.
coeff=np.array([(a/15,b/15,1-(a+b)/15) for a in range(1,14) for b in range(1,15-a)])
uvs=np.einsum('sj,fjk->fsk',coeff,uv[F]);Pq=np.einsum('sj,fjk->fsk',coeff,P[F]);Nq=np.einsum('sj,fjk->fsk',coeff,N[F])
pix=al[np.clip((uvs[...,1]*H).astype(int),0,H-1),np.clip((uvs[...,0]*W).astype(int),0,W-1)].astype(float);r,g,b=pix.transpose(2,0,1);blue=(b>r+14)&(b>g+8)&(b>85);white=(pix.mean(2)>155)&(pix.max(2)-pix.min(2)<55)&(b>r*.83)
skin=d['skins'][0];names=[d['nodes'][j]['name'] for j in skin['joints']];oldibm=read(skin['inverseBindMatrices']);ib=oldibm.reshape(-1,4,4).transpose(0,2,1);newibm=list(oldibm)
J=np.concatenate([attrs['JOINTS_0'],attrs['JOINTS_1']],axis=1);WW=np.concatenate([attrs['WEIGHTS_0'],attrs['WEIGHTS_1']],axis=1);K=len(names)
def unit(v):return v/max(np.linalg.norm(v),1e-12)
# Fit actual 3D surface around cap footprint, using source side-facing neck
# geometry rather than a mirrored idealized body shape.
def fit_anchor(fs,side):
 area=np.linalg.norm(np.cross(P[F[fs,1]]-P[F[fs,0]],P[F[fs,2]]-P[F[fs,0]]),axis=1);bad=(blue|white)[fs];w=area[:,None]*bad
 cen=(Pq[fs]*w[...,None]).sum((0,1))/w.sum();normal=unit((Nq[fs]*w[...,None]).sum((0,1)))
 # source local anchor skin weights, sample each actual mark's UV barycentric
 # coordinate then average. The cap follows that same blended neck surface.
 dense=np.zeros((len(fs),3,K))
 for t,f in enumerate(F[fs]):
  for j,row in enumerate(f):np.add.at(dense[t,j],J[row],WW[row])
 sampled=np.einsum('sj,fjk->fsk',coeff,dense);combined=(sampled*w[...,None]).sum((0,1))/w.sum();combined/=combined.sum()
 # Adjacent original surface planar regression through sampled points; actual
 # source centroid position unchanged, orientation follows actual side.
 return cen,normal,combined
def append_node(name,parent,center):
 ni=len(d['nodes']);local=(ib[parent]@np.r_[center,1])[:3];d['nodes'].append({'name':name,'translation':local.tolist()});d['nodes'][skin['joints'][parent]].setdefault('children',[]).append(ni);skin['joints'].append(ni)
 rest=np.linalg.inv(ib[parent]);rest[:3,3]=center;newibm.append(np.linalg.inv(rest).astype(np.float32).T.reshape(-1));return len(skin['joints'])-1
# Original intact badge artwork center+radius on exact source atlas; same
# original cap design used for malformed counterpart, not an invented badge.
uc=np.array([835.5/W,959.0/H]);ur=np.array([12.5/W,13.0/H])
oldnode=next(n for n in d['nodes'] if n.get('name')=='CaseySaddleJug')
def cap(fs,side,label):
 cen,normal,combined=fit_anchor(fs,side)
 parent=int(np.argmax(combined));name='casey_neck_badge.'+label;bone=append_node(name,parent,cen)
 # Retain source blended attachment: every cap vertex shares the exact
 # original area-averaged neck influences. Transfer the dominant source
 # control into its new independent child; no dropped influence except tiny
 # extra tail weights. Local badge movement can be keyframed without pulling
 # neck coat. Each vertex uses identical blend (no rubbery edge deformation).
 idx=np.argsort(combined)[-8:][::-1];vals=combined[idx].copy();assert idx[0]==parent
 idx[0]=bone;vals/=vals.sum()
 # Source normal + vertical tangent determine round cap facing outwards.
 t=unit(np.array([0,1,0])-normal*np.dot(normal,[0,1,0]));s=unit(np.cross(t,normal))
 rad=.017
 # Intentional metal cap retains narrow painted rim and shallow pressed dome.
 # The underside sits slightly into source coat, top is proud ~3.8mm.
 center=cen+normal*.0015
 levels=[(0.,.0038),(0.54,.0041),(0.82,.0038),(0.94,.0033),(1.00,.0018),(1.00,-.0012),(.84,-.0021),(0.,-.0021)]
 nseg=48;vertices=[];faces=[]
 rings=[]
 for ri,(r,z) in enumerate(levels):
  if r==0:
   rings.append([len(vertices)]);vertices.append((center+normal*z,normal if ri==0 else -normal,uc))
  else:
   rr=[]
   for j,a in enumerate(np.linspace(0,2*np.pi,nseg,endpoint=False)):
    # real crimped bottle-cap edge, no spiky exaggerated decoration
    toothed=1+.032*np.cos(24*a) if ri in (4,5) else 1
    tangent=np.cos(a)*s+np.sin(a)*t;point=center+rad*r*toothed*tangent+normal*z
    nor=unit(normal*(.96 if ri<4 else .50 if ri==4 else -.18 if ri==5 else -.85)+tangent*(.22 if ri<4 else .86 if ri in (4,5) else .50))
    texuv=uc+ur*np.array([np.cos(a),-np.sin(a)])*min(r,.98)
    rr.append(len(vertices));vertices.append((point,nor,texuv))
   rings.append(rr)
 for i in range(len(rings)-1):
  a,b=rings[i],rings[i+1]
  for j in range(nseg):
   k=(j+1)%nseg
   if len(a)==1:faces.append([a[0],b[j],b[k]])
   elif len(b)==1:faces.append([a[j],b[0],a[k]])
   else:faces.extend([[a[j],b[j],b[k]],[a[j],b[k],a[k]]])
 # Fix each winding to match outward fitted surface normals.
 for f in faces:
  pp=np.array([vertices[i][0] for i in f]);nn=np.mean([vertices[i][1] for i in f],axis=0)
  if np.dot(np.cross(pp[1]-pp[0],pp[2]-pp[0]),nn)<0:f[1],f[2]=f[2],f[1]
 vs={k:[] for k in attrs}
 for p,n,u in vertices:
  row={'POSITION':p,'NORMAL':n,'TEXCOORD_0':u,'JOINTS_0':idx[:4],'WEIGHTS_0':vals[:4],'JOINTS_1':idx[4:],'WEIGHTS_1':vals[4:]}
  for k in vs:vs[k].append(row[k])
 mid=len(d['meshes']);mn='CaseyNeckBottleCap_'+label;d['meshes'].append({'name':mn,'primitives':[makeprim(vs,faces,0)]})
 ni=len(d['nodes']);d['nodes'].append({**oldnode,'name':mn,'mesh':mid})
 oldi=d['nodes'].index(oldnode)
 for n in d['nodes']:
  if oldi in n.get('children',[]):n['children'].append(ni);break
 else:
  for s0 in d['scenes']:
   if oldi in s0.get('nodes',[]):s0['nodes'].append(ni);break
  else:raise RuntimeError('missing source prop parent')
 print('actual cap',label,'center',cen.tolist(),'normal',normal.tolist(),'parent',names[parent],'prop weight',vals[0],'faces',len(faces),'rows',len(vertices))
cap(groups[0],1,'R');cap(groups[1],-1,'L')
skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.array(newibm,dtype=np.float32))
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);blob+=b'\0'*((-len(blob))%4)
out.write_bytes(b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(blob))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(blob),0x004e4942)+blob)
print('source coat only 14 selected faces in two local material patches, original encoded images exact')
