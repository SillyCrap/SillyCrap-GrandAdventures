"""Native Blender re-import integrity, joint/pose and loop checks. Does not edit GLB bytes."""
import argparse, json, math, os, sys
import bpy, numpy as np
from mathutils import Vector
p=argparse.ArgumentParser();p.add_argument('--glb',required=True);p.add_argument('--json',required=True);p.add_argument('--preview',default='');a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=a.glb)
s=bpy.context.scene;s.render.fps=30
arm=next(o for o in s.objects if o.type=='ARMATURE')
mesh=next(o for o in s.objects if o.type=='MESH')
def coords(data):
    x=np.empty(len(data.vertices)*3,np.float32);data.vertices.foreach_get('co',x);return x.reshape(-1,3)
rest=coords(mesh.data)
ed=np.empty(len(mesh.data.edges)*2,np.int32);mesh.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
length=np.linalg.norm(rest[ed[:,0]]-rest[ed[:,1]],axis=1)
maxerr=0.;zero=0;max_inf=0;staff=[]
for v in mesh.data.vertices:
    w=[g.weight for g in v.groups if g.weight>1e-8]
    zero+=not w;max_inf=max(max_inf,len(w));maxerr=max(maxerr,abs(sum(w)-1))
    if any(mesh.vertex_groups[g.group].name=='staff' and g.weight>.995 for g in v.groups):staff.append(v.index)
assert zero==0 and maxerr<1e-4 and max_inf<=8
staff=np.array(staff); assert len(staff)>30
staff_edges=np.isin(ed[:,0],staff)&np.isin(ed[:,1],staff)
tip_ids=staff[rest[staff,2]<np.quantile(rest[staff,2],.1)]
assert staff_edges.sum()>20
for tr in arm.animation_data.nla_tracks:tr.mute=True
report={"vertices":len(rest),"triangles":len(mesh.data.polygons),"bones":len(arm.data.bones),"zero_weights":int(zero),"max_weight_error":maxerr,"max_influences":max_inf,"rigid_staff_vertices":len(staff),"rigid_staff_edges":int(staff_edges.sum()),"animations":{}}
def sample(f):
    s.frame_set(int(f));bpy.context.view_layer.update();deps=bpy.context.evaluated_depsgraph_get()
    o=mesh.evaluated_get(deps);tmp=o.to_mesh();v=coords(tmp);o.to_mesh_clear();return v
for name in ('idle','walk','staff_swing'):
    candidates=[act for act in bpy.data.actions if act.name==name or act.name.startswith(name)]
    assert candidates, f'Missing {name}'
    act=candidates[0];arm.animation_data.action=act
    lo,hi=map(int,act.frame_range);frames=sorted(set(np.rint(np.linspace(lo,hi,13)).astype(int)))
    first=sample(lo);last=sample(hi);loop=float(np.max(np.linalg.norm(last-first,axis=1)))
    severe=0;max_ex=0.;peak=0.;rigid_err=0.;staff_tip=[];max_width=np.zeros(3)
    for frame in frames:
        v=sample(frame)
        now=np.linalg.norm(v[ed[:,0]]-v[ed[:,1]],axis=1)
        severe+=int(np.sum(now>length*2+.01));max_ex=max(max_ex,float(np.max(now-length)))
        peak=max(peak,float(np.max(np.linalg.norm(v-first,axis=1))))
        rigid_err=max(rigid_err,float(np.max(np.abs(now[staff_edges]-length[staff_edges]))))
        tip=v[tip_ids].mean(0)
        staff_tip.append(list(map(float,tip)))
        max_width=np.maximum(max_width,np.ptp(v,axis=0))
    report['animations'][name]={"frames":[lo,hi],"samples":len(frames),"endpoint_max":loop,"moving_peak":peak,"severe_edges":severe,"max_edge_expansion_m":max_ex,"rigid_staff_edge_error_m":rigid_err,"staff_tip":staff_tip,"max_span":max_width.tolist()}
    print('VERIFY',name,report['animations'][name],flush=True)
    if name in ('idle','walk'):assert loop<1e-4
    assert peak>.003 and rigid_err<.001 and severe==0
    if name=='staff_swing':
        tips=np.array(staff_tip);assert np.linalg.norm(tips-tips[0],axis=1).max()>.20
        # Blender -Y forward. Confirm the true cane tip actually swings outward.
        assert tips[:,1].min()<tips[0,1]-.20
    assert max_width[0]*1.15<2.0 and max_width[1]*1.15<2.0
report['images']=[{"name":im.name,"size":list(im.size)} for im in bpy.data.images if im.size[0]>0]
assert any(i['size']==[2048,2048] for i in report['images'])
with open(a.json,'w') as f:json.dump(report,f,indent=2)
print('NATIVE_BLENDER_VERIFY_DONE',json.dumps({k:v for k,v in report.items() if k!='animations'}),flush=True)
if a.preview:
    # Cycles CPU rendering from actual imported rig and original albedo.
    os.makedirs(a.preview,exist_ok=True)
    s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=24;s.cycles.use_denoising=False
    s.render.resolution_x=512;s.render.resolution_y=512;s.render.resolution_percentage=100
    s.world=bpy.data.worlds.new('Studio');s.world.use_nodes=True
    s.world.node_tree.nodes['Background'].inputs[0].default_value=(.13,.17,.21,1)
    s.world.node_tree.nodes['Background'].inputs[1].default_value=.7
    def light(name,loc,power,size):
        data=bpy.data.lights.new(name,'AREA');data.energy=power;data.shape='DISK';data.size=size
        o=bpy.data.objects.new(name,data);s.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector((0,0,.5))-o.location).to_track_quat('-Z','Y').to_euler()
    light('Softbox',(2,-3,3),145,3);light('Fill',(-2,-2,1.7),75,2);light('Rim',(0,2,2.6),110,2)
    plane=bpy.data.meshes.new('Plane');plane.from_pydata([(-10,-10,-.015),(10,-10,-.015),(10,10,-.015),(-10,10,-.015)],[],[(0,1,2,3)])
    g=bpy.data.objects.new('Studio floor',plane);s.collection.objects.link(g)
    mat=bpy.data.materials.new('Slate');mat.diffuse_color=(.11,.16,.19,1);g.data.materials.append(mat)
    ca=bpy.data.cameras.new('Camera');cam=bpy.data.objects.new('Camera',ca);s.collection.objects.link(cam);s.camera=cam;ca.type='ORTHO';ca.ortho_scale=1.45
    for name,frame,label in [('idle',1,'normal-front'),('walk',9,'normal-walk'),('staff_swing',12,'normal-whack')]:
        arm.animation_data.action=next(act for act in bpy.data.actions if act.name==name or act.name.startswith(name))
        s.frame_set(frame)
        cam.location=(1.3,-2.8,1.1) if name!='staff_swing' else (2,-2.5,.97)
        cam.rotation_euler=(Vector((0,-.02,.50))-cam.location).to_track_quat('-Z','Y').to_euler()
        s.render.filepath=os.path.join(a.preview,label+'.png');bpy.ops.render.render(write_still=True)
