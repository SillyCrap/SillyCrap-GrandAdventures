"""Fit the ordinary cast skins, exporting just their new body surfaces.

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

TRAVELLERS = {
    'gomez': '21e3cd2ff9bd6161603baa5a203301916c0ebde8a2081cd7da0cb4041484bcd7',
    'belton': '187ba6b302b53e15502ec219c357167a4b793c060c1f69183e69ff6866104d35',
}
SOURCES = {
    **TRAVELLERS,
    'alf': 'e352046c80fc92ea242ff5b68e2399e61bd9f4e0680d72b9f63e5c5ce6ad816e',
    'cat_frantic': '0a2c2d9764aac0a1e9ee5b264cde351364a06800f4ffcd24a94dbd8939ac379e',
    'ram': '174af54a15c26d533a0e313fa215a3cec14f2588eb20fd65ff53bb991216a8ba',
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


def region(tris, rim, seed, other_rims=()):
    """Flood through shared welded edges but never across the selected rim."""
    stop = {tuple(sorted(e)) for loop in (rim,*other_rims) for e in pairwise(loop)}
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


def clean_print(v,n,u,w,f,key):
    """Repair the printed shell in welded space without joining UV islands."""
    points, ids = np.unique(v,axis=0,return_inverse=True)
    tri = ids.ravel()[f]
    # Remove the loose triangular fin and *both* sides of zero-thickness
    # doubled faces. Keeping either side would introduce open edges.
    keep = np.ones(len(f),bool)
    fins = {'gomez':[6347], 'belton':[6299], 'ram':[2950,6104], 'cat_frantic':[5782,5812,11099]}
    if key in ("alf", "alf_playing"):
        # Nine doubled fins, then three four-way contacts at the inside
        # of the right front leg. Keep both sides of the UV cuts.
        playing = key == "alf_playing"
        assert len(points) == (3327 if playing else 3794)
        if playing:
            # The patch where the guitar was removed has a tiny second
            # loop folded through its center. Give that loop its own cap.
            loop = ((tri == 1754) | (tri == 1821)).any(1)
            center = (tri == 1363) & loop[:,None]
            assert center.sum() == 3
            tri[center] = len(points)
            points = np.vstack([points,points[[1803,1754,1821]].mean(0)+[0,.001,0]]).astype(v.dtype)
        pairs = ([(2067,2085),(2086,2101),(2086,2159)] if playing else
                 [(2324,2343),(2344,2360),(2344,2424)])
        for a,b in pairs:
            points[a] = (points[a]+points[b])*.5
            tri[tri==b] = a
        _, inv, counts = np.unique(np.sort(tri,axis=1),axis=0,return_inverse=True,return_counts=True)
        keep = (counts[inv.ravel()]==1) & (np.diff(np.sort(tri,axis=1),axis=1).min(1)>0)
        assert (~keep).sum() == 30
    else:
        keep[fins[key]] = False
    if key=='cat_frantic':
        # Pinches in the waistcoat, inner left paw and hind legs. The
        # last contraction clears the extra fan left by the previous pass.
        for pairs in ((), ((1588,1652),(2292,2312),(2830,2858),(2853,2863),
                          (2863,2880),(2867,2908),(2876,2897),(2888,2924),
                          (2902,2912),(2917,2953),(2924,2932),(2965,3036),
                          (2967,2970),(4837,4864),(6025,6031)), ((2853,2863),(4693,4837))):
            for a,b in pairs:
                tri[tri==b] = a
            tri, f = tri[keep], f[keep]
            _,inv,counts = np.unique(np.sort(tri,axis=1),axis=0,return_inverse=True,return_counts=True)
            keep = (counts[inv.ravel()]==1)&(np.diff(np.sort(tri,axis=1),axis=1).min(1)>0)
    if key in ('gomez','ram'):
        # Four-face edges of the two pinned scans. The last two on the
        # hood share a tip, so resolve the chain from the outside inwards.
        pairs = [(2408,2413),(3143,3160)] if key=='gomez' else [(1430,1434),(1886,1891),(1875,1886)]
        for a,b in pairs:
            points[a] = (points[a]+points[b])*.5
            tri[tri==b] = a
        keep &= np.diff(np.sort(tri,axis=1),axis=1).min(1)>0
        _, inv, counts = np.unique(np.sort(tri,axis=1),axis=0,return_inverse=True,return_counts=True)
        keep &= counts[inv.ravel()]==1
    tri, f = tri[keep], f[keep]
    # Pinched corners: two closed fans touch at just one vertex. Give
    # each its own center with a sub-millimeter inset into its own fan.
    for a in {'alf':[1552,2269,2301,2328,2728],
              'alf_playing':[1393,1569,1658,1703,1803,2014,2045,2071,2432],
              'gomez':[2408,3143],'belton':[3119],'ram':[943,2963],'cat_frantic':[1588,2292,2888,4693,5497,6025]}[key]:
        rows,cols = np.where(tri==a)
        links = {tri[r,(c+1)%3]:r for r,c in zip(rows,cols)}
        while links:
            seed = min(links)
            b = seed
            fan = []
            while b in links:
                r = links.pop(b)
                fan.append(r)
                b = tri[r,(tri[r].tolist().index(a)+2)%3]
            assert seed==b
            if links:
                away = points[tri[fan]].mean((0,1))-points[a]
                faces = tri[fan]
                faces[faces==a] = len(points)
                tri[fan] = faces
                points = np.vstack([points,points[a]+unit(away)*.0007])

    pinned = np.zeros(len(points),bool)
    if key in ("alf","alf_playing"):
        # Protect the hoof pads, paint around the lenses, ear tips, head
        # scarf, smoke and the whole instrument cut on the saddle.
        pinned = (points[:,1]<.135) | (points[:,1]>.465)
    if key=='ram':
        # Preserve hooves, grip surfaces, nose bridge and facial detail.
        x,y,z = points.T
        pinned = (y<.14)|(y>.70)|((np.abs(x)>.11)&(z>.066)&(y>.30))
    if key=='cat_frantic':
        x,y,z = points.T
        # The brim, pupils, arm cut and feet register to other surfaces.
        pinned = (y<.13)|(y>.53)|((x>.166)&(y>.34))
    # Collapse needle triangles in disjoint neighborhoods. Only contract
    # short edges with two common neighbors. Preserve orientation, high
    # curvature and the artist's separate UVs on both sides of a cut.
    for _ in range(3):
        corners = points[tri]
        edges = corners[:,[1,2,0]]-corners
        lengths = np.linalg.norm(edges,axis=2)
        normals = np.cross(edges[:,0],edges[:,1])
        area = np.linalg.norm(normals,axis=1)
        aspect = lengths.max(1)**2/np.maximum(area,1.e-10)
        around = [set() for _ in points]
        for i,t in enumerate(tri.tolist()):
            for j in t:
                around[j].add(i)
        busy = set()
        delete = set()
        for i in np.argsort(-aspect):
            k = lengths[i].argmin()
            if lengths[i,k]>.008 or (aspect[i]<6. and lengths[i,k]>.0024):
                continue
            a,b = tri[i,k],tri[i,(k+1)%3]
            if pinned[a] or pinned[b] or a in busy or b in busy:continue
            left = set(tri[list(around[a])].ravel())
            right = set(tri[list(around[b])].ravel())
            shared = around[a]&around[b]
            if len(shared)!=2 or len(left&right)!=4:continue
            ring = sorted((around[a]|around[b])-shared)
            if not ring:continue
            patch = tri[ring]
            coords = points[patch]
            mid = (points[a]+points[b])*.5
            coords[(patch==a)|(patch==b)] = mid
            new = np.cross(coords[:,1]-coords[:,0],coords[:,2]-coords[:,0])
            if np.any((unit(new)*unit(normals[ring])).sum(1)<.84):continue
            if np.any(np.linalg.norm(new,axis=1)<area[ring]*.19):continue
            points[a] = mid
            tri[ring] = np.where(patch==b,a,patch)
            delete.update(shared)
            busy.update(left|right)
        rows = sorted(delete)
        tri,f = np.delete(tri,rows,axis=0),np.delete(f,rows,axis=0)
    # Ease nearly collinear slivers away from their longest edge. A tiny
    # offset is enough to keep the face from flipping when a cuff bends.
    budget = np.full(len(points),.00125)
    budget[pinned] = 0.
    rings = [[] for _ in points]
    for i,t in enumerate(tri):
        for a in t:
            rings[a].append(i)
    for _ in range(2):
        corners = points[tri]
        lengths = np.linalg.norm(corners[:,[1,2,0]]-corners,axis=2)
        for i in np.argsort(lengths.max(1)):
            k = lengths[i].argmax()
            a,b,c = tri[i,[k,(k+1)%3,(k+2)%3]]
            ab = points[b]-points[a]
            mid = points[a]+ab*(ab@(points[c]-points[a]))/(ab@ab)
            away = points[c]-mid
            target = min(budget[c],np.linalg.norm(ab)/26.-np.linalg.norm(away))
            if target<=0.:continue
            block = tri[rings[c]]
            v0 = points[block]
            v1 = v0.copy()
            v1[block==c] += unit(away)*target
            def cross(q):
                return np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
            before,after = cross(v0),cross(v1)
            if np.any((before*after).sum(1)<.74*(before*before).sum(1)):continue
            budget[c] -= target
            points[c] += unit(away)*target
    # Verify closed oriented edges on geometry, before expanding UV seams.
    directed = np.column_stack([tri.ravel(),tri[:,[1,2,0]].ravel()])
    assert len(np.unique(directed,axis=0))==len(directed)
    counts = np.unique(np.sort(directed,axis=1),axis=0,return_counts=True)[1]
    # Chef has 41 edges shared with the brim cap and 14 with the two
    # original pupil inlays. The game-side check welds all three together.
    assert (counts==1).sum()==(55 if key=='cat_frantic' else 0) and counts.max()==2
    pairs, index = np.unique(np.column_stack([tri.ravel(),f.ravel()]),axis=0,return_inverse=True)
    vertex, original = pairs.T
    return points[vertex],n[original],u[original],w[original],index.reshape(-1,3)


def four_weights(rig,names,p,skin):
    """Fit the four-influence mobile skin to the eight original actions.

    Eliminate the cheapest constraint at each step under a sum-to-one
    constraint. Ranking weights by size alone can visibly shift a cuff since
    two nearby bones often travel together while a third travels much farther.
    """
    xyz = np.column_stack([p[:,0],-p[:,2],p[:,1],np.ones(len(p))])
    bones = [rig.pose.bones[name] for name in names]
    inverse = [b.bone.matrix_local.inverted() for b in bones]
    motions = []
    rig.animation_data.use_nla = False
    for action in bpy.data.actions:
        rig.animation_data.action = action
        for frame in np.linspace(*action.frame_range,9):
            bpy.context.scene.frame_set(int(frame),subframe=float(frame%1))
            motions.append([np.array(b.matrix @ inv)[:3] for b,inv in zip(bones,inverse)])
    assert len(motions)==72
    maps = np.array(motions)
    basis = np.argsort(-skin,axis=1,kind='stable')[:,:8]
    rows = np.flatnonzero(np.count_nonzero(skin,axis=1)>4)
    for start in range(0,len(rows),192):
        ids = rows[start:start+192]
        k = basis[ids]
        grid = np.arange(len(ids))
        w = skin[ids[:,None],k]
        # The Gram matrix measures pose error. The small regularizer also
        # preserves controls used only by live gestures or secondary motion.
        samples = np.einsum('fpkij,pj->pfik',maps[:,k],xyz[ids])
        samples -= samples[:,:,:,0:1].copy()
        gram = np.einsum('pfik,pfil->pkl',samples,samples)/len(maps)
        inv = np.linalg.inv(gram+np.eye(8)*.00065)
        sums = inv.sum(2)
        inv -= sums[:,:,None]*sums[:,None,:]/sums.sum(1)[:,None,None]
        active = np.ones_like(w,dtype=bool)
        for _ in range(4):
            costs = w*w / np.maximum(1.e-14,np.diagonal(inv,axis1=1,axis2=2))
            drop = np.argmin(np.where(active,costs,np.inf),axis=1)
            col = inv[grid,drop]
            unit = col / col[grid,drop,None]
            w -= unit*w[grid,drop,None]
            inv -= unit[:,:,None]*col[:,None,:]
            active[grid,drop] = False
        assert w.min()>-1.e-7
        skin[ids[:,None],k] = np.where(active,w,0.)
    assert np.max(np.count_nonzero(skin,axis=1))<=4
    assert np.allclose(skin.sum(1),1.)


def fit_traveller(key, v, n, u, w, f, names, rig):
    """Retessellate long strips on the bending sleeves and paint in bind space."""
    dog = key == 'gomez'
    # Mark edges by POSITION, so a UV cut gets exactly the same split on
    # both sides. Keep each side's own UVs and split normals at the midpoint.
    v,n,u,w,f = clean_print(v,n,u,w,f,key)
    old = np.concatenate([f[:,[0,1]], f[:,[1,2]], f[:,[2,0]]])
    a, b = np.unique(np.sort(old,axis=1),axis=0).T
    x, y, z = ((v[a]+v[b])*.5).T
    mask = (y > .31) & (y < .64) & (z > -.11) & (abs(x) > .11) if dog else (
        (y > .34) & (y < .63) & (z > .14))
    length = np.linalg.norm(v[a]-v[b],axis=1)
    refine = mask & (length > (.067 if dog else .052))
    if not dog:
        refine |= (abs(x+.067)<.048) & (abs(z+.139)<.047) & (y<.216) & (length>.022)
    a, b = np.array([a,b])[:,refine]
    cuts = {(i,j):k+len(v) for k,(i,j) in enumerate(zip(a,b))}
    tris = []
    for tri in f.tolist():
        work = [tri]
        for i,j in pairwise(tri):
            m = cuts.get((min(i,j),max(i,j)))
            if m is None:
                continue
            t = next(row for row in work if i in row and j in row)
            work.remove(t)
            k = next(k for k in t if k not in (i,j))
            work.extend([[i,m,k],[m,j,k]])
        tris.extend(work)
    f = np.array(tris)
    def split(arr):
        return np.concatenate([arr,(arr[a]+arr[b])*.5])
    v, n, u, w = split(v), unit(split(n)), split(u), split(w)

    p, ids = np.unique(v, axis=0, return_inverse=True)
    ids = ids.ravel()
    skin = np.zeros((len(p),len(names)))
    np.add.at(skin,ids,w)
    skin /= skin.sum(1,keepdims=True)
    x,y,z = p.T
    eye = np.eye(len(names))
    def joint(name):
        return eye[names.index(name)]
    def between(a,b,fraction):
        return joint(a) + (joint(b)-joint(a))*fraction[:,None]
    def paint(amount,control):
        skin[:] += (control-skin)*amount[:,None]

    if dog:
        # The brush curves out on his left. Keep the frayed right coat
        # panel on the waist, including the back of the patch pocket.
        brush = smooth(-.135,-.27,z)*smooth(.08,-.17,x)
        brush = np.maximum(brush,smooth(-.17,-.26,x)*smooth(-.084,-.178,z))
        hem = smooth(.126,.195,y)*smooth(.51,.36,y)*smooth(.01,-.12,z)
        paint(hem*(1.-brush)*smooth(.089,.166,np.maximum(abs(x),-z)),between('hips','spine',smooth(.33,.51,y)))
        # Recover the previously collapsed sleeve between lapel and cuff.
        left = smooth(.076,.172,-x)*smooth(.364,.45,y)*smooth(.68,.50,y)
        left *= smooth(-.14,-.02,z)*smooth(.175,.061,z)
        paint(left,between('upperarm.L','forearm.L',smooth(.615,.474,y)))
        paint(smooth(.76,.815,y),joint('head'))
        for side,xx in [('L',.079-x),('R',x-.079)]:
            # The brim is below the ear tips. Don't let ear flicks lift the hat.
            ear = smooth(.112,.156,xx)*smooth(.837,.892,y)*smooth(.179,.135,z)
            paint(ear,joint('ear.'+side))
        active = smooth(.07,.16,y)*smooth(.70,.51,y)
        active = np.maximum(active,smooth(.77,.85,y)*.42)
    else:
        # The bull's back leans forward. Project onto its inclined centerline
        # to separate the belt and trunk from the jiggling underside.
        axis = y + .62*z
        trunk = between('hips','spine',smooth(.29,.51,axis))
        trunk += (joint('chest')-trunk)*smooth(.45,.638,axis)[:,None]
        # The old jiggle group reached his belt and his left forearm but
        # missed the dangling part entirely. Return it to the pelvis first.
        j = names.index('jiggle')
        skin[:] += skin[:,j,None]*(trunk-joint('jiggle'))
        lift = smooth(.15,.335,y)*smooth(.71,.576,y)*smooth(-.225,-.074,z)
        paint(lift,trunk)
        # The straight-on scan is asymmetric. The left wrap is in front
        # of his belly and the right sits outside it. Grade each separately.
        for side,cx,cz in [('L',-.144,.286),('R',.23,.218)]:
            if side=='L':
                outer = smooth(.087,-.015,x)*smooth(.10,.24,z)
                end = smooth(.283,.397,z)*smooth(.15,.062,x)
            else:
                outer = smooth(.14,.234,x)*smooth(.041,.175,z)
                end = smooth(.209,.319,z)*smooth(.136,.218,x)
            outer *= smooth(.369,.475,y)*smooth(.662,.55,y)
            end *= smooth(.593,.501,y)
            roll = smooth(cz-.13,cz+.042,z)
            paint(outer,between('upperarm.'+side,'forearm.'+side,roll))
            hoof = smooth(cz+.027,cz+.133,z)
            paint(end,between('forearm.'+side,'front_hoof.'+side,hoof))
            ear = smooth(.108,.18,abs(x-.048))*smooth(.735,.817,y)*smooth(.878,.827,y)
            ear *= smooth(.031,.113,z)*smooth(.369,.308,z)*smooth(.13,.035,abs(x-cx))
            paint(ear,joint('ear.'+side))
        neck = smooth(.088,.171,y)*smooth(.21,.064,abs(x+.067))*smooth(.186,.083,abs(z+.139))*smooth(.348,.198,y)
        paint(neck,joint('hips'))
        active = np.maximum(smooth(.077,.193,y)*smooth(.72,.54,y),smooth(.72,.79,y)*.25)

    # Local relaxation follows the surface, not Euclidean proximity. Don't
    # diffuse through air from a raised wrist into the muzzle. Lock the pads.
    tri = ids[f]
    e = np.column_stack([tri.ravel(),tri[:,[1,2,0]].ravel()])
    a,b = np.unique(np.vstack((e,e[:,::-1])),axis=0).T
    alpha = np.minimum(1.,.028/np.maximum(.001,np.linalg.norm(p[a]-p[b],axis=1)))
    alpha /= np.bincount(a,alpha,minlength=len(p))[a]
    for _ in range(7 if dog else 10):
        mean = np.zeros_like(skin)
        np.add.at(mean,a,skin[b]*alpha[:,None])
        skin += (mean-skin)*(.54*active[:,None])
    if not dog:
        # Seed just the underside at the REAL offset pivot. Grade the neck
        # into the hip, never blend it into either kicking rear leg.
        detail = (abs(x+.067)<.041) & (abs(z+.139)<.043) & (y>.13) & (y<.21)
        pivot = smooth(.106,.143,y)*smooth(.269,.195,y)*smooth(.106,.042,abs(x+.067))*smooth(.119,.042,abs(z+.139))
        paint(pivot,joint('hips'))
        paint(detail.astype(float),between('hips','jiggle',smooth(.211,.163,y)))
        assert (skin[:,j]>.90).sum()>=14 and np.all(skin[y>.22,j]<1e-6)
    keep = np.argsort(-skin,axis=1,kind='stable')
    np.put_along_axis(skin,keep[:,8:],0.,axis=1)
    assert skin.sum(1).min()>.88
    skin /= skin.sum(1,keepdims=True)
    # Keep the eight-way transfer where Gomez's coat, arms and tail
    # overlap. Reducing that region distorts the spin and switchback.
    if not dog:
        four_weights(rig,names,p,skin)
    return v,n,u,skin[ids],f


def fit_alf(v,n,u,w,f,names,playing,staged):
    if playing:
        # Reuse one bind solution wherever the guitar-free skin and
        # loaded print coincide. Quantized weights on the staged body
        # and different shoulder adjacency otherwise shift the fleece.
        loaded,_,_,bind_weights,_ = fit_alf(v.copy(),n.copy(),u.copy(),w.copy(),f.copy(),names,False,staged)
        shared = {tuple(q):row for q,row in zip(loaded,bind_weights)}
        # Native ArrayMesh from the game's separate guitar-free skin.
        # Its winding is clockwise in Godot. Convert back to glTF here.
        with staged.open('rb') as src:
            rows,faces = struct.unpack('<II',src.read(8))
            assert (rows,faces)==(11558,6964)
            def block(cols,dtype='<f4',count=rows):
                return np.fromfile(src,dtype,count*cols).reshape(count,cols)
            v,n,u = block(3),block(3),block(2)
            bind,values = block(4,'<i4'),block(4)
            f = block(3,'<i4',faces)[:,[0,2,1]]
            w = np.zeros((len(v),len(names)))
            np.add.at(w,(np.arange(len(v))[:,None],bind),values)
            assert not src.read(1)
    v,n,u,w,f = clean_print(v,n,u,w,f,'alf_playing' if playing else 'alf')
    p,ids = np.unique(v,axis=0,return_inverse=True)
    ids = ids.ravel()
    skin = np.zeros((len(p),len(names)))
    np.add.at(skin,ids,w)
    skin /= skin.sum(1,keepdims=True)
    x,y,z = p.T
    # The print pulls the loaded saddlebags and rosette with the front
    # legs. Seat them on the rib cage, with a soft border at the shoulder.
    blanket = smooth(.328,.435,y)*(1.-smooth(.494,.579,y))
    blanket *= smooth(-.256,-.132,z)*(1.-smooth(.035,.119,z))
    blanket *= smooth(.075,.14,np.abs(x+.018))
    strap = smooth(.346,.413,y)*(1.-smooth(.425,.495,y))*smooth(.185,.243,z)
    amount = .74*np.maximum(blanket,strap)
    skin *= 1.-amount[:,None]
    skin[:,names.index('chest')] += amount
    # Reconcile local differences along actual printed edges only.
    # Keep the fetlocks, jaw, slim tail, carried guitar and ears intact.
    tri = ids[f]
    a,b = tri.ravel(),tri[:,[1,2,0]].ravel()
    weights = 1./np.maximum(.004,np.linalg.norm(p[a]-p[b],axis=1))
    weights /= np.bincount(a,weights=weights)[a]
    free = smooth(.133,.231,y)*(1.-smooth(.45,.55,y))
    free *= 1.-smooth(.02,.4,skin[:,names.index('alf_tail_tuft')])
    for _ in range(8):
        avg = np.zeros_like(skin)
        np.add.at(avg,a,skin[b]*weights[:,None])
        skin += .47*free[:,None]*(avg-skin)
    np.put_along_axis(skin,np.argsort(-skin,axis=1,kind='stable')[:,4:],0.,axis=1)
    skin /= skin.sum(1,keepdims=True)
    if playing:
        for i,point in enumerate(p):
            skin[i] = shared.get(tuple(point),skin[i])
    assert np.all((skin>.04).sum(0)>0)
    return v,n,u,skin[ids],f


def fit_granny(v,n,u,w,f,names):
    v,n,u,w,f = clean_print(v,n,u,w,f,'ram')
    p,ids = np.unique(v,axis=0,return_inverse=True)
    ids = ids.ravel()
    skin = np.zeros((len(p),len(names)))
    np.add.at(skin,ids,w)
    skin /= skin.sum(1,keepdims=True)
    x,y,z = p.T
    # The scan assigned the frog closures and center of the quilted coat
    # to the cane forearm. Return them to the waist before smoothing the
    # sleeve transition. Keep the painted grip and hoof anchors untouched.
    waist = smooth(.29,.407,y)*(1.-smooth(.545,.665,y))
    waist *= (1.-smooth(.045,.147,x))*smooth(-.17,-.078,x)
    waist *= (1.-smooth(.096,.137,z))
    chest = smooth(.464,.589,y)
    pelvis = 1.-smooth(.381,.50,y)
    skin *= 1.-waist[:,None]
    for name,amount in [('hips',pelvis),('chest',chest),('spine',1.-pelvis-chest)]:
        skin[:,names.index(name)] += waist*amount
    # Diffuse across actual edges (never by proximity through the sleeve).
    # Inverse-length weighting treats close neighbors at a pleat as one.
    tri = ids[f]
    a,b = tri.ravel(),tri[:,[1,2,0]].ravel()
    weight = 1./np.maximum(.006,np.linalg.norm(p[a]-p[b],axis=1))
    weight /= np.bincount(a,weights=weight)[a]
    free = smooth(.133,.245,y)*(1.-smooth(.59,.755,y))
    free *= 1.-smooth(.012,.45,skin[:,[names.index(j) for j in
                   ('hand_chime.L','hand_cane.R','hoof.L','hoof.R','head','jaw')]].sum(1))
    for _ in range(24):
        avg = np.zeros_like(skin)
        np.add.at(avg,a,skin[b]*weight[:,None])
        skin += .54*free[:,None]*(avg-skin)
    # Restore a small hip bias at the low hem directly under the cane cuff.
    rim = .1*(1.-smooth(.365,.425,y))*smooth(.09,.163,x)*smooth(.32,.37,y)
    rim *= smooth(.012,.061,z)*(1.-smooth(.092,.120,z))
    skin *= 1.-rim[:,None]
    skin[:,names.index('hips')] += rim
    cut = np.argsort(-skin,axis=1,kind='stable')[:,4:]
    np.put_along_axis(skin,cut,0.,axis=1)
    skin /= skin.sum(1,keepdims=True)
    return v,n,u,skin[ids],f


# Chef's right paw was printed against the cheek. Trace the shoulder
# socket, then each of the small bridges along the cheek and fingers.
CHEF_SEAMS = [
    [5638, 5682, 5741, 5790, 5810, 5689, 5866, 5998, 6200, 6122, 6410, 6496, 6680, 6577, 6636, 6543, 6675, 6818, 6087, 6179, 6030, 6136, 6119, 6012, 6124, 6077, 6009, 5983, 5884, 5788, 5670],
    [5811, 5815, 5817],
    [6704, 6723, 6770],
    [6707, 6730, 6805, 6806, 6755],
    [6749, 6764, 6757],
    [6750, 6833, 6996, 7072, 7001, 6989, 6962, 6941, 6926, 6891, 6823, 6767],
    [6813, 6822, 6836],
    [6856, 6874, 6905, 6899, 6869, 6972, 6947],
    [6984, 7006, 7005, 7023, 7087, 7229, 7290, 7236, 7309, 7351, 7366, 7325, 7314, 7276, 7122, 7070, 7092, 7058, 7073, 7127, 7135],
    [7012, 7036, 7031],
    [7183, 7184, 7189],
    [7198, 7239, 7283],
]


def fit_chef(v,n,u,w,f,names):
    source = np.unique(v,axis=0)
    start = v[f[14261]]
    v,n,u,w,f = clean_print(v,n,u,w,f,'cat_frantic')
    p,ids = np.unique(v,axis=0,return_inverse=True)
    ids = ids.ravel()
    lookup = {tuple(pos):i for i,pos in enumerate(p)}
    seams = [[lookup[tuple(source[i])] for i in ring] for ring in CHEF_SEAMS]
    seed, = np.flatnonzero((v[f]==start).all((1,2)))
    arm = region(ids[f],seams[0],seed,seams[1:])
    assert len(arm)==1067
    parts = []

    # Match both sides of every texture cut before removing the residual
    # right arm influence from the ear, cheek and torso.
    skin = np.zeros((len(p),len(names)))
    np.add.at(skin,ids,w)
    skin /= skin.sum(1,keepdims=True)
    x,y,z = p.T
    joints = [names.index(j+'.R') for j in ('upperarm','forearm','wrist','paw_digits')]
    spill = skin[:,joints].sum(1)
    skin[:,joints] = 0.
    neck = smooth(.493,.598,y)
    skin[:,names.index('chest')] += spill*(1.-neck)
    skin[:,names.index('head')] += spill*neck
    # The pupils previously inherited tongue, chest and leg motion.
    # Both material inlays and their borders must track the skull exactly.
    eyes = smooth(.198,.24,z)*smooth(.580,.629,y)*(1.-smooth(.715,.758,y))
    skin *= 1.-eyes[:,None]
    skin[:,names.index('head')] += eyes
    skin /= skin.sum(1,keepdims=True)
    # Carry the whole brow and cheek with the gaze. The low projection at
    # the front is the real pink tongue, well below the old pupil weights.
    face = np.zeros_like(skin)
    ears = [names.index(j) for j in ('ear.L','ear.R')]
    face[:,ears] = skin[:,ears]
    jaw = smooth(.432,.486,y)*(1.-smooth(.534,.591,y))*smooth(.163,.242,z)
    jaw *= 1.-smooth(.075,.123,abs(x-.067))
    tongue = smooth(.247,.30,z)*(1.-smooth(.492,.552,y))*smooth(.426,.475,y)
    tongue *= 1.-smooth(.025,.047,abs(x-.044))
    face[:,names.index('jaw')] = jaw*(1.-tongue)
    face[:,names.index('tongue')] = tongue
    face[:,names.index('head')] = 1.-face.sum(1)
    mask = smooth(.349,.601,y+.37*np.clip(z-.15,0.,.18))
    mask *= 1.-smooth(.01,.78,skin[:,[names.index(j) for j in ('tail','tail.mid','tail.tip')]].sum(1))
    mask *= smooth(-.244,-.044,z+.65*(y-.48))*smooth(.35,.46,y)
    skin += (face-skin)*mask[:,None]

    for moving,rows in [(False,np.setdiff1d(np.arange(len(f)),arm)),(True,arm)]:
        use,index = np.unique(f[rows],return_inverse=True)
        pv,pn,pu,pw = v[use],n[use],u[use],skin[ids[use]]
        faces = [index.reshape(-1,3)]
        local = {j:i for i,j in enumerate(ids[use])}
        for k,rim in enumerate(seams):
            # Each opening gets its own skin lining. Round the shoulder
            # back into the socket to cover the joint as it swings.
            ring = [local[j] for j in (rim[::-1] if moving else rim)]
            r = pv[ring]
            center = r.mean(0)
            if k==0:
                center = np.array([.157 if moving else .224,.466,.038])
            else:
                center += np.array([.0015 if moving else -.0015,0.,0.])
            count = len(r)
            mid = .53*r+.47*center
            if k==0:mid[:,0] += -.014 if moving else .008
            patch = np.vstack([r,mid,center])
            fan = []
            for a in range(count):
                b = (a+1)%count
                fan.extend([(a,b,count+b),(a,count+b,count+a),(count+a,count+b,2*count)])
            fan = np.array(fan)
            xyz = patch[fan]
            normal = np.zeros_like(patch)
            cross = np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
            for column in fan.T:np.add.at(normal,column,cross)
            # Project a small patch of the same painted tabby fur.
            swatch = [.623015,.520856] if k==0 else [.364405,.417567]
            uv = swatch+(patch[:,[2,1]]-center[[2,1]])*.009
            weights = pw[ring]
            avg = weights.mean(0)
            faces.append(fan+len(pv))
            pv = np.vstack([pv,patch])
            pn = np.vstack([pn,unit(normal)])
            pu = np.vstack([pu,uv])
            pw = np.vstack([pw,weights,.53*weights+.47*avg,avg])
        if moving:
            # Put the elbow halfway between the scan's acute fold and
            # extension, so neither the slap nor the walk collapses it.
            x,y,z = pv.T.copy()
            fore = smooth(.434,.540,y+.42*(z-.109))*smooth(.205,.257,x)
            fore = np.maximum(fore,smooth(.50,.568,y))
            wrist = smooth(.571,.651,y)
            digits = smooth(.646,.701,y)
            pw[:] = 0.
            pw[:,joints] = np.column_stack([1.-fore,fore-wrist,wrist-digits,digits])
            assert pw.min()>-1.e-6
            pivot = np.array([.286,.479,.106])
            for arr,origin in ((pv,pivot),(pn,np.zeros(3))):
                line = arr-origin
                c,s = np.cos(1.12*fore),np.sin(1.12*fore)
                arr[:,1] = c*line[:,1]-s*line[:,2]+origin[1]
                arr[:,2] = s*line[:,1]+c*line[:,2]+origin[2]
            # The paper-thin printed contact points around the socket must
            # not weld the two independent skins back together on export.
            pv[:,0] += .00065
        # Ease deformation over the connected surface only. Pupil and
        # brim borders, the toe pads and the tongue tip are fixed points.
        patch = np.vstack(faces)
        points,first,weld = np.unique(pv,axis=0,return_index=True,return_inverse=True)
        weld = weld.ravel()
        tri = weld[patch]
        a,b = tri.ravel(),tri[:,[1,2,0]].ravel()
        weight = 1./np.maximum(.007,np.linalg.norm(points[a]-points[b],axis=1))
        weight /= np.bincount(a,weights=weight,minlength=len(points))[a]
        local_skin = pw[first].copy()
        x,y,z = points.T
        free = smooth(.053,.115,y)*(1.-smooth(.506,.63,y+.70*np.maximum(0.,z-.18)))
        free *= 1.-smooth(.01,.5,local_skin[:,[names.index('tail.mid'),names.index('tail.tip')]].sum(1))
        if moving:
            free[:] = .35
        for _ in range(32):
            avg = np.zeros_like(local_skin)
            np.add.at(avg,a,local_skin[b]*weight[:,None])
            local_skin += .60*free[:,None]*(avg-local_skin)
        # Keep the existing eight-influence layout and exactly match UV seams.
        np.put_along_axis(local_skin,np.argsort(-local_skin,axis=1,kind='stable')[:,8:],0.,axis=1)
        local_skin /= local_skin.sum(1,keepdims=True)
        pw = local_skin[weld]
        parts.append((pv,pn,pu,pw,np.vstack(faces)))
    body,paw = parts
    return (*(np.vstack((body[i],paw[i])) for i in range(4)),
            np.vstack((body[4],paw[4]+len(body[0]))))


def export_body(source, dest, key, playing=False):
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
    if key == 'alf':
        v,n,u,w,f = fit_alf(v,n,u,w,f,names,playing,dest.parent/'alf_playing.bin')
    elif key == 'cat_frantic':
        v,n,u,w,f = fit_chef(v,n,u,w,f,names)
    elif key == 'ram':
        v,n,u,w,f = fit_granny(v,n,u,w,f,names)
    elif key in TRAVELLERS:
        v,n,u,w,f = fit_traveller(key,v,n,u,w,f,names,rig)
    elif key == 'ralph':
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
    if '--alf' in sys.argv:
        source = Path('assets/models/folk/alf.glb')
        export_body(source,out/'alf_fitted.glb','alf')
        export_body(source,out/'alf_playing_fitted.glb','alf',playing=True)
        sys.exit(0)
    for key in (['cat_frantic'] if '--chef' in sys.argv else ['ram'] if '--granny' in sys.argv else TRAVELLERS if '--travellers' in sys.argv else ['ralph','bear']):
        export_body(Path('assets/models/folk')/(key+'.glb'),out/(key+'_fitted.glb'),key)
