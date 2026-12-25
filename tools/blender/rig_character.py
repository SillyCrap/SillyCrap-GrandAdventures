#!/usr/bin/env python3
"""Deterministic standalone Blender rig and 30 fps idle/walk exporter.
Run: blender --background --python rig_character.py -- --model MODEL.glb
     --character NAME --body quadruped --facing +Z --project-root PROJECT
GLB coordinates are Y-up; OBJ coordinates are Z-up. +Z means forward in a
GLB, +Y means forward in an OBJ. --axis-space blender interprets facing after
import. A rigged source requires explicit --rebind-existing (works on a copy
in Blender); --landmarks stiffles uses its genuine rest joints as measured
anatomical guides. Existing files are never overwritten without --overwrite.
"""
import argparse, hashlib, json, math, sys, struct, re, subprocess
from collections import deque
from pathlib import Path
import bpy
import numpy as np
from mathutils import Matrix, Vector, Quaternion, kdtree


def args():
    p=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('--manifest',type=Path,help='Run ordered jobs from roster JSON, one isolated Blender process per character.');p.add_argument('--include-external',action='store_true',help='Include pinned external source jobs after placing exact source files under external_sources.');p.add_argument('--only',nargs='+',help='Run only specified manifest character IDs.');p.add_argument('--job-timeout',type=int,default=600,help='Maximum seconds for each isolated Blender process.');p.add_argument('--model',type=Path);p.add_argument('--character')
    p.add_argument('--body',choices=('biped','quadruped','custom'))
    p.add_argument('--facing',choices=('+Z','-Z','+Y','-Y'))
    p.add_argument('--obj-y-up',action='store_true');p.add_argument('--roll180',action='store_true');p.add_argument('--axis-space',choices=('source','blender'),default='source')
    p.add_argument('--project-root',type=Path,default=Path.cwd())
    p.add_argument('--output',type=Path);p.add_argument('--anatomy',type=Path)
    p.add_argument('--auto-proxy-vertices',type=int,default=0,help='After a measured full-density bone-heat resource failure, bind an isolated decimated proxy by ARMATURE_AUTO and nearest-source-vertex transfer without changing full mesh.');p.add_argument('--rebind-existing',action='store_true');p.add_argument('--landmarks',choices=('stiffles','existing'))
    p.add_argument('--profile',type=Path);p.add_argument('--ears',action='store_true');p.add_argument('--tail',action='store_true')
    p.add_argument('--overwrite',action='store_true');p.add_argument('--verify-only',action='store_true')
    a=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    if not a.manifest and any(x is None for x in (a.model,a.character,a.body,a.facing)):p.error('--model, --character, --body, --facing are required for single-character mode')
    if a.manifest and a.model:p.error('Use manifest or single-character mode, not both')
    return a


def digest(path):
    with path.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def mesh_coords(obj):
    ar=np.empty(len(obj.data.vertices)*3,dtype=np.float32);obj.data.vertices.foreach_get('co',ar);return ar.reshape(-1,3).astype(np.float64)

def activate(*objs,active=None):
    if bpy.context.object and bpy.context.object.mode!='OBJECT':bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=active or objs[-1]

def import_mesh(path,obj_y_up=False):
    if path.suffix.lower() in ('.glb','.gltf'):bpy.ops.import_scene.gltf(filepath=str(path))
    elif path.suffix.lower()=='.obj':bpy.ops.wm.obj_import(filepath=str(path),forward_axis='NEGATIVE_Z' if obj_y_up else 'NEGATIVE_Y',up_axis='Y' if obj_y_up else 'Z')
    else:raise ValueError('Input must be GLB, glTF or OBJ')

def front_rotation(a):
    if a.axis_space=='source' and (a.model.suffix.lower() in ('.glb','.gltf') or a.obj_y_up):
        axis={'+Z':(0,-1,0),'-Z':(0,1,0)}.get(a.facing)
        if axis is None:raise ValueError('A Y-up GLB cannot face along its up axis; use --axis-space blender for post-import +/-Y.')
    else:
        axis={'+Y':(0,1,0),'-Y':(0,-1,0)}.get(a.facing)
        if axis is None:raise ValueError('A Z-up input needs horizontal +/-Y forward, or select the correct source coordinate convention.')
    rot=Vector(axis).rotation_difference(Vector((0,-1,0))).to_matrix().to_4x4()
    if a.roll180:rot=Matrix.Rotation(math.pi,4,Vector((0,-1,0)))@rot
    return rot

def bounds(meshes):
    pts=np.concatenate([mesh_coords(m) for m in meshes]);lo=pts.min(0);hi=pts.max(0)
    if not np.isfinite(pts).all() or min(hi-lo)<=1e-6:raise ValueError('Degenerate or invalid mesh bounds')
    return lo,hi,hi-lo

def norm_point(lo,span,t):
    # normalized x: left to right, f: rear to front (canonical Blender -Y), z: bottom to top
    return Vector((lo[0]+span[0]*t[0],lo[1]+span[1]*(1-t[1]),lo[2]+span[2]*t[2]))

def capture_input(a):
    bpy.ops.wm.read_factory_settings(use_empty=True);import_mesh(a.model,a.obj_y_up)
    old=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
    if old and not a.rebind_existing:raise ValueError('Rigged source detected. Use --rebind-existing only to create a non-destructive derivative.')
    shapes={b.custom_shape for o in old for b in o.pose.bones if b.custom_shape}
    for o in bpy.context.scene.objects:
        if o.animation_data:o.animation_data_clear()
        if o.type=='MESH' and o.data.shape_keys and o.data.shape_keys.animation_data:o.data.shape_keys.animation_data_clear()
        if o.type=='ARMATURE':o.data.pose_position='REST'
    bpy.context.view_layer.update()
    rot=front_rotation(a)
    guides={}
    if a.landmarks:
        if len(old)!=1:raise ValueError('Measured guide requires the authentic single imported rest armature.')
        guides={b.name:(rot@old[0].matrix_world@b.head_local,rot@old[0].matrix_world@b.tail_local) for b in old[0].data.bones}
        a.guide_order=[(b.name,b.parent.name if b.parent else None,b.use_deform,rot@old[0].matrix_world@b.matrix_local) for b in old[0].data.bones]
        a.accessory_parent={o.name:o.parent_bone for o in bpy.context.scene.objects if o.type=='MESH' and o.parent_type=='BONE'}
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in shapes]
    # Blender sometimes creates an unmaterialed Icosphere as display geometry
    # for imported armatures; exclude only that actual guide, not any art mesh.
    if old:meshes=[m for m in meshes if not (m.name.startswith('Icosphere') and len(m.data.vertices)==42 and not m.data.materials and not m.parent)]
    if not meshes:raise ValueError('No mesh objects imported')
    # Cache original source vertex weights (not GLB edits). When bone heat
    # cannot solve, transfer from nearest original rest vertices, which are
    # exactly coincident because transforms are applied without remeshing.
    a.original_weights={}
    if old:
        for o in meshes:
            names={g.index:g.name for g in o.vertex_groups}
            a.original_weights[o.name]=[[(names[g.group],float(g.weight)) for g in v.groups if g.group in names and g.weight>1e-7] for v in o.data.vertices]
    mats={o.name:rot@o.matrix_world.copy() for o in meshes}
    for o in meshes:
        o.parent=None;o.matrix_world=mats[o.name]
        for m in list(o.modifiers):
            if m.type=='ARMATURE':o.modifiers.remove(m)
        o.vertex_groups.clear();activate(o);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for o in list(bpy.context.scene.objects):
        if o not in meshes:bpy.data.objects.remove(o,do_unlink=True)
    body=max(meshes,key=lambda m:len(m.data.vertices));lo,hi,sp=bounds(meshes if a.landmarks=='existing' else [body])
    print('SOURCE_BODY',body.name,'bounds',lo.tolist(),hi.tolist(),'mesh_parts',len(meshes),flush=True)
    print('SOURCE_LANDMARKS',len(guides),'input_existing_rig',bool(old),flush=True)
    return meshes,body,lo,hi,sp,guides


def build_arm(a,lo,hi,sp,guides):
    armdata=bpy.data.armatures.new(a.character+'_skeleton');arm=bpy.data.objects.new('Armature',armdata);bpy.context.collection.objects.link(arm)
    activate(arm);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);bpy.ops.object.mode_set(mode='EDIT')
    segments={};aux=set();p=lambda *t:norm_point(lo,sp,t)
    spanmax=float(max(sp));eps=spanmax*.001;minleg=float(lo[2]+sp[2]*.018)
    def add(n,h,t,parent=None,deform=True,extra=False):
        h,t=Vector(h),Vector(t)
        if not all(math.isfinite(v) for v in list(h)+list(t)) or (h-t).length<eps:raise ValueError('Invalid bone '+n)
        # A guide head must fall within the measured mesh envelope plus 15% padding.
        if any(h[i]<lo[i]-.15*sp[i] or h[i]>hi[i]+.15*sp[i] for i in range(3)):
            if a.landmarks=='existing' and parent=='root':print('SOURCE_ROOT_OUTSIDE_MESH',n,'original measured rest root retained',flush=True)
            else:raise ValueError('Joint outside measured anatomy: '+n)
        b=armdata.edit_bones.new(n);b.head=h;b.tail=t;b.use_deform=deform
        if parent:b.parent=armdata.edit_bones[parent]
        cv=Vector((1,0,0)).cross((t-h).normalized())
        if cv.length>eps:b.align_roll(cv.normalized())
        segments[n]=(h.copy(),t.copy())
        if extra:aux.add(n)
        return b
    def g(old,n,parent,extra=False,tail_floor=False):
        if old not in guides:raise ValueError('Missing authentic landmark '+old)
        h,t=[x.copy() for x in guides[old]]
        if tail_floor:t.z=minleg
        return add(n,h,t,parent,extra=extra)
    add('root',p(.5,.5,0),p(.5,.5,.14),deform=False)
    if a.landmarks=='existing':
        spec=json.loads(a.profile.read_text()) if a.profile else {}
        rename=spec.get('rename',{})
        a.guide_names={}
        for old,par,deform,basis in a.guide_order:
            n=rename.get(old,re.sub(r'[^a-z0-9_]+','_',old.lower()).strip('_'))
            if n=='root':n='source_root'
            if not n or n in segments:raise ValueError('Ambiguous anatomical bone name '+old)
            a.guide_names[old]=n
            h,t=guides[old]
            b=add(n,h,t,a.guide_names.get(par,'root'),deform)
            # Preserve source roll (canonical world space), essential to fitted limbs.
            b.align_roll(basis.to_3x3()@Vector((0,0,1)))
        a.roles=spec.get('roles',{})
        a.neutral=spec.get('neutral',[])
        a.weight_smoothing=spec.get('weight_smoothing',{})
        a.rigid_regions=spec.get('rigid_regions',[])
        a.rigid_components=spec.get('rigid_components',[])
        if not a.auto_proxy_vertices:a.auto_proxy_vertices=int(spec.get('auto_proxy_vertices',0))
        if not a.roles or not any(a.roles.get(k) for k in ('stride_a','stride_b','wing_a','wing_b','wave_a','wave_b')):raise ValueError('Guided source needs a real locomotion profile')
    elif a.anatomy:
        spec=json.loads(a.anatomy.read_text());
        if not isinstance(spec,list) or not spec:raise ValueError('Anatomy must be a nonempty ordered list of bones')
        for r in spec:
            n=r['name'];parent=r.get('parent','root')
            if n=='root' or n!=n.lower() or n in segments:raise ValueError('Invalid or duplicate bone name')
            for v in [r['head'],r['tail']]:
                if len(v)!=3 or not all(isinstance(k,(int,float)) and 0<=k<=1 for k in v):raise ValueError('Anatomy coordinates must be normalized [0,1]')
            add(n,norm_point(lo,sp,r['head']),norm_point(lo,sp,r['tail']),parent,r.get('deform',True),r.get('accessory',False))
    elif a.landmarks=='stiffles':
        a.guide_names={n:n for n in guides}
        a.guide_names.update({'hips':'pelvis','tongue_2':'tongue_02','tongue_3':'tongue_03','ear.L':'ear_l','ear.R':'ear_r','root':'root'})
        a.guide_names.update({p+'_'+s:leg.replace('leg',{'upper':'leg','lower':'knee','hoof':'hoof'}[s]) for p,leg in [('FL','front_leg_l'),('FR','front_leg_r'),('BL','back_leg_l'),('BR','back_leg_r')] for s in ('upper','lower','hoof')})
        a.guide_names.update({part+'_'+side.upper():part+'_'+side for part in ('eye','lid','brow') for side in ('l','r')})
        # Guide joints measured in the real mesh bind frame and bound-checked.
        hips=guides['hips'];chest=guides['chest']
        add('pelvis',hips[0],hips[1],'root');add('spine',hips[1],chest[0],'pelvis');g('chest','chest','spine')
        g('neck','neck','chest');g('head','head','neck');g('jaw','jaw','head')
        for old,n,par in [('tongue','tongue','jaw'),('tongue_2','tongue_02','tongue'),('tongue_3','tongue_03','tongue_02'),('bell','bell','head')]:g(old,n,par,True)
        for s in ('l','r'):
            old=s.upper()
            for part in ('eye','lid','brow'):g(part+'_'+old,part+'_'+s,'head',True)
            g('ear.'+old,'ear_'+s,'head')
        for prefix,leg in [('FL','front_leg_l'),('FR','front_leg_r'),('BL','back_leg_l'),('BR','back_leg_r')]:
            parent='chest' if prefix.startswith('F') else 'pelvis';g(prefix+'_upper',leg,parent);kn=leg.replace('leg','knee');g(prefix+'_lower',kn,leg);g(prefix+'_hoof',leg.replace('leg','hoof'),kn,False,True)
        g('tail','tail','pelvis')
    elif a.body=='quadruped':
        add('pelvis',p(.5,.25,.48),p(.5,.38,.51),'root');add('spine',p(.5,.38,.51),p(.5,.54,.51),'pelvis');add('chest',p(.5,.54,.51),p(.5,.68,.52),'spine');add('neck',p(.5,.68,.52),p(.5,.78,.76),'chest');add('head',p(.5,.78,.76),p(.5,.91,.79),'neck')
        for side,x in [('l',.73),('r',.27)]:
            for front,f in [(True,.67),(False,.24)]:
                name=('front' if front else 'back')+'_leg_'+side;parent='chest' if front else 'pelvis'
                add(name,p(x,f,.44),p(x,f+(.03 if front else -.045),.25),parent)
                kn=name.replace('leg','knee');add(kn,p(x,f+(.03 if front else -.045),.25),p(x,f,.075),name);add(name.replace('leg','hoof'),p(x,f,.075),p(x,f+.035,.025),kn)
        if a.ears:
            for n,x,tip in [('l',.66,.81),('r',.34,.19)]:add('ear_'+n,p(x,.78,.8),p(tip,.81,.93),'head')
        if a.tail:add('tail',p(.5,.13,.49),p(.5,.025,.57),'pelvis')
    elif a.body=='biped':
        add('pelvis',p(.5,.5,.45),p(.5,.5,.56),'root');add('spine',p(.5,.5,.56),p(.5,.5,.68),'pelvis');add('chest',p(.5,.5,.68),p(.5,.5,.76),'spine');add('neck',p(.5,.5,.76),p(.5,.5,.84),'chest');add('head',p(.5,.5,.84),p(.5,.5,.97),'neck')
        for side,sign in [('l',1),('r',-1)]:
            x=.5+sign*.15;armx=.5+sign*.23;elbow=.5+sign*.34;wrist=.5+sign*.42
            add('leg_'+side,p(x,.5,.46),p(x,.53,.24),'pelvis');add('knee_'+side,p(x,.53,.24),p(x,.5,.07),'leg_'+side);add('foot_'+side,p(x,.5,.07),p(x,.66,.025),'knee_'+side)
            add('arm_'+side,p(armx,.5,.73),p(elbow,.5,.58),'chest');add('elbow_'+side,p(elbow,.5,.58),p(wrist,.5,.45),'arm_'+side);add('hand_'+side,p(wrist,.5,.45),p(wrist,.54,.39),'elbow_'+side)
        if a.ears:
            for n,x,tip in [('l',.62,.7),('r',.38,.3)]:add('ear_'+n,p(x,.51,.89),p(tip,.51,.98),'head')
        if a.tail:add('tail',p(.5,.35,.47),p(.5,.03,.4),'pelvis')
    else:raise ValueError('Custom anatomy requires --anatomy ordered normalized JSON file')
    bpy.ops.object.mode_set(mode='OBJECT');arm.show_in_front=True
    if a.profile and a.landmarks!='existing':
        spec=json.loads(a.profile.read_text());a.roles=spec.get('roles');a.neutral=spec.get('neutral',[])
        a.weight_smoothing=spec.get('weight_smoothing',{})
        a.rigid_regions=spec.get('rigid_regions',[])
        a.rigid_components=spec.get('rigid_components',[])
        if not a.auto_proxy_vertices:a.auto_proxy_vertices=int(spec.get('auto_proxy_vertices',0))
        if a.landmarks!='stiffles' and (not a.roles or not any(a.roles.get(k) for k in ('stride_a','stride_b','wing_a','wing_b','wave_a','wave_b'))):raise ValueError('Custom anatomy requires a real locomotion profile')
    return arm,segments,aux


def segment_weights(points,names,segments,k=4,scale=None):
    distances=[]
    for n in names:
        h,t=[np.asarray(v,dtype=float) for v in segments[n]];line=t-h
        frac=np.clip(((points-h)@line)/np.dot(line,line),0,1)
        distances.append(np.linalg.norm(points-(h+frac[:,None]*line),axis=1))
    d=np.stack(distances,axis=1);idx=np.argsort(d,axis=1,kind='stable')[:,:min(k,len(names))]
    vals=np.take_along_axis(d,idx,axis=1);scale=scale if scale is not None else max(float(np.max(np.ptp(points,axis=0)))*.003,1e-6);w=1/(vals+scale)**3;w/=w.sum(axis=1,keepdims=True)
    return idx,w

def assign_nearest(m,names,segments,indices=None,k=4):
    xyz=mesh_coords(m);indices=np.arange(len(xyz)) if indices is None else np.asarray(indices,dtype=int)
    groups=[m.vertex_groups.get(n) or m.vertex_groups.new(name=n) for n in names]
    scale=max(float(np.max(np.ptp(xyz,axis=0)))*.003,1e-6)
    for start in range(0,len(indices),32768):
        block=indices[start:start+32768];near,w=segment_weights(xyz[block],names,segments,k,scale)
        for row,i in enumerate(block):
            for j,v in zip(near[row],w[row]):groups[int(j)].add([int(i)],float(v),'REPLACE')

def assign_rigid(m,n):
    m.vertex_groups.clear();m.vertex_groups.new(name=n).add(list(range(len(m.data.vertices))),1.0,'REPLACE')

def normalized_weights(m,valid):
    allowed={g.index:g for g in m.vertex_groups if g.name in valid};missing=[]
    for v in m.data.vertices:
        pairs=[(allowed[g.group],g.weight) for g in v.groups if g.group in allowed and g.weight>1e-7]
        if not pairs:missing.append(v.index);continue
        pairs.sort(key=lambda x:(-x[1],x[0].name));top=pairs[:4];total=sum(w for _,w in top)
        for g,w in pairs:g.remove([v.index])
        for g,w in top:g.add([v.index],w/total,'REPLACE')
    return missing

def transfer_fallback(a,m,valid,segments,indices=None):
    # The fallback is nearest-source-vertex transfer: no topology change, so
    # corresponding source vertex is at exactly zero distance in rest space.
    # If no fitted source exists, use nearest bone-segment distances.
    weights=a.original_weights.get(m.name,[])
    guide_names=getattr(a,'guide_names',{})
    ids=list(range(len(m.data.vertices))) if indices is None else list(indices)
    groups={n:m.vertex_groups.get(n) or m.vertex_groups.new(name=n) for n in sorted(valid)}
    remaining=[]
    for i in ids:
        w={}
        if i<len(weights):
            for n,v in weights[i]:
                target=guide_names.get(n,n)
                if target in valid:w[target]=w.get(target,0)+v
        if not w:remaining.append(i);continue
        top=sorted(w.items(),key=lambda x:(-x[1],x[0]))[:4];total=sum(v for _,v in top)
        for n,v in top:groups[n].add([i],v/total,'REPLACE')
    if remaining:assign_nearest(m,sorted(valid),segments,remaining)
    print('WEIGHT_FALLBACK_TRANSFER',m.name,'original_rest_vertices',len(ids)-len(remaining),'nearest_bone_vertices',len(remaining),flush=True)

def smooth_fitted_weights(a,m,valid):
    # Optional anatomical seam refinement on the *derivative*, not source.
    # Use only actual adjacency, preserve topology and separate accessories.
    cfg=getattr(a,'weight_smoothing',{})
    if not cfg:return
    iterations=int(cfg.get('iterations',2));factor=float(cfg.get('factor',.35))
    if not 1<=iterations<=6 or not 0<factor<=.8:raise ValueError('Invalid weight smoothing')
    names=sorted(valid);idx={n:i for i,n in enumerate(names)};groups={g.index:idx[g.name] for g in m.vertex_groups if g.name in idx}
    n=len(m.data.vertices);w=np.zeros((n,len(names)),dtype=np.float32)
    for v in m.data.vertices:
        for g in v.groups:
            if g.group in groups:w[v.index,groups[g.group]]=g.weight
    # Smooth only the specified neighboring joint region (or mixed-weight
    # seam if no target specified), not rigid horns, hands or accessories.
    target=cfg.get('bones',[])
    if any(k not in idx for k in target):raise ValueError('Unknown smoothing bone')
    cols=[idx[k] for k in target]
    target_mask=(w[:,cols].sum(axis=1)>.08) if cols else np.ones(n,dtype=bool)
    mixed=(w>.01).sum(axis=1)>1
    edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
    src=np.concatenate([edges[:,0],edges[:,1]]);dst=np.concatenate([edges[:,1],edges[:,0]])
    # Include the immediately connected rigid-side vertices at a skinning
    # seam, but never spread smoothing over all rigid accessory surfaces.
    adjacent=np.zeros(n,dtype=bool);adjacent[src[mixed[dst]]]=True
    mask=target_mask&(mixed|adjacent);mask_ids=np.flatnonzero(mask)
    if not len(mask_ids):return
    orig=w.copy()
    if cfg.get('weld_coincident',True):
        coords=mesh_coords(m);scale=max(float(np.ptp(coords,axis=0).max())*1e-6,1e-8)
        _,inv,counts=np.unique(np.round(coords/scale).astype(np.int64),axis=0,return_inverse=True,return_counts=True)
        dup=mask&(counts[inv]>1)
        # Equalize all coincident surface vertices only at the target seam,
        # leaving UVs, vertices and original separated meshes unchanged.
        if np.any(dup):
            acc=np.zeros((len(counts),len(names)),np.float32)
            for start in range(0,n,30000):np.add.at(acc,inv[start:start+30000],w[start:start+30000])
            w[dup]=acc[inv[dup]]/counts[inv[dup],None]

    choose=mask[src];src=src[choose];dst=dst[choose];count=np.bincount(src,minlength=n).astype(np.float32)
    for _ in range(iterations):
        accum=np.zeros_like(w)
        for start in range(0,len(src),30000):np.add.at(accum,src[start:start+30000],w[dst[start:start+30000]])
        active=mask & (count>0)
        w[active]=(1-factor)*w[active]+factor*accum[active]/count[active,None]
    order=np.argsort(-w[mask_ids],axis=1,kind='stable')[:,:4];val=np.take_along_axis(w[mask_ids],order,axis=1);val/=val.sum(axis=1,keepdims=True)
    vg=[m.vertex_groups.get(k) or m.vertex_groups.new(name=k) for k in names]
    for row,i in enumerate(mask_ids):
        for j in np.flatnonzero(orig[i]>0):vg[int(j)].remove([int(i)])
        for j,r in zip(order[row],val[row]):
            if r>1e-7:vg[int(j)].add([int(i)],float(r),'REPLACE')
    print('WEIGHT_SMOOTHING',m.name,'vertices',len(mask_ids),'iterations',iterations,'factor',factor,flush=True)

def bind_rigid_regions(a,m,valid):
    # Explicit measured normalized regions for genuinely disconnected authored
    # pedestal/weapon/instrument components. Reject cuts crossing any mesh edge.
    regions=getattr(a,'rigid_regions',[]);components=getattr(a,'rigid_components',[])
    if not regions and not components:return
    loc=mesh_coords(m);lo=loc.min(0);hi=loc.max(0);span=hi-lo
    if min(span)<=0:raise ValueError('Invalid rigid region mesh bounds')
    # Same normalized coordinates as anatomical landmarks: x, front(-Y), z.
    norm=(loc-lo)/span;norm[:,1]=1-norm[:,1]
    edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
    claimed=np.zeros(len(loc),bool)
    adjacency=None
    for region in regions+components:
        n=region['bone']
        if n not in valid:raise ValueError('Invalid rigid component bone '+n)
        if 'seed' in region:
            seed=np.asarray(region['seed']);expected=int(region['expected_vertices']);tol=float(region.get('tolerance',.02))
            if seed.shape!=(3,) or np.any(seed<0) or np.any(seed>1) or expected<1 or not 0<=tol<=.05:raise ValueError('Invalid rigid component seed')
            if adjacency is None:
                src=np.concatenate([edges[:,0],edges[:,1]]);dst=np.concatenate([edges[:,1],edges[:,0]])
                order=np.argsort(src,kind='stable');dst=dst[order];offset=np.concatenate([[0],np.cumsum(np.bincount(src,minlength=len(norm)))])
                adjacency=(dst,offset)
            dst,offset=adjacency;start=int(np.argmin(np.linalg.norm(norm-seed,axis=1)));selected=np.zeros(len(norm),bool);selected[start]=True;queue=deque([start]);count=1
            while queue:
                v=queue.popleft()
                for w in dst[offset[v]:offset[v+1]]:
                    if not selected[w]:
                        selected[w]=True;queue.append(int(w));count+=1
                        if count>expected*(1+tol):raise ValueError('Seed component exceeds measured vertex count for '+n)
            if abs(count-expected)>expected*tol:raise ValueError('Seed component disagrees with measured vertex count for '+n)
        else:
            low=np.asarray(region['min']);high=np.asarray(region['max'])
            if low.shape!=(3,) or high.shape!=(3,) or np.any(low<0) or np.any(high>1) or np.any(low>high):raise ValueError('Invalid rigid component region '+n)
            selected=np.all((norm>=low-1e-6)&(norm<=high+1e-6),axis=1)
        if not np.any(selected) or np.any(claimed&selected):raise ValueError('Empty or overlapping rigid region '+n)
        if np.any(selected[edges[:,0]]!=selected[edges[:,1]]):raise ValueError('Rigid region would cut connected geometry: '+n)
        ids=np.flatnonzero(selected).tolist()
        for g in m.vertex_groups:g.remove(ids)
        (m.vertex_groups.get(n) or m.vertex_groups.new(name=n)).add(ids,1.0,'REPLACE');claimed|=selected
        print('WEIGHT_RIGID_REGION',n,'vertices',len(ids),flush=True)

def proxy_heat_transfer(a,m,arm,valid,segments):
    # Resource-bounded fallback for very dense unrigged masters. A temporary
    # native Blender decimated proxy receives actual automatic weights; the
    # source mesh keeps all original vertices, polygons, UVs and textures.
    limit=a.auto_proxy_vertices
    if not 10000<=limit<=200000:raise ValueError('Proxy vertex target must be 10000–200000')
    proxy=m.copy();proxy.data=m.data.copy();proxy.name='Temporary_weight_proxy';bpy.context.collection.objects.link(proxy)
    try:
        activate(proxy)
        dec=proxy.modifiers.new('Temporary_weight_proxy_decimation','DECIMATE');dec.ratio=min(1.,limit/len(proxy.data.vertices));dec.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=dec.name)
        activate(proxy,arm,active=arm);ok=False
        try:ok='FINISHED' in bpy.ops.object.parent_set(type='ARMATURE_AUTO')
        except RuntimeError as e:print('PROXY_HEAT_EXCEPTION',str(e),flush=True)
        miss=normalized_weights(proxy,valid) if ok else list(range(len(proxy.data.vertices)))
        if len(miss)>len(proxy.data.vertices)*.08:
            proxy.vertex_groups.clear();assign_nearest(proxy,sorted(valid),segments)
            print('PROXY_HEAT_FALLBACK','nearest bone weights on proxy',flush=True)
        elif miss:assign_nearest(proxy,sorted(valid),segments,miss)
        pts=mesh_coords(proxy);tree=kdtree.KDTree(len(pts))
        for i,co in enumerate(pts):tree.insert(Vector(co),i)
        tree.balance();names={g.index:g.name for g in proxy.vertex_groups if g.name in valid}
        weights=[[(names[g.group],g.weight) for g in v.groups if g.group in names and g.weight>1e-7] for v in proxy.data.vertices]
        m.vertex_groups.clear();groups={n:m.vertex_groups.new(name=n) for n in sorted(valid)}
        for v in m.data.vertices:
            accum={}
            for co,i,distance in tree.find_n(v.co,3):
                influence=1.0/max(float(distance),1e-6)**2
                for n,weight in weights[i]:accum[n]=accum.get(n,0.0)+weight*influence
            top=sorted(accum.items(),key=lambda x:(-x[1],x[0]))[:4];total=sum(w for _,w in top)
            if total<=0:raise RuntimeError('proxy transfer produced zero weight')
            for n,w in top:groups[n].add([v.index],w/total,'REPLACE')
        print('WEIGHT_PROXY_TRANSFER','proxy vertices',len(pts),'full source vertices',len(m.data.vertices),flush=True)
    finally:
        data=proxy.data;bpy.data.objects.remove(proxy,do_unlink=True)
        if data.users==0:bpy.data.meshes.remove(data)

def bind(a,arm,meshes,body,segments,aux):
    base=[b.name for b in arm.data.bones if b.use_deform and b.name not in aux];valid={b.name for b in arm.data.bones if b.use_deform}
    for n in aux:arm.data.bones[n].use_deform=False
    for m in meshes:
        activate(m,arm,active=arm);ok=False;proxy_bound=False
        if a.auto_proxy_vertices and m==body and len(m.data.vertices)>a.auto_proxy_vertices:
            if a.rebind_existing:raise ValueError('Proxy fallback reserved for unrigged source after resource failure')
            proxy_heat_transfer(a,m,arm,set(base),segments);ok=True;proxy_bound=True
        else:
            try:ok='FINISHED' in bpy.ops.object.parent_set(type='ARMATURE_AUTO')
            except RuntimeError as e:print('AUTO_WEIGHT_EXCEPTION',m.name,str(e),flush=True)
        m.parent=arm
        mod=next((x for x in m.modifiers if x.type=='ARMATURE' and x.object==arm),None)
        if mod is None:mod=m.modifiers.new('Armature','ARMATURE');mod.object=arm
        mod.use_deform_preserve_volume=True
        if m==body:
            missing=normalized_weights(m,set(base)) if ok else list(range(len(m.data.vertices)))
            if not ok or len(missing)>len(m.data.vertices)*.08:
                m.vertex_groups.clear();transfer_fallback(a,m,valid,segments);print('WEIGHT_FALLBACK',m.name,'bone heat failure or missing',flush=True)
            elif missing:
                transfer_fallback(a,m,valid,segments,missing);print('WEIGHT_FALLBACK',m.name,'unweighted vertices',len(missing),flush=True)
            else:print('WEIGHT_AUTO',m.name,'complete',flush=True)
        else:
            # The authentic separated pieces must not slide with auto-weight
            # neighboring bones. Their matching anatomical controls are rigid,
            # while the three articulated tongue sections use nearest weights.
            low=m.name.lower();n=None
            if a.landmarks=='existing':
                n=a.guide_names.get(a.accessory_parent.get(m.name,''))
            if a.landmarks=='stiffles':
                if 'tongue' in low:
                    m.vertex_groups.clear();assign_nearest(m,['tongue','tongue_02','tongue_03'],segments,k=2);print('WEIGHT_ARTICULATED',m.name,flush=True);continue
                for prefix,b in [('lidmesh_l','lid_l'),('lidmesh_r','lid_r'),('browmesh_l','brow_l'),('browmesh_r','brow_r'),('stiffleseyel','eye_l'),('stiffleseyer','eye_r'),('stifflesbrassbell','bell')]:
                    if low.startswith(prefix):n=b;break
            if n in valid:assign_rigid(m,n);print('WEIGHT_EXACT_ACCESSORY',m.name,n,flush=True)
            else:
                missing=normalized_weights(m,set(base)) if ok else list(range(len(m.data.vertices)))
                if missing:transfer_fallback(a,m,valid,segments,missing)
    for n in aux:arm.data.bones[n].use_deform=True
    smooth_fitted_weights(a,body,valid)
    bind_rigid_regions(a,body,valid)
    for m in meshes:
        missing=normalized_weights(m,valid)
        if missing:raise RuntimeError(f'{m.name}: {len(missing)} unweighted vertices after fallback')
    return valid


def pose(arm,phase,kind,height,roles=None,neutral=None):
    bones=arm.pose.bones
    for b in bones:b.location=(0,0,0);b.rotation_mode='XYZ';b.rotation_euler=(0,0,0);b.scale=(1,1,1)
    def r(name,x=0,y=0,z=0):
        b=bones.get(name)
        if b:b.rotation_euler=tuple(math.radians(k) for k in (x,y,z))
    def offset(name,world_delta):
        b=bones.get(name)
        if b:b.location=b.bone.matrix_local.to_3x3().inverted()@Vector(world_delta)
    s=math.sin(phase);c=math.cos(phase);s2=math.sin(phase*2);c2=math.cos(phase*2)
    if roles is not None:
        def rotate_control(b,control,angle):
            rad=math.radians(angle*control.get('sign',1)*control.get('gain',1))
            if 'axis_vector' in control:
                axis=Vector(control['axis_vector'])
                if axis.length<1e-8:raise ValueError('Invalid local hinge axis')
                b.rotation_euler=(b.rotation_euler.to_quaternion() @ Quaternion(axis.normalized(),rad)).to_euler('XYZ',b.rotation_euler)
            else:b.rotation_euler['XYZ'.index(control.get('axis','X').upper())]+=rad
        for control in neutral or []:
            b=bones.get(control['bone'])
            if b is None:raise ValueError('Missing neutral control '+control['bone'])
            rotate_control(b,control,control['degrees'])
        # Each profile defines fitted named controls, plus a signed local axis for
        # each locomotor group. No one-size-fits-all limbs are invented.
        def apply_role(role,angle):
            for control in roles.get(role,[]):
                if isinstance(control,str):control={'bone':control,'axis':'X','sign':1}
                n=control['bone'];b=bones.get(n)
                if b is None:raise ValueError('Missing profile bone '+n)
                rotate_control(b,control,angle)
        pelvis=roles.get('pelvis',[])
        if isinstance(pelvis,str):pelvis=[pelvis]
        if pelvis:
            offset(pelvis[0] if isinstance(pelvis[0],str) else pelvis[0]['bone'],(height*.004*s if kind=='walk' else 0,0,height*(.006*(1-c2) if kind=='walk' else .003*(1-c))))
        apply_role('spine',1.2*s);apply_role('neck',1.5*s if kind=='idle' else -1.8*s2);apply_role('head',1.2*math.sin(phase+.4));apply_role('tail',3.5*s);apply_role('secondary',2.5*math.sin(phase+.8))
        if kind=='walk':
            for role,ang in [('stride_a',20*s),('stride_b',-20*s),('bend_a',24*max(0,c)),('bend_b',24*max(0,-c)),('foot_a',-8*s),('foot_b',8*s),('arm_a',-16*s),('arm_b',16*s),('wing_a',12*s),('wing_b',-12*s),('wave_a',12*s),('wave_b',-12*s)]:
                apply_role(role,ang)
        return
    if kind=='idle':
        offset('pelvis',(0,0,height*.004*(1-c)));r('spine',1.3*s,0,.5*s);r('chest',-1.0*s);r('neck',1.7*s,0,1.0*math.sin(phase+.4));r('head',1.5*math.sin(phase+.7),0,1.1*s)
        r('tail',2*s,4*c);r('ear_l',2.3*math.sin(phase+.8));r('ear_r',-2.1*math.sin(phase+.35));r('bell',2.3*math.sin(phase+.3))
    else:
        offset('pelvis',(height*.006*s,0,height*.008*(1-c2)))
        r('pelvis',.7*s2,0,1.0*s);r('spine',-.8*s2,0,-1.0*s);r('neck',-1.7*s2,0,-1.3*s);r('head',1.4*s2,0,.7*s);r('tail',2.2*s2,5*s);r('bell',2.0*s2,1.5*s)
        if bones.get('front_leg_l'):
            for leg,sign in [('front_leg_l',1),('back_leg_r',1),('front_leg_r',-1),('back_leg_l',-1)]:
                q=sign*s;lift=max(0.,sign*c)
                # Sagittal hip swing, then real lower-joint fold and hoof counter-
                # rotation on recovery. Diagonal pair deliberately shares phase.
                r(leg,20*q+3*lift);r(leg.replace('leg','knee'),-25*lift if leg.startswith('front') else 24*lift);r(leg.replace('leg','hoof'),-9*q+(13*lift if leg.startswith('front') else -12*lift))
        else:
            for side,sign in [('l',1),('r',-1)]:
                q=sign*s;lift=max(0.,sign*c);r('leg_'+side,22*q);r('knee_'+side,-31*lift);r('foot_'+side,-8*q+14*lift);r('arm_'+side,-18*q);r('elbow_'+side,-9-6*lift)
        r('ear_l',2.0*s2);r('ear_r',-2.0*s2)
    # Never animate root translation or scale in either action.

def action_curves(action):
    if hasattr(action,'fcurves'):return list(action.fcurves)
    out=[]
    for layer in getattr(action,'layers',[]):
        for strip in layer.strips:
            for channelbag in getattr(strip,'channelbags',[]):out.extend(channelbag.fcurves)
    return out

def make_actions(arm,height,roles=None,neutral=None):
    sc=bpy.context.scene;sc.render.fps=30;sc.render.fps_base=1.;sc.frame_start=1;sc.frame_end=60
    activate(arm);bpy.ops.object.mode_set(mode='POSE');ad=arm.animation_data_create();actions=[]
    for kind,end in [('idle',60),('walk',30)]:
        act=bpy.data.actions.new(kind);ad.action=act;act.use_fake_user=True
        for frame in range(1,end+1):
            phi=0. if frame in (1,end) else 2*math.pi*(frame-1)/(end-1)
            pose(arm,phi,kind,height,roles,neutral)
            for bone in arm.pose.bones:
                bone.keyframe_insert(data_path='location',frame=frame,group=bone.name)
                bone.keyframe_insert(data_path='rotation_euler',frame=frame,group=bone.name)
        for fc in action_curves(act):
            for key in fc.keyframe_points:key.interpolation='BEZIER';key.handle_left_type='AUTO_CLAMPED';key.handle_right_type='AUTO_CLAMPED'
            fc.update()
            if abs(fc.evaluate(1)-fc.evaluate(end))>1e-6:raise RuntimeError(f'{kind} nonidentical endpoints: {fc.data_path}')
        if tuple(round(x) for x in act.frame_range)!=(1,end):raise RuntimeError('Unexpected action frame range')
        actions.append((act,end))
        ad.action=None
    bpy.ops.object.mode_set(mode='OBJECT');pose(arm,0,'idle',height,roles,neutral)
    for act,end in actions:
        tr=ad.nla_tracks.new();tr.name=act.name;tr.mute=False
        st=tr.strips.new(act.name,1,act);st.name=act.name;st.action_frame_start=1;st.action_frame_end=end;st.extrapolation='NOTHING';st.blend_type='REPLACE';st.influence=1.0
    for act,end in actions:print('NLA_TRACK',act.name,'frames',tuple(act.frame_range),'mute',False,flush=True)
    return actions


def verify_poses(arm,body,actions):
    ad=arm.animation_data;tracks=list(ad.nla_tracks)
    ref=mesh_coords(body);edge=np.array([tuple(e.vertices) for e in body.data.edges],dtype=int)
    lengths=np.linalg.norm(ref[edge[:,0]]-ref[edge[:,1]],axis=1);nonzero=lengths>1e-5
    results={};sc=bpy.context.scene
    for act,end in actions:
        for tr in tracks:tr.mute=True
        ad.action=act;peak=0.;worst=0.;max_ratio=0.;start=None;end_pose=None;movement=0.;severe_count=0;max_growth=0.
        for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
            sc.frame_set(f);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh()
            try:
                pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3).astype(float)
                if not np.isfinite(pts).all() or pts.shape!=ref.shape:raise RuntimeError(f'{act.name} geometry invalid')
                actual=np.linalg.norm(pts[edge[:,0]]-pts[edge[:,1]],axis=1)[nonzero];ratio_base=lengths[nonzero];rat=actual/ratio_base;growth=actual-ratio_base
                severe_count=max(severe_count,int(np.sum((rat>2)&(growth>.01))));max_growth=max(max_growth,float(np.max(growth)))
                peak=max(peak,float(np.percentile(rat,99)));worst=max(worst,float(np.mean(rat>2.0)));max_ratio=max(max_ratio,float(np.max(rat)))
                if f==1:start=pts.copy()
                if start is not None:movement=max(movement,float(np.max(np.linalg.norm(pts-start,axis=1))))
                if f==end:end_pose=pts.copy()
                if arm.pose.bones['root'].location.length>1e-7:raise RuntimeError('Root translation violates in-place cycle')
            finally:ev.to_mesh_clear()
        seam=float(np.max(np.linalg.norm(start-end_pose,axis=1)))
        if seam>1e-5:raise RuntimeError(f'{act.name} pose seam {seam}')
        if movement<max(1e-7,float(np.ptp(ref,axis=0).max())*1e-5):raise RuntimeError(f'{act.name} does not move the body mesh')
        results[act.name]={'edge_ratio_p99':round(peak,5),'edge_fraction_above_2x':round(worst,6),'edge_ratio_max':round(max_ratio,5),'loop_position_error':seam,'peak_vertex_movement':movement,'severe_edges_ratio_gt2_growth_gt_1cm':severe_count,'max_edge_growth_m':max_growth}
        ad.action=None
    for tr in tracks:tr.mute=False
    sc.frame_set(1);print('POSE_QA',json.dumps(results,sort_keys=True),flush=True)
    return results


def export_glb(path,arm,meshes):
    activate(*meshes,arm,active=arm)
    props=bpy.ops.export_scene.gltf.get_rna_type().properties
    kw=dict(filepath=str(path),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_skins=True,export_animations=True,export_nla_strips=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_range=False,export_frame_step=1,export_optimize_animation_size=True)
    # Blender 4.x changed exporter options; NLA_TRACKS is the explicit modern
    # equivalent of the legacy NLA-strip flag. Never silently omit animation.
    if 'export_nla_strips' not in props:kw.pop('export_nla_strips')
    if 'export_animation_mode' not in props:kw.pop('export_animation_mode')
    print('EXPORT_OPTIONS',json.dumps(kw,default=str,sort_keys=True),flush=True)
    bpy.ops.export_scene.gltf(**kw)
    if not path.is_file() or path.stat().st_size<100:raise RuntimeError('GLB export failed')


def roundtrip(path):
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;import_mesh(path)
    rigs=[o for o in bpy.context.scene.objects if o.type=='ARMATURE'];names=[a.name for a in bpy.data.actions]
    # Blender importer appends the object name to the Action datablock. The
    # glTF animation names themselves must still match exactly (read-only).
    with path.open('rb') as f:
        if f.read(4)!=b'glTF':raise RuntimeError('Not glTF binary')
        f.read(8);size,kind=struct.unpack('<II',f.read(8));meta=json.loads(f.read(size))
    gltf_names=[x.get('name') for x in meta.get('animations',[])]
    if len(rigs)!=1 or len(names)!=2 or set(gltf_names)!={'idle','walk'} or not meta.get('skins'):raise RuntimeError('Export roundtrip missing exact rigs/actions: '+str(names)+' / '+str(gltf_names))
    arm=rigs[0];shapes={b.custom_shape for b in arm.pose.bones if b.custom_shape}
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in shapes and any(m.type=='ARMATURE' for m in o.modifiers)]
    weights=sum(1 for m in meshes for v in m.data.vertices if not any(g.weight>1e-7 for g in v.groups))
    if weights:raise RuntimeError('Roundtrip has zero-weight vertices')
    curves={a.name:tuple(round(float(x),4) for x in a.frame_range) for a in bpy.data.actions}
    if sorted(curves.values())!=[(1.0,30.0),(1.0,60.0)]:raise RuntimeError('Roundtrip lost exact 30fps action ranges '+str(curves))
    print('GLB_ROUNDTRIP',json.dumps({'bones':len(arm.data.bones),'weighted_vertices':sum(len(m.data.vertices) for m in meshes),'zero_weight_vertices':weights,'actions':curves},sort_keys=True),flush=True)
    return curves


def run_roster(a):
    manifest=a.manifest.resolve();data=json.loads(manifest.read_text());root=a.project_root.resolve()
    jobs=list(data.get('jobs',[]))
    if a.include_external:jobs+=data.get('external_source_jobs',[])+data.get('external_unrigged_jobs',[])
    if a.only:
        requested={x.lower() for x in a.only};jobs=[j for j in jobs if j['character'].lower() in requested]
        if requested!={j['character'].lower() for j in jobs}:raise ValueError('Unknown or unavailable manifest character; use --include-external if appropriate')
    if not jobs:raise ValueError('Manifest must contain jobs')
    if len({j['character'].lower() for j in jobs})!=len(jobs):raise ValueError('Duplicate character IDs in manifest')
    logdir=root/'rig_batch_reports';logdir.mkdir(parents=True,exist_ok=True);summary=[]
    script=Path(__file__).resolve()
    for j in jobs:
        char=j['character'];model=Path(j['model'])
        if not model.is_absolute():model=root/model
        if j.get('source_sha256') and (not model.is_file() or digest(model)!=j['source_sha256']):
            summary.append({'character':char,'status':'source_missing_or_changed','exit_code':None,'report':None,'log':None})
            print('BATCH',char,'source missing or changed; original expected hash retained',flush=True);continue
        cmd=[bpy.app.binary_path,'--background','--python-exit-code','1','--python',str(script),'--','--model',str(model),'--character',char,'--body',j['body'],'--facing',j['facing'],'--project-root',str(root)]
        for flag,key in [('--profile','profile'),('--anatomy','anatomy')]:
            if j.get(key):cmd.extend([flag,str((manifest.parent/Path(j[key])).resolve())])
        for flag,key in [('--landmarks','landmarks'),('--axis-space','axis_space'),('--auto-proxy-vertices','auto_proxy_vertices')]:
            if j.get(key):cmd.extend([flag,str(j[key])])
        for flag,key in [('--rebind-existing','rebind_existing'),('--obj-y-up','obj_y_up'),('--roll180','roll180'),('--ears','ears'),('--tail','tail')]:
            if j.get(key):cmd.append(flag)
        if a.overwrite:cmd.append('--overwrite')
        if not re.fullmatch(r'[a-zA-Z0-9_-]+',char):raise ValueError('Invalid manifest character')
        log=logdir/(char+'.log')
        with log.open('w') as f:
            try:ret=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,check=False,timeout=a.job_timeout);code=ret.returncode
            except subprocess.TimeoutExpired:code=124
        output=root/'assets'/'characters'/(char.lower()+'_rigged.glb')
        report=output.with_suffix('.verification.json');ok=code==0 and output.is_file() and report.is_file()
        if ok:ok=json.loads(report.read_text()).get('output_sha256')==digest(output)
        summary.append({'character':char,'status':'verified' if ok else 'failed','exit_code':code,'report':str(report.relative_to(root)) if ok else None,'log':str(log.relative_to(root))})
        print('BATCH',char,summary[-1]['status'],flush=True)
    (logdir/'summary.json').write_text(json.dumps(summary,indent=2,sort_keys=True)+'\n')
    if any(x['status']!='verified' for x in summary):raise RuntimeError('Roster has failed jobs; inspect batch summary. Verified results retained.')

def main():
    a=args()
    if a.manifest:return run_roster(a)
    a.model=a.model.resolve();a.project_root=a.project_root.resolve()
    if not a.model.is_file():raise FileNotFoundError(a.model)
    if not a.character or any(c not in 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-' for c in a.character):raise ValueError('Use a simple character name')
    out=(a.output or a.project_root/'assets'/'characters'/(a.character.lower()+'_rigged.glb')).resolve()
    if out==a.model:raise ValueError('Refusing overwrite of source model')
    if a.verify_only:roundtrip(out);return
    if out.exists() and not a.overwrite:raise FileExistsError(out)
    if any(x in ('.godot','.import') or x.endswith('.import') for x in out.parts):raise ValueError('Refusing Godot import path')
    before=digest(a.model);out.parent.mkdir(parents=True,exist_ok=True)
    meshes,body,lo,hi,span,guides=capture_input(a);verts=sum(len(m.data.vertices) for m in meshes);arm,segments,aux=build_arm(a,lo,hi,span,guides)
    valid=bind(a,arm,meshes,body,segments,aux);acts=make_actions(arm,float(span[2]),getattr(a,'roles',None),getattr(a,'neutral',None));quality=verify_poses(arm,body,acts)
    total_bones=len(arm.data.bones);zero=sum(1 for m in meshes for v in m.data.vertices if not any(g.weight>1e-7 for g in v.groups));assert zero==0
    print('VERIFICATION',json.dumps({'source_sha256':before,'character':a.character,'vertices':verts,'bones':total_bones,'deform_bones':len(valid),'zero_weight_vertices':zero,'fps':30,'actions':{'idle':[1,60],'walk':[1,30]},'nla_tracks':[{'name':t.name,'muted':t.mute} for t in arm.animation_data.nla_tracks]},sort_keys=True),flush=True)
    export_glb(out,arm,meshes);r=roundtrip(out);assert digest(a.model)==before
    report={'source_sha256':before,'output_sha256':digest(out),'source_vertices':verts,'bones':total_bones,'zero_weight_vertices':zero,'fps':30,'idle':[1,60],'walk':[1,30],'nla_track_names':['idle','walk'],'pose_quality':quality,'roundtrip_action_ranges':r}
    out.with_suffix('.verification.json').write_text(json.dumps(report,indent=2,sort_keys=True)+'\n')
    print('SUCCESS',str(out),out.stat().st_size,report['output_sha256'],flush=True)

if __name__=='__main__':main()
