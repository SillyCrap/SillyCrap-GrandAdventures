import bpy,numpy as np,json
bpy.ops.wm.open_mainfile(filepath="serpent-strike-fix/tarot_02_venom_coil_serpent_queen_editable.blend")
o=next(o for o in bpy.context.scene.objects if o.type=="MESH")
names=[g.name for g in o.vertex_groups];w=np.zeros((len(o.data.vertices),len(names)),np.float32)
for v in o.data.vertices:
 for g in v.groups:w[v.index,g.group]=g.weight
np.savez("jaw-intake/weights.npz",w=w,names=np.array(names))
