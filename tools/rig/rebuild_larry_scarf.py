"""Separate Larry's baked scarf and rebuild the underlying skinned coat.
Usage: python tools/rig/rebuild_larry_scarf.py SOURCE.glb OUTPUT.glb
The production source is the reweighted Larry from commit 56adbc688ab1.
Requires NumPy, SciPy and Pillow.
"""
import sys,json,struct,io,copy,itertools
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve
from PIL import Image
from collections import defaultdict
from scipy.sparse.csgraph import connected_components
from repaint_larry_shoulders import mesh

def select(path):
 g,names,head,buf,read=mesh(path)
 pr=g['meshes'][0]['primitives'][0]; at=pr['attributes']
 v,n,uv,j,w=map(read,[at[k] for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']])
 t=read(pr['indices']).reshape(-1,3)
 d=g['bufferViews'][g['images'][0]['bufferView']];img=Image.open(io.BytesIO(buf[d.get('byteOffset',0):d.get('byteOffset',0)+d['byteLength']])).convert('RGB')
 tex=np.asarray(img)/255
 def clr(uvs):
  h,k=tex.shape[:2];return tex[np.round(uvs[:,1]*(h-1)).astype(int).clip(0,h-1),np.round(uvs[:,0]*(k-1)).astype(int).clip(0,k-1)]
 sc=(w*(j==names.index('scarf'))).sum(1)
 ctr=v[t].mean(1)
 topovs,rev=np.unique(np.round(v,5),axis=0,return_inverse=True)
 ti=rev[t]
 from collections import defaultdict
 faces=defaultdict(list)
 for f in range(len(t)):
  for i,k in ((0,1),(1,2),(2,0)):
   a,b=sorted((ti[f,i],ti[f,k]))
   if a!=b:faces[a,b].append(f)
 links=defaultdict(set)
 for fs in faces.values():
  for a,b in itertools.combinations(fs,2):
   if a!=b:links[a].add(b);links[b].add(a)
 vote=np.zeros(len(t))
 for coeff in [[1/3]*3,[.65,.175,.175],[.175,.65,.175],[.175,.175,.65]]:
  r,gc,b=clr((uv[t]*np.array(coeff)[None,:,None]).sum(1)).T
  vote+=(r-gc>.092)&(r-b>.08)&(gc<r*.54)&(b<r*.64)&(r>.13)
 elig=(ctr[:,1]<.19)&(ctr[:,1]>-.495)&(ctr[:,2]>.20)
 # The moving panels are thick: include the ochre, inward-facing lining
 # that was welded beneath the red fronts. Do not confuse it with the
 # leather harness higher or to the sides of those panels.
 cr,cg,cb=clr(uv[t].mean(1)).T
 face_normal=n[t].mean(1)
 inner=(ctr[:,1]<-.115)&(ctr[:,1]>-.436)&(ctr[:,2]>.515)&(abs(ctr[:,0])<.166)
 inner &= (face_normal[:,2]<.40)&(cr>.33)&(cr<.75)&(cg>cr*.60)&(cg<cr*.99)&(cb>cr*.49)&(cb<cr*.84)
 # Saddle breastcollar islands share color and a few scarf influences
 # with the red fabric at the overlap. Keep all of these authored leather
 # faces (even dark-red compressed texels) on the original skinned body.
 face_uv = uv[t].mean(1)
 ux, uy = face_uv.T
 bx, by, bz = ctr.T
 right = (bx>.07)&(by<-.12)&(by>-.335)&(bz>.46)&(bz<.574)
 right &= (ux>.525)&(ux<.554)&(uy>.894)&(uy<.954)
 left = (bx<-.07)&(by<-.07)&(by>-.34)&(bz>.365)&(bz<.568)
 left &= (ux>.471)&(ux<.492)&(uy>.910)&(uy<1.)
 protect=left|right
 if not np.any(left) or not np.any(right):
  raise ValueError("Expected Larry breastcollar UV islands were not found")
 print("Protected saddle breastcollar faces", int(right.sum()), int(left.sum()))
 sel=elig&~protect&((vote>=2)|(sc[t].mean(1)>.47)|inner)
 # Close one-face nicks where a fringe highlight straddles a cut. Expand
 # only in the eligible neck band, never to the harness, face or props.
 for _ in range(4):
  add=[f for f in np.flatnonzero(elig&~sel&~protect) if sum(sel[list(links[f])])>=2 and (vote[f]>=1 or sum(sel[list(links[f])])>=3)]
  sel[add]=True
 groups=[]
 marked=set(np.flatnonzero(sel))
 while marked:
  todo=[marked.pop()];collect=[]
  for f in todo:
   collect.append(f)
   connected=links[f]&marked
   todo.extend(connected)
   marked-=connected
  groups.append(collect)
 print('groups',[(len(r),ctr[r].min(0).round(3).tolist(),ctr[r].max(0).round(3).tolist()) for r in sorted(groups,key=len,reverse=True)[:15]])
 sel[:]=False
 for c in groups:
  if len(c)>=4:sel[c]=True
 # Report common manifold cuts vs source border and sketch loop boxes.
 cut={e for e,fs in faces.items() if any(sel[fs]) and not all(sel[fs])}
 source_border={e for e,fs in faces.items() if len(fs)==1 and all(sel[fs])}
 con=defaultdict(set)
 for a,b in cut:
  con[a].add(b);con[b].add(a)
 visited=set(con); loops=[]
 while visited:
  todo=[visited.pop()]
  for i in todo:
   more=con[i]&visited
   visited-=more
   todo.extend(more)
  loops.append(todo)
 for ring in sorted(loops,key=len,reverse=True):
  vals=topovs[ring]
  print('loop',len(ring),'degree',dict(zip(*np.unique([len(con[r]) for r in ring],return_counts=True))),
        'bounds',vals.min(0).round(4),vals.max(0).round(4))
 print('selected',sum(sel),'cut edges',len(cut),'coast',len(source_border))
 return locals()



def stitch(source,output):
 r=select(source)
 g,names,buf,pr=r['g'],r['names'],r['buf'],r['pr']
 buf=bytearray(buf)  # Keep original NumPy buffer stable while appending.
 v,n,uv,j,w,t,sel,rev=r['v'],r['n'],r['uv'],r['j'],r['w'],r['t'],r['sel'],r['rev']
 clr=r['clr']
 def add(array,target=34962,bounds=False):
  a=np.ascontiguousarray(array)
  dt={np.dtype('<u2'):5123,np.dtype('<u4'):5125,np.dtype('<f4'):5126}
  align=(-len(buf))%4;buf.extend(bytes(align));off=len(buf);buf.extend(a.tobytes())
  view=len(g['bufferViews']);g['bufferViews'].append(dict(buffer=0,byteOffset=off,byteLength=a.nbytes,target=target))
  ac=dict(bufferView=view,byteOffset=0,componentType=dt[a.dtype],count=len(a),type=('SCALAR' if a.ndim==1 else f'VEC{a.shape[1]}'))
  if bounds:ac.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  g['accessors'].append(ac);return len(g['accessors'])-1
 def primitive(tri, arrays, mat):
  verts,inv=np.unique(tri,return_inverse=True)
  attrs={}
  for name,a in arrays.items():
   attrs[name]=add(a[verts].astype(np.uint16 if name=='JOINTS_0' else np.float32),bounds=name=='POSITION')
  return dict(attributes=attrs,indices=add(inv.reshape(-1).astype(np.uint32),34963),material=mat,mode=4)
 scarfmat=len(g['materials']);mat=copy.deepcopy(g['materials'][0]);mat['name']='Larry scarf woven red';mat['doubleSided']=True
 g['materials'].append(mat)
 cloth_tone=np.ones((len(v),4),dtype=np.float32)
 raw=clr(uv)
 under=np.zeros(len(v),dtype=np.float32)
 under[np.unique(t[r['inner']&sel])]=1.0
 # Keep the original face and fringe texture. The underside uses existing
 # fabric folds; tint only the ochre lining to match the red wool.
 level=np.clip((raw[:,1]/np.maximum(.05,raw[:,0])-.48)/.27,0,1)
 under*=level
 cloth_tone[:,0]=1-.31*under
 cloth_tone[:,1]=1-.92*under
 cloth_tone[:,2]=1-.93*under
 scarfmesh=len(g['meshes']);g['meshes'].append(dict(name='LarryDetachedScarf',primitives=[primitive(t[sel],{'POSITION':v,'NORMAL':n,'TEXCOORD_0':uv,'COLOR_0':cloth_tone},scarfmat)]))
 scarfn=len(g['nodes']);g['nodes'].append(dict(name='LarryDetachedScarf',mesh=scarfmesh))
 root=g['scenes'][0]['nodes'][0]
 g['nodes'][root].setdefault('children',[]).append(scarfn)
 cloth_faces=sel.copy()
 # A small shoulder of original fur around the attachment gives the
 # patch a seam beyond the baked-red paint rather than on its edge.
 grown={int(f) for f in np.flatnonzero(sel)}
 rgb=clr(uv[t].mean(1))
 is_coat=~r['protect']&(rgb[:,0]>.63)&(rgb[:,1]>.54)&(rgb[:,2]>.43)&(rgb[:,0]-rgb[:,1]<.20)&(rgb[:,1]-rgb[:,2]<.23)
 for _ in range(1):
  grown |= {f for f in set().union(*(r['links'][f] for f in grown)) if is_coat[f]}
 sel=np.zeros_like(sel);sel[list(grown)]=True
 body_ids=np.unique(t[~sel])
 selected=np.unique(t[sel])
 boundary=np.zeros(len(r['topovs']),dtype=bool)
 boundary[np.intersect1d(np.unique(rev[selected]),np.unique(rev[body_ids]))]=True
 bnd=boundary[rev]
 cut_points=v[selected[~bnd[selected]]].copy()
 print("Detached scarf interior vertices",len(cut_points),"kept seam vertices",sum(bnd[selected]))
 pos=v.copy(); normal=n.copy(); joints=j.copy(); weights=w.copy()
 colors=np.ones((len(v),4),dtype=np.float32)
 donors=np.array(body_ids)
 col=clr(uv)
 fav=col[donors]
 basecho=(fav[:,0]<fav[:,1]*1.32)&(fav[:,0]>.61)&(fav[:,1]>.53)&(fav[:,2]>.42)&(v[donors,1]>.19-1.0)&(v[donors,1]<.32)
 donors=donors[basecho]
 # Invert the neck/chest surface into (angle,height) at its centerline.
 def cylinder(q):
  y=q[:,1]
  zc=np.interp(y,[-.49,-.33,-.21,-.06,.07,.20],[.309,.335,.35,.393,.429,.425])
  z=q[:,2]-zc
  return np.arctan2(q[:,0],z), y, np.hypot(q[:,0],z), zc
 bv=np.unique(r['topovs'][boundary],axis=0)
 # Neighboring original fur is more reliable where the scarf hangs free.
 da=v[donors]
 a,y,rr,_=cylinder(da)
 q_,qy,qr,zc=cylinder(v[selected])
 xyzac=np.column_stack([np.sin(a)*.236,np.cos(a)*.236,y*1.13])
 qxy=np.column_stack([np.sin(q_)*.236,np.cos(q_)*.236,qy*1.13])
 tree=cKDTree(xyzac)
 dis,nn=tree.query(qxy,k=18)
 coeff=np.exp(-(dis**2)/(2*.030**2))+1e-14
 coeff/=coeff.sum(axis=1,keepdims=True)
 fit=(rr[nn]*coeff).sum(1)
 # Keep true source edges sewn. Taper the relief inward across the lip of
 # the cut instead of flattening the whole neck or leaving a detached strip.
 if len(bv):
  dx,_=cKDTree(bv).query(v[selected],k=1)
 else:
  dx=np.ones(len(selected))
 ease=np.clip(dx/.034,0,1);ease=ease*ease*(3-2*ease)
 target=np.minimum(qr,fit)
 target-=.004*np.clip(ease,0,1)
 new_r=qr+(target-qr)*ease
 pos[selected,0]=(new_r*np.sin(q_)).astype(np.float32)
 pos[selected,2]=(zc+new_r*np.cos(q_)).astype(np.float32)
 pos[selected[bnd[selected]]]=v[selected[bnd[selected]]]
 # Sew on welded positions, then relax the old scarf folds into one
 # continuous replacement fur surface. Solve only across the cut; the
 # boundary is fixed to the skinned source to avoid visible cracking.
 ti=rev[t[sel]]
 patch_ids,tri=np.unique(ti,return_inverse=True);tri=tri.reshape(-1,3)
 edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0)
 u,vv=np.concatenate([edges[:,0],edges[:,1]]),np.concatenate([edges[:,1],edges[:,0]])
 welded=np.zeros((len(r['topovs']),3))
 ctr=np.bincount(rev[selected],minlength=len(welded))
 for k in range(3):
  welded[:,k]=np.bincount(rev[selected],weights=pos[selected,k],minlength=len(welded))/np.maximum(1,ctr)
 desired=welded[patch_ids];fix=boundary[patch_ids];free=~fix
 adj=coo_matrix((np.ones(len(u)),(u,vv)),shape=(len(patch_ids),len(patch_ids))).tocsr()
 diag=np.asarray(adj.sum(1)).ravel()
 smooth=(diags(diag*1.075)-adj).tocsr()
 fixed=r['topovs'][patch_ids[fix]]
 target=desired[free]*(diag[free,None]*.075)-smooth[free][:,fix]@fixed
 relaxed=spsolve(smooth[free][:,free],target)
 welded[patch_ids[free]]=relaxed
 welded[patch_ids[fix]]=fixed
 relaxed_pos=welded[rev[selected]]
 # Preserve height so the under-chest fur doesn't climb into the harness.
 # Relax mostly along the cloak's raised radial ridges, not along the body.
 pos[selected,0]=relaxed_pos[:,0]*.63+pos[selected,0]*.37
 pos[selected,2]=relaxed_pos[:,2]*.79+pos[selected,2]*.21
 dn=col[donors[nn]]
 donor_color=(dn*coeff[...,None]).sum(1)
 # GLTF writes colours in linear space; preserve original pale warm fur.
 tint=np.clip(donor_color*(.93+.11*np.sin(qy*300+v[selected,0]*170)*np.sin(q_*31+qy*75))[:,None],.08,.99)
 colors[selected,:3]=np.where(tint>.04045,((tint+.055)/1.055)**2.4,tint/12.92)
 for k,i in enumerate(selected):
  if bnd[i]: continue
  profile={}
  for m,cq in enumerate(coeff[k]):
   ix=donors[nn[k,m]]
   for joint,amount in zip(j[ix],w[ix]):
    if amount>1e-5 and names[int(joint)]!='scarf':profile[int(joint)]=profile.get(int(joint),0.)+float(amount*cq)
  keep=sorted(profile.items(),key=lambda x:-x[1])[:4]; total=sum(z for _,z in keep)
  if total>.001:
   joints[i]=[x for x,_ in keep]+[0]*(4-len(keep));weights[i]=[x/total for _,x in keep]+[0]*(4-len(keep))
 # Original body stays byte-for-byte apart from its index list.
 pr['indices']=add(t[~sel].reshape(-1).astype(np.uint32),34963)
 # Recompute normals of the inset patch on the coincident mesh topology:
 # all UV duplicates in its interior get the same normal. Real border
 # normals stay sewn to the rest of the fur.
 patch_t=t[sel]; norm=np.cross(pos[patch_t[:,1]]-pos[patch_t[:,0]],pos[patch_t[:,2]]-pos[patch_t[:,0]])
 accum=np.zeros_like(r['topovs'])
 for k in range(3):np.add.at(accum,rev[patch_t[:,k]],norm)
 ll=np.linalg.norm(accum[rev[selected]],axis=1); good=(ll>1e-8)&~bnd[selected]
 normal[selected[good]]=accum[rev[selected[good]]]/ll[good,None]
 def atlas_sample(im_index):
  old=g['images'][im_index];view=g['bufferViews'][old['bufferView']]
  im=Image.open(io.BytesIO(buf[view.get('byteOffset',0):view.get('byteOffset',0)+view['byteLength']])).convert('RGB')
  x,y=im.size
  return np.array(im.crop((round(x*1392/2048),round(y*96/2048),round(x*1584/2048),round(y*288/2048))).resize((192,192),Image.Resampling.LANCZOS))
 fur=atlas_sample(0)
 nt=atlas_sample(1)
 h,saturation_b,col_b=fur.astype(float).transpose(2,0,1)/255
 hidden=~((h>.62)&(saturation_b>.55)&(col_b>.42)&(h-saturation_b<.20)&(saturation_b-col_b<.23)&(h>=col_b))
 fix=distance_transform_edt(hidden,return_distances=False,return_indices=True)
 fur=fur[tuple(fix)]
 # Match the adjacent pale coat and remove JPEG magenta fringe from the
 # sampled light-fur island, keeping its original strand luminance.
 level=fur.astype(float)@np.array([.28,.56,.16])
 fur=np.clip(np.stack([level+17,level+6,level-11],axis=2),0,255).astype(np.uint8)
 nt=nt[tuple(fix)]
 def tile_pair(tile,normal=False):
  right=tile[:,::-1].copy()
  if normal:right[:,:,0]=255-right[:,:,0]
  upper=np.concatenate([tile,right],axis=1)
  lower=upper[::-1].copy()
  if normal:lower[:,:,1]=255-lower[:,:,1]
  return np.concatenate([upper,lower],axis=0)
 def texture_append(name,pixels):
  f=io.BytesIO();Image.fromarray(pixels).save(f,format='PNG',optimize=True)
  data=f.getvalue()
  buf.extend(bytes((-len(buf))%4)); si=len(g['bufferViews'])
  g['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)))
  buf.extend(data)
  im=len(g['images']);g['images'].append(dict(bufferView=si,mimeType='image/png',name=name))
  tx=len(g['textures']);g['textures'].append(dict(source=im))
  return tx
 furmat=len(g['materials'])
 col_tex=texture_append('Larry repaired neck fur color',tile_pair(fur))
 norm_tex=texture_append('Larry repaired neck fur normal',tile_pair(nt,True))
 g['materials'].append(dict(name='Larry neck fur repair',normalTexture=dict(index=norm_tex,scale=.17),
    pbrMetallicRoughness=dict(baseColorTexture=dict(index=col_tex),baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.96)))
 patched_uv=np.zeros_like(uv)
 # Angular UVs keep fur flowing down onto the chest, not across the neck.
 patched_uv[selected,0]=q_*.49 + .5
 patched_uv[selected,1]=(.23-qy)*1.62
 patch=primitive(patch_t,{'POSITION':pos,'NORMAL':normal,'TEXCOORD_0':patched_uv,'JOINTS_0':joints,'WEIGHTS_0':weights},furmat)
 g['meshes'][0]['primitives'].append(patch)
 print('body triangles',len(t),'patch triangles',sum(sel),'unmodified triangles',sum(~sel))
 g['buffers'][0]['byteLength']=len(buf)
 body=json.dumps(g,separators=(',',':')).encode();body+=b' '*((-len(body))%4)
 buf.extend(bytes((-len(buf))%4))
 head=struct.pack('<4sII',b'glTF',2,28+len(body)+len(buf))+struct.pack('<I4s',len(body),b'JSON')
 Path(output).write_bytes(head+body+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
if __name__=='__main__':
 stitch(*sys.argv[1:3])
