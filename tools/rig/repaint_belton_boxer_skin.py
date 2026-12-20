#!/usr/bin/env python3
"""Authoring pass for Belton's staggered wrists; source mesh vertex order is preserved.
Inputs are the native mesh arrays dumped by belton_skin_source.gd.
"""
import argparse
import base64
from pathlib import Path
from zlib import compress
import numpy as np
from scipy.sparse import coo_matrix, diags, csr_matrix
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation

LEFT = np.array([[-.156,.568,.072],[-.156,.489,.171],[-.090,.486,.275],
 [-.023,.475,.362],[.007,.444,.425],[.029,.406,.493]])
RIGHT = np.array([[.189,.566,.064],[.217,.503,.162],[.251,.499,.242],
 [.272,.478,.313],[.286,.427,.382],[.287,.401,.397]])
ARM = [5,6,7,8]

def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1)
 return t*t*(3-2*t)

def guide(pts,line):
 strengths=[]; poses=[]
 for i in range(len(line)-1):
  a,b=line[i:i+2];d=b-a
  u=np.clip((pts-a)@d/(d@d),0,1)
  r=np.linalg.norm(pts-(a[None,:]+u[:,None]*d[None,:]),axis=1)
  strengths.append(1-smooth(.045,.135,r))
  poses.append(i+u)
 strengths=np.vstack(strengths); poses=np.vstack(poses)
 select=strengths.argmax(0); cols=np.arange(pts.shape[0])
 return strengths[select,cols],poses[select,cols]

def make(v,idx,strength=0.32):
 pts=v[:,1:4]
 unique, ids=np.unique(np.round(pts,5),axis=0,return_inverse=True)
 edges=np.sort(np.vstack([ids[idx[:,[0,1]]], ids[idx[:,[1,2]]], ids[idx[:,[2,0]]]]),axis=1)
 edges=np.unique(edges[edges[:,0]!=edges[:,1]],axis=0)
 n=len(unique)
 orig=np.zeros((len(pts),17))
 for j in range(4): orig[np.arange(len(pts)),v[:,4+2*j].astype(int)]+=v[:,5+2*j]
 cnt=np.bincount(ids)
 src=np.zeros((len(unique),17))
 np.add.at(src,ids,orig)
 src/=cnt[:,None]
 x,y,z=unique.T
 l,ld=guide(unique,LEFT); r,rd=guide(unique,RIGHT)
 head=smooth(.545,.625,y)*smooth(.193,.290,z)
 box=smooth(.060,.165,np.abs(x))*smooth(-.040,.13,z)
 low=smooth(.345,.423,y)
 front=smooth(.229,.362,z)*(1-smooth(.526,.575,y))
 left_hoof=front*(1-smooth(.080,.135,x))*low
 right_hoof=front*smooth(.146,.230,x)*low
 left0=np.maximum(l*box*low,left_hoof)*(1-head)
 right0=np.maximum(r*box*low,right_hoof)*(1-head)
 x0=np.stack((left0,right0),axis=1)
 # Rigid muzzle/belt/abdomen and front facing cuffs are fixed landmarks;
 # connected skin at the deltoids and elbows is allowed to distribute load.
 chest=(1-smooth(.062,.158,np.abs(x)))*(1-smooth(.179,.286,z))
 abdomen=(1-smooth(.339,.410,y))*(1-smooth(.220,.323,z))
 flank=(1-smooth(-.086,.095,z))*(1-smooth(.424,.580,y))
 base_zero=np.maximum.reduce([chest,abdomen,head,flank,1-np.maximum(l,r)])
 glove_l = smooth(.344,.411,z)*(1-smooth(.496,.548,y))*(1-smooth(.075,.118,x))*smooth(.355,.378,y)
 glove_r = smooth(.276,.346,z)*(1-smooth(.500,.554,y))*smooth(.202,.241,x)*smooth(.350,.378,y)
 pins=np.stack((glove_l,glove_r),axis=1)
 orig_arm=np.stack((src[:,5]+src[:,6],src[:,7]+src[:,8]),axis=1)
 have_arm=np.maximum(l,r)
 # Rigid everywhere beyond the sculpted arm volumes, soft across the sleeve.
 diag = .15 + 7.0*base_zero**2 + 7.0*pins.max(1)**2
 target=(.15*x0+7.0*pins**2)/diag[:,None]
 d=np.linalg.norm(unique[edges[:,0]]-unique[edges[:,1]],axis=1)
 w=np.clip(.022/np.maximum(d,.003),.12,5)**1.3
 i,j=edges.T
 off=coo_matrix((-np.r_[w,w],(np.r_[i,j],np.r_[j,i])),shape=(n,n)).tocsr()
 lap=off+diags(-np.asarray(off.sum(axis=1)).ravel())
 pa=np.clip(spsolve(lap*strength + diags(diag),target*diag[:,None]),0,1)
 pa/=np.maximum(1.,pa.sum(1))[:,None]
 phase=np.stack((smooth(1.2,3.15,ld),smooth(1.2,3.15,rd)),axis=1)
 # Smooth elbow transitions once on the source's welded surface, rather
 # than sorting stark weights at UV seams. Keep strong cuffs rigid.
 distal=pa*phase
 dal = spsolve(lap*strength*.65+diags(diag),distal*diag[:,None])
 distal=np.clip(dal,0,pa)
 wp=np.column_stack((pa[:,0]-distal[:,0],distal[:,0],pa[:,1]-distal[:,1],distal[:,1]))
 weight=np.array(orig)
 old_sum=weight[:,ARM].sum(1)
 tmpw=wp[ids]
 outer=np.maximum(tmpw.sum(1),old_sum)>0.0002
 weight[:,ARM]=0
 sumrem=weight.sum(1)
 old_core = weight/(sumrem[:,None]+1e-9)
 center=np.zeros_like(weight)
 hx=smooth(.539,.694,pts[:,1])*smooth(.167,.318,pts[:,2])
 cx=smooth(.354,.560,pts[:,1])*(1-hx)
 center[:,4]=hx;center[:,3]=cx;center[:,16]=1-hx-cx
 # Move mispainted arm weights onto the original torso best wherever
 # present; an arm-only vertex outside the sleeve gets anatomical backing.
 use_core = smooth(.05,.35,sumrem)[:,None]
 old_core=old_core*use_core+(1-use_core)*center
 weight=old_core*np.maximum(0,1-tmpw.sum(1))[:,None]
 weight[:,ARM]=tmpw
 weight[~outer]=orig[~outer]
 top=np.argsort(-weight,axis=1)[:,:4]
 ws=np.take_along_axis(weight,top,axis=1)
 ws/=np.maximum(1e-9,ws.sum(1))[:,None]
 return top,ws

def audit(v,idx,top,ws):
 pts=v[:,1:4]
 edges=np.sort(np.vstack([idx[:,[0,1]],idx[:,[1,2]],idx[:,[2,0]]]),axis=1)
 edges=np.unique(edges,axis=0)
 centers=[[-.14,.62,.05],[-.17,.565,.145],[.14,.62,.05],[.17,.565,.145]]
 vectors=[[0,0,-1],[1,0,0],[0,0,-1],[1,0,0]]
 children=[[5,6],[6],[7,8],[8]]
 before=np.linalg.norm(pts[edges[:,0]]-pts[edges[:,1]],axis=1)
 for center,rot,which in zip(centers,vectors,children):
  w=np.sum(ws*np.isin(top,which),axis=1)
  rot=Rotation.from_rotvec(np.array(rot)*np.deg2rad(25))
  posed=pts+(rot.apply(pts-center)+center-pts)*w[:,None]
  length=np.linalg.norm(posed[edges[:,0]]-posed[edges[:,1]],axis=1)
  mask=before>=.008
  f=length[mask]/before[mask]; e=edges[mask][f.argmax()]
  print(which,int((f>1.6).sum()),round(f.max(),2),pts[e].mean(0).round(4))

def main():
 p=argparse.ArgumentParser()
 p.add_argument('source',type=Path);p.add_argument('triangles',type=Path)
 p.add_argument('out',type=Path);p.add_argument('--strength',type=float,default=4.0)
 opt=p.parse_args()
 v=np.loadtxt(opt.source); idx=np.loadtxt(opt.triangles).astype(int)
 assert np.all(v[:,0]==np.arange(len(v)))
 print("STOCK")
 audit(v,idx,v[:,4::2].astype(int),v[:,5::2])
 top,ws=make(v,idx,opt.strength)
 print("REPAINT")
 audit(v,idx,top,ws)
 a=np.zeros((v.shape[0],8),dtype=np.uint8)
 a[:,:4]=top
 a[:,4:]=np.rint(ws*255).astype(np.uint8)
 opt.out.write_text(base64.b64encode(compress(a.tobytes(),9)).decode())

if __name__=='__main__': main()
