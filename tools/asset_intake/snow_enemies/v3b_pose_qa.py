import bpy, sys, numpy as np, json
from pathlib import Path
from mathutils import Vector
key=sys.argv[sys.argv.index('--')+1];root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_anatomy_v3b.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
for t in r.animation_data.nla_tracks:t.mute=True
rest=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',rest);rest=rest.reshape(-1,3)
ed=np.empty(len(o.data.edges)*2,dtype=np.int32);o.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
orig=np.linalg.norm(rest[ed[:,0]]-rest[ed[:,1]],axis=1); mask=orig>.001
scene=bpy.context.scene
logs={}
def positions():
 dg=bpy.context.evaluated_depsgraph_get();m=o.evaluated_get(dg)
 cur=np.empty(len(m.data.vertices)*3,dtype=np.float32);m.data.vertices.foreach_get('co',cur);return cur.reshape(-1,3)
for a in bpy.data.actions:
 r.animation_data.action=a
 lo,hi=a.frame_range
 rows=[]
 for f in np.linspace(lo,hi,9).astype(int):
  scene.frame_set(int(f));bpy.context.view_layer.update();cur=positions()
  strain=np.linalg.norm(cur[ed[:,0]]-cur[ed[:,1]],axis=1)[mask]/orig[mask]
  rows.append([int(f),int(np.sum(strain>1.6)),float(np.quantile(strain,.999)),float(strain.max()),float(np.linalg.norm(cur-rest,axis=1).max())])
 logs[a.name]=rows
 print(a.name,'worst',max(k[1] for k in rows),max(k[2] for k in rows),max(k[3] for k in rows),'motion',max(k[4] for k in rows),flush=True)
# rendered key pose with familiar lighting, same framing used for source.
scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
scene.render.resolution_x=700;scene.render.resolution_y=700;scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO'
dim=o.dimensions;h=max(rest[:,2]);dia=max(dim);cam.data.ortho_scale=dia*1.24;target=Vector((0,0,h/2));cam.location=target+Vector((.5,-1,.18)).normalized()*dia*3;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
for n,f in [('run',5),('run',15),('attack',15),('idle',0)]:
 r.animation_data.action=bpy.data.actions[n];scene.frame_set(f);bpy.context.view_layer.update();scene.render.filepath=str(root/(key+'_'+n+'_'+str(f)+'_anatomy_v3b_pose.png'));bpy.ops.render.render(write_still=True)
(root/(key+'_anatomy_v3b_pose_metrics.json')).write_text(json.dumps(logs,indent=2))
