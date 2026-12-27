"""Offline cleanup for the ordinary Larry GLB. Takes a source and a new output path.

Keeps the entire cast of bones, clips, painted UV islands and embedded textures.
Drops dead buffer ranges left by successive mesh repairs. Requires NumPy.
"""
import hashlib
import json
from pathlib import Path
import struct
import sys

import numpy as np

ORIGINAL = '8cef7b5a7d2a97a335d4078362a6bedb35f0e222a2ad7a3c8d2194fb5306b237'


def clean(source: Path, dest: Path):
    data = source.read_bytes()
    if source.resolve() == dest.resolve() or hashlib.sha256(data).hexdigest() != ORIGINAL:
        raise ValueError('Use the pre-cleanup Larry GLB and a separate output path.')
    length, = struct.unpack_from('<I', data, 12)
    scene = json.loads(data[20:20 + length])
    body = data[28 + length:]
    accessors = scene['accessors']
    views = scene['bufferViews']
    buffers = [body[v['byteOffset']:v['byteOffset'] + v['byteLength']] for v in views]

    def read(index):
        a = accessors[index]
        assert not a.get('byteOffset') and 'byteStride' not in views[a['bufferView']]
        dtype = {5125: '<u4', 5121: 'u1', 5123: '<u2', 5126: '<f4'}[a['componentType']]
        return np.frombuffer(buffers[a['bufferView']], dtype).reshape(a['count'], -1).copy()

    def write(index, array):
        a = accessors[index]
        buffers[a['bufferView']] = array.tobytes()
        a['count'] = len(array)
        if 'min' in a:
            a.update(min=array.min(0).tolist(), max=array.max(0).tolist())

    # Only drop vertices unreachable from the original triangle list. Keep
    # separate vertices for every painted seam, material and hard normal.
    body_parts = scene['meshes'][0]['primitives']
    assert len(body_parts) == 2
    for mesh in scene['meshes']:
        for prim in mesh['primitives']:
            index = prim['indices']
            triangles = read(index).ravel()
            used, compact = np.unique(triangles, return_inverse=True)
            assert len(used) < 65536 and len(triangles) % 3 == 0
            for acc in prim['attributes'].values():
                src = read(acc)
                dst = src[used]
                assert np.array_equal(src[triangles], dst[compact])
                write(acc, dst)
            accessors[index]['componentType'] = 5123
            write(index, compact.astype('<u2').reshape(-1, 1))

    # Weld the skin weights across both the body and repaired collar surface.
    # Group in model space so a UV cut never opens as he twists or sits.
    def attribute(key):
        return np.concatenate([read(p['attributes'][key]) for p in body_parts])

    names = [scene['nodes'][i]['name'] for i in scene['skins'][0]['joints']]
    pos = attribute('POSITION')
    joints = attribute('JOINTS_0')
    weights = attribute('WEIGHTS_0')
    points, groups, counts = np.unique(pos, axis=0, return_inverse=True, return_counts=True)
    groups = groups.ravel()
    influence = np.zeros((len(pos), len(names)))
    np.add.at(influence, (np.arange(len(pos))[:, None], joints), weights)
    avg = np.zeros((len(points), len(names)))
    np.add.at(avg, groups, influence)
    avg /= counts[:, None]
    mismatch = np.max(np.abs(influence - avg[groups]), axis=1) > 1e-6
    touched = np.zeros(len(points), bool)
    touched[groups[mismatch]] = True
    print('Repaired split positions', touched.sum())

    # Follow mesh edges, never straight-line proximity between touching
    # surfaces. Smooth the fused tongue's lip seam and stray collar
    # vertices left behind when the real scarf was detached. The live cloth
    # has its own GPU skin. Avoid moving an entire cheek with a loose tip.
    edges = []
    start = 0
    for prim in body_parts:
        tris = read(prim['indices']).reshape(-1, 3).astype(int) + start
        edges.extend([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
        start += accessors[prim['attributes']['POSITION']]['count']
    links = groups[np.concatenate(edges)]
    x, y = np.unique(np.concatenate([links, links[:, ::-1]]), axis=0).T
    degree = np.bincount(x, minlength=len(points)).clip(1)
    tongue = [names.index(k) for k in ('tongue', 'tongue_2', 'tongue_3')]
    mouth = avg[:, tongue].sum(axis=1) > 0
    lip = np.zeros(len(points), bool)
    lip[y[mouth[x]]] = True
    scarf = avg[:, names.index('scarf')] > 0
    assert scarf.sum() == 12 and mouth.sum() == 112
    # The cloth is fully detached. Transfer any residual collar influence
    # to the same chest/neck gradient as the sewn top of the live scarf.
    amount = avg[:, names.index('scarf')].copy()
    ratio = np.clip((points[:, 1] + .065) / .17, 0, 1)
    neck = ratio**2 * (3 - 2*ratio)
    avg[:, names.index('chest')] += amount * (1-neck)
    avg[:, names.index('neck')] += amount * neck
    avg[:, names.index('scarf')] = 0
    for _ in range(4):
        neighbors = np.zeros_like(avg)
        np.add.at(neighbors, x, avg[y])
        neighbors /= degree[:, None]
        mask = mouth | lip
        avg[mask] = .30 * avg[mask] + .70 * neighbors[mask]
    touched |= mask | scarf

    # The tail emerges behind the rucksack. Keep the high pack corners
    # on the pelvis, feathering toward the actual tuft rather than rotating
    # the straps on every swish or roll onto his back.
    tail = names.index('tail')
    fade = np.clip((points[:, 2] + .61) / .14, 0, 1)
    lock = np.clip((points[:, 1] + .055) / .13, 0, 1)
    transfer = avg[:, tail] * fade * lock
    avg[:, tail] -= transfer
    avg[:, names.index('hips')] += transfer
    touched |= transfer > 0

    # Feather the hinge where the haunches meet the body.
    # Work only on connected torso/upper-leg edges, with fixed boundaries
    # above the hips and below the thigh. Keep lower legs and pads.
    upper = [names.index(k + '_upper') for k in ('BL', 'BR')]
    roots = [names.index(k) for k in ('hips', 'chest', 'tail')] + upper
    band = (points[:, 1] > -.64) & (points[:, 1] < -.215) & (points[:, 2] < -.035)
    band &= avg[:, roots].sum(axis=1) > .90
    active = avg[:, upper].sum(axis=1) > .001
    for _ in range(2):
        active[y[active[x]]] = True
    region = band & active
    left, right = x[band[x] & band[y]], y[band[x] & band[y]]
    mass = np.bincount(left, minlength=len(points)).clip(1)
    region &= np.isin(np.arange(len(points)), left)
    for _ in range(5):
        near = np.zeros_like(avg)
        np.add.at(near, left, avg[right])
        near /= mass[:, None]
        avg[region] = .42 * avg[region] + .58 * near[region]
    touched |= region

    # Larry's irises are painted into the fleece. Borrow the independently
    # movable brow on each side for a small gaze shift. At rest its skin
    # matrix is identical to the head's. Match LarryBlink's tilted eye planes.
    for side, center, u, v, slope in [
        ('L', [.008, .590, .700], .866, -.5, -.15),
        ('R', [-.218, .571, .637], .66, .75, .22),
    ]:
        delta = points - center
        x = delta @ [u, 0, v]
        y = delta[:, 1] - slope * x
        depth = delta @ [-v, 0, u]
        radius = np.hypot((x + .009) / .078, (y - .001) / .040)
        fade = np.clip((1 - radius) / .65, 0, 1)
        gain = .90 * fade**2 * (3 - 2 * fade) * (depth > -.045) * (depth < .033)
        shift = avg[:, names.index('head')] * gain
        avg[:, names.index('head')] -= shift
        avg[:, names.index('brow_' + side)] += shift
        assert (shift > 0).sum() >= 32
        touched |= shift > 0
        print('Gaze', side, (shift > 0).sum())

    # Stay within four influences on mobile, with the same order at each cut.
    rows = touched[groups]
    strongest = np.argsort(-avg, axis=1, kind='stable')[:, :4]
    values = np.take_along_axis(avg, strongest, axis=1)
    joints[rows] = strongest[groups[rows]]
    weights[rows] = (values / values.sum(axis=1, keepdims=True))[groups[rows]]
    assert np.allclose(weights.sum(axis=1), 1, atol=1e-4)
    start = 0
    for prim in body_parts:
        attrs = prim['attributes']
        end = start + accessors[attrs['POSITION']]['count']
        write(attrs['JOINTS_0'], joints[start:end].astype(read(attrs['JOINTS_0']).dtype))
        write(attrs['WEIGHTS_0'], weights[start:end])
        start = end

    # Use the actual reference graph. Rewriting indices here also preserves
    # the named skin's inverse bind matrices and the source animation times.
    refs = []
    for mesh in scene['meshes']:
        for prim in mesh['primitives']:
            refs.append((prim, 'indices'))
            refs.extend((prim['attributes'], attr) for attr in prim['attributes'])
    refs.extend((skin, 'inverseBindMatrices') for skin in scene['skins'])
    for anim in scene['animations']:
        for sampler in anim['samplers']:
            refs.extend([(sampler, 'input'), (sampler, 'output')])
    live = sorted({parent[key] for parent, key in refs})
    lookup = {old: new for new, old in enumerate(live)}
    for parent, key in refs:
        parent[key] = lookup[parent[key]]
    scene['accessors'] = [accessors[i] for i in live]
    live_views = scene['accessors'] + scene['images']
    ids = sorted({v['bufferView'] for v in live_views})
    lookup = {old: new for new, old in enumerate(ids)}
    for obj in live_views:
        obj['bufferView'] = lookup[obj['bufferView']]
    scene['bufferViews'] = [views[i] for i in ids]
    blob = bytearray()
    for old in ids:
        views[old].update(byteOffset=len(blob), byteLength=len(buffers[old]))
        blob += buffers[old]
        blob += bytes(-len(blob) % 4)
    scene['buffers'][0]['byteLength'] = len(blob)
    header = json.dumps(scene, separators=(',', ':'), ensure_ascii=False).encode()
    header += b' ' * (-len(header) % 4)
    out = struct.pack('<4sIII4s', b'glTF', 2, 28 + len(header) + len(blob), len(header), b'JSON')
    out += header + struct.pack('<I4s', len(blob), b'BIN\x00') + blob
    print('GLB bytes', len(data), '->', len(out), 'Body vertices', len(pos))
    dest.write_bytes(out)


if __name__ == '__main__':
    clean(Path(sys.argv[1]), Path(sys.argv[2]))
