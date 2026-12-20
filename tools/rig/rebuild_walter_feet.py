#!/usr/bin/env python3
"""Repose and rebind the webbed feet of the original Walter GLB."""
import argparse
import json
import struct
from pathlib import Path

import numpy as np

def smooth(lo, hi, x):
    u = np.clip((x-lo)/(hi-lo), 0, 1)
    return u*u*(3-2*u)

def rebuild(src, dst):
    raw = src.read_bytes()
    _, version, length, size, kind = struct.unpack_from('<4s4I', raw, 0)
    assert raw[:4] == b'glTF' and version == 2 and length == len(raw) and kind == 0x4E4F534A
    doc = json.loads(raw[20:20+size])
    bin_size, kind = struct.unpack_from('<2I', raw, 20+size)
    buf = bytearray(raw[28+size:])
    assert kind == 0x004E4942 and bin_size == len(buf)

    def accessor(number, ty, width):
        a = doc['accessors'][number]
        v = doc['bufferViews'][a['bufferView']]
        item = np.dtype(ty).itemsize
        return np.ndarray((a['count'], width), ty, buf,
            v.get('byteOffset',0)+a.get('byteOffset',0),
            (v.get('byteStride',width*item),item))

    skin = doc['skins'][0]
    id_of = {doc['nodes'][node]['name']: i for i, node in enumerate(skin['joints'])}
    seen = set()
    for mesh in doc['meshes']:
        for prim in mesh['primitives']:
            a = prim['attributes']
            if a['WEIGHTS_0'] in seen:
                continue
            seen.add(a['WEIGHTS_0'])
            assert doc['accessors'][a['WEIGHTS_0']]['componentType'] == 5126
            joint_type = {5121:'u1',5123:'<u2'}[doc['accessors'][a['JOINTS_0']]['componentType']]
            p = accessor(a['POSITION'], '<f4', 3)
            n = accessor(a['NORMAL'], '<f4', 3)
            j = accessor(a['JOINTS_0'], joint_type, 4)
            w = accessor(a['WEIGHTS_0'], '<f4', 4)
            for side, sign in [('L', -1), ('R', 1)]:
                foot, shin = [id_of[k+'.'+side] for k in ['foot','shin']]
                x, y, z = p.T.copy()
                # Keep feathers, belly, tail and all upper-leg influence in their
                # original regions. Anchor the web's sole and let the cuff bend.
                lateral = smooth(.055,.092,x*sign)
                # Once above the web, fade off through the original ankle cuff.
                factor = lateral*(1-smooth(.074,.150,y))*(1-smooth(.073,.107,y)*(1-smooth(-.13,.015,z)))
                # The scan's left web was baked behind the right. Move them
                # toward a square bind, leveling the slightly raised right sole.
                delta = .048 if side=='L' else -.048
                extent = .0055579 if side=='R' else 0.
                shift = lateral*(1-smooth(.038,.102,y))
                p[:,2] += delta*shift
                p[:,1] -= extent*shift
                # Correct the normals for the local ankle taper (analytic derivative).
                axis = np.clip((y-.038)/.064,0.,1.)
                dsy = -lateral*6*axis*(1-axis)/.064
                dzdy = delta*dsy
                dydy = 1.-extent*dsy
                nx = np.clip((x*sign-.055)/.037,0.,1.)
                dsx = sign*6*nx*(1-nx)/.037*(1-smooth(.038,.102,y))
                normal_y = (n[:,1]-dzdy*n[:,2])/dydy
                n[:,0] += (extent*normal_y-delta*n[:,2])*dsx
                n[:,1] = normal_y
                n[:] /= np.linalg.norm(n,axis=1)[:,None].clip(.0001)
                sole = (factor>.995)&(y<.032)
                before = np.max(np.where(j[sole]==foot, w[sole],0), axis=1).mean()
                for i in np.flatnonzero(factor>.0001):
                    blend = float(factor[i])
                    map_w = {}
                    for ji, wi in zip(j[i], w[i]):
                        map_w[int(ji)] = map_w.get(int(ji),0)+float(wi)*(1-blend)
                    ankle = float(smooth(.04,.098,y[i]))
                    map_w[foot] = map_w.get(foot,0)+blend*(1-ankle)
                    map_w[shin] = map_w.get(shin,0)+blend*ankle
                    best = sorted(map_w.items(),key=lambda q:(-q[1],q[0]))[:4]
                    best += [(0,0)]*(4-len(best))
                    j[i] = [k for k,v in best]
                    total = sum(v for k,v in best)
                    w[i] = [v/total for k,v in best]
                assert sole.sum()>20
                print(f'{side}: {sole.sum()} sole vertices, own foot influence {before:.3f} -> {np.max(np.where(j[sole]==foot,w[sole],0),axis=1).mean():.3f}')
            for key in ['POSITION']:
                meta = doc['accessors'][a[key]]
                meta['min'] = p.min(axis=0).tolist()
                meta['max'] = p.max(axis=0).tolist()
    assert len(seen)==1
    # Preserve UVs, textures, the skeleton and the original animation tracks.
    metadata=json.dumps(doc,separators=(',',':'),ensure_ascii=True).encode()
    metadata+=b' '*(-len(metadata)%4)
    dst.write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(metadata)+len(buf),len(metadata),0x4E4F534A)
        +metadata+struct.pack('<2I',len(buf),0x004E4942)+buf)

if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('original',type=Path)
    p.add_argument('rebuilt',type=Path)
    args=p.parse_args()
    rebuild(args.original,args.rebuilt)
