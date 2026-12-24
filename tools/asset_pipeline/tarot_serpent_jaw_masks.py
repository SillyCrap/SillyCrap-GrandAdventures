import numpy as np,scipy.sparse as sp
from scipy.sparse.csgraph import dijkstra
import json
from PIL import Image,ImageDraw
d=np.load("jaw-intake/mesh-points.npz");v,e=d["v"],d["e"];q=np.load("jaw-intake/weights.npz");w,n=q["w"],list(q["names"])
length=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1)
heads={
"R1":dict(s=-1,hinge=(-.2792,-.137,1.7671),tip=(-.3271,-.157,1.7327),yr=(-.24,-.07),zr=(1.69,1.85),lower=[(-.3271,-.1884,1.741),(-.3271,-.1214,1.741),(-.3271,-.157,1.7327),(-.3604,-.196,1.7275)],upper=[(-.3302,-.1959,1.7963),(-.3302,-.1265,1.7963),(-.36,-.16,1.782),(-.35,-.16,1.763)]),
"R2":dict(s=-1,hinge=(-.3656,-.2893,1.6462),tip=(-.4354,-.316,1.5775),yr=(-.43,-.19),zr=(1.49,1.75),lower=[(-.4052,-.3503,1.6025),(-.4052,-.2746,1.6025),(-.4354,-.316,1.5775),(-.4573,-.332,1.5796),(-.487,-.35,1.53)],upper=[(-.4271,-.3572,1.6827),(-.4271,-.2683,1.6827),(-.48,-.33,1.672),(-.48,-.34,1.643)]),
"R3":dict(s=-1,hinge=(-.3365,-.3615,1.4223),tip=(-.3969,-.3845,1.3588),yr=(-.49,-.26),zr=(1.28,1.51),lower=[(-.3667,-.4112,1.3827),(-.3667,-.3582,1.3827),(-.3917,-.389,1.3515),(-.4292,-.409,1.3452),(-.451,-.41,1.326)],upper=[(-.3781,-.4333,1.4525),(-.3781,-.3243,1.4525),(-.438,-.40,1.445),(-.43,-.40,1.412)]),
"L1":dict(s=1,hinge=(.2729,-.202,1.8129),tip=(.3292,-.230,1.7473),yr=(-.31,-.12),zr=(1.69,1.90),lower=[(.3052,-.253,1.7733),(.3052,-.1884,1.7733),(.3292,-.23,1.74),(.3656,-.26,1.7608),(.40,-.27,1.756)],upper=[(.325,-.2606,1.8442),(.325,-.1724,1.8442),(.37,-.25,1.84),(.376,-.25,1.815)]),
"L2":dict(s=1,hinge=(.3896,-.3001,1.6525),tip=(.4375,-.3425,1.5921),yr=(-.44,-.20),zr=(1.51,1.75),lower=[(.4188,-.3639,1.615),(.4188,-.3036,1.615),(.4437,-.341,1.59),(.4792,-.376,1.5921),(.502,-.38,1.56)],upper=[(.4396,-.3784,1.6879),(.4396,-.2644,1.6879),(.492,-.34,1.685),(.494,-.35,1.65)]),
"L3":dict(s=1,hinge=(.3625,-.3865,1.4077),tip=(.4052,-.415,1.3358),yr=(-.51,-.27),zr=(1.28,1.49),lower=[(.3865,-.3875,1.365),(.3865,-.3789,1.365),(.4031,-.416,1.3358),(.4271,-.443,1.3233),(.44,-.45,1.317)],upper=[(.3979,-.4573,1.4306),(.3979,-.341,1.4306),(.46,-.43,1.424),(.46,-.43,1.397)])
}
masks=[]
def smooth(a,b,t):q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
for name,h in heads.items():
 s=h["s"];p=np.array(h["hinge"]);tip=np.array(h["tip"]);a=tip-p;u=a/np.linalg.norm(a)
 R=(v[:,0]*s>abs(p[0])-.05)&(v[:,1]>h["yr"][0])&(v[:,1]<h["yr"][1])&(v[:,2]>h["zr"][0])&(v[:,2]<h["zr"][1])
 ids=np.flatnonzero(R);mapid=np.full(len(v),-1);mapid[ids]=np.arange(len(ids))
 ok=R[e].all(1);E=e[ok];G=sp.coo_matrix((length[ok],(mapid[E[:,0]],mapid[E[:,1]])),shape=(len(ids),len(ids))).tocsr();G=G+G.T
 def seed(points):
  return np.unique(np.concatenate([np.argsort(np.linalg.norm(v[ids]-pt,axis=1))[:4] for pt in points]))
 ls=seed(h["lower"]);us=seed(h["upper"])
 # Neck/hinge seed on interior x-margin, above or inward of actual lower jaw hinge.
 # Mark source neck collar as upper/fixed control, not a separate jaw piece.
 us=np.unique(np.concatenate([us,np.flatnonzero(v[ids,0]*s<abs(p[0])-.018)]))
 l=dijkstra(G,indices=ls,min_only=True);r=dijkstra(G,indices=us,min_only=True)
 valid=np.isfinite(l)&np.isfinite(r);ratio=np.full(len(ids),-1.0);ratio[valid]=(r[valid]-l[valid])/(r[valid]+l[valid]+1e-6)
 progress=(v[ids]-p)@u
 # Whole lower skin/tongue, restricted by true topology and soft hinge distance.
 alpha=smooth(.06,.55,ratio)*smooth(-.005,.035,progress)
 alpha[ls]=np.maximum(alpha[ls],.92)
 parent="Serpent"+name[1]+"."+name[0]+"Head";wi=n.index(parent)
 alpha*=smooth(.08,.35,w[ids,wi])
 arr=np.zeros(len(v),np.float32);arr[ids]=alpha;masks.append(arr)
 moved=arr>.02
 print(name,"vertices",int(moved.sum()),"core",int((arr>.85).sum()),"parent range",w[moved,wi].min(),w[moved,wi].mean(), "lower seeds",np.round(ratio[ls],2),"upper max",float(alpha[us].max()),"bounds",v[moved].min(0).round(3),v[moved].max(0).round(3))
 # per head front view: show all candidate points, highlight weight strength
 h["parent"]=parent
 np.savez("jaw-intake/"+name+"-mask.npz",verts=v,alpha=arr,ids=ids,lower_seed=ids[ls],upper_seed=ids[us])
np.savez("jaw-intake/masks.npz",masks=np.array(masks),names=np.array(list(heads)))
json.dump(heads,open("jaw-intake/head_hinges.json","w"),indent=2)
# Front/back colored point render: vertex depth sorting, same orthographic coordinates.
for label,side in [("front",-1),("back",1)]:
 im=Image.new("RGB",(1200,900),(32,38,43));draw=ImageDraw.Draw(im)
 combined=np.array(masks).max(0)
 order=np.argsort(v[:,1]*(-side))[::-1]
 for i in order:
  px=int(600+v[i,0]*(-side)*960);py=int(450+(1.54-v[i,2])*960)
  if px<0 or px>=1200 or py<0 or py>=900:continue
  a=combined[i];color=(int(100+145*a),int(100-40*a),int(100-55*a)) if a>.02 else (100,108,114)
  draw.rectangle((px-1,py-1,px+1,py+1),fill=color)
 for name,h in heads.items():
  x,y,z=h["hinge"];px=600+x*(-side)*960;py=450+(1.54-z)*960
  draw.ellipse((px-4,py-4,px+4,py+4),fill=(20,230,100));draw.text((px+6,py),name,fill=(20,230,100))
 im.save("jaw-intake/mask-"+label+".png")
