#!/usr/bin/env python3
"""Remove an arm influence leaking into Ralph's lower back, with no clip/UV changes."""
import argparse
import json
import struct
from pathlib import Path

import numpy as np

def smooth(a, b, p):
    t = np.clip((p-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)

def repair(src, dst, strength, candidate):
    raw = src.read_bytes()
    _, version, length, size, kind = struct.unpack_from('<4s4I', raw)
    assert raw[:4] == b'glTF' and version == 2 and length == len(raw) and kind == 0x4E4F534A
    doc = json.loads(raw[20:20+size])
    buf = bytearray(raw[28+size:])
    primitive=doc['meshes'][0]['primitives'][0]['attributes']
    js=doc['skins'][0]['joints']
    jmap={doc['nodes'][k]['name']: i for i,k in enumerate(js)}
    def array(name, width):
        acc=doc['accessors'][primitive[name]]
        view=doc['bufferViews'][acc['bufferView']]
        ty=np.dtype({5121:'u1',5123:'<u2',5126:'<f4'}[acc['componentType']])
        return np.ndarray((acc['count'],width),ty,buf,view.get('byteOffset',0)+acc.get('byteOffset',0),
                          (view.get('byteStride',width*ty.itemsize),ty.itemsize))
    p=array('POSITION',3)
    j=array('JOINTS_0',4)
    w=array('WEIGHTS_0',4)
    x,y,z=p.T
    # The comparison flags vertices on the back of his coat near y .18,
    # z -.26 when only the right forearm bends. The authored elbow is at
    # y .51, z -.005. Fade off this patch before the sleeve and upper back.
    arm={jmap['forearm.R']} if candidate=='forearm' else {jmap['upperarm.R'],jmap['forearm.R']}
    hips,spine=jmap['spine'],jmap['chest']
    density=strength*(1-smooth(-.24,-.035,z))*(1-smooth(.22,.43,y))*smooth(.035,.12,y)
    changed=0
    total_removed=0.
    for i in np.flatnonzero(density>.0001):
        data={}
        removed=0.
        for joint, weight in zip(j[i],w[i]):
            key=int(joint)
            weight=float(weight)
            take=weight*float(density[i]) if key in arm else 0.
            removed+=take
            data[key]=data.get(key,0)+weight-take
        if removed<.0001:
            continue
        spine_blend=float(smooth(.19,.36,y[i]))
        data[hips]=data.get(hips,0)+removed*(1.-spine_blend)
        data[spine]=data.get(spine,0)+removed*spine_blend
        best=sorted(data.items(),key=lambda it:(-it[1],it[0]))[:4]
        best += [(0,0.)]*(4-len(best))
        total=sum(val for _,val in best)
        j[i]=[key for key,_ in best]
        w[i]=[val/total for _,val in best]
        changed+=1
        total_removed+=removed
    assert changed>10
    dst.write_bytes(raw[:28+size]+buf)
    print(f'Ralph lower back: {changed} skin corners, {total_removed:.3f} aggregate stray arm influence removed')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stock',type=Path)
    parser.add_argument('out',type=Path)
    parser.add_argument('--strength',type=float,default=.45)
    parser.add_argument('--candidate',choices=['forearm','both'],default='both')
    a=parser.parse_args()
    repair(a.stock,a.out,a.strength,a.candidate)
