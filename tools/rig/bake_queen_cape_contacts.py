"""Bake a bounded Queen cape contact cage from the real four-surface GLB.
Usage: python bake_cape_contacts.py queen.glb original_solver.gd output_solver.gd
Produces only a solver script, not a new model. Includes an exact mesh ray QA helper.
"""
import json,sys,struct
from pathlib import Path
import numpy as np

DT={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
SAMPLES=(0.,0.),(1.,0.),(0.,.84)
BOX=(-.292,-.145,.292,.438)
W=22;H=23
def smooth(a,b,u):
 t=np.clip((u-a)/(b-a),0.,1.); return t*t*(3-2*t)

class Asset:
 def __init__(self,path):
  b=Path(path).read_bytes()
  n=struct.unpack_from('<I',b,12)[0];self.j=json.loads(b[20:20+n]);self.raw=b[28+n:];self.ps=self.j['meshes'][0]['primitives']
  assert len(self.ps)==4
 def field(self,ref,count=None):
  a=self.j['accessors'][ref]; bv=self.j['bufferViews'][a['bufferView']];n=K[a['type']]
  dt=np.dtype(DT[a['componentType']])
  return np.ndarray((count or a['count'],n),dt,self.raw,bv.get('byteOffset',0)+a.get('byteOffset',0),(bv.get('byteStride',dt.itemsize*n),dt.itemsize))
 def data(self,s,k):return self.field(self.ps[s]['attributes'][k])
 def face(self,s):return self.field(self.ps[s]['indices']).reshape(-1,3)
 def m(self,s,i):
  ref=self.ps[s]['targets'][i]['POSITION'];a=self.j['accessors'][ref]
  if 'sparse' not in a:return self.field(ref)
  s=a['sparse']; iv=s['indices'];vv=s['values']
  ib=self.j['bufferViews'][iv['bufferView']]; vb=self.j['bufferViews'][vv['bufferView']]
  idx=np.ndarray(s['count'],dtype=DT[iv['componentType']],buffer=self.raw,offset=ib.get('byteOffset',0)+iv.get('byteOffset',0))
  val=np.ndarray((s['count'],3),dtype='<f4',buffer=self.raw,offset=vb.get('byteOffset',0)+vv.get('byteOffset',0))
  res=np.zeros((a['count'],3));res[idx]=val
  return res
 def torso(self):
  out=[]
  for s in (0,1,3):
   v=self.data(s,'POSITION');t=self.face(s);j=self.data(s,'JOINTS_0');w=self.data(s,'WEIGHTS_0');mid=v[t].mean(1)
   torso=(abs(mid[:,0])<.296)&(mid[:,1]>.008)&(mid[:,1]<.436)&(mid[:,2]<.19)&(mid[:,2]>-.29)
   torso&=np.all((w[t,0]>.9999)&(j[t,0]==0),axis=1)
   t=t[torso];out.append((v[t],self.m(s,0)[t],self.m(s,1)[t]))
  return tuple(np.concatenate([entry[i] for entry in out]) for i in range(3))
 def cape(self):
  src=self.data(2,'POSITION')
  face=self.face(2); j=self.data(2,'JOINTS_0'); w=self.data(2,'WEIGHTS_0')
  bones=[self.j['nodes'][i]['name'] for i in self.j['skins'][0]['joints']]
  ns=np.zeros((len(src),9))
  for i in range(9):ns[:,i]=(w*(j==bones.index(f'CapeCloth.{i}'))).sum(1)
  return src,face,ns
def raster(body,W,H,box=BOX):
 xmin,ymin,xmax,ymax=box
 px0=(body[:,:,0]-xmin)*(W-1)/(xmax-xmin)
 py0=(body[:,:,1]-ymin)*(H-1)/(ymax-ymin)
 field=np.full((H,W),np.nan,dtype=float)
 for x,y,z in zip(px0,py0,body[:,:,2]):
  x0=max(0,int(np.ceil(x.min()))); x1=min(W-1,int(np.floor(x.max())))
  y0=max(0,int(np.ceil(y.min()))); y1=min(H-1,int(np.floor(y.max())))
  if x1<x0 or y1<y0:continue
  xx,yy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
  a,b,c=x[1]-x[0],x[2]-x[0],y[1]-y[0];d=y[2]-y[0]
  det=a*d-b*c
  if abs(det)<1e-11:continue
  fu=((xx-x[0])*d-(yy-y[0])*b)/det
  fv=((yy-y[0])*a-(xx-x[0])*c)/det
  valid=(fu>=-1e-6)&(fv>=-1e-6)&(fu+fv<=1.+1e-6)
  zz=z[0]+fu*(z[1]-z[0])+fv*(z[2]-z[0])
  stored=field[y0:y1+1,x0:x1+1]
  stored[:]=np.where(valid,np.fmin(stored,zz),stored)
 return field
def sample_field(field,x,y):
 h,w=field.shape;xmin,ymin,xmax,ymax=BOX
 u=(x-xmin)*(w-1)/(xmax-xmin);v=(y-ymin)*(h-1)/(ymax-ymin)
 i=np.floor(u).astype(int).clip(0,w-2);j=np.floor(v).astype(int).clip(0,h-2);s=u-i;t=v-j
 f=np.array([field[j,i],field[j,i+1],field[j+1,i],field[j+1,i+1]])
 wt=np.array([(1-s)*(1-t),s*(1-t),(1-s)*t,s*t])
 keep=np.isfinite(f); total=(keep*wt).sum(0)
 z=(np.where(keep,f,0.)*wt).sum(0)/np.maximum(total,1e-8)
 return np.where((total>.58)&(u>=0)&(u<=w-1)&(v>=0)&(v<=h-1),z,np.nan)
def sample_face(src,face,ns):
 bary=np.array([(1/3,1/3,1/3),(0.7,.15,.15),(.15,.7,.15),(.15,.15,.7)])
 p=np.einsum('ij,njk->nik',bary,src[face]).reshape(-1,3)
 w=np.einsum('ij,njk->nik',bary,ns[face]).reshape(-1,9)
 return p,w
def bake(model,base,out):
 a=Asset(model); rest,sag,seat=a.torso(); fs=np.array([raster(rest+sag*sa+seat*se,W,H) for sa,se in SAMPLES])
 v,t,w=a.cape();p,m=sample_face(v,t,w)
 mov=m[:,3:].sum(1)
 depth=np.nanmin(np.array([sample_field(f,p[:,0],p[:,1]) for f in fs]),axis=0)
 valid=(mov>.26)&(p[:,1]<.421)&(p[:,1]>.022)&(abs(p[:,0])<.305)&(p[:,2]>-.265)&(p[:,2]<.162)
 valid&=(np.isfinite(depth)|((abs(p[:,0])<.246)&(p[:,1]<.357)))
 groups={}
 for idx in np.flatnonzero(valid):
  key=tuple(np.floor((p[idx,:2]+[.31,0])/[.045,.043]).astype(int))
  score=float(p[idx,2]-.025*(1.-mov[idx]))
  if key not in groups or score>groups[key][0]:groups[key]=(score,idx)
 sel=np.array([idx for _,idx in groups.values()])
 # Pack rest xyz plus six exact lower-node skin weights. Collar and body
 # shares contribute zero displacement; mesh skinning is translation-only.
 contacts=np.column_stack((p[sel],m[sel,3:]))
 fields=np.where(np.isfinite(fs),fs,9.)
 def arr(data):
  lines=np.asarray(data).reshape(-1,data.shape[-1])
  return '\n\t'+',\n\t'.join(','.join(f'{i:.4f}' for i in row) for row in lines)+'\n' 
 text=Path(base).read_text().replace('var rig: Skeleton3D','''const BODY_GRID_W := %d
const BODY_GRID_H := %d
const BODY_GRID := PackedFloat32Array([%s])
const CLOTH_SAMPLES := PackedFloat32Array([%s])
const XMIN := %.3f
const YMIN := %.3f
const XMAX := %.3f
const YMAX := %.3f
var _body: MeshInstance3D
var _sag_shape := -1
var _spread_shape := -1
var _sag := 0.0
var _spread := 0.0
var rig: Skeleton3D''' %(W,H,arr(fields),arr(contacts),*BOX))
 # Godot constants cannot be PackedFloat32Array constructors on older engines.
 text=text.replace('const BODY_GRID := PackedFloat32Array([','var BODY_GRID := PackedFloat32Array([').replace('const CLOTH_SAMPLES := PackedFloat32Array([','var CLOTH_SAMPLES := PackedFloat32Array([')
 text=text.replace('	if rig==null:\n		return false','''	if rig==null:
		return false
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null or mesh.mesh.get_surface_count()<4: continue
		for shape in mesh.mesh.get_blend_shape_count():
			var tag:StringName=mesh.mesh.get_blend_shape_name(shape)
			if tag==&"SoftSag": _sag_shape=shape
			if tag==&"SeatedSpread": _spread_shape=shape
		if _sag_shape>=0 and _spread_shape>=0:
			_body=mesh
			break''')
 text=text.replace('	active=true\n	var dt', '''	active=true
	if is_instance_valid(_body):
		_sag=clampf(_body.get_blend_shape_value(_sag_shape),0.,1.)
		_spread=clampf(_body.get_blend_shape_value(_spread_shape)/.84,0.,1.)
	var dt''')
 text=text.replace('			p.z=clampf(p.z,r.z-.19,r.z+.014)\n			pos[i]=p','''			p.z=clampf(p.z,r.z-.39,r.z+.014)
			pos[i]=p
	
func _dorsal_depth(x: float, y: float) -> float:
	var gx := (x-XMIN)/(XMAX-XMIN)*float(BODY_GRID_W-1)
	var gy := (y-YMIN)/(YMAX-YMIN)*float(BODY_GRID_H-1)
	if gx<0.0 or gy<0.0 or gx>=BODY_GRID_W-1 or gy>=BODY_GRID_H-1:
		return 9.0
	var ix:=floori(gx)
	var iy:=floori(gy)
	var corner:=iy*BODY_GRID_W+ix
	var u:=gx-float(ix)
	var v:=gy-float(iy)
	var ws:=Vector4((1.0-u)*(1.0-v),u*(1.0-v),(1.0-u)*v,u*v)
	var k0:=corner
	var k1:=corner+1
	var k2:=corner+BODY_GRID_W
	var k3:=k2+1
	var denom:=0.0
	var result:=0.0
	var poses:=Vector3(maxf(0.0,1.0-_sag-_spread),_sag,_spread)
	for f in 3:
		var pf:=poses[f]
		if pf<.015:continue
		var i:=f*BODY_GRID_W*BODY_GRID_H
		var sample:=Vector4(BODY_GRID[i+k0],BODY_GRID[i+k1],BODY_GRID[i+k2],BODY_GRID[i+k3])
		for k in 4:
			if sample[k]<8.0:
				var share:=pf*ws[k]
				result+=sample[k]*share
				denom+=share
	return result/denom if denom>.63 else 9.0

func _solve_dorsal_contacts() -> void:
	if not is_instance_valid(_body):return
	for i in range(0,CLOTH_SAMPLES.size(),9):
		var p:=Vector3(CLOTH_SAMPLES[i],CLOTH_SAMPLES[i+1],CLOTH_SAMPLES[i+2])
		var w0:=0.0
		for bone in range(PINS,POINT_COUNT):
			var w:=CLOTH_SAMPLES[i+bone]
			p+=w*(pos[bone]-rest[bone])
			w0+=w*w
		if w0<.025:continue
		var clearance:=clampf((.425-p.y)*.14,.004,.014)
		var max_z:=_dorsal_depth(p.x,p.y)-clearance
		var inside:=p.z-max_z
		if inside<=0.0:continue
		var push:=minf(.086,inside*.76)/w0
		for bone in range(PINS,POINT_COUNT):
			var w:=CLOTH_SAMPLES[i+bone]
			if w<.006:continue
			var nudge:=minf(push*w,.036)
			pos[bone].z=maxf(rest[bone].z-.40,pos[bone].z-nudge)
			# Remove inward Verlet velocity from contact, without cancelling the
			# horizontal gust/turn dynamics or moving the collar pin positions.
			old[bone].z=minf(old[bone].z,pos[bone].z+.012)
''')
 text=text.replace('\t\t_integrate(h,velocity,inertia,air)\n\t_pose()', '\t\t_integrate(h,velocity,inertia,air)\n\t_solve_dorsal_contacts()\n\t_pose()')
 Path(out).write_text(text)
 print('Envelope',W,H,'cells x 3 poses,',len(contacts),'weighted cloth anchors from original surface; valid grid cells',np.isfinite(fs).sum(axis=(1,2)))
if __name__=='__main__':bake(*sys.argv[1:])
