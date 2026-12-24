import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
bpy.ops.wm.open_mainfile(filepath="serpent-strike-fix/tarot_02_venom_coil_serpent_queen_editable.blend")
o=next(a for a in bpy.context.scene.objects if a.type=="MESH")
a=next(a for a in bpy.context.scene.objects if a.type=="ARMATURE")
for t in a.animation_data.nla_tracks:t.mute=True
a.animation_data.action=None
for b in a.pose.bones:b.rotation_euler=(0,0,0)
bpy.context.scene.frame_set(1);bpy.context.view_layer.update()
bvh=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
points={
 "R1":{"hinge":(332,232),"jaw":(286,257),"tip":(256,252),"lower":(286,265),"upper":(283,204),"tongue":(254,270)},
 "R2":{"hinge":(249,348),"jaw":(211,390),"tip":(182,414),"lower":(192,414),"upper":(190,313),"tongue":(161,412)},
 "R3":{"hinge":(277,563),"jaw":(248,601),"tip":(219,624),"lower":(224,631),"upper":(237,534),"tongue":(188,637)},
 "L1":{"hinge":(862,188),"jaw":(893,226),"tip":(916,251),"lower":(916,258),"upper":(912,158),"tongue":(951,238)},
 "L2":{"hinge":(974,342),"jaw":(1002,378),"tip":(1020,400),"lower":(1026,402),"upper":(1022,308),"tongue":(1060,400)},
 "L3":{"hinge":(948,577),"jaw":(971,618),"tip":(989,646),"lower":(987,646),"upper":(982,555),"tongue":(1010,658)},
}
for name,pp in points.items():
 print(name)
 for kind,(px,py) in pp.items():
  x=(px-600)*1.25/1200;z=1.54+(450-py)*1.25/1200
  rays=[];origin=Vector((x,-2,z))
  for k in range(12):
   loc,norm,idx,dist=bvh.ray_cast(origin,Vector((0,1,0)),4)
   if loc is None:break
   rays.append((round(loc.y,4),round(norm.y,2)))
   origin=loc+Vector((0,.0002,0))
  print(kind,round(x,4),round(z,4),rays)
