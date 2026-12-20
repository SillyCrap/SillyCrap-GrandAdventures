"""Insert weighted lumbar, withers and upper-neck articulations into Casey's rig."""
import json
import struct
import sys
from pathlib import Path

import numpy as np

raw = Path(sys.argv[1]).read_bytes()
size, = struct.unpack_from('<I', raw, 12)
g = json.loads(raw[20:20+size])
binary = bytearray(raw[28+size:])
accessors, views = g['accessors'], g['bufferViews']
skin = g['skins'][0]


def read(idx):
    item = accessors[idx]
    view = views[item['bufferView']]
    dt = np.dtype({5126: '<f4', 5123: '<u2', 5121: 'u1'}[item['componentType']])
    k = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[item['type']]
    return np.ndarray((item['count'], k), dtype=dt, buffer=binary,
                      offset=view.get('byteOffset', 0) + item.get('byteOffset', 0),
                      strides=(view.get('byteStride', k * dt.itemsize), dt.itemsize))


def append_f32(vals, tag):
    binary.extend(b'\0' * (-len(binary) % 4))
    data = vals.astype('<f4').tobytes()
    views.append({'buffer': 0, 'byteOffset': len(binary), 'byteLength': len(data)})
    binary.extend(data)
    accessors.append({'bufferView': len(views)-1, 'componentType': 5126, 'byteOffset': 0,
                      'count': len(vals), 'type': tag})
    return len(accessors)-1


inv = read(skin['inverseBindMatrices']).copy()
lookup = {node.get('name'): i for i, node in enumerate(g['nodes'])}


def smooth(t):
    x = np.clip(t, 0, 1)
    return x*x*(3-2*x)


for name,parent,child,pivot,center,radius,band in (
    ('casey_lumbar','hips','chest',(0,.599,-.232),-.237,.136,(.41,.755)),
    ('casey_withers','chest','neck',(0,.625,.081),.116,.161,(.49,.86)),
    ('casey_upper_neck','neck','head',(0,.651,.335),.319,.113,(.50,.89)),
):
    pi, ci = lookup[parent], lookup[child]
    a, b = skin['joints'].index(pi), skin['joints'].index(ci)
    new_node, new_slot = len(g['nodes']), len(skin['joints'])
    prev = inv[a].reshape(4,4).T
    shift = (prev @ [*pivot, 1])[:3]
    xf = np.eye(4)
    xf[:3,3] = -shift
    inv = np.vstack((inv,(xf @ prev).T.reshape(1,16)))
    assert ci in g['nodes'][pi]['children']
    g['nodes'][pi]['children'] = [new_node if x==ci else x for x in g['nodes'][pi]['children']]
    g['nodes'].append({'name':name,'translation':shift.tolist(),'children':[ci]})
    skin['joints'].append(new_node)
    g['nodes'][ci]['translation'] = (np.array(g['nodes'][ci].get('translation',[0,0,0]))-shift).tolist()
    for clip in g.get('animations',[]):
        for channel in clip['channels']:
            if channel['target'] != {'node': ci, 'path': 'translation'}:
                continue
            src = clip['samplers'][channel['sampler']]
            out = read(src['output']).copy()
            if src.get('interpolation')=='CUBICSPLINE':
                out[1::3] -= shift
            else:
                out -= shift
            clip['samplers'].append(dict(src,output=append_f32(out,'VEC3')))
            channel['sampler'] = len(clip['samplers'])-1
    total_count = 0
    for mesh in g['meshes']:
        for prim in mesh['primitives']:
            if prim.get('material',0)!=0:
                continue
            at = prim['attributes']
            p,j,w = map(read,(at['POSITION'],at['JOINTS_0'],at['WEIGHTS_0']))
            z = p[:,2]
            y = p[:,1]
            influence = (.80*smooth(1-np.abs(z-center)/radius)
                         *smooth((y-band[0])/.078)*smooth((band[1]-y)/.055))
            mask = (influence>.035)&np.any(((j==a)|(j==b))&(w>.016),axis=1)
            for k in np.flatnonzero(mask):
                old = {int(bone):float(v) for bone,v in zip(j[k],w[k]) if v>0}
                transfer = 0.0
                for bone in (a,b):
                    take = old.get(bone,0.0)*influence[k]
                    if take:
                        old[bone] -= take
                        transfer += take
                old[new_slot] = transfer
                keep = sorted(old.items(),key=lambda kv:-kv[1])[:4]
                total = sum(v for bone,v in keep)
                j[k] = [bone for bone,v in keep]+[0]*(4-len(keep))
                w[k] = [v/total for bone,v in keep]+[0]*(4-len(keep))
                total_count += new_slot in j[k]
            del p,j,w
    print(name,'weighted verts',total_count)
    assert total_count>80

skin['inverseBindMatrices'] = append_f32(inv,'MAT4')
g['buffers'][0]['byteLength'] = len(binary)
js = json.dumps(g,separators=(',',':')).encode()
js += b' '*(-len(js)%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binary),len(js),b'JSON')
                             +js+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
