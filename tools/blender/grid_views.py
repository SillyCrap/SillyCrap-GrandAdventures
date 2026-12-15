import bpy, sys, math
a = sys.argv[sys.argv.index("--")+1:]
src, out = a[0], a[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
# grid lines every 0.1 (thin boxes) in front (x/z plane at y=+0.9) and side (y/z plane at x=-0.9)
mat = bpy.data.materials.new("g"); mat.diffuse_color = (1, 0, 0, 1)
mat.use_nodes = True; mat.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1,0,0,1)
mat.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 3
for k in range(11):
    z = k * 0.1
    for (loc, dims) in [((0, 0.9, z), (2.0, 0.002, 0.003 if k % 5 else 0.007)), ((-0.9, 0, z), (0.002, 2.0, 0.003 if k % 5 else 0.007))]:
        bpy.ops.mesh.primitive_cube_add(location=loc); o = bpy.context.object; o.dimensions = dims; o.data.materials.append(mat)
for k in range(-6, 7):
    x = k * 0.1
    for (loc, dims) in [((x, 0.9, 0.5), (0.003 if k else 0.007, 0.002, 1.0)), ((-0.9, x, 0.5), (0.002, 0.003 if k else 0.007, 1.0))]:
        bpy.ops.mesh.primitive_cube_add(location=loc); o = bpy.context.object; o.dimensions = dims; o.data.materials.append(mat)
sun = bpy.data.objects.new("s", bpy.data.lights.new("s", 'SUN')); sc.collection.objects.link(sun); sun.rotation_euler = (0.7, 0.3, 0.5)
w = bpy.data.worlds.new("w"); sc.world = w; w.color = (0.75, 0.75, 0.8)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 6; sc.render.resolution_x = 500; sc.render.resolution_y = 500
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.3
for name, loc, rot in [("front", (0, -10, 0.5), (math.pi/2, 0, 0)), ("side", (10, 0, 0.5), (math.pi/2, 0, math.pi/2))]:
    cam.location = loc; cam.rotation_euler = rot
    sc.render.filepath = out + "_" + name + ".png"; bpy.ops.render.render(write_still=True)
