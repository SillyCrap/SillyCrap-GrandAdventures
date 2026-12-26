"""Offline cleanup for the ordinary Stiffles GLB. Takes a source and a new output path.

Keeps the entire cast of bones, clips, painted UV islands and embedded textures.
Drops dead buffer ranges left by successive mesh repairs. Requires NumPy.
"""
import hashlib
import json
from pathlib import Path
import struct
import sys

import numpy as np

ORIGINAL = '7d787c5ce559fe5ec9c67876681a85cb508f1775c0cad93675f27800819c6125'


def clean(source: Path, dest: Path):
    data = source.read_bytes()
    if source.resolve() == dest.resolve() or hashlib.sha256(data).hexdigest() != ORIGINAL:
        raise ValueError('Use the pre-cleanup Stiffles GLB and a separate output path.')
    length, = struct.unpack_from('<I', data, 12)
    scene = json.loads(data[20:20 + length])
    body = data[28 + length:]
    accessors = scene['accessors']
    views = scene['bufferViews']
    buffers = [body[v['byteOffset']:v['byteOffset'] + v['byteLength']] for v in views]

    def read(index):
        a = accessors[index]
        assert not a.get('byteOffset') and 'byteStride' not in views[a['bufferView']]
        dtype = {5121: 'u1', 5123: '<u2', 5126: '<f4'}[a['componentType']]
        return np.frombuffer(buffers[a['bufferView']], dtype).reshape(a['count'], -1).copy()

    def write(index, array):
        a = accessors[index]
        buffers[a['bufferView']] = array.tobytes()
        a['count'] = len(array)
        if 'min' in a:
            a.update(min=array.min(0).tolist(), max=array.max(0).tolist())

    def synchronize(primitive):
        attrs = primitive['attributes']
        pos = read(attrs['POSITION'])
        joints = read(attrs['JOINTS_0'])
        weights = read(attrs['WEIGHTS_0'])
        points, groups, counts = np.unique(pos, axis=0, return_inverse=True, return_counts=True)
        groups = groups.ravel()
        # Split UVs keep different normals and colours, but each physical point
        # on this one continuous surface needs one skinning transform.
        influence = np.zeros((len(pos), len(scene['skins'][0]['joints'])))
        np.add.at(influence, (np.arange(len(pos))[:, None], joints), weights)
        sums = np.zeros((len(points), influence.shape[1]))
        np.add.at(sums, groups, influence)
        avg = sums / counts[:, None]
        mismatch = np.max(np.abs(influence - avg[groups]), axis=1) > 1e-6
        fixed = np.isin(groups, np.unique(groups[mismatch]))
        for index in np.flatnonzero(fixed):
            row = avg[groups[index]]
            assert np.count_nonzero(row) <= 4
            top = np.argsort(-row, kind='stable')[:4]
            joints[index] = top
            weights[index] = row[top] / row[top].sum()
        write(attrs['JOINTS_0'], joints)
        write(attrs['WEIGHTS_0'], weights)
        np.testing.assert_allclose(weights.sum(1), 1, atol=1e-5)
        print('Synchronized seam copies:', int(fixed.sum()))
        return groups

    main = scene['meshes'][0]['primitives'][0]
    remap = synchronize(main)
    tongue = next(m for m in scene['meshes'] if m['name'] == 'StifflesArticulatedTongue')
    synchronize(tongue['primitives'][0])
    # Two coincident, oppositely wound triangles make a zero-volume fin.
    # Only the base edge has neighbours. Removing both leaves a manifold
    # edge, with no new boundary edges and no change to the hoof contour.
    faces = read(main['indices']).reshape(-1, 3)
    welded = remap[faces]
    _, inv, counts = np.unique(np.sort(welded, axis=1), axis=0, return_inverse=True, return_counts=True)
    fin = counts[inv.ravel()] == 2
    assert fin.sum() == 2 and counts.max() == 2
    a, b = welded[fin]
    assert np.array_equal(a, b[[0, 2, 1]])

    def edge_stats(tri):
        edges = np.sort(np.concatenate([tri[:, pair] for pair in ([0, 1], [1, 2], [2, 0])]), axis=1)
        e, n = np.unique(edges, axis=0, return_counts=True)
        return e[n == 1], n.max()

    before, old_valence = edge_stats(welded)
    after, valence = edge_stats(welded[~fin])
    assert old_valence == 4 and valence == 2 and np.array_equal(before, after)
    used, compact = np.unique(faces[~fin].ravel(), return_inverse=True)
    for acc in main['attributes'].values():
        write(acc, read(acc)[used])
    write(main['indices'], compact.astype(faces.dtype).reshape(-1, 1))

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
    print('GLB bytes', len(data), '->', len(out), 'Body vertices', len(remap), '->', len(used))
    dest.write_bytes(out)


if __name__ == '__main__':
    clean(Path(sys.argv[1]), Path(sys.argv[2]))
