import bpy, sys, math
a = sys.argv[sys.argv.index("--")+1:]
src, out, actname, view = a[0], a[1], a[2], a[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
arm = [o for o in sc.objects if o.type == 'ARMATURE'][0]
act = [x for x in bpy.data.actions if x.name.startswith(actname)][0]
arm.animation_data_create(); arm.animation_data.action = act
for t in arm.animation_data.nla_tracks: t.mute = True
sun = bpy.data.objects.new("s", bpy.data.lights.new("s", 'SUN')); sc.collection.objects.link(sun); sun.rotation_euler = (0.7, 0.3, 0.5)
w = bpy.data.worlds.new("w"); sc.world = w; w.color = (0.75, 0.75, 0.8)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 4; sc.render.resolution_x = 260; sc.render.resolution_y = 260
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.3
if view == "side":
    cam.location = (10, 0, 0.5); cam.rotation_euler = (math.pi/2, 0, math.pi/2)
else:
    cam.location = (0, -10, 0.5); cam.rotation_euler = (math.pi/2, 0, 0)
end = int(act.frame_range[1])
for k in range(4):
    sc.frame_set(1 + int((end - 1) * k / 4))
    sc.render.filepath = f"{out}_{k}.png"; bpy.ops.render.render(write_still=True)
