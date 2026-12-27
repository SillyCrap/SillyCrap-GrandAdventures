import bpy, sys, numpy as np, os, json, math
from mathutils import Vector
w=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=w+'/bear_boxing_candidate.glb')
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
print('RIG',rig.name,'MESHES',[(o.name,len(o.data.vertices)) for o in meshes],flush=True)
acts=list(bpy.data.actions)
print('ACTIONS',[(a.name,list(a.frame_range)) for a in acts],flush=True)
rig.animation_data_clear()
rig.animation_data_create()
sc=bpy.context.scene
def pts(o):
 dg=bpy.context.evaluated_depsgraph_get(); ev=o.evaluated_get(dg); m=ev.to_mesh()
 arr=np.empty(len(m.vertices)*3,dtype=np.float32); m.vertices.foreach_get('co',arr)
 mat=np.array(ev.matrix_world); arr=arr.reshape(-1,3)@mat[:3,:3].T+mat[:3,3]; ev.to_mesh_clear(); return arr
rig.data.pose_position='REST'; bpy.context.view_layer.update()
base=[pts(o) for o in meshes]
edges=[np.array([e.vertices[:] for e in o.data.edges]) for o in meshes]
rest=[np.linalg.norm(a[e[:,0]]-a[e[:,1]],axis=1) for a,e in zip(base,edges)]
rig.data.pose_position='POSE'
out={}
for a in acts:
 rig.animation_data.action=a
 f0,f1=a.frame_range
 mx=0; sev=0; p99=0; maxabs=0
 for fraction in np.linspace(0,1,13):
  frame=f0+(f1-f0)*fraction; sc.frame_set(int(frame),subframe=frame%1); bpy.context.view_layer.update()
  for o,e,l in zip(meshes,edges,rest):
   pp=pts(o); ll=np.linalg.norm(pp[e[:,0]]-pp[e[:,1]],axis=1); valid=l>1e-5
   ratio=ll[valid]/l[valid]; delta=ll[valid]-l[valid]; mx=max(mx,float(ratio.max())); maxabs=max(maxabs,float(delta.max())); p99=max(p99,float(np.quantile(ratio,.99))); bad=(ratio>2)&(delta>.012);sev+=int(np.sum(bad))
   if any(bad) and abs(fraction-.5)<.1:
    bidx=np.flatnonzero(valid)[bad]
    groups={}
    for idx in bidx:
     for v in e[idx]:
      gg=sorted(o.data.vertices[int(v)].groups,key=lambda g:-g.weight)
      if gg:
       k=o.vertex_groups[gg[0].group].name;groups[k]=groups.get(k,0)+1
    print("BADJOINTS",a.name,fraction,groups,flush=True)
 out[a.name]=dict(maxratio=mx,p99=p99,severe=sev,maxabs=maxabs)
 print('DEFORM',a.name,out[a.name],flush=True)
open(w+'/deformation.json','w').write(json.dumps(out,indent=2))
# authentic rendered posed candidate
sc.render.engine='CYCLES';sc.cycles.samples=14;sc.cycles.use_denoising=False
sc.render.resolution_x=320;sc.render.resolution_y=360;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'; sc.world=bpy.data.worlds.new('Warm atelier');sc.world.color=(.22,.22,.22)
def light(name,p,power,size,col):
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;d.color=col
 o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=p;o.rotation_euler=(Vector((0,0,.6))-o.location).to_track_quat('-Z','Y').to_euler()
light('Key',(2,-3,3),520,2.5,(1,.87,.73));light('Fill',(-2,-2,1.5),240,2.2,(.7,.85,1));light('Rim',(1,2,2),300,1.8,(1,.76,.50))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.02));o=bpy.context.object;m=bpy.data.materials.new('Studio slate');m.diffuse_color=(.16,.21,.24,1);o.data.materials.append(m)
d=bpy.data.cameras.new('Camera');cam=bpy.data.objects.new('Camera',d);sc.collection.objects.link(cam);sc.camera=cam;d.type='ORTHO';d.ortho_scale=1.22;cam.location=(1.8,-3.8,1.5);cam.rotation_euler=(Vector((0,0,.49))-cam.location).to_track_quat('-Z','Y').to_euler()
for prefix,f in [('bear_boxing_guard',.5),('bear_boxing_jab',.21/.6),('bear_boxing_hook',.21/.8),('bear_boxing_block',.4),('bear_boxing_dodge',.4),('bear_boxing_stagger',.25),('bear_escape_jump',.5),('bear_landing',.28),('bear_boxing_shuffle',.30),('bear_gorilla_run',.30)]:
 a=next(a for a in acts if a.name.startswith(prefix));rig.animation_data.action=a
 f0,f1=a.frame_range;frame=f0+(f1-f0)*f;sc.frame_set(int(frame),subframe=frame%1);bpy.context.view_layer.update()
 sc.render.filepath=w+'/'+prefix+'.png';bpy.ops.render.render(write_still=True)
