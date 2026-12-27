"""Bake Carl's four-leg rig, repair the bird and nest, and compact his GLB.

Run with Blender 4.3 in background mode on the original asset (see docs/carl-jump-animation.md).
The output preserves all nine clips, UV islands and authored accessory meshes.
"""
from collections import Counter
import hashlib
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np
from mathutils import Vector

ORIGINAL = '266147bb094195990857ca6f6b98857802632120b5601b7fddafd8f1445cc6ef'


def open_armature(source):
    # This runs in a fresh, background Blender process. The native data
    # stays in authoring space until the compact glTF is written.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    return arm


def vertex_groups(arm, names, part):
    """Apply the authored skin to a real Blender mesh and read its groups.

    Preserve glTF vertex order at UV cuts. Round-tripping through the
    general exporter would re-index those cuts and resample old actions.
    """
    p, _, _, w, tris, _ = part
    mesh = bpy.data.meshes.new('Carl fitted hide')
    mesh.from_pydata(p[:, [0, 2, 1]] * [1, -1, 1], [], tris)
    obj = bpy.data.objects.new(mesh.name, mesh)
    bpy.context.collection.objects.link(obj)
    mod = obj.modifiers.new('Carl articulated skin', 'ARMATURE')
    mod.object = arm
    for name in names:
        assert name in arm.data.bones
        obj.vertex_groups.new(name=name)
    for i, j in zip(*np.nonzero(w > 1.e-7)):
        obj.vertex_groups[int(j)].add([int(i)], float(w[i, j]), 'REPLACE')
    mesh.update()
    w.fill(0.)
    for v in mesh.vertices:
        for group in v.groups:
            w[v.index, group.group] += group.weight
    assert np.max(np.abs(w.sum(1) - 1)) < 1.e-5
    return obj


def switch_hair(body, tail_id):
    """Give the tail a few tapered, skinned locks on the existing atlas."""
    p, normals, uv, w, tris, _ = body
    tuft = tris[(w[tris, tail_id].min(1) > .70) & (p[tris, 1].mean(1) < .255)]
    area = np.linalg.norm(np.cross(p[tuft[:, 1]] - p[tuft[:, 0]],
                                   p[tuft[:, 2]] - p[tuft[:, 0]]), axis=1)
    tuft = tuft[np.argsort(-area, kind='stable')[:56]]
    roots = p[tuft].mean(1)
    flow = normals[tuft].mean(1)
    flow /= np.linalg.norm(flow, axis=1, keepdims=True).clip(1.e-6)
    along = np.array([-.23, -1., -.11])
    across = np.cross(flow, along)
    width = np.linalg.norm(across, axis=1, keepdims=True)
    across /= width.clip(.15)
    seed = np.arange(len(roots))[:, None]
    length = .018 + .006 * np.sin(seed * 2.3)
    tip = roots + along * length + flow * .008 + across * .003 * np.cos(seed)
    base = roots - flow * .002
    at = len(p) + np.arange(len(roots)) * 4
    a, b, c, t = at, at+1, at+2, at+3
    lock = np.stack([base - .005*across, base + .005*across, base + .004*flow, tip], axis=1)
    body[0] = np.vstack([p, lock.reshape(-1, 3)])
    body[1] = np.vstack([normals, flow.repeat(4, axis=0)])
    # Atlas seams may meet here. The mean within a single triangle
    # keeps each tuft the colour of the lock directly underneath it.
    body[2] = np.vstack([uv, uv[tuft].mean(1).repeat(4, axis=0)])
    body[3] = np.vstack([w, w[tuft].mean(1).repeat(4, axis=0)])
    body[4] = np.vstack([tris, np.c_[a,c,t], np.c_[c,b,t], np.c_[b,a,t], np.c_[a,b,c]])
    print('Switch locks', len(roots))


def constrain(p,w,tri,names,frames):
    # Project each stressed edge onto its allowed length by moving weight
    # among that vertex's own influences. The foot contacts and texture
    # cuts are constraints, not free parameters.
    u, idx, inv = np.unique(p, axis=0, return_index=True, return_inverse=True)
    inv = inv.ravel()
    topology = inv[tri]
    edges = np.unique(np.sort(np.c_[topology.ravel(),np.roll(topology,-1,axis=1).ravel()]), axis=0)
    movable = (u[:,1]>.115) & (u[:,1]<.658) & (u[:,2]<.335) & (u[:,2]>-.53)
    edges = edges[movable[edges].any(axis=1)]
    region, mapped = np.unique(edges, return_inverse=True)
    a, b = mapped.reshape(-1,2).T
    pts = u[region].astype(float)
    d = np.linalg.norm(pts[a]-pts[b],axis=1)
    width = 4
    weights = w[idx[region]].copy()
    # The scan joins both thighs to the lower belly. With only four
    # available slots, carry the knee across the seam instead of the chest.
    x, y, z = pts.T
    central = (y < .303) & (z < -.19) & (z > -.345) & (x > -.139) & (x < .02)
    chest = names.index('chest')
    hip = names.index('hips')
    lower = names.index('backlower.L')
    band = central & (weights[:, chest] > .0)
    weights[band, hip] += .63 * weights[band, chest]
    weights[band, lower] += .37 * weights[band, chest]
    weights[band, chest] = 0.
    slots = np.argsort(-weights,axis=1,kind='stable')[:,:width]
    base = np.take_along_axis(weights,slots,axis=1)
    free = (base>1.e-6) & movable[region,None]
    count = free.sum(1,keepdims=True).clip(1)
    # Collapse duplicate poses of the same leg, work with the native
    # evaluated joint transforms including the jump and ground modifiers.
    mat = np.asarray([[f['pose'][name] for name in names] for f in frames]).reshape(len(frames),len(names),3,4)
    mat = mat[:,slots]
    transforms = np.einsum('fnkij,nj->nfki',mat,np.c_[pts,np.ones(len(pts))])
    def pose(weights):
        return np.einsum('nfki,nk->nfi', transforms, weights)
    current = prev = base.copy()
    # Use incremental steps from the worst pose for each edge. Scatter
    # the corrections back into shared vertices before normalising.
    limit = np.maximum(d*1.7, d+.006)
    for _ in range(220):
        deformed=pose(current)
        delta=deformed[a]-deformed[b]
        stretch=np.einsum('efi,efi->ef',delta,delta)
        worst=stretch.argmax(1)
        lengths=stretch[np.arange(len(a)),worst]**.5
        hit=np.flatnonzero(lengths>limit)
        if not len(hit):break
        row=worst[hit]
        unit=delta[hit,row]/lengths[hit,None]
        def grad(ids):
            g=np.einsum('eki,ei->ek',transforms[ids,row],unit)
            return (g - (g*free[ids]).sum(1,keepdims=True)/count[ids])*free[ids]
        ga,gb=grad(a[hit]),grad(b[hit])
        priority=(lengths[hit]/limit[hit])**5
        coeff=priority*(lengths[hit]-limit[hit])/np.maximum(.0001,(ga**2+gb**2).sum(1))
        change=np.zeros_like(current)
        np.add.at(change,a[hit],-ga*coeff[:,None])
        np.add.at(change,b[hit],gb*coeff[:,None])
        trial = current + .85*change / np.maximum(1,np.bincount(np.r_[a[hit],b[hit]],weights=np.r_[priority,priority],minlength=len(pts)))[:,None]
        trial = trial.clip(0.)
        trial /= trial.sum(1, keepdims=True)
        current, prev = trial + .32 * (trial - prev), trial
    current = prev
    # Final passes are sequential constraints. This avoids cancellation
    # when a short edge opposes two longer neighbours across the belly.
    ceiling=np.maximum(d*1.92, d+.008)
    for _ in range(250):
        posed=pose(current)
        gap=posed[a]-posed[b]
        loss=np.einsum('efi,efi->ef',gap,gap)/(ceiling[:,None]**2)
        e,j=np.unravel_index(loss.argmax(),loss.shape)
        if loss[e,j]<1.00001:break
        pair=np.array([a[e],b[e]])
        n=gap[e,j]/np.linalg.norm(gap[e,j])
        g=transforms[pair,j]@n
        g[1]*=-1
        variable=free[pair].copy()
        for _ in range(width):
            slope=(g-(g*variable).sum(1,keepdims=True)/variable.sum(1,keepdims=True).clip(1))*variable
            variable &= (current[pair]>1e-5) | (slope<=0.)
        correction=np.linalg.norm(gap[e,j])-ceiling[e]
        new=np.maximum(0.,current[pair]-slope*(correction+.00015)/max(1.e-7,(slope**2).sum()))
        current[pair]=new/new.sum(1,keepdims=True)
    result=w[idx].copy()
    np.put_along_axis(weights,slots,current,axis=1)
    result[region]=weights
    return result[inv]


def clean(source: Path, dest: Path, poses):
    data = source.read_bytes()
    if source.resolve() == dest.resolve() or hashlib.sha256(data).hexdigest() != ORIGINAL:
        raise ValueError('Use the pre-cleanup Carl GLB and a separate output path.')
    arm = open_armature(source)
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

    sk = scene['skins'][0]
    nodes = scene['nodes']
    names = [nodes[i]['name'] for i in sk['joints']]
    inverse = sk['inverseBindMatrices']
    rests = list(np.linalg.inv(read(inverse).astype(float).reshape(-1, 4, 4).transpose(0, 2, 1)))
    assert len(names) == 31 and len(scene['animations']) == 9

    def child(parent, name, point, carry=None):
        """Keep the parent's rest axes. Existing clips use those local axes."""
        bones = arm.data.edit_bones
        bone = bones.new(name)
        bone.parent = bones[parent]
        bone.head = Vector((point[0], -point[2], point[1]))
        bone.tail = bone.head + bone.parent.vector.normalized() * .036
        if carry:
            bones[carry].use_connect = False
            bones[carry].parent = bone
        point = (bone.head.x, bone.head.z, -bone.head.y)
        idx = names.index(parent)
        root = nodes[sk['joints'][idx]]
        rest = rests[idx].copy()
        rest[:3, 3] = point
        local = np.linalg.inv(rests[idx]) @ rest
        node = {'name': name, 'translation': local[:3, 3].tolist()}
        if carry:
            pivot = names.index(carry)
            old = sk['joints'][pivot]
            root['children'].remove(old)
            node['children'] = [old]
            nodes[old]['translation'] = (np.linalg.inv(rest) @ rests[pivot])[:3, 3].tolist()
        root.setdefault('children', []).append(len(nodes))
        sk['joints'].append(len(nodes))
        nodes.append(node)
        names.append(name)
        rests.append(rest)

    # Same distal axes as the two approved playable gaits. The scan stands
    # diagonally, including the rear-right hoof almost on the midline.
    legs = [
        ('front', '.L', (-.056, .145, .153), (-.065, .059, .114)),
        ('front', '.R', (.147, .145, .068), (.143, .059, .065)),
        ('back', '.L', (-.200, .145, -.360), (-.187, .059, -.348)),
        ('back', '.R', (.037, .145, -.415), (.032, .059, -.429)),
    ]
    chains = []
    for stem, side, knee, ankle in legs:
        distal = stem + ('carpus' if stem == 'front' else 'hock') + side
        child(stem + 'lower' + side, distal, knee)
        child(distal, stem + 'fetlock' + side, ankle)
        chains.append([names.index(n) for n in
                       [stem + 'upper' + side, stem + 'lower' + side, distal, stem + 'fetlock' + side]])
    child('head', 'carl_ear.L', (-.067, .797, .382), 'carl_ribbon_flutter')
    child('head', 'carl_ear.R', (.152, .797, .398), 'carl_ear_tag_swing')
    child('head', 'carl_eye.L', (-.056, .770, .498))
    child('head', 'carl_eye.R', (.128, .774, .511))
    child('carl_bird_head_bob', 'carl_wing.L', (.023, .925, .390))
    child('carl_bird_head_bob', 'carl_wing.R', (.084, .925, .398))
    bpy.ops.object.mode_set(mode='OBJECT')
    assert len(arm.data.bones) == len(names) == 45
    write(inverse, np.linalg.inv(rests).transpose(0, 2, 1).reshape(-1, 16).astype('<f4'))

    def smooth(a, b, val):
        t = np.clip((val - a) / (b - a), 0, 1)
        return t*t*(3 - 2*t)

    def bind(weights, bone, amount):
        gain = np.broadcast_to(amount, (len(weights),))
        weights *= 1 - gain[:, None]
        weights[:, names.index(bone)] += gain

    def get_part(i, j=0):
        prim = scene['meshes'][i]['primitives'][j]
        attrs = prim['attributes']
        p, n, uv = (read(attrs[a]) for a in ['POSITION', 'NORMAL', 'TEXCOORD_0'])
        weights = np.zeros((len(p), len(names)))
        for channel in ['0', '1']:
            if 'JOINTS_' + channel in attrs:
                np.add.at(weights, (np.arange(len(p))[:, None], read(attrs['JOINTS_' + channel])),
                          read(attrs['WEIGHTS_' + channel]))
        return [p, n, uv, weights, read(prim['indices']).reshape(-1, 3).astype(int), prim]

    def save(part):
        p, n, uv, w, tris, prim = part
        attrs = prim['attributes']
        for key, a in zip(['POSITION', 'NORMAL', 'TEXCOORD_0'], [p, n, uv]):
            write(attrs[key], a.astype('<f4'))
        assert np.isfinite(w).all() and np.all(w >= 0) and w.sum(1).min() > .99
        # Preserve authored multi-joint prop blends. Skin the body and
        # small rigid pieces with a single vec4 where possible.
        width = 4 if (w > 1e-6).sum(1).max() <= 4 else 8
        assert width == 4 or 'JOINTS_1' in attrs
        order = np.argsort(-w, axis=1, kind='stable')[:, :width]
        weight = np.take_along_axis(w, order, axis=1)
        weight /= weight.sum(1, keepdims=True)
        for index in range(2):
            for key, values in [('JOINTS_', order), ('WEIGHTS_', weight)]:
                channel = key + str(index)
                if 4*index >= width:
                    attrs.pop(channel, None)
                    continue
                a = attrs[channel]
                write(a, values[:, 4*index:4*index+4].astype(read(a).dtype))
        faces = prim['indices']
        assert len(p) < 65536 and tris.max() < len(p)
        accessors[faces]['componentType'] = 5123
        write(faces, tris.astype('<u2').reshape(-1, 1))

    def seal(part, other, bird):
        # Three cut rims, including two small tears under the wing. Match by
        # welded position, never by UV. Leave the tag, stems and bell alone.
        p, n, uv, w, tris, _ = part
        unique, first, remap = np.unique(p, axis=0, return_index=True, return_inverse=True)
        paired = set(map(tuple, other))
        f = remap.ravel()[tris]
        edges = np.stack([f, np.roll(f, -1, axis=1)], axis=-1).reshape(-1, 2)
        counts = Counter(map(tuple, np.sort(edges, axis=1)))
        boundary = {a: b for a, b in edges if counts[min(a,b), max(a,b)] == 1 and
                    tuple(unique[a]) in paired and tuple(unique[b]) in paired}
        assert len(boundary) == 46
        while boundary:
            loop = [next(iter(boundary))]
            while True:
                end = boundary.pop(loop[-1])
                if end == loop[0]:
                    break
                loop.append(end)
            assert len(loop) in (3, 40)
            ids = first[loop]
            ring = unique[loop]
            center = ring.mean(0)
            base = len(p)
            if len(loop) == 3:
                tris = np.vstack((tris, ids[::-1]))
                continue
            # Finish the belly and the hollow in the straw as separate
            # shallow bowls, using neutral colours from the existing atlas.
            center[1] = .879 if bird else .864
            center[0], center[2] = .054, .367
            mid = .53 * ring + .47 * center
            mid[:, 1] -= .006 if bird else .002
            patch = np.vstack([ring, mid, center])
            coord = [.55988, .06276] if bird else [.60456, .33414]
            tex = (patch[:, [0, 2]] - center[[0, 2]]) * .045 + coord
            normal = (patch - center) * [6, 0, 6]
            normal[:, 1] = -1
            if not bird:
                normal *= -1
            normal /= np.linalg.norm(normal, axis=1)[:, None]
            avg = w[ids].mean(0)
            w = np.vstack([w, w[ids], .53*w[ids] + .47*avg, avg])
            p, n, uv = np.vstack([p, patch]), np.vstack([n, normal]), np.vstack([uv, tex])
            a = np.arange(base, base+40)
            b = np.roll(a, -1)
            tris = np.vstack([tris, np.c_[b, a, a+40], np.c_[b, a+40, b+40],
                              np.c_[b+40, a+40, np.full(40, base+80)]])
        part[:5] = p, n, uv, w, tris

    def support(part):
        # Add a transition at long edges crossing the joint bands. A shared
        # midpoint per indexed edge keeps UVs split but the surface watertight.
        p, n, uv, w, tris, _ = part
        mids = {}
        out = []
        def half(a, b):
            key = (min(a,b), max(a,b))
            lo, hi = sorted((p[a,1], p[b,1]))
            if hi - lo < .042 or min(p[a,2], p[b,2]) < -.53:
                return None
            if not any(lo < y < hi for y in (.059, .145, .233, .300)):
                return None
            return mids.setdefault(key, len(p) + len(mids))
        for t in tris:
            a, b, c = t
            m = [half(a,b), half(b,c), half(c,a)]
            count = sum(k is not None for k in m)
            if not count:
                out.append(t)
            elif count == 3:
                u, v, r = m
                out.extend([(a,u,r), (u,b,v), (r,v,c), (u,v,r)])
            else:
                # Rotate until edge AB is split and CA is intact.
                k = next(k for k in range(3) if m[k] is not None and m[k-1] is None)
                a, b, c = np.roll(t, -k)
                u, v = m[k], m[(k+1)%3]
                out.append((a,u,c))
                if v is None:
                    out.append((u,b,c))
                else:
                    out.extend([(u,b,v), (u,v,c)])
        a, b = np.array(list(mids)).T
        for index, arr in enumerate([p, n, uv, w]):
            mid = .5 * (arr[a] + arr[b])
            if index == 1:
                mid /= np.linalg.norm(mid, axis=1, keepdims=True).clip(1e-8)
            part[index] = np.vstack([arr, mid])
        part[4] = np.array(out)
        print('Leg support triangles added', len(out)-len(tris))

    parts = [get_part(i) for i in range(7)]
    eye = get_part(0, 1)
    body, ribbon, tag, bouquet, bell, clapper, bird = parts
    seal(bird, body[0], True)
    seal(body, bird[0], False)
    support(body)
    # Assign each lower-leg ring to its own hoof. Preserve the midline
    # udder and tail. No root, opposite leg or tail may drag a toe.
    p, _, _, weights, triangles, _ = body
    x, y, z = p.T
    foot = np.array([[-.050, .145], [.150, .083], [-.192, -.336], [.040, -.423]])
    distance = np.linalg.norm(p[:, None, [0, 2]] - foot, axis=2)
    owner = distance.argmin(1)
    for k, chain in enumerate(chains):
        upper, lower, distal, sole = chain
        # The udder is welded to the rear-left thigh. Use the distance
        # to the hoof shaft to keep the centre out of the kick.
        radius = distance[:, k]
        leg = (owner == k) & (z > -.529)
        amount = leg * (1 - smooth(.208, .388, y)) * (1 - smooth(.079, .156, radius))
        amount = np.maximum(amount, leg * (1 - smooth(.13, .210, y)))
        upper_mix = smooth(.182, .308, y)
        joint_mix = 1 - smooth(.110, .181, y)
        toe_mix = 1 - smooth(.026, .092, y)
        weights *= 1 - amount[:, None]
        weights[:, upper] += amount * upper_mix
        weights[:, lower] += amount * (1 - upper_mix) * (1 - joint_mix)
        weights[:, distal] += amount * joint_mix * (1 - toe_mix)
        weights[:, sole] += amount * joint_mix * toe_mix
        assert np.sum(weights[:, sole] > .99) > 15
    # The scan painted the right thigh with both the opposite leg and
    # the tail. Transfer that band to the pelvis and graduate each leg
    # up into it. Keep the original spine, tail stem and udder silhouette.
    blend = smooth(.05, .155, -z) * (1-smooth(.46, .685, y)) * smooth(.159, .209, y)
    blend *= 1-smooth(.492, .529, -z)
    pelvis = np.zeros_like(weights)
    pelvis[:, names.index('hips')] = 1.
    bind(pelvis, 'chest', .44 * (1 - smooth(.109, .285, -z)))
    for k in (2, 3):
        upper, lower, _, _ = chains[k]
        # The long axis of the right leg runs close to the midline.
        # Its upper ring sits nearly 7 cm behind the one on the left.
        center = np.array([[-.176, -.332], [.035, -.404]])[k-2]
        radius = np.linalg.norm(p[:, [0, 2]] - center, axis=1)
        amount = (1 - smooth(.063, .203, radius)) * (1 - smooth(.27, .57, y))
        amount = np.maximum(amount, (owner == k) * (1 - smooth(.19, .287, y)))
        bind(pelvis, names[upper], amount)
        bind(pelvis, names[lower], (1 - smooth(.173, .311, y)) * amount)
    weights += (pelvis - weights) * blend[:, None]
    # Diffuse across welded edges instead of texture neighbours. Anchor
    # the hocks, hooves, free tail, forequarters and back at their fitted
    # weights. No influence from an adjacent island through empty space.
    points, ids, remap = np.unique(p, axis=0, return_index=True, return_inverse=True)
    faces = remap.ravel()[triangles]
    pairs = np.c_[faces.ravel(), np.roll(faces, 1, axis=1).ravel()]
    pairs = np.unique(np.vstack((pairs, pairs[:, ::-1])), axis=0)
    a, b = pairs.T
    short = 1 / np.maximum(.012, np.linalg.norm(points[a] - points[b], axis=1))
    short /= np.bincount(a, short)[a]
    t = smooth(.136, .199, y) * (1-smooth(.495, .66, y))
    t *= (1-smooth(.196, .326, z)) * (1-smooth(.506, .537, -z))
    free = t[ids, None]
    field = weights[ids]
    for _ in range(10):
        target = np.zeros_like(field)
        np.add.at(target, a, field[b] * short[:, None])
        field += free * .81 * (target - field)
    weights[:] = field[remap.ravel()]
    # On the belly / thigh boundary more than four joints contribute.
    # Fold the faint distal weights up to their parent, instead of
    # abruptly swapping a whole knee for the spine at the hardware limit.
    def transfer(child, parent, t):
        a, b = names.index(child), names.index(parent)
        flow = weights[:, a] * t
        weights[:, a] -= flow
        weights[:, b] += flow

    for side in ['.L', '.R']:
        for prefix, hinge in [('back', 'hock'), ('front', 'carpus')]:
            transfer(prefix+hinge+side, prefix+'lower'+side, smooth(.185, .257, y))
            transfer(prefix+'lower'+side, prefix+'upper'+side, smooth(.215, .307, y))
    transfer('tail', 'hips', (1-smooth(.448, .529, -z)) * (1-smooth(.42, .60, y)))
    # The head used to follow part of the right front leg. Fit the crown,
    # eye paint, ears and hanging ornaments to the same moving skull.
    for part in (body, eye):
        positions, _, _, w = part[:4]
        x, y, z = positions.T
        skull = smooth(.63, .725, y) * smooth(.26, .34, z)
        skull = np.maximum(skull, smooth(.807, .875, y) * smooth(.18, .28, z))
        bind(w, 'head', skull)
        for side, sign, base in [('L', -1, .067), ('R', 1, .152)]:
            ear = smooth(base, base+.065, sign*x) * smooth(.681, .755, y)
            ear *= smooth(.30, .348, z) * (1-smooth(.438, .466, z)) * (1-smooth(.845, .88, y))
            bind(w, 'carl_ear.'+side, ear)
            bone = 'carl_eye.' + side
            delta = positions - rests[names.index(bone)][:3, 3]
            u = delta @ [.71, 0, -sign*.704]
            depth = delta @ [sign*.704, 0, .71]
            radius = np.hypot(u/.058, delta[:,1]/.054)
            bind(w, bone, (1-smooth(.45, 1., radius)) * smooth(-.034, -.012, depth))
    for prop, side, bone in [(ribbon, 'L', 'carl_ribbon_flutter'), (tag, 'R', 'carl_ear_tag_swing')]:
        w = prop[3]
        follow = smooth(.786 if side == 'R' else .78, .736 if side == 'R' else .716, prop[0][:,1])
        w.fill(0)
        w[:, names.index('carl_ear.'+side)] = 1 - follow
        w[:, names.index(bone)] = follow
    # The joint and the adjacent six vertices must use the exact same ear
    # weights even at full stretch.
    def sync(source, target):
        seam = {tuple(point): row for point, row in zip(source[0], source[3])}
        for i, point in enumerate(target[0]):
            if tuple(point) in seam:
                target[3][i] = seam[tuple(point)]

    sync(body, eye)
    sync(body, tag)
    # The bird must be able to leave the nest as one piece. Preserve the
    # look and tail tracks on its head-mounted parent, free the feathers.
    pos, _, _, w = bird[:4]
    x, y, z = pos.T
    look = w[:, names.index('carl_bird_look')].copy()
    tail = w[:, names.index('carl_bird_tail_flick')].copy()
    bind(w, 'carl_bird_head_bob', 1.)
    bind(w, 'carl_bird_look', np.clip(look*2.6, 0, .77))
    bind(w, 'carl_bird_tail_flick', np.clip(tail*2.1, 0, .76))
    for side, direction, base in [('L', -1, .026), ('R', 1, .079)]:
        spread = smooth(-.006, .039, (x-base)*direction)
        spread *= smooth(.899, .945, y) * (1-smooth(.385, .425, z))
        bind(w, 'carl_wing.'+side, spread)

    switch_hair(body, names.index('carl_tail_tip'))
    # Keep all UV seams and source normals. A shared edge cannot have two
    # different poses merely because it was cut into multiple texture islands.
    for part in [body, eye, tag, ribbon, bird]:
        points, _, _, w = part[:4]
        _, groups = np.unique(points, axis=0, return_inverse=True)
        groups = groups.ravel()
        means = np.zeros((groups.max()+1, len(names)))
        np.add.at(means, groups, w)
        w[:] = (means / np.bincount(groups)[:,None])[groups]
        rank = np.argsort(-w, axis=1, kind='stable')
        np.put_along_axis(w, rank[:,4:], 0., axis=1)
        w /= w.sum(1, keepdims=True)
    sync(body, eye)
    sync(body, tag)
    if poses is not None:
        frames = json.loads(poses.read_text())
        assert len(frames) >= 510 and frames[400]['name'] == 'moves/double_buck'
        relevant = [f for i, f in enumerate(frames) if
                    6 <= i <= 34 or 70 <= i <= 100 or 121 <= i <= 132 or
                    168 <= i <= 194 or 250 <= i <= 295 or 304 <= i <= 365 or
                    388 <= i <= 418 or 447 <= i <= 475]
        body[3][:] = constrain(body[0], body[3], body[4], names, relevant)
    vertex_groups(arm, names, body)
    sync(body, eye)
    sync(body, tag)
    for part in parts + [eye]:
        save(part)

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
    print('GLB bytes', len(data), '->', len(out), 'Body vertices', scene['accessors'][scene['meshes'][0]['primitives'][0]['attributes']['POSITION']]['count'])
    dest.write_bytes(out)


if __name__ == '__main__':
    if not bpy.app.background:
        raise RuntimeError("Use a separate background Blender process.")
    args = sys.argv[sys.argv.index('--')+1:]
    if len(args) != 3:
        raise ValueError("Expected source.glb output.glb poses.json (or --stage)")
    clean(Path(args[0]), Path(args[1]), None if args[2] == '--stage' else Path(args[2]))
