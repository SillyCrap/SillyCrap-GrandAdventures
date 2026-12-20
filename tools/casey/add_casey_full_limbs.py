"""Extend Casey’s forelimb joint chains while preserving existing clip poses."""
import io
import json
import struct
from pathlib import Path
import numpy as np
from PIL import Image

source = Path('casey.glb').read_bytes()
length, = struct.unpack_from('<I',source,12)
g = json.loads(source[20:20+length])
binary = bytearray(source[28+length:])
a = g['accessors']
views = g['bufferViews']

def read(idx, data=binary):
    item = a[idx]
    view = views[item['bufferView']]
    t = np.dtype({5126:'<f4',5123:'<u2',5121:'u1'}[item['componentType']])
    k = {'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[item['type']]
    return np.ndarray((item['count'],k),dtype=t,buffer=data,offset=view.get('byteOffset',0)+item.get('byteOffset',0),
                      strides=(view.get('byteStride',k*t.itemsize),t.itemsize))

skin = g['skins'][0]
inv_acc = a[skin['inverseBindMatrices']]
inv = read(skin['inverseBindMatrices']).copy()
for side,pivot,end,start in [
    ('L',(-.064,.077,.163),.115,.040),
    ('R',(.071,.090,.227),.143,.047),
]:
    p_id = next(i for i,n in enumerate(g['nodes']) if n.get('name')==f'frontlower.{side}')
    parent_in_skin = skin['joints'].index(p_id)
    new_node = len(g['nodes'])
    new_slot = len(skin['joints'])
    parent_inv = inv[parent_in_skin].reshape(4,4).T
    relative_translation = (parent_inv@np.array([*pivot,1.0]))[:3]
    shift=np.eye(4)
    shift[:3,3]=-relative_translation
    inv=np.vstack([inv,(shift@parent_inv).T.reshape(1,16)])
    g['nodes'][p_id].setdefault('children',[]).append(new_node)
    g['nodes'].append({'name':f'forefetlock.{side}','translation':relative_translation.tolist()})
    skin['joints'].append(new_node)
    touched=0
    for mesh in g['meshes']:
        for prim in mesh['primitives']:
            ats=prim['attributes']
            p,j,w=map(read,[ats['POSITION'],ats['JOINTS_0'],ats['WEIGHTS_0']])
            for index in np.flatnonzero((p[:,1]<end)&np.any((j==parent_in_skin)&(w>.001),axis=1)):
                t = np.clip((end-p[index,1])/(end-start),0,1)
                share = t*t*(3-2*t)
                weights = {}
                for bone,influence in zip(j[index],w[index]):
                    if influence>0: weights[int(bone)] = weights.get(int(bone),0)+float(influence)
                old = weights[parent_in_skin]
                weights[parent_in_skin] = old*(1-share)
                weights[new_slot] = old*share
                keep=sorted(weights.items(),key=lambda x:x[1],reverse=True)[:4]
                total=sum(value for _,value in keep)
                j[index,:]=0
                w[index,:]=0
                for slot,(bone,value) in enumerate(keep):
                    j[index,slot]=bone
                    w[index,slot]=value/total
                assert abs(float(sum(w[index]))-1)<1e-5
                touched+=1
            del p,j,w
    assert touched>35
    print(side, 'reweighted lower-leg/hoof vertices:',touched)


def append_accessor(template, values, target=None):
    data = values.astype('<f4').tobytes()
    assert len(binary)%4 == 0
    item={'buffer':0,'byteLength':len(data),'byteOffset':len(binary)}
    if target is not None:
        item['target']=target
    views.append(item)
    binary.extend(data)
    a.append({'bufferView':len(views)-1,'componentType':5126,
              'type':template['type'],'count':len(values)})
    return len(a)-1

def split_link(side, parent_name, child_name, joint_name, donor_name, world_pivot, zone):
    global inv
    lookup={n['name']:i for i,n in enumerate(g['nodes'])}
    parent,child,donor=(lookup[name] for name in (parent_name,child_name,donor_name))
    prior_slot=skin['joints'].index(parent)
    donor_slot=skin['joints'].index(donor)
    new_id=len(g['nodes'])
    new_slot=len(skin['joints'])
    old_inv=inv[prior_slot].reshape(4,4).T
    delta=(old_inv@np.array([*world_pivot,1.0]))[:3]
    shift=np.eye(4)
    shift[:3,3]=-delta
    inv=np.vstack([inv,(shift@old_inv).T.reshape(1,16)])
    g['nodes'][parent]['children']=[new_id if i==child else i for i in g['nodes'][parent]['children']]
    g['nodes'][child]['translation']=(np.array(g['nodes'][child].get('translation',[0,0,0]))-delta).tolist()
    g['nodes'].append({'name':joint_name,'translation':delta.tolist(),'children':[child]})
    skin['joints'].append(new_id)
    # Subtract the new rest offset from each translated key, never from cubic tangents.
    for anim in g['animations']:
        for ch in anim['channels']:
            if ch['target']!={'node':child,'path':'translation'}:
                continue
            sampler=anim['samplers'][ch['sampler']]
            output=sampler['output']
            vals=read(output).copy()
            if sampler.get('interpolation')=='CUBICSPLINE':
                vals[1::3]-=delta
            else:
                vals-=delta
            new_sampler=dict(sampler,output=append_accessor(a[output],vals))
            anim['samplers'].append(new_sampler)
            ch['sampler']=len(anim['samplers'])-1
    count=0
    for mesh in g['meshes']:
        for prim in mesh['primitives']:
            ats=prim['attributes']
            pos,j,w=map(read,[ats['POSITION'],ats['JOINTS_0'],ats['WEIGHTS_0']])
            for index in np.flatnonzero(np.any((j==donor_slot)&(w>.005),axis=1)):
                part=zone(pos[index])
                if part<=.015:
                    continue
                weights={}
                for bone,influence in zip(j[index],w[index]):
                    if influence>0:
                        weights[int(bone)]=weights.get(int(bone),0)+float(influence)
                transfer=weights[donor_slot]*part
                weights[donor_slot]-=transfer
                weights[new_slot]=transfer
                keep=sorted(weights.items(),key=lambda x:x[1],reverse=True)[:4]
                total=sum(value for _,value in keep)
                j[index,:]=0
                w[index,:]=0
                for slot,(bone,value) in enumerate(keep):
                    j[index,slot]=bone
                    w[index,slot]=value/total
                count+=1
            del pos,j,w
    assert count>10
    print(joint_name,count,'locally weighted vertices')

def smooth(lo,hi,v):
    k=np.clip((float(v)-lo)/(hi-lo),0,1)
    return float(k*k*(3-2*k))

for side,x in [('L',-.095),('R',.095)]:
    split_link(side,'chest',f'frontupper.{side}',f'forescapula.{side}',f'frontupper.{side}',
               (x,.64,.105),lambda p:.52*smooth(.46,.64,p[1]))
    split_link(side,f'frontupper.{side}',f'frontlower.{side}',f'foreelbow.{side}',f'frontupper.{side}',
               (x,.352,.140 if side=='L' else .195),lambda p:1-smooth(.28,.42,p[1]))

def add_terminal_link(parent_name, name, world_pivot, zone, color_mask=False):
    global inv
    lookup={n['name']:i for i,n in enumerate(g['nodes'])}
    parent=lookup[parent_name]
    donor_slot=skin['joints'].index(parent)
    old_inv=inv[donor_slot].reshape(4,4).T
    delta=(old_inv@np.array([*world_pivot,1.0]))[:3]
    shift=np.eye(4)
    shift[:3,3]=-delta
    inv=np.vstack([inv,(shift@old_inv).T.reshape(1,16)])
    new_slot=len(skin['joints'])
    new_node=len(g['nodes'])
    g['nodes'][parent].setdefault('children',[]).append(new_node)
    g['nodes'].append({'name':name,'translation':delta.tolist()})
    skin['joints'].append(new_node)
    count=0
    for mesh in g['meshes']:
        for prim in mesh['primitives']:
            ats=prim['attributes']
            pos,j,w=map(read,[ats['POSITION'],ats['JOINTS_0'],ats['WEIGHTS_0']])
            if color_mask:
                uv=read(ats['TEXCOORD_0'])
                yy=np.clip((uv[:,1]*(albedo.shape[0]-1)).astype(int),0,albedo.shape[0]-1)
                xx=np.clip((uv[:,0]*(albedo.shape[1]-1)).astype(int),0,albedo.shape[1]-1)
                shade=albedo[yy,xx,0]
            for index in np.flatnonzero(np.any((j==donor_slot)&(w>.005),axis=1)):
                part=zone(pos[index])
                if color_mask:
                    part*=1-smooth(92,122,shade[index])
                if part<=.015:
                    continue
                current={}
                for bone,influence in zip(j[index],w[index]):
                    if influence>0: current[int(bone)]=current.get(int(bone),0)+float(influence)
                current[new_slot]=current[donor_slot]*part
                current[donor_slot]*=1-part
                keep=sorted(current.items(),key=lambda x:x[1],reverse=True)[:4]
                total=sum(value for _,value in keep)
                j[index,:]=0
                w[index,:]=0
                for slot,(bone,value) in enumerate(keep):
                    j[index,slot]=bone
                    w[index,slot]=value/total
                count+=1
            del pos,j,w
    assert count>10
    print(name,count,'locally weighted vertices')

for side,x,kz,hz,fz in [('L',-.077,-.238,-.368,-.345),('R',.103,-.197,-.282,-.244)]:
    split_link(side,f'backupper.{side}',f'backlower.{side}',f'hindstifle.{side}',f'backupper.{side}',
               (x,.365,kz),lambda p:1-smooth(.31,.447,p[1]))
    add_terminal_link(f'backlower.{side}',f'hindhock.{side}',(x,.190,hz),
                      lambda p:1-smooth(.147,.24,p[1]))
    add_terminal_link(f'hindhock.{side}',f'hindfetlock.{side}',(x,.060,fz),
                      lambda p:1-smooth(.036,.106,p[1]))

# A firmer bony dock and a softer trailing length of hair. Never touch the head mesh.
add_terminal_link('tail','casey_tail_mid',(-.015,.482,-.523),
                  lambda p:1-smooth(.420,.550,p[1]))
add_terminal_link('casey_tail_mid','casey_tail_tip',(-.033,.316,-.543),
                  lambda p:1-smooth(.247,.378,p[1]))

# The mane is still fused; only dark, localized tips receive a small weight
# transfer. No topology changes and no hat, facial, or cheek deformation.
photo=views[g['images'][0]['bufferView']]
first=photo.get('byteOffset',0)
albedo=np.array(Image.open(io.BytesIO(bytes(binary[first:first+photo['byteLength']]))).convert('RGB'))
def wwindow(v, low, enter, leave, high):
    return smooth(low,enter,v)*(1-smooth(leave,high,v))
add_terminal_link('head','casey_forelock',(-.042,.835,.389),
                  lambda p:.53*wwindow(p[2],.303,.34,.432,.474)*wwindow(p[1],.747,.778,.817,.844)*
                  smooth(.026,.066,abs(p[0])),True)
add_terminal_link('neck','casey_mane',(-.050,.751,.239),
                  lambda p:.68*wwindow(p[2],.112,.170,.274,.329)*wwindow(p[1],.643,.691,.784,.825)*
                  smooth(.021,.062,abs(p[0])),True)
add_terminal_link('chest','casey_mane_back',(-.046,.730,.125),
                  lambda p:.45*wwindow(p[2],.048,.095,.175,.218)*wwindow(p[1],.664,.699,.759,.800)*
                  smooth(.021,.073,abs(p[0])),True)

# Replace the generated low foreleg blend with a local, overlapping chain.
# In particular, a planted hoof must not stretch toward the opposite shoulder.
lookup={n['name']:k for k,n in enumerate(g['nodes'])}
side_slots={side:[skin['joints'].index(lookup[f'{name}.{side}']) for name in
                    ('frontupper','foreelbow','frontlower','forefetlock')]
            for side in ('L','R')}
for mesh in g['meshes']:
    for prim in mesh['primitives']:
        ats=prim['attributes']
        pos,j,w=map(read,[ats['POSITION'],ats['JOINTS_0'],ats['WEIGHTS_0']])
        repaired=0
        for k,(x,y,z) in enumerate(pos):
            if y>.402 or z<.045 or z>.34 or abs(x)<.012:
                continue
            slots=side_slots['L' if x<0 else 'R']
            influence=sum(float(v) for b,v in zip(j[k],w[k]) if b in slots)
            if influence<.20:
                continue
            # Localize flex weights to the anatomical crease on each leg.
            # Keep the hoof and each long section rigid between creases.
            h=.077 if x<0 else .090
            foot=1-smooth(h-.025,h+.025,y)
            below_carpus=1-smooth(.223,.276,y)
            below_elbow=1-smooth(.321,.381,y)
            direct=np.array([1-below_elbow,below_elbow-below_carpus,below_carpus-foot,foot])
            factor=1-smooth(.332,.402,y)
            weighted={}
            for b,v in zip(j[k],w[k]):
                if v>.00001:
                    bone=int(b)
                    weighted[bone]=weighted.get(bone,0)+float(v)*(1-factor)
            for bone,v in zip(slots,direct):
                weighted[bone]=weighted.get(bone,0)+float(v)*factor
            strongest=sorted(weighted.items(),key=lambda pair:pair[1],reverse=True)[:4]
            total=sum(v for _,v in strongest)
            j[k,:]=0
            w[k,:]=0
            for idx,(bone,v) in enumerate(strongest):
                j[k,idx]=bone
                w[k,idx]=v/total
            repaired+=1
        print("Foreleg cleanup (local chain weight repaint):",repaired)
        del pos,j,w

data = inv.astype('<f4').tobytes()
offset = len(binary)
binary.extend(data)
views.append({'buffer':0,'byteLength':len(data),'byteOffset':offset})
inv_acc['bufferView']=len(views)-1
inv_acc['byteOffset']=0
inv_acc['count']=len(skin['joints'])
g['buffers'][0]['byteLength']=len(binary)
js = json.dumps(g,separators=(',',':')).encode()
js += b' '*((-len(js))%4)
size=28+len(js)+len(binary)
Path('casey_full_limbs.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,size,len(js),b'JSON')+js+
                                    struct.pack('<I4s',len(binary),b'BIN\0')+binary)
