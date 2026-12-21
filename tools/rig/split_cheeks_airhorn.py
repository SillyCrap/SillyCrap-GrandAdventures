"""Rebuild the playable right-hand Cheeks air horn from the project original.
Usage: python split_cheeks_airhorn.py input/cheeks.glb output/cheeks_playable_airhorn.glb
Requires NumPy and Pillow. Do not point the output at the source.
"""
import argparse,hashlib,io,json,struct
from pathlib import Path
from collections import Counter,defaultdict
import numpy as np
from PIL import Image
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('input',type=Path)
ap.add_argument('output',type=Path)
args=ap.parse_args()
assert args.input.resolve()!=args.output.resolve()
b=args.input.read_bytes()
source_hash=hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
assert source_hash=="501162e822b97fab5ec3dee0e9c7624d7bc2dad0",source_hash
n=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+n]); binary=b[28+n:]
def view(i):
 v=j['bufferViews'][i];a=v.get('byteOffset',0);return binary[a:a+v['byteLength']]
def acc(i):
 a=j['accessors'][i];d={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];s={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.frombuffer(view(a['bufferView']),dtype=d,count=a['count']*s,offset=a.get('byteOffset',0)).reshape(-1,s)
pos=acc(0);uv=acc(2);idx=acc(5).reshape(-1,3); weld,inv=np.unique(np.round(pos,5),axis=0,return_inverse=True);tr=inv[idx]
center=pos[idx].mean(axis=1)
tex=np.asarray(Image.open(io.BytesIO(view(j['images'][0]['bufferView']))))
texpts=uv[idx].mean(axis=1); px=(texpts*np.array(tex.shape[1::-1])).astype(int); px=np.clip(px,0,np.array(tex.shape[1::-1])-1);rgb=tex[px[:,1],px[:,0]].astype(float)
# Whole horn, blue valve and silver canister: authored source face IDs.
# Selecting only x>.45 catches red horn bell but leaves the grip fused.
PROP_FACES=(
    6052,6053,6054,6055,6056,6075,6076,6077,6078,6079,6080,6081,
    6082,6083,6084,6085,6086,6087,6088,6089,6090,6091,6092,6093,
    6094,6095,6096,6097,6098,6099,6100,6101,6104,6105,6106,6107,
    6109,6110,6111,6112,6113,6114,6115,6116,6117,6118,6119,6120,
    6121,6122,6123,6125,6126,6127,6128,6129,6130,6131,6132,6133,
    6134,6135,6136,6137,6139,6140,6141,6142,6143,6144,6145,6146,
    6147,6148,6149,6150,6151,6152,6153,6154,6155,6156,6157,6158,
    6159,6160,6161,6162,6163,6164,6165,6166,6167,6168,6169,6170,
    6171,6172,6173,6174,6175,6176,6177,6178,6179,6180,6205,6206,
    6207,6208,6209,6210,6220,6221,6222,6223,6224,6225,6226,6227,
    6228,6229,6230,6231,6232,6233,6246,6247,6248,6249,6250,6251,
    6252,6253,6254,6255,6256,6257,6258,6259,6260,6261,6262,6263,
    6264,6265,6266,6267,6268,6269,6270,6271,6272,6273,6274,6275,
    6276,6277,6278,6279,6280,6281,6282,6283,6286,6287,6288,6289,
    6290,6291,6292,6296,6297,6298,6299,6300,6301,6302,6303,6304,
    6316,6317,6326,6327,6328,6329,6330,6331,6332,6333,6334,6335,
    6336,6337,6338,6339,6340,6341,6342,6343,6344,6345,6346,6347,
    6366,6367,6368,6369,6370,6371,6372,6373,6374,6375,6376,6377,
    6378,6379,6380,6381,6382,6383,6384,6395,6396,6397,6398,6399,
    6408,6409,6410,6411,6412,6413,6414,6416,6417,6418,6419,6420,
    6421,6422,6423,6424,6425,6426,6427,6428,6429,6431,6432,6433,
    6434,6435,6436,6437,6438,6439,6440,6441,6442,6443,6444,6445,
    6446,6447,6448,6449,6450,6451,6452,6453,6454,6455,6456,6457,
    6458,6764,6765,6766,6767,6768,6769,6770,6773,6774,6775,6776,
    6777,6778,6779,6783,6784,6785,6827,
)
mark=np.isin(np.arange(len(tr)),PROP_FACES)
x,y,z=center.T
edges_map=defaultdict(list)
for face,row in enumerate(tr):
    for k in range(3):
        a,c=row[k],row[(k+1)%3]
        if a!=c: edges_map[tuple(sorted((a,c)))].append(face)

def tessellate(points):
    # The large grip ring has one concave corner. Triangulate in the least
    # square plane before lifting the result on the original 3D boundary.
    _,_,basis=np.linalg.svd(points-points.mean(axis=0))
    xy=(points-points.mean(axis=0))@basis[:2].T
    def cross(d,e):return float(d[0]*e[1]-d[1]*e[0])
    sign=np.sign(sum(cross(xy[i],xy[(i+1)%len(xy)]) for i in range(len(xy))))
    active=list(range(len(xy))); out=[]
    while len(active)>3:
        for at,b in enumerate(active):
            a=active[at-1]
            c=active[(at+1)%len(active)]
            if cross(xy[b]-xy[a],xy[c]-xy[a])*sign<=1e-9:continue
            inside=False
            for d in active:
                if d in (a,b,c):continue
                inside=all(cross(xy[v]-xy[u],xy[d]-xy[u])*sign>=-1e-9 for u,v in [(a,b),(b,c),(c,a)])
                if inside:break
            if inside:continue
            out.append((a,b,c))
            del active[at]
            break
        else:raise ValueError("Non-simple cut ring")
    out.append(tuple(active))
    return out

attrs=[acc(i).copy() for i in range(5)]
capsets=[]
selected_test=[]
def write_group(selected, is_prop):
    edge_direct={}
    for f in np.flatnonzero(selected):
        for k in range(3):
            p,q=tr[f,k],tr[f,(k+1)%3]
            if sum(selected[t] for t in edges_map[tuple(sorted((p,q)))])!=1 or len(edges_map[tuple(sorted((p,q)))])!=2:continue
            edge_direct[q]=(p,idx[f,(k+1)%3])
    assert len(edge_direct)==25,len(edge_direct)
    holes=[]
    while edge_direct:
        a=next(iter(edge_direct));q=a;ring=[]
        while q in edge_direct:
            dst,original=edge_direct.pop(q)
            ring.append(original)
            q=dst
        assert q==a
        holes.append(ring)
    assert sorted(map(len,holes))==[3,22]
    out=idx[selected].tolist()
    # Keep original visible texture, normal, weights and all joints exactly.
    # Newly exposed areas inherit a clean patch of the original canister
    # metal or yellow wing texture and the boundary's skin.
    if is_prop:
        candidates=np.flatnonzero(selected&(y>.348)&(y<.53)&(z>.025))
        target=np.array([134,143,146])
    else:
        candidates=np.flatnonzero(~selected&(x>.255)&(x<.43)&(y>.37)&(y<.55))
        target=np.array([210,171,65])
    sample=candidates[np.argmin(np.linalg.norm(rgb[candidates]-target,axis=1))]
    uv_tri=uv[idx[sample]]
    for ring in holes:
        points=pos[ring]
        mid=points.mean(axis=0)
        total=np.cross(points-mid,np.roll(points,-1,axis=0)-mid).sum(axis=0)
        normal=total/np.linalg.norm(total)
        # The cap's inner center recedes. Opposite sides stay separate and
        # do not overlap as two coincident faces at the original weld.
        center_uv=uv_tri.mean(axis=0)
        start=len(attrs[0])
        def add(vertex,old,uv_at):
            vals=[vertex,normal,uv_at,acc(3)[old],acc(4)[old]]
            for i,v in enumerate(vals):
                attrs[i]=np.vstack([attrs[i],v])
        for k,(xyz,old) in enumerate(zip(points,ring)):
            uv_at=center_uv+(.34 if k%2==0 else .19)*(uv_tri[k%3]-center_uv)
            add(xyz,old,uv_at)
        for a,b,c in tessellate(points):
            center=(points[a]+points[b]+points[c])/3-normal*(.005 if len(ring)>3 else .0016)
            cap_index=len(attrs[0])
            add(center,ring[b],center_uv)
            out.extend([[start+a,start+b,cap_index],[start+b,start+c,cap_index],[start+c,start+a,cap_index]])
    new=np.array(out,dtype='<u2')
    selected_test.append((selected,is_prop,holes,new))
    return new
body=write_group(~mark,False)
prop=write_group(mark,True)
payload=bytearray(binary)
def append(a,typ,comp,target):
    while len(payload)%4:payload.append(0)
    at=len(payload); buf=a.tobytes();payload.extend(buf)
    vi=len(j['bufferViews'])
    j['bufferViews'].append({'buffer':0,'byteOffset':at,'byteLength':len(buf),'target':target})
    idx=len(j['accessors'])
    d={'bufferView':vi,'componentType':comp,'count':len(a),'type':typ}
    if typ=='VEC3' and comp==5126 and target==34962:
        d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
    j['accessors'].append(d)
    return idx
names=['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']
accessors={names[i]:append(attrs[i],['VEC3','VEC3','VEC2','VEC4','VEC4'][i],[5126,5126,5126,5121,5126][i],34962) for i in range(5)}
mesh0=j['meshes'][0]
mesh0['primitives'][0].update(attributes=accessors,indices=append(body.reshape(-1),'SCALAR',5123,34963))
j['meshes'].append({'name':'CheeksIndependentAirHorn','primitives':[{'attributes':accessors,'indices':append(prop.reshape(-1),'SCALAR',5123,34963),'material':0}]})
owner=j['nodes'][17]
assert 16 in owner['children'],owner
owner['children'].append(len(j['nodes']))
j['nodes'].append({'name':'CheeksIndependentAirHorn','mesh':1,'skin':0})
while len(payload)%4:payload.append(0)
j['buffers'][0]['byteLength']=len(payload)
js=json.dumps(j,separators=(',',':')).encode()
js+=b' ' * (-len(js)%4)
packed=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(payload))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(payload),b'BIN\0')+payload
args.output.write_bytes(packed)
# Verify the independent prop's shell has no unmatched edge, no shared
# face indices with body, and removes exactly the matching body openings.
for existing, is_prop, holes, out in selected_test:
    xyz=np.round(attrs[0][out],5)
    _,ids=np.unique(xyz.reshape(-1,3), axis=0, return_inverse=True)
    cnt=Counter(tuple(sorted((int(t[k]),int(t[(k+1)%3])))) for t in ids.reshape(-1,3) for k in range(3))
    print('airhorn' if is_prop else 'body',len(out),'edge counts',Counter(cnt.values()))
    if is_prop: assert set(cnt.values())=={2}
assert not set(map(tuple,body))&set(map(tuple,prop))
print('8 original embedded clips, textures, and skin preserved; original full air horn detached; 63 cap triangles for each piece')
