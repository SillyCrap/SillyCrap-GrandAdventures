#!/usr/bin/env python3
"""Read-only fresh native Blender joint articulation audit of an exported candidate."""
import argparse, json, math, re, sys
from pathlib import Path
import bpy
from mathutils import Vector

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--model',type=Path,required=True)
    p.add_argument('--output',type=Path,required=True)
    p.add_argument('--joint',action='append',default=[],help='Exact measured anatomical bone (repeat). If omitted, choose knee/elbow/lower limb descriptive names.')
    a=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30
    bpy.ops.import_scene.gltf(filepath=str(a.model))
    arms=[o for o in s.objects if o.type=='ARMATURE']
    if len(arms)!=1:raise ValueError('Expected one actual armature')
    arm=arms[0];ad=arm.animation_data
    if not ad:raise ValueError('No actions')
    for t in ad.nla_tracks:t.mute=True
    act=next(x for x in bpy.data.actions if x.name=='walk' or x.name.startswith('walk_'))
    ad.action=act
    if tuple(round(x) for x in act.frame_range)!=(1,30):raise ValueError('Expected native thirty frame walk')
    names=a.joint or [b.name for b in arm.pose.bones if b.parent and re.search(r'knee|elbow|hock|calf|shin|tibia|forearm|lower.?leg|lower.?arm|(?:^|_)leg_lower|(?:^|_)arm_lower',b.name,re.I)]
    if not names:raise ValueError('No descriptive joints; supply exact --joint names from measured profile')
    for n in names:
        if n not in arm.pose.bones or not arm.pose.bones[n].parent:raise ValueError('Unknown or root joint: '+n)
    # Prefer actual next-joint head to the fitted bone's visual tail.
    distal={}
    for n in names:
        b=arm.pose.bones[n]
        children=list(b.children)
        if children:
            tip=min(children,key=lambda k:(k.bone.head_local-b.bone.tail_local).length)
            distal[n]=tip.name
        else:distal[n]=None
    data={n:{'included_angle_deg':[],'pose_rotation_deg':[],'joint_pos_m':[],'distal_pos_m':[]} for n in names}
    for f in range(1,31):
        s.frame_set(f);bpy.context.view_layer.update()
        for n in names:
            b=arm.pose.bones[n]
            a1=arm.matrix_world @ b.parent.head
            c=arm.matrix_world @ b.head
            e=arm.matrix_world @ (arm.pose.bones[distal[n]].head if distal[n] else b.tail)
            v1=a1-c;v2=e-c
            if v1.length<1e-8 or v2.length<1e-8:raise ValueError('Degenerate actual chain '+n)
            q=b.matrix_basis.to_quaternion()
            data[n]['included_angle_deg'].append(math.degrees(v1.angle(v2)))
            data[n]['pose_rotation_deg'].append(math.degrees(q.angle))
            data[n]['joint_pos_m'].append(tuple(c));data[n]['distal_pos_m'].append(tuple(e))
    rows=[]
    for n,d in data.items():
        angle=d['included_angle_deg'];dist=d['distal_pos_m']
        rows.append({'joint':n,'parent':arm.pose.bones[n].parent.name,'distal_marker_bone':distal[n],
          'included_angle_min_deg':round(min(angle),4),'included_angle_max_deg':round(max(angle),4),
          'included_angle_excursion_deg':round(max(angle)-min(angle),4),
          'min_angle_frame':angle.index(min(angle))+1,'max_angle_frame':angle.index(max(angle))+1,
          'world_distal_z_range_m':round(max(v[2] for v in dist)-min(v[2] for v in dist),6),
          'distal_loop_position_error_m':round((Vector(dist[-1])-Vector(dist[0])).length,8),
          'local_rotation_magnitude_range_deg':round(max(d['pose_rotation_deg'])-min(d['pose_rotation_deg']),4),
          'samples':[{ 'frame':i+1,'included_angle_deg':round(x,5),'distal_position_m':[round(v,6) for v in dist[i]]} for i,x in enumerate(angle)]})
    report={'source':a.model.name,'frames':[1,30],'fps':30,'joints':rows,'notes':'Actual incoming GLB evaluated poses. Included joint angle uses parent head, actual joint head and actual distal child head (or documented bone tail fallback). 180 degrees is extended; smaller angles are flexion. Distal tail may not be a sole or contact point: physical stance verification needs the actual hoof/foot marker. Anatomical visual review required.'}
    a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(report,indent=2)+'\n')
    print('JOINT_AUDIT',[(x['joint'],x['included_angle_excursion_deg']) for x in rows],flush=True)
if __name__=='__main__':main()
