"""Fit the ordinary Ralph and Bear skins, exporting just their new body surfaces.

Blender 4.3 background authoring. See docs/CAST_PERFORMANCE.md for the two build steps.
Indices below identify the welded vertices of this scan, independent of UV cuts.
The original actions, armature, bind matrices, painted maps and props stay intact.
"""
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np

SOURCES = {
    'bear': 'a850a903d67c10526a8d9daba72a17495822abb7680f8c9ae21cbcd8adb4a227',
    'ralph': '4ccde847b43261bda2b7df493ee70eb05f66e581a61c161ea993c4780fec3a43',
}
# Follow the crease between the upper sleeve and robe, then the pocket lip
# and the underside of the cuff. The shoulder above the cut stays stitched.
SLEEVE = [
    2963, 3018, 3023, 2960, 2958, 2908, 2861, 2762, 2735, 2851, 2898, 2925,
    2978, 3045, 3189, 3233, 3262, 3293, 3311, 3198, 3121, 2874, 2783, 2950,
    3010, 3022, 3132, 3183, 3172, 2949, 3003, 2914, 2940, 2723, 2740, 2833,
    2911, 2998, 2999, 3008, 3248, 3396, 3381, 3429, 3480, 3547, 3535, 3525,
    3312, 3269, 3157, 3210, 3289, 3296, 3236, 3259, 3255, 3178, 3106, 3046,
]
PALM = [365, 372, 355, 311, 249, 177, 121, 60, 47, 85, 184, 273, 401, 408]


def smooth(lo, hi, x):
    a = np.clip((x - lo) / (hi - lo), 0., 1.)
    return a*a*(3.-2.*a)


def unit(v):
    return v / np.maximum(1.e-10, np.linalg.norm(v, axis=-1, keepdims=True))


def pairwise(ring):
    return zip(ring, ring[1:] + ring[:1])


def region(tris, rim, seed):
    """Flood through shared welded edges but never across the selected rim."""
    stop = {tuple(sorted(e)) for e in pairwise(rim)}
    faces = defaultdict(list)
    for i, tri in enumerate(tris.tolist()):
        for e in pairwise(tri):
            faces[tuple(sorted(e))].append(i)
    assert all(len(faces[e]) == 2 for e in stop)
    adj = defaultdict(list)
    for e, near in faces.items():
        if e not in stop:
            for i in near:
                adj[i].extend(near)
    visited = {seed}
    todo = [seed]
    while todo:
        for i in adj[todo.pop()]:
            if i not in visited:
                visited.add(i)
                todo.append(i)
    return np.array(sorted(visited))


def rebuild(p, normal, uv, w, f, names):
    points, ids = np.unique(p, axis=0, return_inverse=True)
    ids = ids.ravel()
    sleeve = region(ids[f], SLEEVE, 5535)
    hand = region(ids[f], PALM, 0)
    assert len(sleeve) == 920 and len(hand) == 360
    torso = np.setdiff1d(np.arange(len(f)), sleeve)
    parts = []
    def isolate(rows):
        selected, tris = np.unique(f[rows], return_inverse=True)
        part = [a[selected].copy() for a in (p, normal, uv, w)] + [tris.reshape(-1, 3), ids[selected]]
        parts.append(part)
        return part

    body = isolate(torso)
    arm = isolate(sleeve)
    fist = isolate(hand)
    def bone(key):
        return np.eye(len(names))[names.index(key)]

    # Remove all stray arm weights from the stationary cloth, including the
    # patch pocket. Keep the original spine and lower robe transfer.
    bp, bn, bu, bw, bf, bi = body
    x, y, z = bp.T
    for prefix in ['upperarm.', 'forearm.', 'wrist.']:
        for side in ['R', 'L']:
            idx = names.index(prefix + side)
            amount = bw[:, idx].copy()
            bw[:, idx] = 0.
            chest = smooth(.39, .56, y)
            bw += (amount*chest)[:, None]*bone('chest') + (amount*(1.-chest))[:, None]*bone('spine')
    # Retain the cuff's inward fold. The elbow in the old source was almost
    # entirely weighted to the shoulder, even on the raised fist.
    left = smooth(.158, .253, -x) * smooth(.465, .515, y) * smooth(-.153, -.036, z)
    left *= 1. - smooth(.64, .76, y)*(1.-smooth(.06, .11, z))
    left[np.isin(bi, ids[f[hand]].ravel())] = 1.
    fore = smooth(-.019, .110, z)
    wrist = smooth(.57, .671, y) * smooth(.07, .139, z)
    palm = np.isin(bi, ids[f[hand]].ravel())
    wrist[palm] = 1.
    finger = smooth(.731, .770, y) * smooth(-.345, -.317, x) * smooth(.151, .186, z) * palm
    tip = smooth(.774, .805, y)
    lw = ((1.-fore)[:, None]*bone('upperarm.L') + fore[:, None]*bone('forearm.L'))
    lw = lw*(1.-wrist[:, None]) + wrist[:, None]*bone('wrist.L')
    lw = lw*(1.-finger[:, None]) + (finger*(1.-tip))[:, None]*bone('gesture_finger.L') + (finger*tip)[:, None]*bone('gesture_tip.L')
    bw[:] = bw*(1.-left[:, None]) + lw*left[:, None]

    ap, an, au, aw, af, ai = arm
    ax, ay, az = ap.T
    elbow = smooth(.545, .419, ay) * smooth(-.156, -.059, az)
    wrist = smooth(.466, .394, ay) * smooth(-.077, .015, az)
    aw[:] = (1.-elbow[:, None])*bone('upperarm.R') + elbow[:, None]*bone('forearm.R')
    aw[:] = aw*(1.-wrist[:, None]) + wrist[:, None]*bone('wrist.R')
    # Fade the shoulder to the same weights on both sides. Only open below
    # the armpit, where the arm has to glide past the waist.
    stitch = smooth(.51, .59, ay)*smooth(.29, .20, ax)
    aw[:] = aw*(1.-stitch[:, None]) + stitch[:, None]*bone('chest')
    seam = SLEEVE[23:] + SLEEVE[:9]
    for i in set(SLEEVE) - set(seam[1:-1]):
        aw[ai == i] = bw[bi == i].mean(0)
    # UVs once inside the pocket included brown fingers painted onto the
    # robe. Sample clean nearby cloth for its new lining.
    center = bp[bf].mean(axis=1)
    mask = ((center[:, 0] > .176) & (center[:, 0] < .292) & (center[:, 1] > .319)
            & (center[:, 1] < .401) & (center[:, 2] > -.045) & (center[:, 2] < .074))
    cloth = np.array([.290, .231])
    # Split the new lining UVs at the edge. Sharing modified UVs with the
    # adjacent robe triangles would drag narrow strips across the atlas.
    idx, sub = np.unique(bf[mask], return_inverse=True)
    bf[mask] = sub.reshape(-1, 3) + len(bp)
    body[0] = np.vstack((bp, bp[idx]))
    body[1] = np.vstack((bn, bn[idx]))
    body[2] = np.vstack((bu, cloth + (bp[idx, 1:] - [.36, 0])*.047))
    body[3] = np.vstack((bw, bw[idx]))

    # Inset the two missing surfaces separately so the pocket is still
    # there when the wrist moves. A second row rounds the inside edge.
    def lining(part, rim, inward):
        v, n, u, weights, faces, weld = part
        lookup = {k:i for i,k in enumerate(weld)}
        rim_ids = [lookup[k] for k in rim]
        q = v[rim_ids]
        # Close the outer sleeve against the body only up at the armpit.
        mid = np.array([.202 if inward else .231, .482, -.055])
        m = len(q)
        inner = q*.62 + mid*.38
        inner[:, 0] += (-.009 if inward else .008)
        shape = np.vstack([q, inner, mid])
        tris = []
        for a in range(m):
            b = (a+1) % m
            tris.extend([[a,b,m+b],[a,m+b,m+a],[m+a,m+b,m*2]])
        tris = np.array(tris)
        if not inward:
            tris = tris[:, ::-1]
        ns = np.zeros_like(shape)
        t = shape[tris]
        np.add.at(ns, tris, np.cross(t[:,1]-t[:,0], t[:,2]-t[:,0])[:,None,:])
        middle = weights[rim_ids].mean(0)
        inside = weights[rim_ids]*.62 + middle*.38
        part[:5] = [np.vstack((v, shape)), np.vstack((n, unit(ns))),
                    np.vstack((u, cloth + (shape[:,1:]-mid[1:])*.035)),
                    np.vstack((weights, weights[rim_ids], inside, middle)),
                    np.vstack((faces, tris+len(v)))]
    lining(body, seam, True)
    lining(arm, seam, False)

    # The hidden fingers were never sculpted. Derive a compact closed hand
    # from Ralph's own other palm, including the original painted knuckles.
    fp, fn, fu, fw, ff, fi = fist
    pivot = np.array([-.303, .743, .192])
    bend = -2.19*smooth(.738,.830,fp[:,1])
    def curl(d):
        a, b = d[:,1].copy(), d[:,2].copy()
        d[:,1] = a*np.cos(bend)-b*np.sin(bend)
        d[:,2] = a*np.sin(bend)+b*np.cos(bend)
        return d
    side = unit(np.array([-.63, 0., -.78]))
    long = unit(np.array([-.47, -.80, .38]))
    basis = np.stack([side, long, -np.cross(side, long)])
    fp[:] = ((curl(fp-pivot)+pivot-[-.306,.647,.159])*[.77,.79,.61])@basis + [.244,.406,-.009]
    fn[:] = unit((curl(fn)/[.77,.79,.61])@basis)
    fw[:] = bone('wrist.R')
    # Tuck the graft seam under the intact cuff. Its palm moves as one with
    # the native wrist, never with the stationary pocket or the thigh.
    lookup = {k:i for i,k in enumerate(fi)}
    base = [lookup[i] for i in PALM]
    end = fp[base].mean(0) - long*.024
    cap = np.array([[a,b,len(fp)] for a,b in pairwise(base)])
    if any(a==base[0] and b==base[1] for f0 in ff.tolist() for a,b in pairwise(f0)):
        cap = cap[:,::-1]
    fist[:5] = [np.vstack([fp,end]),np.vstack([fn,-long]),np.vstack([fu,fu[base[0]]]),
                np.vstack([fw,bone('wrist.R')]),np.vstack([ff,cap])[:,::-1]]

    offset = 0
    for item in parts:
        item[4] += offset
        offset += len(item[0])
    v,n,u,skin,indices = [np.vstack(a) for a in list(zip(*parts))[:5]]
    # Drop a doubled source triangle before Blender validates the rebuilt skin.
    _, first = np.unique(np.sort(indices, axis=1), axis=0, return_index=True)
    assert len(first) == len(indices) - 1
    indices = indices[np.sort(first)]
    # This averaging is per part: coincident UV cuts must not gape, but
    # the coincident wrist and pocket really are different moving surfaces.
    start = 0
    for item in parts:
        end = start+len(item[0])
        _, labels = np.unique(item[0],axis=0,return_inverse=True)
        labels = labels.ravel()
        sub = skin[start:end]
        sums = np.zeros((labels.max()+1,len(names)))
        np.add.at(sums,labels,sub)
        sub[:] = (sums/np.bincount(labels)[:,None])[labels]
        start = end
    keep = np.argsort(-skin, axis=1, kind='stable')
    np.put_along_axis(skin, keep[:,8:], 0., axis=1)
    skin /= skin.sum(1,keepdims=True)
    return v,n,u,skin,indices


def export_body(source, dest, key):
    data = source.read_bytes()
    if source.resolve()==dest.resolve() or hashlib.sha256(data).hexdigest()!=SOURCES[key]:
        raise ValueError('Expected the pinned ordinary model and a new output path')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
    rig = next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    size, = struct.unpack_from('<I',data,12)
    scene = json.loads(data[20:20+size])
    raw = data[size+28:]
    accessors = scene['accessors']
    views = scene['bufferViews']
    buffers = [raw[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in views]
    names = [scene['nodes'][i]['name'] for i in scene['skins'][0]['joints']]
    prim = scene['meshes'][0]['primitives'][0]
    refs = dict(prim['attributes'], indices=prim['indices'])

    def read(k):
        a = accessors[refs[k]]
        assert not a.get('byteOffset') and not views[a['bufferView']].get('byteStride')
        dtype = {5126:'<f4',5121:'u1',5123:'<u2'}[a['componentType']]
        return np.frombuffer(buffers[a['bufferView']],dtype).reshape(a['count'],-1)

    p = read('POSITION')
    w = np.zeros((len(p),len(names)))
    for k in ('0','1'):
        if 'JOINTS_'+k not in refs:
            continue
        np.add.at(w,(np.arange(len(p))[:,None],read('JOINTS_'+k)),read('WEIGHTS_'+k))
    v,n,u = p,read('NORMAL'),read('TEXCOORD_0')
    f = read('indices').reshape(-1,3).astype(int)
    if key == 'ralph':
        v,n,u,w,f = rebuild(v,n,u,w,f,names)
    else:
        w = bear_weights(v,f,w,names)
        _, first = np.unique(np.sort(f,axis=1),axis=0,return_index=True)
        assert len(first) == len(f) - 2
        f = f[np.sort(first)]
    # No authoring in the source file. Rebuild in Blender in Z-up, keeping
    # the actual imported armature, its rotations and vertex group names.
    for obj in list(bpy.context.scene.objects):
        if obj != rig:
            bpy.data.objects.remove(obj, do_unlink=True)
    rig.animation_data_clear()
    rig.data.pose_position = 'REST'
    rig.matrix_world.identity()
    mesh = bpy.data.meshes.new(key+'_fitted')
    mesh.from_pydata(v[:,[0,2,1]]*[1,-1,1], [], f)
    assert not mesh.validate(verbose=True)
    mesh.update()
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = rig
    obj.modifiers.new('Skin', 'ARMATURE').object = rig
    for name in names:
        assert name in rig.data.bones
        obj.vertex_groups.new(name=name)
    for i,j in zip(*np.nonzero(w > 1.e-7)):
        obj.vertex_groups[int(j)].add([int(i)],float(w[i,j]),'REPLACE')
    assert all(abs(sum(g.weight for g in p.groups)-1.)<.0001 for p in mesh.vertices)
    uv = mesh.uv_layers.new(name='UVMap')
    uv.data.foreach_set('uv', (u[f.ravel()]*[1,-1]+[0,1]).astype(np.float32).ravel())
    mesh.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    mesh.normals_split_custom_set_from_vertices((n[:,[0,2,1]]*[1,-1,1]).tolist())
    mesh.update()
    bpy.context.view_layer.update()
    assert bpy.ops.export_scene.gltf(
        filepath=str(dest.resolve()), export_format='GLB', export_yup=True,
        export_animations=False, export_skins=True, export_materials='NONE',
        export_normals=True, export_texcoords=True, export_all_influences=True
    ) == {'FINISHED'}
    print(key, len(v),'body vertices,',len(f),'triangles,',len(names),'joints')


def bear_weights(v,f,w,names):
    # Work in welded space, averaging only across connected triangles.
    # The two different gloves must remain independent from the chin.
    points, ids = np.unique(v,axis=0,return_inverse=True)
    ids = ids.ravel()
    skin = np.zeros((len(points),len(names)))
    np.add.at(skin,ids,w)
    skin /= skin.sum(1,keepdims=True)
    tri = ids[f]
    edges = np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    a,b = np.unique(np.vstack((edges,edges[:,::-1])),axis=0).T
    degree = np.maximum(1,np.bincount(a,minlength=len(points)))[:,None]
    x,y,z = points.T
    arms = smooth(.085,.19,abs(x))*smooth(.39,.52,y)*(1.-smooth(.75,.88,y))
    chin = smooth(.085,.165,z)*smooth(.65,.74,y)*(1.-smooth(.79,.85,y))
    heel = 1.-smooth(.055,.17,y)
    amount = .53*np.maximum.reduce((arms,chin,heel))[:,None]
    for _ in range(6):
        total = np.zeros_like(skin)
        np.add.at(total,a,skin[b])
        skin += (total/degree-skin)*amount
    keep = np.argsort(-skin,axis=1,kind='stable')
    np.put_along_axis(skin,keep[:,8:],0.,axis=1)
    assert skin.sum(1).min()>.9
    return (skin/skin.sum(1,keepdims=True))[ids]


if __name__ == '__main__':
    out = Path(sys.argv[sys.argv.index('--')+1])
    out.mkdir(exist_ok=True,parents=True)
    for key in SOURCES:
        export_body(Path('assets/models/folk')/(key+'.glb'),out/(key+'_fitted.glb'),key)
