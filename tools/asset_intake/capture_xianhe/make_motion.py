"""Add native motion clips to the verified first-pass Xianhe glTF.
Original geometry, index, skin, inverse bind, texture and prior animations
remain exactly referenced; only additional float32 time/TRS views are written.
Run with an installed numpy/scipy, source .gltf and output .gltf + .bin colocated.
"""
from pathlib import Path
import sys, json, math, struct, numpy as np
from scipy.spatial.transform import Rotation as R
source=Path(sys.argv[1]);out=Path(sys.argv[2]); amp=float(sys.argv[3]) if len(sys.argv)>3 else .4
doc=json.loads(source.read_text())
nodes=doc['nodes'];name={n['name']:i for i,n in enumerate(nodes)}
parents={j:i for i,n in enumerate(nodes) for j in n.get('children',[])}
rest=[R.from_quat(n.get('rotation',[0,0,0,1])) for n in nodes]
global_rest={}
def global_q(i):
 if i not in global_rest:global_rest[i]=global_q(parents[i])*rest[i] if i in parents else rest[i]
 return global_rest[i]
def world_delta(i,xyz):
 # Express a desired rest-world axis in the bone's local frame; multiply the
 # existing source rest quaternion by the relative orientation. GLTF Y-up.
 d=R.from_euler('xyz',xyz,degrees=True)
 return global_q(i).inv()*d*global_q(i)
raw=bytearray();buf_idx=len(doc['buffers'])
def accessor(a,kind,minmax=False):
 a=np.ascontiguousarray(a,dtype='<f4')
 while len(raw)%4:raw.append(0)
 offset=len(raw);b=a.tobytes();raw.extend(b)
 vi=len(doc['bufferViews']);doc['bufferViews'].append(dict(buffer=buf_idx,byteOffset=offset,byteLength=len(b)))
 ai=len(doc['accessors']);acc=dict(bufferView=vi,componentType=5126,count=len(a),type=kind)
 if minmax:acc['min']=[float(a.min())];acc['max']=[float(a.max())]
 doc['accessors'].append(acc);return ai
def create_clip(label,duration,motion,nsteps=61):
 t=np.linspace(0,duration,nsteps,dtype=np.float32);phase=np.linspace(0,2*math.pi,nsteps)
 input=accessor(t,'SCALAR',True)
 per=[motion(float(p)) for p in phase];keys=sorted({k for m in per for k in m})
 samplers=[];channels=[]
 for key in keys:
  bone,kind=key.split(':');i=name[bone]
  seq=np.array([m.get(key,(0,0,0)) for m in per],dtype=float)
  if kind=='rotation':
   vals=[]
   for a in seq:
    q=(rest[i]*world_delta(i,a)).as_quat()
    if vals and np.dot(vals[-1],q)<0:q=-q
    vals.append(q)
   vals=np.array(vals)
  elif kind=='translation':
   vals=seq+np.array(nodes[i].get('translation',[0,0,0]))
  else:raise ValueError(kind)
  assert np.linalg.norm(vals[0]-vals[-1])<1e-6,(label,key,vals[0],vals[-1])
  oi=accessor(vals,'VEC4' if kind=='rotation' else 'VEC3')
  si=len(samplers);samplers.append(dict(input=input,output=oi,interpolation='LINEAR'));channels.append(dict(sampler=si,target=dict(node=i,path=kind)))
 doc['animations'].append(dict(name=label,channels=channels,samplers=samplers))
 return per
def osc(p,lag=0):return math.sin(p-lag)+math.sin(lag)
def watch(p):
 # Source asymmetry retained. S-neck scan is distributed along the three
 # vertebral segments, chest straps lag gravity, feather tips fidget.
 m={}
 def a(b,x,y,z):m[b+':rotation']=(x*amp,y*amp,z*amp)
 s=math.sin(p);q=math.sin(2*p);b=1-math.cos(p)
 a('chest',.6*b,1.2*s,.7*s)
 a('neck_base',-.6*b,2.0*s,1.0*s)
 a('neck_mid',1.1*b,3*s,-.75*s)
 a('neck_upper',-.6*b,2.5*s,1.0*q)
 a('head',1.25*b,4*s,-1.3*s)
 a('crest_base',1.5*osc(p,.18),.6*q,-1.1*s)
 a('crest_tip',2.3*osc(p,.30),1.6*q,1.5*s)
 a('lower_beak',1.4*(1-math.cos(2*p)),0,0)
 a('tail_mid',1.5*b,1.2*s,.4*q)
 a('tail_tip',2.5*osc(p,.25),1.0*s,-1.5*s)
 for side,sg in [('L',1),('R',-1)]:
  a('chest_strap.'+side,2.0*osc(p,.2+.2*sg),sg*.8*q,sg*.9*s)
  a('wing_wrist.'+side,.5*s,1.2*sg*q,1.2*sg*s)
  a('primary_feather_02.'+side,1.2*osc(p,.20),sg*.5*s,sg*1.6*q)
  a('primary_feather_03.'+side,1.7*osc(p,.35),sg*.7*q,sg*2.0*s)
 return m
def flight(p):
 # A continuous heavy wingbeat with phase-lagged wings/primaries, not a
 # manufactured generic flight AI. Native Y is vertical, Z is fore-aft.
 # The open, downward-curved source wing silhouette remains identifiable.
 m={}
 def a(b,x,y,z):m[b+':rotation']=(x*amp,y*amp,z*amp)
 s=math.sin(p);b=1-math.cos(p)
 # Suspended body heave (root translation only), no forward travel.
 m['root:translation']=(0,.035*amp*b,0)
 a('chest',1.5*osc(p,.25),0,.5*s)
 a('neck_base',-1.0*osc(p,.15),0,.5*s)
 a('neck_mid',-.75*osc(p,.30),.5*s,0)
 a('neck_upper',.45*s,.5*s,0)
 a('head',1.2*osc(p,.40),.5*s,-.4*s)
 a('crest_base',1.2*osc(p,.38),.5*s,0)
 a('crest_tip',2.5*osc(p,.55),.6*s,1.0*s)
 a('tail_base',1.4*osc(p,.45),0,0)
 a('tail_mid',2.1*osc(p,.58),0,0)
 a('tail_tip',2.5*osc(p,.65),0,0)
 for side,sg in [('L',1),('R',-1)]:
  lag=.05 if side=='L' else 0
  a('scapula.'+side,0,sg*1.7*osc(p,lag),sg*9.0*osc(p,lag))
  a('wing_upper.'+side,1.0*osc(p,lag+.18),sg*2.2*osc(p,lag+.12),sg*4.0*osc(p,lag+.16))
  a('wing_fore.'+side,1.2*osc(p,lag+.30),sg*2.0*osc(p,lag+.26),sg*3.2*osc(p,lag+.28))
  a('wing_wrist.'+side,2.3*osc(p,lag+.44),sg*2.7*osc(p,lag+.39),sg*2.6*osc(p,lag+.45))
  a('wing_claw.'+side,1.0*osc(p,lag+.48),sg*.6*osc(p,lag+.31),0)
  a('secondary_feather.'+side,1.6*osc(p,lag+.34),sg*1.2*osc(p,lag+.27),sg*1.8*osc(p,lag+.38))
  a('primary_feather_01.'+side,2.4*osc(p,lag+.46),sg*1.0*osc(p,lag+.43),sg*2.3*osc(p,lag+.43))
  a('primary_feather_02.'+side,3.1*osc(p,lag+.53),sg*1.5*osc(p,lag+.5),sg*2.1*osc(p,lag+.58))
  a('primary_feather_03.'+side,4.2*osc(p,lag+.68),sg*1.8*osc(p,lag+.6),sg*2.0*osc(p,lag+.66))
  a('chest_strap.'+side,2.4*osc(p,.52+.1*sg),sg*.4*s,sg*1*s)
  # Distinct original bent/hanging feet retained, slight trailing lag on
  # source limbs. No inference of walking ground contact.
  a('hip.'+side,.85*osc(p,.38+.07*sg),0,sg*.45*s)
  a('thigh.'+side,1.05*osc(p,.45+.08*sg),0,0)
  a('shin.'+side,1.25*osc(p,.58+.07*sg),0,0)
  a('foot.'+side,1.4*osc(p,.65+.08*sg),0,0)
 return m
create_clip('Xianhe — Watchful Neck Scan',4.8,watch,145)
create_clip('Xianhe — Suspended Wingbeat',1.8,flight,55)
# Use original scene and texture exact references, assuming sibling variant
# next to original rig. Four original native binaries and PNG untouched.
newbin=out.stem+'_motion.bin';doc['buffers'].append(dict(uri=newbin,byteLength=len(raw)))
out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(doc,indent=2));(out.parent/newbin).write_bytes(raw)
print('OUTPUT',str(out),len(raw),'motion bytes',len(doc['animations']),'clips amplitude',amp)
