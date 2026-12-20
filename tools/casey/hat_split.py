"""Clip Casey's fused hat and cap both sides; original surface and UVs are retained."""
import copy,io,json,struct
from pathlib import Path
import numpy as np
from PIL import Image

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
    inverse=np.vstack([inverse,(shift@head_inv).T.reshape(1,16)])
    ear_slots={}
    for side,sign in [('L',-1),('R',1)]:
        pivot=np.array([sign*.078,.848,.326,1.0])
        rel=(head_inv@pivot)[:3]
        sh=np.eye(4);sh[:3,3]=-rel
        ear_slots[sign]=(len(skin['joints']),pivot[:3])
        g['nodes'][head_node]['children'].append(len(g['nodes']))
        skin['joints'].append(len(g['nodes']))
        g['nodes'].append({'name':f'casey_ear.{side}','translation':rel.tolist()})
        inverse=np.vstack([inverse,(sh@head_inv).T.reshape(1,16)])
    crown_tips=[]
    for name,pivot in [('casey_crown_fore_tips',(0,.891,.416)),('casey_crown_nape_tips',(0,.885,.276))]:
        rel=(head_inv@np.array([*pivot,1.0]))[:3]
        sh=np.eye(4);sh[:3,3]=-rel
        crown_tips.append(len(skin['joints']))
        g['nodes'][head_node]['children'].append(len(g['nodes']))
        skin['joints'].append(len(g['nodes']))
        g['nodes'].append({'name':name,'translation':rel.tolist()})
        inverse=np.vstack([inverse,(sh@head_inv).T.reshape(1,16)])
    skin['inverseBindMatrices']=append(inverse.astype('<f4'),'MAT4',5126)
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
    # Use coherent regions of the original albedo, never interpolate across UV
    # islands. Sample low-variance source neighborhoods for the new hidden surfaces.
    photo=views[g['images'][0]['bufferView']]
    start=photo.get('byteOffset',0)
    tex=np.array(Image.open(io.BytesIO(bytes(binary[start:start+photo['byteLength']]))).convert('RGB'))
    H,Wd=tex.shape[:2]

    def patch_uv(candidates,target,radius=8,detail=False):
        best=None
        for u in candidates:
            x=int(u[0]*(Wd-1)); y=int(u[1]*(H-1))
            if not (radius+4<x<Wd-radius-4 and radius+4<y<H-radius-4): continue
            pixels=tex[y-radius:y+radius+1,x-radius:x+radius+1].astype(float)
            contrast=pixels.std((0,1)).mean()
            score=float(np.linalg.norm(pixels.mean((0,1))-target)+(0.65*abs(contrast-13) if detail else 1.25*contrast))
            if best is None or score<best[0]: best=(score,u)
        assert best is not None
        return best[1]

    # Source hair in the top/back of Casey's neck; hat comes from the outer shell.
    scalp_uv=patch_uv([v[2] for v in body if .698<v[0][1]<.838 and .17<v[0][2]<.42],
                      np.array([76,52,33]),28,True)
    brim_uv=patch_uv([v[2] for v in hat],np.array([105,71,45]))

    scalp_tris=[]
    crown_rows=[]
    # Sample Casey's existing dark hair palette, then lay out a small coherent
    # strand tile so the crown doesn't stretch a tiny flat atlas patch.
    donor=[]
    for v in body:
        x,y,z=v[0]
        if .66<y<.83 and .15<z<.365 and abs(x)>.027:
            u,vv=v[2]
            rgb=tex[min(H-1,max(0,int(vv*(H-1)))),min(Wd-1,max(0,int(u*(Wd-1))))].astype(float)
            if 46<rgb[0]<112 and rgb[1]<88:
                donor.append(rgb)
    assert len(donor)>500
    dark,mid,lit=np.percentile(donor,[18,47,79],axis=0)*np.array([.98,1.0,1.03])
    fy,fx=np.mgrid[0:256,0:256].astype(float)/255.
    rd=np.random.default_rng(203)
    warp=fx+.055*np.sin(fy*5.5)+.012*np.sin(fy*14+fx*10)
    grooves=(.50+.22*np.sin(warp*105+.7*np.sin(fy*8))+.15*np.sin(warp*253+fy*5)
             +.075*np.sin(warp*460+fy*16)+.045*rd.standard_normal(fx.shape))
    texel=np.where((grooves<.5)[...,None],dark+(mid-dark)*np.clip(grooves*2,0,1)[...,None],
                   mid+(lit-mid)*np.clip((grooves-.5)*2,0,1)[...,None])
    tile=Image.fromarray(np.round(texel).clip(0,255).astype('uint8'),'RGB')
    mem=io.BytesIO();tile.save(mem,format='PNG',optimize=True)
    png=mem.getvalue()
    while len(binary)%4:binary.append(0)
    views.append({'buffer':0,'byteOffset':len(binary),'byteLength':len(png)})
    binary.extend(png)
    g['images'].append({'bufferView':len(views)-1,'mimeType':'image/png','name':'casey_crown_mane_match'})
    g['textures'].append({'source':len(g['images'])-1})
    crown_texture=len(g['textures'])-1
    def hair_uv(pos):
        return np.array([np.clip(.50+pos[0]*4.3, .05,.95),np.clip((.545-pos[2])*2.7,.05,.95)])

    def cap(out,ring,up,slot):
        points=np.array([v[0] for v in ring])
        center=points.mean(0)
        extent=np.maximum((points.max(0)-points.min(0))[[0,2]],.019)
        normal=unit(np.array([0,1,-.10])*(1 if up else -1))
        depth=min(.060,.31*extent.min()) if up else .009
        basis_uv=scalp_uv if up else brim_uv
        def make(v,scale,raised,inner):
            origin=v[0]
            pos=center+(origin-center)*scale+normal*raised
            # UVs stay inside one consistent piece of the original texture atlas.
            uv=hair_uv(pos) if up else basis_uv+(pos-center)[[0,2]]/extent*np.array([12/Wd,12/H])
            outward=unit(np.array([origin[0]-center[0],0,origin[2]-center[2]]))
            n=unit(normal+outward*(.82*scale*scale))
            blend=1-scale if up else 1.
            weights={i:v_*(1-blend) for i,v_ in v[3].items()}
            weights[slot]=weights.get(slot,0)+blend
            return (pos,n,uv,weights)
        shells=(1.0,.90,.75,.53,.28) if up else (1.0,.72,.38)
        layers=[[make(v,scale,depth*np.sqrt(1-scale*scale),scale<1) for v in ring] for scale in shells]
        apex=(center+normal*depth,normal,hair_uv(center) if up else basis_uv,{slot:1.})
        def tri(a,b,c):
            if np.dot(np.cross(b[0]-a[0],c[0]-a[0]),normal)<0: a,b=b,a
            out.extend([a,b,c])
            if up: scalp_tris.append((a,b,c))
        for lvl in range(len(layers)-1):
            outer,inner=layers[lvl],layers[lvl+1]
            for i in range(len(ring)):
                j=(i+1)%len(ring)
                tri(outer[i],outer[j],inner[i])
                tri(inner[i],outer[j],inner[j])
        for i,v in enumerate(layers[-1]):
            tri(v,layers[-1][(i+1)%len(ring)],apex)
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
        cap(crown_rows,ring,True,head_slot)
        cap(hat,ring,False,hat_slot)
        capped+=1
    # Layer short, overlapping swept tufts onto the actual crown surface.
    groom_slots={g['nodes'][node]['name']:i for i,node in enumerate(skin['joints'])}
    def sample_crown(x,z):
        hits=[]
        pt=np.array([x,z])
        for at,bt,ct in scalp_tris:
            a,b,c=(v[0][[0,2]] for v in (at,bt,ct))
            v=b-a;w=c-a;p=pt-a
            det=v[0]*w[1]-v[1]*w[0]
            if abs(det)<1e-9: continue
            k=(p[0]*w[1]-p[1]*w[0])/det
            j=(v[0]*p[1]-v[1]*p[0])/det
            if k>=-.00001 and j>=-.00001 and k+j<=1.00001:
                hits.append((at[0]*(1-k-j)+bt[0]*k+ct[0]*j,at[2]*(1-k-j)+bt[2]*k+ct[2]*j))
        return max(hits,key=lambda t:t[0][1]) if hits else None
    # The broad scalp and short undercoat stay immovable. Only carefully chosen
    # longer overlapping locks own a three-joint chain, rooted on the scalp.
    def strand_chain(index,rows):
        pts=[rows[j][1][0] for j in (0,2,5)]
        node=head_node
        parent_inv=head_inv.copy()
        result=[]
        for k,pt in enumerate(pts):
            rel=(parent_inv@np.array([*pt,1.0]))[:3]
            shift=np.eye(4);shift[:3,3]=-rel
            parent_inv=shift@parent_inv
            node_=len(g['nodes'])
            g['nodes'][node].setdefault('children',[]).append(node_)
            g['nodes'].append({'name':f'casey_lock_{index}_{k}','translation':rel.tolist()})
            slot=len(skin['joints'])
            skin['joints'].append(node_)
            result.append((slot,parent_inv.copy()))
            node=node_
        return result

    dynamic_binds=[]
    dynamic_count=0
    rnd=np.random.default_rng(20261220)
    strand_count=0
    for col in range(-3,4):
        for row in range(7):
            x=col*.017+float(rnd.uniform(-.009,.009))
            z=.487-row*.034+float(rnd.uniform(-.009,.009))
            sweep=.052+float(rnd.uniform(0,.022))
            width=.0055+float(rnd.uniform(0,.003))
            offset=float(rnd.uniform(-.014,.014))+.006*col
            fine=.004+float(rnd.uniform(.0015,.006))
            rows=[]
            for t in np.linspace(0,1,6):
                span=width*(.23+.77*np.sin(np.pi*t)**.62)*(1-.76*t)
                track=np.array([x+offset*t,z-sweep*t])
                cross=[]
                for edge in (-1,0,1):
                    q=sample_crown(track[0]+span*edge,track[1])
                    if q is None: break
                    pos,uv=q
                    ridge=fine*np.sin(np.pi*t)**.7*(1.0-.76*abs(edge))+.0008
                    pos=pos+np.array([0,ridge,0])
                    uv=hair_uv(pos)+np.array([edge*.012,(row%3-1)*.007])
                    # The strand root stays with the scalp; the outer half
                    # transfers to an independent fore/nape spring tip.
                    movement=.82*np.clip((t-.15)/.84,0,1)**1.3
                    across=np.clip((z-.333)/.055,0,1)
                    w={head_slot:1-movement,crown_tips[0]:movement*across,crown_tips[1]:movement*(1-across)}
                    cross.append((pos,unit(np.array([edge*.22,1,.18])),uv,w))
                if len(cross)==3:rows.append(cross)
                else:break
            if len(rows)!=6:continue
            # Spaced feature locks are slightly raised rather than glued to
            # the cap. Their root row remains at the original scalp surface.
            if dynamic_count<9 and (row+col*2)%3==0:
                # Flare away from the head at the ends, leaving a clean silhouette.
                for j,line in enumerate(rows):
                    t=j/5
                    for k,v in enumerate(line):
                        pos=v[0].copy()
                        pos[1]+=(.009+.012*abs(x)/.06)*(t*t)
                        pos[2]-=.018*t*t
                        rows[j][k]=(pos,v[1],v[2],v[3])
                chain=strand_chain(dynamic_count,rows)
                dynamic_count+=1
                dynamic_binds.extend(m for slot,m in chain)
                slots=[slot for slot,m in chain]
                for j,line in enumerate(rows):
                    t=j/5
                    blend0=np.clip(t/.40,0,1)
                    blend1=np.clip((t-.40)/.60,0,1)
                    nweights={slots[0]:1-blend0,slots[1]:blend0-blend1,slots[2]:blend1}
                    for k,v in enumerate(line):
                        rows[j][k]=(v[0],v[1],v[2],nweights)
            for a,b in zip(rows,rows[1:]):
                for k in range(2):
                    crown_rows.extend([a[k],b[k+1],b[k],a[k],a[k+1],b[k+1]])
            strand_count+=1
    assert dynamic_count>=5
    # Extend the same inverse-bind accessor with the solver bones, so the
    # original static vertices keep exactly their existing bind matrices.
    inv_original=read(skin['inverseBindMatrices'])
    inserted=np.array([x.T.reshape(16) for x in dynamic_binds],dtype='<f4')
    skin['inverseBindMatrices']=append(np.vstack([inv_original,inserted]).astype('<f4'),'MAT4',5126)
    print('Independent physics locks:',dynamic_count)
    assert strand_count>=8, strand_count

    # Tapered horse pinnae, curled forward at the edges and textured with
    # nearby coat plus the darker warm inner-ear sample.
    ear_coat=patch_uv([v[2] for v in body if .66<v[0][1]<.81 and .32<v[0][2]<.50],
                      np.array([126,79,48]),10,True)
    ear_cup=patch_uv([v[2] for v in body if .655<v[0][1]<.81 and .31<v[0][2]<.50],
                     np.array([84,46,34]),10,True)
    for sign,(slot,anchor) in ear_slots.items():
        rings=[]
        for height,width,back in [(0.0,.022,0),(.23,.027,.005),(.52,.024,.012),(.76,.018,.023),(.92,.010,.032),(.99,.003,.037)]:
            loop=[]
            for j in range(12):
                t=2*np.pi*j/12
                face=np.sin(t)
                x=np.cos(t)*width
                cup=width*(.91*face-.28*max(0,face)**3)
                pos=anchor+np.array([sign*.044*height+x,.106*height,-back+cup])
                uv=(ear_cup if face>.25 and height>.14 else ear_coat)+np.array([x*60/Wd,height*12/H])
                norm=unit(np.array([np.cos(t),.14,np.sin(t)]))
                weights={slot:1.0}
                loop.append((pos,norm,uv,weights))
            rings.append(loop)
        for a,b in zip(rings,rings[1:]):
            for j in range(12):
                k=(j+1)%12
                body.extend([a[j],b[k],a[k],a[j],b[j],b[k]])
        for ring,sign_y in ((rings[0],-1),(rings[-1],1)):
            p=np.mean([v[0] for v in ring],0)
            v=(p,np.array([0,sign_y,0]),ear_coat,{slot:1.})
            for j in range(12):
                k=(j+1)%12
                body.extend([ring[k],ring[j],v] if sign_y>0 else [ring[j],ring[k],v])
    print('Swept scalp locks:',strand_count,'; two separate ears.')
    assert cut>10 and capped>0 and 50<len(hat)<12000
    # The original upper shell carried bits of ears. Rebuild the felt hat as
    # a clean separate loft and sample its own original felt and band colors.
    felt=patch_uv([v[2] for v in hat],np.array([132,103,68]),17,True)
    band=patch_uv([v[2] for v in hat],np.array([91,69,49]),10,True)
    brim_dark=patch_uv([v[2] for v in hat],np.array([103,77,50]),12,True)
    hat=[]
    steps=56
    def hat_ring(rx,rz,y,region,pinch=0,brim=False,bottom=False):
        rows=[]
        for j in range(steps):
            t=2*np.pi*j/steps
            co,si=np.cos(t),np.sin(t)
            squeeze=1-pinch*max(0,si)
            # Curved brim: lift on both sides, low at front and back.
            side_wave=(.025*abs(co)**3-.016*max(0,si))*(rx/.148)**1.5 if brim else 0
            # Cattleman crease across the crown, with a small front pinch.
            crease=-.012*np.exp(-9*co*co)*max(0,1-rx/.085) if not brim else 0
            pts=np.array([-.007+rx*co*squeeze,y+side_wave+crease+.017*si,.371+rz*si])
            if brim:
                norm=unit(np.array([.23*co,(-1 if bottom else 1),.12*si]))
            else:
                norm=unit(np.array([co,.44 if region is not band else .13,si]))
            uv=region+np.array([co*min(rx/.15,1)*11/Wd,si*min(rz/.20,1)*9/H])
            rows.append((pts,norm,uv,{hat_slot:1.}))
        return rows
    def connect(a,b,flip=False):
        for j in range(steps):
            k=(j+1)%steps
            pair=[a[j],a[k],b[j],a[k],b[k],b[j]]
            if flip: pair=[pair[0],pair[2],pair[1],pair[3],pair[5],pair[4]]
            hat.extend(pair)
    # A closed brim with a small rolled lip and separately shaded underside.
    low_inner=hat_ring(.075,.108,.862,brim_dark,brim=True,bottom=True)
    low_outer=hat_ring(.153,.185,.862,brim_dark,brim=True,bottom=True)
    high_outer=hat_ring(.155,.187,.872,felt,brim=True)
    high_inner=hat_ring(.079,.110,.878,felt,brim=True)
    connect(low_inner,low_outer,True)
    connect(low_outer,high_outer,True)
    connect(high_outer,high_inner,True)
    # Raised, pinched crown with band and a gently folded top.
    lo=hat_ring(.078,.107,.876,band,pinch=.12)
    mid=hat_ring(.077,.104,.899,band,pinch=.13)
    shoulder=hat_ring(.070,.094,.960,felt,pinch=.22)
    upper=hat_ring(.056,.076,.984,felt,pinch=.33)
    top=hat_ring(.022,.050,.987,felt,pinch=.16)
    for a,b in zip((lo,mid,shoulder,upper),(mid,shoulder,upper,top)):connect(a,b,True)
    for ring,center_y,direction,uv in [(top,.986,1,felt),(low_inner,.864,-1,brim_dark)]:
        pivot=(np.array([-.007,center_y,.371]),np.array([0,direction,0]),uv,{hat_slot:1.})
        for j in range(steps):
            k=(j+1)%steps
            hat.extend([ring[k],ring[j],pivot] if direction>0 else [ring[j],ring[k],pivot])
    hat_material=copy.deepcopy(g['materials'][prim['material']])
    hat_material['name']="Casey - original felt albedo"
    hat_material.pop('normalTexture',None)
    hat_material.pop('occlusionTexture',None)
    pbr=hat_material.setdefault('pbrMetallicRoughness',{})
    pbr.pop('metallicRoughnessTexture',None)
    pbr['metallicFactor']=0.0
    pbr['roughnessFactor']=.94
    pbr['baseColorFactor']=[.81,.78,.73,1.0]
    hat_material_id=len(g['materials'])
    g['materials'].append(hat_material)
    hair_mat=copy.deepcopy(g['materials'][prim['material']])
    hair_mat['name']="Casey - matched crown strands"
    hair_mat.pop('normalTexture',None)
    hair_mat.pop('occlusionTexture',None)
    hp=hair_mat.setdefault('pbrMetallicRoughness',{})
    hp.pop('metallicRoughnessTexture',None)
    hp['baseColorTexture']={'index':crown_texture}
    hp['baseColorFactor']=[1,1,1,1]
    hp['metallicFactor']=0.0
    hp['roughnessFactor']=.89
    hair_mat_id=len(g['materials'])
    g['materials'].append(hair_mat)
    def encode(rows,is_hat,material_override=None):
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
        return {'attributes':at,'indices':append(indices.astype('<u2'),'SCALAR',5123,34963),'material':material_override if material_override is not None else (hat_material_id if is_hat else prim['material'])}
    g['meshes'][0]['primitives']=[encode(body,False),encode(hat,True),encode(crown_rows,False,hair_mat_id)]
    g['buffers'][0]['byteLength']=len(binary)
    js=json.dumps(g,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
    dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binary),len(js),b'JSON')+js+
                    struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print('Hat split:',cut,'split triangles;',capped,'closed contours;',len(hat)//3,'hat triangles')

if __name__=='__main__':
    build_casey_hat(Path('casey_full_limbs.glb'),Path('casey_overdrive.glb'))
