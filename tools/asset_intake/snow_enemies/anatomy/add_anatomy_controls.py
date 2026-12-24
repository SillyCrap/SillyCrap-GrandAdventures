import pathlib,sys,json,copy,numpy as np
from scipy.spatial.transform import Rotation
from scipy.sparse import csr_matrix
from scipy.spatial import cKDTree
P=pathlib.Path(sys.argv[1]);d=json.load(open(P));D=np.load('general_rig_structural/source_data.npz');H=np.load(sys.argv[2]);v=D['v'];rgb=D['rgb'];old_names=list(D['names']);n0=len(old_names);oldidx={k:i for i,k in enumerate(old_names)};oldids=H['ids'];oldw=H['w'];parents=list(D['parents']);IB=D['IB'];global_rest=[m.copy() for m in np.linalg.inv(IB)];names=old_names.copy();nodes=d['skins'][0]['joints'].copy()
keys,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);pv=keys.astype(float)/1e6;N=len(pv);cnt=np.bincount(inv,minlength=N)
Wraw=np.zeros((len(v),n0));np.put_along_axis(Wraw,oldids,oldw,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n0)],axis=1)
C=np.stack([np.bincount(inv,weights=rgb[:,j],minlength=N)/cnt for j in range(3)],axis=1)
x,y,z=pv.T;r,g,b=C.T
def sm(q,a,b):
 t=np.clip((q-a)/(b-a),0,1);return t*t*(3-2*t)
def box(q,a,b,c,d):return sm(q,a,b)*(1-sm(q,c,d))
pink=sm(r-g,.07,.15)*sm(b-g,.025,.075)*sm(r,.17,.32)
gold=sm(g-b,.05,.13)*sm(g,.23,.40)*(1-sm(r-g,.23,.35))
spec=[]
def add(name,parent,head,tip,role,axis='x'):
 pi=names.index(parent);h=np.array(head,float);t=np.array(tip,float);yy=t-h;yy/=np.linalg.norm(yy);ref=np.array([1.,0,0]) if abs(yy[0])<.85 else np.array([0.,0,1.]);zz=np.cross(ref,yy);zz/=np.linalg.norm(zz);xx=np.cross(yy,zz);G=np.eye(4);G[:3,:3]=np.stack([xx,yy,zz],axis=1);G[:3,3]=h
 local=np.linalg.inv(global_rest[pi])@G
 nodeid=len(d['nodes']);d['nodes'].append({'name':name,'translation':local[:3,3].tolist(),'rotation':Rotation.from_matrix(local[:3,:3]).as_quat().tolist(),'extras':{'anatomical_role':role}})
 d['nodes'][nodes[pi]].setdefault('children',[]).append(nodeid);nodes.append(nodeid);parents.append(pi);names.append(name);global_rest.append(G)
 spec.append({'name':name,'parent':parent,'head':h.tolist(),'tip':t.tolist(),'role':role,'suggested_axis':axis,'source_surface_head_distance':float(np.min(np.linalg.norm(pv-h,axis=1))),'source_surface_tip_distance':float(np.min(np.linalg.norm(pv-t,axis=1)))})
 return len(names)-1
def transfer(parent,fields):
 # Allocate only weight already belonging to the relevant parent. Child at rest inherits exact parent skin transform.
 global W
 j=names.index(parent);amount=np.stack([np.clip(q,0,1) for _,q in fields],axis=1);s=amount.sum(1);amount/=np.maximum(1,s[:,None]);orig=W[:,j].copy()
 W=np.pad(W,((0,0),(0,len(names)-W.shape[1])))
 for k,(i,q) in enumerate(fields):W[:,i]+=orig*amount[:,k]
 W[:,j]-=orig*amount.sum(1)
def line_param(a,b):
 a=np.array(a);b=np.array(b);d0=b-a;f=np.clip(((pv-a)*d0).sum(1)/np.dot(d0,d0),0,1);dist=np.linalg.norm(pv-(a+f[:,None]*d0),axis=1);return f,dist
def path_fields(points,radius):
 a,b,c=[np.array(p) for p in points];f1,d1=line_param(a,b);f2,d2=line_param(b,c);p=np.where(d1<d2,.5*f1,.5+.5*f2);dist=np.minimum(d1,d2);strength=(1-sm(dist,radius*.46,radius))*sm(p,.025,.28)
 return p,dist,strength
# Actual source open hand has four clearly visible digits (one extended, two curled, and opposing thumb).
digits={
 'point.L':[(.525,1.045,.421),(.565,1.105,.492),(.616,1.133,.535)],
 'middle.L':[(.551,1.045,.419),(.587,1.038,.479),(.559,.985,.498)],
 'outer.L':[(.581,1.025,.397),(.619,1.020,.439),(.585,.980,.433)],
 'thumb.L':[(.482,1.025,.395),(.472,1.015,.484),(.498,.994,.535)]}
fs=[];strengths=[];distances=[];params=[]
for nm,pts in digits.items():
 a,b,c=pts;prox=add('finger_'+nm,'hand.L',a,b,'actual open-hand proximal digit');distal=add('claw_'+nm,'finger_'+nm,b,c,'actual distal claw hinge')
 p,dist,strength=path_fields(pts,.066);fs.append((prox,distal));strengths.append(strength);distances.append(dist);params.append(p)
ss=np.stack(strengths,axis=1);dd=np.stack(distances,axis=1);ownership=np.exp(-(dd/.034)**2);ownership*=ss;ownership/=np.maximum(ownership.sum(1,keepdims=True),1e-8)
hand_strength=ss.max(1)*sm(z,.30,.40)*sm(x,.39,.46)
fields=[]
for i,(prox,distal) in enumerate(fs):
 distal_mask=sm(params[i],.48,.82);portion=ownership[:,i]*hand_strength;fields+=[(prox,portion*(1-distal_mask)),(distal,portion*distal_mask)]
transfer('hand.L',fields)
# Right gripping hand actual visible stacked fingers and thumb. Do not move actual shaft. Existing hand.R/staff global skin transforms coincide at rest.
grip={
 'index.R':[( -.651,.860,.165),(-.731,.855,.227)],
 'middle.R':[(-.652,.817,.158),(-.743,.809,.220)],
 'ring.R':[(-.661,.775,.151),(-.735,.761,.211)],
 'thumb.R':[(-.650,.879,.220),(-.676,.837,.277)]}
field=[];raw=[]
for nm,(a,b0) in grip.items():
 j=add('grip_'+nm,'hand.R',a,b0,'actual closed-grip digit flex; shaft remains rigid')
 f,dist=line_param(a,b0);strength=(1-sm(dist,.027,.060))*sm(f,.05,.38);raw.append((j,strength))
# Transfer actual pink sculpted finger surface's prior erroneous staff influence to hand parent only; at all existing poses staff is immobile relative grip.
grip_region=sm(-x,.61,.66)*box(y,.70,.74,.89,.94)*sm(z,.10,.14)*(1-sm(z,.29,.34))*pink
W=np.pad(W,((0,0),(0,len(names)-W.shape[1])));amt=W[:,oldidx['staff']]*grip_region*.92;W[:,oldidx['staff']]-=amt;W[:,oldidx['hand.R']]+=amt
for j,strength in raw:field.append((j,strength*grip_region))
transfer('hand.R',field)
# Four actual source toe-claw clusters on each foot. Existing foot stays ankle/heel parent.
toes={
 'L':[(.255,.057,.224),(.315,.052,.233),(.366,.062,.186),(.395,.056,.121)],
 'R':[(-.349,.054,.114),(-.406,.057,.096),(-.441,.061,.051),(-.466,.061,-.001)]}
heel={'L':np.array([.23,.087,.045]),'R':np.array([-.27,.086,-.025])}
for side,tips in toes.items():
 fields=[]
 for k,tip in enumerate(tips):
  tip=np.array(tip);head=heel[side]*.42+tip*.58;head[1]=.075
  j=add('toe_%d.%s'%(k+1,side),'foot.'+side,head,tip,'actual source toe and claw hinge')
  f,dist=line_param(head,tip);m=(1-sm(dist,.022,.055))*sm(f,.02,.60)*(1-sm(y,.10,.15));fields.append((j,m))
 transfer('foot.'+side,fields)
# Actual ribbon-shaped red crown plume, extra bending controls through its measured curved tuft.
pm=add('plume_mid','plume',(-.025,1.715,.045),(.075,1.720,.020),'source feather tuft mid bend')
pt=add('plume_tip','plume_mid',(.075,1.720,.020),(.181,1.705,-.018),'source feather tuft distal flick')
plume_strength=sm(y,1.655,1.705)*sm(x,-.075,-.015)
p_tip=sm(x,.025,.13);transfer('plume',[(pm,plume_strength*(1-p_tip)),(pt,plume_strength*p_tip)])
for side,sign in [('L',1),('R',-1)]:
 j=add('ear_tip.'+side,'ear.'+side,(sign*.28,1.60,.015),(sign*.34,1.72,.025),'actual gold ear tip flex')
 transfer('ear.'+side,[(j,sm(y,1.56,1.68))])
j=add('tail_tip_flex','tail_tip',(.743,.647,-.215),(.830,.744,-.205),'actual distal gold curl tip')
transfer('tail_tip',[(j,sm(y,.61,.72)*sm(x,.63,.73))])
# The actual tattered cloak is one fused cloth surface, but its source has a broad asymmetric drape.
# Add independently weighted subordinate upper/mid/hem left and right controls, retaining the original center fold chain.
for nm,Y,Z in [('cape_upper',1.045,-.255),('cape_middle',.785,-.365),('cape_hem',.43,-.435)]:
 fields=[]
 for side,sgn in [('L',1),('R',-1)]:
  hx=sgn*(.22 if nm=='cape_upper' else .31 if nm=='cape_middle' else .36);tx=(sgn*(.31 if nm=='cape_upper' else .40 if nm=='cape_middle' else (.45 if sgn==1 else .67)))
  h=(hx,Y,Z);tip=(tx,Y-(.26 if nm!='cape_hem' else .22),Z-.025 if nm!='cape_hem' else -.31)
  j=add(nm+'_panel.'+side,nm,h,tip,'actual left/right source cloak fold control')
  m=sm(sgn*x,.10,.33)*sm(-z,.095,.26)*(1-.94*pink)*(1-.95*gold*sm(x,.18,.28));fields.append((j,m))
 transfer(nm,fields)
# Shoulder armor and three skirt pieces are actual rigid plates draped over body. Child controls avoid rewriting existing rest or role motions.
fields=[]
for side,sgn in [('L',1),('R',-1)]:
 j=add('pauldron.'+side,'chest',(sgn*.235,1.065,-.02),(sgn*.405,.96,.095),'actual shoulder armor plate tilt')
 m=sm(sgn*x,.17,.27)*(1-sm(sgn*x,.43,.52))*box(y,.88,.96,1.13,1.19)*sm(z,-.15,-.04)*(1-.93*pink)
 fields.append((j,m))
transfer('chest',fields)
fields=[]
for side,sgn in [('L',1),('R',-1)]:
 j=add('fauld.'+side,'hips',(sgn*.25,.61,.14),(sgn*.35,.36,.18),'actual side skirt armor plate')
 m=sm(sgn*x,.09,.19)*(1-sm(sgn*x,.43,.53))*box(y,.26,.39,.61,.69)*sm(z,.02,.13)*(1-.90*pink);fields.append((j,m))
j=add('apron_front','hips',(0,.55,.22),(0,.29,.26),'actual central tattered apron panel')
m=(1-sm(abs(x),.06,.18))*box(y,.20,.32,.53,.62)*sm(z,.11,.22)*(1-.90*pink)
fields.append((j,m));transfer('hips',fields)
# Actual fused mouth/eye surface: restrained jaw flex and tiny globe gaze only, no fictitious separated teeth or closed eyelids.
j=add('jaw_lower','head',(0,1.17,.245),(0,1.105,.342),'actual lower muzzle/jaw flex')
jaw=(1-sm(abs(x),.065,.13))*sm(z,.23,.31)*(1-sm(y,1.105,1.157))*sm(y,1.055,1.085)
j2=add('eye_gaze','head',(0,1.32,.205),(0,1.32,.301),'actual giant eye surface gaze control; fused rim')
ell=((x/.128)**2+((y-1.318)/.092)**2);eye=(1-sm(ell,.42,1.01))*sm(z,.211,.255)
f=[(j,jaw),(j2,eye)]
for side,sgn in [('L',1),('R',-1)]:
 j=add('brow.'+side,'head',(sgn*.072,1.405,.264),(sgn*.130,1.425,.27),'actual fur brow ridge flex')
 m=sm(sgn*x,.015,.06)*(1-sm(sgn*x,.13,.19))*box(y,1.365,1.40,1.47,1.51)*sm(z,.18,.25)*pink;f.append((j,m))
transfer('head',f)
# Welded source influence consistency. For truly untouched vertices use original harmonic values exactly.
# Keep 8 normalized influences; every new child transfer mathematically equals former parent at neutral and earlier clips.
new_count=len(names);top=np.argpartition(W,-8,axis=1)[:,-8:];val=np.take_along_axis(W,top,axis=1);val/=np.maximum(val.sum(1,keepdims=True),1e-8)
newids=top[inv].astype(np.uint16);neww=val[inv].astype(np.float32);delta=np.sum(np.abs(W[:,:n0]-np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n0)],axis=1)),axis=1)
changed=delta[inv]>.000001
newids[~changed]=oldids[~changed];neww[~changed]=oldw[~changed]
# Add native glTF skin accessors in one separate buffer; original geometry/UV/texture/accessors remain.
buf=bytearray();bi=len(d['buffers'])
def acc(arr,kind,ctype,target=None):
 while len(buf)%4:buf.append(0)
 off=len(buf);buf.extend(arr.tobytes());vi=len(d['bufferViews']);x={'buffer':bi,'byteOffset':off,'byteLength':arr.nbytes}
 if target:x['target']=target
 d['bufferViews'].append(x);ai=len(d['accessors']);d['accessors'].append({'bufferView':vi,'componentType':ctype,'count':len(arr),'type':kind});return ai
a0=acc(newids[:,:4].copy(), 'VEC4',5123,34962);a1=acc(neww[:,:4].copy(),'VEC4',5126,34962);a2=acc(newids[:,4:].copy(),'VEC4',5123,34962);a3=acc(neww[:,4:].copy(),'VEC4',5126,34962)
bind=np.linalg.inv(np.array(global_rest)).transpose(0,2,1).astype('<f4').reshape(-1,16);bi_acc=acc(bind,'MAT4',5126)
attr=d['meshes'][0]['primitives'][0]['attributes'];attr.update({'JOINTS_0':a0,'WEIGHTS_0':a1,'JOINTS_1':a2,'WEIGHTS_1':a3})
d['skins'][0]['joints']=nodes;d['skins'][0]['inverseBindMatrices']=bi_acc;d['buffers'].append({'uri':'general_pom_kai_anatomy_v2_skin.bin','byteLength':len(buf)})
d['extras']['anatomy_revision']='fitted_source_children_v2';d['extras']['anatomical_controls']=len(names)
(P.parent/'general_pom_kai_anatomy_v2_skin.bin').write_bytes(buf);P.write_text(json.dumps(d,separators=(',',':')))
# Save exact authoring data for independent native deformation testing.
tot=[]
for item in spec:
 i=names.index(item['name']);ww=np.sum(np.where(newids==i,neww,0),axis=1);item.update({'weighted_vertices':int((ww>.005).sum()),'strong_vertices':int((ww>.20).sum()),'max_weight':float(ww.max()),'total_weight':float(ww.sum())})
 tot.append(item);print('ANATOMY',item['name'],item['weighted_vertices'],item['strong_vertices'],round(item['max_weight'],3),flush=True)
json.dump({'source_controls':n0,'new_controls':len(spec),'total_controls':len(names),'controls':tot,'changed_raw_for_child_weights':int(changed.sum())},open(P.parent/'general_pom_kai_anatomy_labels.json','w'),indent=2)
np.savez_compressed(P.parent/'general_anatomy_data.npz',v=v,ids=newids,w=neww,names=np.array(names),parents=np.array(parents),rest=np.array(global_rest),edges=D['edges'],old_ids=oldids,old_w=oldw)
print('DONE controls',len(names),'source triangle geometry unchanged',flush=True)
