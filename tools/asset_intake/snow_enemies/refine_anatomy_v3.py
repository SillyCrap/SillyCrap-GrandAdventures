import bpy,sys,numpy as np
from pathlib import Path
key=sys.argv[sys.argv.index('--')+1];root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_rigged_refined.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
n=len(o.data.vertices);names=[g.name for g in o.vertex_groups];W=np.zeros((n,len(names)),np.float32)
for v in o.data.vertices:
 for g in v.groups:W[v.index,g.group]=g.weight
E=np.empty(len(o.data.edges)*2,np.int32);o.data.edges.foreach_get('vertices',E);E=E.reshape(-1,2)
P=np.empty(n*3,np.float32);o.data.vertices.foreach_get('co',P);P=P.reshape(-1,3)
x,y,z=P.T
idx={name:i for i,name in enumerate(names)}
W0=W.copy()
def sm(v,lo,hi):
 a=np.clip((v-lo)/(hi-lo),0,1);return a*a*(3-2*a)
def assign(weights,mask):
 global W
 old=W.copy(); W*=1-mask[:,None]
 for name,value in weights.items():W[:,idx[name]]+=value*mask
 return np.sum(np.abs(W-old),axis=1)
def transfer(src,to,strength):
 amt=W[:,idx[src]]*strength;W[:,idx[src]]-=amt;W[:,idx[to]]+=amt
bpy.context.view_layer.objects.active=r;bpy.ops.object.mode_set(mode='EDIT')
def fit(name,h,t):
 b=r.data.edit_bones[name];b.head=h;b.tail=t
if key=='PomEye':
 # Tail curls behind LEFT image edge in source, not centered on its body.
 fit('tail_base',(-.19,.29,.31),(-.31,.47,.25))
 fit('tail_middle',(-.31,.47,.25),(-.40,.64,.39))
 fit('tail_curl',(-.40,.64,.39),(-.37,.72,.65))
 fit('tail_tip',(-.37,.72,.65),(-.52,.86,1.01))
 # True upper paw runs from body into the front paw; distal claws follow their paw.
 for side,k in [('L',1),('R',-1)]:
  fit('ear.'+side,(k*.29,-.43,.98),(k*.40,-.45,1.26))
  fit('upper_paw.'+side,(k*.27,-.43,.46),(k*.22,-.66,.34))
  fit('claw.'+side,(k*.22,-.66,.34),(k*.17,-.91,.27))
 bpy.ops.object.mode_set(mode='OBJECT')
 # Ear leakage existed on gold tail's rear curl; reassign the actual rear region.
 rear=sm(y,.31,.54)
 high=sm(z,.64,.84);mid=sm(z,.34,.52)
 for side in ['L','R']:
  amt=W[:,idx['ear.'+side]]*rear
  W[:,idx['ear.'+side]]-=amt
  W[:,idx['tail_tip']]+=amt*high
  W[:,idx['tail_curl']]+=amt*(1-high)*mid
  W[:,idx['tail_middle']]+=amt*(1-high)*(1-mid)
 # Central front fur/muzzle should follow torso, not both opposing paws.
 central=(1-sm(np.abs(x),.025,.13))*(1-sm(-y,.78,.89))*sm(z,.22,.31)*(1-sm(z,.48,.53))
 for side in ['L','R']:
  for n in ['upper_paw.','claw.']:transfer(n+side,'body',central)
 # Preserve distal claw shapes but very close cross-midline should transition continuously.
 blend=sm(x,-.09,.09);in_paw=sm(-y,.59,.75)*(1-sm(z,.42,.49))*sm(z,.18,.24)
 for n in ['upper_paw.','claw.']:
  l=W[:,idx[n+'L']].copy();rr=W[:,idx[n+'R']].copy();total=l+rr
  W[:,idx[n+'L']]=l*(1-in_paw)+total*blend*in_paw
  W[:,idx[n+'R']]=rr*(1-in_paw)+total*(1-blend)*in_paw
 lock=np.zeros(len(P),dtype=bool)
else:
 fit('upper_arm.R',(-.22,.01,1.05),(-.43,-.12,.89))
 fit('forearm.R',(-.43,-.12,.89),(-.64,-.17,.85))
 fit('hand.R',(-.64,-.17,.85),(-.79,-.24,.88))
 fit('staff',(-.64,-.17,.85),(-.73,-.29,1.65))
 bpy.ops.object.mode_set(mode='OBJECT')
 # Shaft follows its actual slanted line, measured off the source v2 coordinate histogram.
 sx=-.55-.109*z;sy=-.045-.145*z
 ds=np.hypot(x-sx,y-sy)
 shaft=(1-sm(ds,.050,.080))*sm(-x,.43,.52)*(1-sm(z,1.10,1.32))
 # Blade and tassel distinct from right ear; armor/skin hand grip follows same hand transform.
 blade=sm(-x,.44,.54)*sm(z,1.08,1.25)*sm(-y,.015,.10)
 staff_target=np.maximum(shaft,blade)
 # Clear erroneous polearm weights on rear cape, low boots and armor.
 far_shaft=sm(ds,.095,.17)*(1-sm(z,1.03,1.17))
 cape_side=sm(-x,.47,.64)*sm(y,.045,.16)*(1-sm(z,.74,.98))
 transfer('staff','cape_hem',far_shaft*cape_side*(1-sm(z,.38,.58)))
 transfer('staff','cape_middle',far_shaft*cape_side*sm(z,.33,.54))
 # Some side cape had wrongly followed thigh and foot; use the correct cloth controls.
 for g in ['hips','chest','thigh.R','shin.R','foot.R','upper_arm.R','forearm.R','hand.R','staff']:
  amt=W[:,idx[g]]*cape_side
  W[:,idx[g]]-=amt
  W[:,idx['cape_hem']]+=amt*(1-sm(z,.40,.65))
  W[:,idx['cape_middle']]+=amt*sm(z,.40,.65)
 # Remove remaining shaft influence from the boot and thigh where the actual shaft is physically elsewhere.
 boot=sm(ds,.073,.12)*(1-sm(z,.58,.76))*(1-sm(y,.05,.17))*(1-sm(-x,.47,.55))
 amt=W[:,idx['staff']]*boot;W[:,idx['staff']]-=amt
 sole=1-sm(z,.10,.22);shin=sm(z,.10,.22)*(1-sm(z,.24,.36));hip=sm(z,.24,.36)
 W[:,idx['foot.R']]+=amt*sole
 W[:,idx['shin.R']]+=amt*shin
 W[:,idx['thigh.R']]+=amt*hip
 # Rebind tiny remaining shaft-weight leak in the rear ragged fabric to the cape.
 loose=sm(ds,.080,.13)*sm(y,.025,.095)*(1-sm(z,.85,1.08))*sm(-x,.37,.50)
 amt=W[:,idx['staff']]*loose;W[:,idx['staff']]-=amt
 W[:,idx['cape_hem']]+=amt*(1-sm(z,.45,.64));W[:,idx['cape_middle']]+=amt*sm(z,.45,.64)
 # Entire blade and shaft coherently follows the existing hand's child.
 assign({'staff':np.ones(n,np.float32)},staff_target)
 lock=(staff_target>.997)
# Local topology smoothing only on modified regions and immediate surface neighbors.
changed=np.sum(np.abs(W-W0),axis=1)>.004
reach=changed.copy()
for i in range(2):
 t=reach.copy();np.logical_or.at(t,E[:,0],reach[E[:,1]]);np.logical_or.at(t,E[:,1],reach[E[:,0]]);reach=t
L=np.linalg.norm(P[E[:,1]]-P[E[:,0]],axis=1)
K=np.clip(.004/(L+1e-5),.15,3.).astype(np.float32)
degree=np.zeros(len(P),np.float32);np.add.at(degree,E[:,0],K);np.add.at(degree,E[:,1],K)
for _ in range(6):
 total=np.zeros_like(W);np.add.at(total,E[:,0],W[E[:,1]]*K[:,None]);np.add.at(total,E[:,1],W[E[:,0]]*K[:,None]);avg=total/np.maximum(degree[:,None],1e-7)
 m=reach&(degree>0)&(~lock);W[m]=.42*W[m]+.58*avg[m]
 W/=np.maximum(W.sum(axis=1,keepdims=True),1.e-8)
I=np.argsort(W,axis=1)[:,-4:];vals=np.take_along_axis(W,I,axis=1);vals/=np.maximum(vals.sum(axis=1,keepdims=True),1e-8)
for v in o.data.vertices:
 if not reach[v.index] and not lock[v.index]:continue
 for g in list(v.groups):o.vertex_groups[g.group].remove([v.index])
 for g,w in zip(I[v.index],vals[v.index]):
  if w>1e-6:o.vertex_groups[int(g)].add([v.index],float(w),'REPLACE')
print(key,'local vertices changed',int(reach.sum()),'rigid prop lock',int(lock.sum()),flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'_anatomy_v3.blend')),compress=True)
bpy.ops.object.select_all(action='DESELECT');r.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=r
bpy.ops.export_scene.gltf(filepath=str(root/(key+'_anatomy_v3.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animation_mode='NLA_TRACKS',export_all_influences=False)
