"""Add separate pastern and coffin pivots to each of Casey's four feet."""
import copy
import json
import struct
import sys
from pathlib import Path

import numpy as np

raw = Path(sys.argv[1]).read_bytes()
size, = struct.unpack_from('<I', raw, 12)
g = json.loads(raw[20:20 + size])
binary = bytearray(raw[28 + size:])
accessors, views = g['accessors'], g['bufferViews']


def read(index):
    item = accessors[index]
    view = views[item['bufferView']]
    dt = np.dtype({5126: '<f4', 5123: '<u2', 5121: 'u1'}[item['componentType']])
    k = {'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[item['type']]
    return np.ndarray((item['count'], k), dtype=dt, buffer=binary,
                      offset=view.get('byteOffset', 0) + item.get('byteOffset', 0),
                      strides=(view.get('byteStride', k * dt.itemsize), dt.itemsize))


skin = g['skins'][0]
inv = read(skin['inverseBindMatrices']).copy()
names = {g['nodes'][node]['name']: i for i, node in enumerate(skin['joints'])}


def add(parent, name, origin):
    global inv
    parent_node = skin['joints'][parent]
    local = (inv[parent].reshape(4, 4).T @ [*origin, 1])[:3]
    shift = np.eye(4)
    shift[:3, 3] = -local
    inv = np.vstack([inv, (shift @ inv[parent].reshape(4, 4).T).T.reshape(1, 16)])
    node = len(g['nodes'])
    g['nodes'][parent_node].setdefault('children', []).append(node)
    g['nodes'].append({'name': name, 'translation': local.tolist()})
    skin['joints'].append(node)
    return len(skin['joints']) - 1


def ramp(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


for limb in ('fore', 'hind'):
    for side in ('L', 'R'):
        fetlock = names[f'{limb}fetlock.{side}']
        pivot = np.linalg.inv(inv[fetlock].reshape(4, 4).T)[:3, 3]
        groups = []
        for mesh in g['meshes']:
            for prim in mesh['primitives']:
                at = prim['attributes']
                if 'JOINTS_0' not in at:
                    continue
                p, j, w = map(read, (at['POSITION'], at['JOINTS_0'], at['WEIGHTS_0']))
                groups.append((p, j, w))
        samples = np.vstack([p[np.any((j == fetlock) & (w > .20), axis=1)]
                             for p, j, w in groups])
        ground = float(np.quantile(samples[:, 1], .025))
        height = pivot[1] - ground
        assert height > .035
        lower = samples[samples[:, 1] < ground + height * .38]
        cap = np.median(lower, axis=0)
        mid = pivot * .53 + cap * .47
        mid[1] = ground + .57 * height
        cap[1] = ground + .29 * height
        pastern = add(fetlock, f'{limb}pastern.{side}', mid)
        coffin = add(pastern, f'{limb}coffin.{side}', cap)
        counts = [0, 0]
        for p, j, w in groups:
            for k in np.flatnonzero(np.any((j == fetlock) & (w > .001), axis=1)):
                down = (pivot[1] - p[k, 1]) / height
                a, b = ramp(down, .21, .52), ramp(down, .57, .84)
                if a == 0:
                    continue
                weights = {int(n): float(v) for n, v in zip(j[k], w[k]) if v > 0}
                old = weights[fetlock]
                weights[fetlock] = old * (1 - a)
                weights[pastern] = old * (a - b)
                weights[coffin] = old * b
                kept = sorted(weights.items(), key=lambda kv: -kv[1])[:4]
                total = sum(v for n, v in kept)
                j[k] = [n for n, v in kept] + [0] * (4 - len(kept))
                w[k] = [v / total for n, v in kept] + [0] * (4 - len(kept))
                counts[0] += pastern in j[k]
                counts[1] += coffin in j[k]
        print(limb, side, counts, 'ground', ground, 'pivots', mid, cap)
        assert min(counts) > 5
        del groups, p, j, w

binary.extend(b'\0' * (-len(binary) % 4))
data = inv.astype('<f4').tobytes()
views.append({'buffer': 0, 'byteOffset': len(binary), 'byteLength': len(data)})
acc = copy.deepcopy(accessors[skin['inverseBindMatrices']])
acc.update(bufferView=len(views) - 1, byteOffset=0, count=len(inv))
accessors.append(acc)
skin['inverseBindMatrices'] = len(accessors) - 1
binary.extend(data)
g['buffers'][0]['byteLength'] = len(binary)
js = json.dumps(g, separators=(',', ':')).encode()
js += b' ' * (-len(js) % 4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28+len(js)+len(binary),
                                        len(js), b'JSON') + js +
                             struct.pack('<I4s', len(binary), b'BIN\0') + binary)
