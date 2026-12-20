"""Clip Casey's fused hat and cap both sides; original surface and UVs are retained."""
import json,struct
from pathlib import Path
import numpy as np

def build_casey_hat(src: Path, dst: Path):
    d=src.read_bytes()
    length,=struct.unpack_from('<I',d,12)
    g=json.loads(d[20:20+length])
    binary=bytearray(d[28+length:])
    views=g['bufferViews']
    acc=g['accessors']
    prim=g['meshes'][0]['primitives'][0]
    skin=g['skins'][0]
    def read(aid):
        a=acc[aid]
        v=views[a['bufferView']]
        t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']])
        width={'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16,'SCALAR':1}[a['type']]
        return np.ndarray((a['count'],width),dtype=t,buffer=binary,
                          offset=v.get('byteOffset',0)+a.get('byteOffset',0),
                          strides=(v.get('byteStride',width*t.itemsize),t.itemsize)).copy()
    def append(data,dim,component,tag=None,bounds=False):
        while len(binary)%4: binary.append(0)
        v={'buffer':0,'byteOffset':len(binary),'byteLength':data.nbytes}
        if tag: v['target']=tag
        views.append(v)
        binary.extend(data.tobytes())
        a={'bufferView':len(views)-1,'componentType':component,'count':len(data),'type':dim}
        if bounds:
            a['min']=data.min(0).tolist()
            a['max']=data.max(0).tolist()
        acc.append(a)
        return len(acc)-1
    attrs=prim['attributes']
    P,N,U,J,W=(read(attrs[key]) for key in ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'))
    Tri=read(prim['indices']).reshape(-1,3)
    inverse=read(skin['inverseBindMatrices'])
    head_node=next(i for i,node in enumerate(g['nodes']) if node.get('name')=='head')
    head_slot=skin['joints'].index(head_node)
    head_inv=inverse[head_slot].reshape(4,4).T
    hat_slot=len(skin['joints'])
    hat_node=len(g['nodes'])
    pivot=np.array([0.0,.887,.382,1.0])
    relative=(head_inv@pivot)[:3]
    g['nodes'][head_node].setdefault('children',[]).append(hat_node)
    g['nodes'].append({'name':'casey_hat','translation':relative.tolist()})
    skin['joints'].append(hat_node)
    shift=np.eye(4)
    shift[:3,3]=-relative
    inverse=np.vstack([inverse,(shift@head_inv).T.reshape(1,16)]).astype('<f4')
    skin['inverseBindMatrices']=append(inverse,'MAT4',5126)
    def unit(v):
        return v/max(1e-12,np.linalg.norm(v))
    base=[(p,n,u,{int(j):float(w) for j,w in zip(js,ws) if w>0}) for p,n,u,js,ws in zip(P,N,U,J,W)]
    def distance(v):
        p=v[0]
        return float(p[1]-(.853+.10*(p[2]-.37)))
    def mix(a,b,t):
        weights={}
        for row,scale in [(a[3],1-t),(b[3],t)]:
            for j,w in row.items(): weights[j]=weights.get(j,0)+w*scale
        return (a[0]*(1-t)+b[0]*t,unit(a[1]*(1-t)+b[1]*t),a[2]*(1-t)+b[2]*t,weights)
    seam={}
    edges=set()
    def key(pos): return tuple(np.round(pos,5))
    body=[]; hat=[]
    cut=0
    def triangulate(poly,out):
        for i in range(2,len(poly)):
            out.extend([poly[0],poly[i-1],poly[i]])
    for row in Tri:
        face=[base[x] for x in row]
        sides=[distance(v) for v in face]
        if all(v<=0 for v in sides):
            body.extend(face);continue
        if all(v>=0 for v in sides):
            hat.extend(face);continue
        up=[]; low=[]; line=[]
        for j,a in enumerate(face):
            n=(j+1)%3
            (up if sides[j]>0 else low).append(a)
            if (sides[j]>0)!=(sides[n]>0):
                v=mix(a,face[n],sides[j]/(sides[j]-sides[n]))
                up.append(v);low.append(v)
                k=key(v[0]);seam[k]=v;line.append(k)
        if len(set(line))==2: edges.add(tuple(sorted(line)))
        triangulate(up,hat);triangulate(low,body)
        cut+=1
    # The cut also intersects a few small tufts/ears; leave them on Casey.
    # Only the largest welded upper shell travels with the hat bone.
    shell={}
    for i in range(0,len(hat),3):
        for v in hat[i:i+3]: shell.setdefault(key(v[0]),set()).add(i)
    pending=set(range(0,len(hat),3)); parts=[]
    while pending:
        stack=[next(iter(pending))]; comp=set()
        while stack:
            i=stack.pop()
            if i not in pending: continue
            pending.remove(i);comp.add(i)
            for v in hat[i:i+3]: stack.extend(shell[key(v[0])] & pending)
        parts.append(comp)
    main=max(parts,key=len)
    top_keys={key(v[0]) for i in main for v in hat[i:i+3]}
    for part in parts:
        if part is not main:
            for i in sorted(part): body.extend(hat[i:i+3])
    hat=[v for i in sorted(main) for v in hat[i:i+3]]
    edges={pair for pair in edges if set(pair)<=top_keys}
    seam={k:v for k,v in seam.items() if k in top_keys}
    adj={k:set() for k in seam}
    for a,b in edges: adj[a].add(b);adj[b].add(a)
    unseen=set(adj)
    capped=0
    # Cap each closed contour with a low dome for the scalp and a shadowed underside for the hat.
    def cap(out,ring,up,slot):
        center=np.mean([v[0] for v in ring],0)
        center[1]+= .017 if up else -.008
        n=unit(np.array([0,1,-.10])*(1 if up else -1))
        uv=np.mean([v[2] for v in ring],0)
        for i,a in enumerate(ring):
            b=ring[(i+1)%len(ring)]
            va=(a[0],n,a[2],{slot:1.})
            vb=(b[0],n,b[2],{slot:1.})
            vc=(center,n,uv,{slot:1.})
            if np.dot(np.cross(vb[0]-va[0],vc[0]-va[0]),n)<0: va,vb=vb,va
            out.extend([va,vb,vc])
    while unseen:
        start=min(unseen)
        pending=[start]; component=set()
        while pending:
            k=pending.pop()
            if k in component:continue
            component.add(k);pending.extend(adj[k]-component)
        unseen-=component
        if len(component)<3: continue
        if all(len(adj[k])==2 for k in component):
            route=[start]; prev=None; cur=start
            while True:
                nxt=min(adj[cur]-({prev} if prev is not None else set()))
                if nxt==start:break
                if nxt in route:break
                route.append(nxt);prev,cur=cur,nxt
        else:
            xyz=np.mean(np.array(list(component)),0)
            route=sorted(component,key=lambda k:np.arctan2(k[2]-xyz[2],k[0]-xyz[0]))
        if len(route)<3: continue
        ring=[seam[k] for k in route]
        cap(body,ring,True,head_slot)
        cap(hat,ring,False,hat_slot)
        capped+=1
    assert cut>10 and capped>0 and 50<len(hat)<12000
    def encode(rows,is_hat):
        v,n,u=([e[j] for e in rows] for j in range(3))
        joints=np.zeros((len(rows),4),'<u2')
        weights=np.zeros((len(rows),4),'<f4')
        for i,row in enumerate(rows):
            found=[(hat_slot,1.)] if is_hat else sorted(row[3].items(),key=lambda pair:pair[1],reverse=True)[:4]
            total=sum(w for j,w in found)
            assert total>0
            for k,(j,w) in enumerate(found): joints[i,k]=j;weights[i,k]=w/total
        packed=np.column_stack([np.array(v,'<f4'),np.array(n,'<f4'),np.array(u,'<f4'),joints.astype('<f4'),weights])
        packed,indices=np.unique(packed,axis=0,return_inverse=True)
        assert len(packed)<65536
        at={}
        for key,values,dim,num in [('POSITION',packed[:,0:3].astype('<f4'),'VEC3',5126),('NORMAL',packed[:,3:6].astype('<f4'),'VEC3',5126),
                                   ('TEXCOORD_0',packed[:,6:8].astype('<f4'),'VEC2',5126),('JOINTS_0',packed[:,8:12].astype('<u2'),'VEC4',5123),
                                   ('WEIGHTS_0',packed[:,12:16].astype('<f4'),'VEC4',5126)]:
            at[key]=append(values,dim,num,34962,key=='POSITION')
        return {'attributes':at,'indices':append(indices.astype('<u2'),'SCALAR',5123,34963),'material':prim['material']}
    g['meshes'][0]['primitives']=[encode(body,False),encode(hat,True)]
    g['buffers'][0]['byteLength']=len(binary)
    js=json.dumps(g,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
    dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binary),len(js),b'JSON')+js+
                    struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print('Hat split:',cut,'split triangles;',capped,'closed contours;',len(hat)//3,'hat triangles')

if __name__=='__main__':
    build_casey_hat(Path('casey_full_limbs.glb'),Path('casey_overdrive.glb'))
