import bpy,os,numpy as np,json
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath=os.path.abspath("serpent-strike-fix/tarot_02_venom_coil_serpent_queen_editable.blend"))
obj=next(o for o in bpy.context.scene.objects if o.type=="MESH");arm=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
for tr in arm.animation_data.nla_tracks:tr.mute=True
arm.animation_data.action=None
for b in arm.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
bpy.context.scene.frame_set(1)
v=np.empty((len(obj.data.vertices),3),np.float32);obj.data.vertices.foreach_get("co",v.ravel())
e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get("vertices",e.ravel())
np.savez("jaw-intake/mesh-points.npz",v=v,e=e)
scene=bpy.context.scene;scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="TEXTURE";scene.display.shading.show_cavity=True;scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type="ORTHO";cam.data.ortho_scale=1.25;scene.camera=cam
target=Vector((0,-.05,1.54))
for label,dr in [("front",(0,-1,0)),("left",(1,-.4,0)),("right",(-1,-.4,0)),("back",(0,1,0))]:
 cam.location=target+Vector(dr).normalized()*3;cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler()
 scene.render.filepath=os.path.abspath("jaw-intake/"+label+".png");bpy.ops.render.render(write_still=True)
