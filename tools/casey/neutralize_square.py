"""Retain Casey's geometry/UVs; rebake all four leg rests as a square stance."""
import json, struct, sys
from pathlib import Path
import numpy as np
src, dst = map(Path,sys.argv[1:3])
raw=src.read_bytes()
length,=struct.unpack_from('<I',raw,12)
g=json.loads(raw[20:20+length])
binary=bytearray(raw[28+length:])
access=g['accessors']; views=g['bufferViews']
skin=g['skins'][0]
skin_nodes=skin['joints']
nodes=g['nodes']
by_name={nodes[n]['name']:i for i,n in enumerate(skin_nodes)}
parent={c:p for p,n in enumerate(nodes) for c in n.get('children',[])}


def read(a):
    x=access[a];v=views[x['bufferView']]
    t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1'}[x['componentType']])
    n={'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[x['type']]
    return np.ndarray((x['count'],n),dtype=t,buffer=binary,
       offset=v.get('byteOffset',0)+x.get('byteOffset',0),
       strides=(v.get('byteStride',n*t.itemsize),t.itemsize)).copy()


def add(a,vals,bounds=False):
    out=np.asarray(vals,dtype='<f4')
    binary.extend(bytes(-len(binary)%4))
    raw=out.tobytes()
    views.append({'buffer':0,'byteOffset':len(binary),'byteLength':len(raw)})
    binary.extend(raw)
    ac={'bufferView':len(views)-1,'byteOffset':0,'componentType':5126,
        'count':len(out),'type':access[a]['type']}
    if bounds:
        ac['min']=out.min(axis=0).tolist()
        ac['max']=out.max(axis=0).tolist()
    access.append(ac)
    return len(access)-1


ibm=read(skin['inverseBindMatrices']).reshape((-1,4,4)).transpose(0,2,1)
original=np.linalg.inv(ibm)
rest=original.copy()
fore={'forescapula':(.095,.64,.106),'frontupper':(.090,.50,.170),
      'foreelbow':(.093,.354,.153),'frontlower':(.091,.235,.179),
      'forefetlock':(.082,.080,.172),'forepastern':(.083,.045,.191),
      'forecoffin':(.084,.020,.210)}
hind={'backupper':(.090,.50,-.300),'hindstifle':(.092,.361,-.211),
      'backlower':(.091,.249,-.269),'hindhock':(.093,.188,-.338),
      'hindfetlock':(.092,.061,-.297),'hindpastern':(.092,.034,-.283),
      'hindcoffin':(.092,.018,-.267)}
for table in (fore,hind):
    for stem,(x,y,z) in table.items():
        for side,sign in [('L',-1),('R',1)]:
            rest[by_name[f'{stem}.{side}'],:3,3]=[sign*x,y,z]


def influence(rest, j, w):
    offset=rest[:,:3,3]-original[:,:3,3]
    return (offset[j]*w[:,:,None]).sum(axis=1)


geo=[]
for m in g['meshes']:
    for p in m['primitives']:
        a=p['attributes']
        if 'JOINTS_0' in a:
            geo.append((p,read(a['POSITION']),read(a['JOINTS_0']),read(a['WEIGHTS_0'])))

# Solve each sole in the baked mesh, not just the ankle bone. The resting
# lined-up fetlocks share a floor, while the two front socks retain their UVs.
for pass_n in range(3):
    for limb in ('fore','hind'):
        for side in ('L','R'):
            distal=[by_name[f'{limb}{part}.{side}'] for part in ('fetlock','pastern','coffin')]
            points=[]
            for p,xyz,j,w in geo:
                weight=(np.isin(j,distal)*w).sum(axis=1)
                ok=(weight>.64)&(xyz[:,1]<.040)
                points.append((xyz+influence(rest,j,w))[ok,1])
            sole=float(np.quantile(np.concatenate(points),.07))
            rest[distal,1,3]-=sole-.003
            if pass_n==2:
                print("sole",limb,side,round(sole,5),len(np.concatenate(points)))

def smooth(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)

right_ids=[by_name[k+'.R'] for k in fore]
zones_y=np.array([.0,.026,.05,.075,.10,.13,.16,.19,.22,.25,.28,.31,.34,.37])
zones_z=np.array([.001,.004,-.003,-.027,-.047,-.068,-.106,-.118,-.108,-.078,-.062,-.036,-.012,0.0])


def straighten_right_front(pos,j,w):
    """Remove the baked curve from the far foreleg before animating it."""
    out=pos.copy()
    share=(np.isin(j,right_ids)*w).sum(axis=1)
    y=pos[:,1]
    mask=smooth((share-.18)/.62)
    # Measured deviation of the baked right carpus/cannon from the straight
    # left limb, tapering out before the elbow and leaving its texture intact.
    out[:,2]+=np.interp(y,zones_y,zones_z)*mask
    # The original toe was molded nearly edge-on. Rotate the hoof shell
    # back onto its sole, broaden it along the forward axis, then blend
    # gradually into the pastern so there is no seam at the coronet.
    hoof=smooth((.095-y)/.064)*mask
    theta=np.deg2rad(38.0)
    z_foot=out[:,2]-.210
    y_foot=out[:,1]-.028
    new_z=(np.cos(theta)*z_foot-np.sin(theta)*y_foot)*1.60+.203
    new_y=(np.sin(theta)*z_foot+np.cos(theta)*y_foot)*.68+.027
    new_y=np.maximum(.002,new_y)
    out[:,2]+=(new_z-out[:,2])*hoof
    out[:,1]+=(new_y-out[:,1])*hoof
    out[:,1]-=.013*mask*smooth((.061-y)/.030)
    out[:,0]+=(.084-out[:,0])*.28*mask*smooth((.28-y)/.17)
    return out


left_ids=[by_name[k+'.L'] for k in fore]
grid=np.array([.012,.027,.043,.063,.085,.11,.135,.16,.19,.22,.25,.28,.305])
cloud=[[],[]]
for p,xyz,j,w in geo:
    points=straighten_right_front(xyz+influence(rest,j,w),j,w)
    for k,bones in enumerate((left_ids,right_ids)):
        match=(np.isin(j,bones)*w).sum(axis=1)>.52
        cloud[k].append(points[match])
cloud=[np.vstack(c) for c in cloud]


def rings(points):
    ring=[]
    for y in grid:
        nearest=np.argsort(np.abs(points[:,1]-y))[:36]
        ring.append(np.quantile(points[nearest][:,[0,2]],[.19,.81],axis=0))
    r=np.array(ring)
    return (r[:,0]+r[:,1])*.5, np.maximum(.012,(r[:,1]-r[:,0])*.5)


left_center,left_size=rings(cloud[0])
right_center,right_size=rings(cloud[1])
left_center[:,0]*=-1
# Keep the shaft close to the authored anatomic axis and the right hoof
# outward under its own shoulder. The left foot is only a shape reference.
left_center[-5:,0]=np.clip(left_center[-5:,0],.072,.098)
left_size[-5:,0]=np.minimum(left_size[-5:,0],.049)
scales=np.clip(left_size/right_size,.60,2.15)


def match_right_to_left(pos,j,w):
    out=pos.copy()
    share=(np.isin(j,right_ids)*w).sum(axis=1)
    y=pos[:,1]
    confidence=smooth((share-.28)/.60)*smooth((.326-y)/.070)
    for idx,dim in enumerate((0,2)):
        c0=np.interp(y,grid,right_center[:,idx])
        c1=np.interp(y,grid,left_center[:,idx])
        scale=np.interp(y,grid,scales[:,idx])
        fitted=c1+(out[:,dim]-c0)*scale
        out[:,dim]+=(fitted-out[:,dim])*.79*confidence
    return out


for p,xyz,j,w in geo:
    a=p['attributes']
    posed=match_right_to_left(straighten_right_front(xyz+influence(rest,j,w),j,w),j,w)
    a['POSITION']=add(a['POSITION'],posed,True)
    if 'NORMAL' in a and 'indices' in p:
        # Correct imported normals by the change in neighboring triangle
        # normals. Preserve normal seams rather than welding across UV islands.
        ac=access[p['indices']];v=views[ac['bufferView']]
        dt={5123:'<u2',5125:'<u4'}[ac['componentType']]
        ids=np.frombuffer(binary,dt,ac['count'],v.get('byteOffset',0)+ac.get('byteOffset',0)).copy().reshape(-1,3)
        oldn=read(a['NORMAL'])
        a0=xyz[ids];a1=posed[ids]
        n0=np.cross(a0[:,1]-a0[:,0],a0[:,2]-a0[:,0])
        n1=np.cross(a1[:,1]-a1[:,0],a1[:,2]-a1[:,0])
        ds=np.zeros_like(oldn)
        areas=np.zeros((len(oldn),1),np.float32)
        for k in range(3):
            np.add.at(ds,ids[:,k],n1-n0)
            np.add.at(areas,ids[:,k],np.linalg.norm(n0,axis=1)[:,None])
        result=oldn+ds/np.maximum(1e-8,areas)
        result/=np.maximum(1e-8,np.linalg.norm(result,axis=1)[:,None])
        a['NORMAL']=add(a['NORMAL'],result)
        if 'TANGENT' in a:
            tang=read(a['TANGENT'])
            tang[:,:3]-=result*np.sum(tang[:,:3]*result,axis=1)[:,None]
            tang[:,:3]/=np.maximum(1e-8,np.linalg.norm(tang[:,:3],axis=1)[:,None])
            a['TANGENT']=add(a['TANGENT'],tang)

deltas={}
slot={n:i for i,n in enumerate(skin_nodes)}
for j,n in enumerate(skin_nodes):
    if n not in parent or parent[n] not in slot: continue
    p=slot[parent[n]]
    new=(np.linalg.inv(rest[p])@rest[j])[:3,3]
    old=(np.linalg.inv(original[p])@original[j])[:3,3]
    delta=new-old
    if np.linalg.norm(delta)>1e-7:
        nodes[n]['translation']=(np.asarray(nodes[n].get('translation',[0,0,0]))+delta).tolist()
        deltas[n]=delta

for clip in g['animations']:
    for ch in clip['channels']:
        target=ch['target']
        if target['path']!='translation' or target['node'] not in deltas: continue
        s=clip['samplers'][ch['sampler']]
        vals=read(s['output'])
        if s.get('interpolation')=='CUBICSPLINE':
            vals[1::3]+=deltas[target['node']]
        else:
            vals+=deltas[target['node']]
        clip['samplers'].append(dict(s,output=add(s['output'],vals)))
        ch['sampler']=len(clip['samplers'])-1

skin['inverseBindMatrices']=add(skin['inverseBindMatrices'],np.linalg.inv(rest).transpose(0,2,1).reshape((-1,16)))
g['buffers'][0]['byteLength']=len(binary)
js=json.dumps(g,separators=(',',':')).encode()
js+=b' '*(-len(js)%4)
dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binary),len(js),b'JSON')+js+
                struct.pack('<I4s',len(binary),b'BIN\0')+binary)
